--[[
    AnimalManager.luau (ServerScriptService)
    Bichos da estrada e o Lançador de Bolhas, decididos SÓ no servidor (dono, 2026-12-18):

    - Quais bichos aparecem (nos animalSpots do TrackLayout), raridade e variante, com a sorte que
      cresce com a distância da viagem (AnimalsConfig.LuckAt). Cada lugar sorteia uma vez por viagem:
      sair e voltar não ressorteia.
    - Movimento barato: o servidor só decide trechos (AnimalMotion) a 5 Hz e manda quando mudam;
      o cliente desenha (AnimalView). Nada de peça nem Humanoid de bicho no servidor.
    - Passeia em volta do lugar e FOGE de quem chega correndo (ou do jipe passando rápido).
    - Bolhas: confere intervalo, coleira (perto do jipe), alcance, linha de visão e acerto com a
      posição prevista do bicho na hora em que a bolha chega. Bicho raro precisa de 2–3 bolhas.
    - Só o servidor dá o bicho (DataManager.AddAnimal) e paga a renda por segundo de todos os
      bichos capturados (também na garagem), em pagamentos de AnimalsConfig.Income.payEvery segundos.
      O DataStore não é tocado a cada pagamento: grava no salvamento automático e no fim da viagem.

    Até AnimalsConfig.Hunt.maxActive bichos por jogador; só existe bicho perto do jogador.

    Renda com o jogo fechado (dono, 2026-12-18): ao voltar, o jogador recebe a renda do tempo fora,
    até BasesConfig.Offline.maxSeconds a BasesConfig.Offline.rate, contada pelo os.time salvo na
    saída (DataManager). Relógio voltando = zero. Fica pendente até o "Coletar" (ou entra sozinha
    na saída, para nunca se perder).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local AnimalsConfig = require(Config:WaitForChild("AnimalsConfig"))
local BasesConfig = require(Config:WaitForChild("BasesConfig"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local TrackLayout = require(Shared:WaitForChild("TrackLayout"))
local AnimalMotion = require(Shared:WaitForChild("AnimalMotion"))
local DataManager = require(ServerScriptService:WaitForChild("DataManager"))

local AnimalManager = {}

local HUNT = AnimalsConfig.Hunt
local BLASTER = AnimalsConfig.Blaster
local THINK_EVERY = 0.2            -- 5 Hz
local MAX_LATERAL = 82             -- bicho não passa disso (o paredão começa em ~85)
local RIVER_MARGIN = 40            -- bicho não entra perto do rio da ponte

local hunts = {}                   -- userId -> caçada da viagem atual
local incomeCache = {}             -- userId -> renda por segundo (sem multiplicador)
local incomeCarry = {}             -- userId -> fração de dinheiro que sobrou do último pagamento
local surfaceY = 0
local spots = nil                  -- lugares dos bichos com a posição no mundo
local incomeListeners = {}         -- callback(player) quando a renda muda (placa e cercado da base)
local pendingOffline = {}          -- userId -> { amount, seconds } da renda com o jogo fechado

local function now()
    return Workspace:GetServerTimeNow()
end

local function flat(v)
    return Vector3.new(v.X, 0, v.Z)
end

-- ==================== CHÃO ====================

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.IgnoreWater = false

-- Chão (terreno) embaixo de um ponto: posição, material e normal
local function groundAt(x, z, fromY)
    groundParams.FilterDescendantsInstances = { Workspace.Terrain }
    local hit = Workspace:Raycast(Vector3.new(x, (fromY or 80) + 60, z), Vector3.new(0, -300, 0), groundParams)
    return hit
end

local function nearRiver(distance)
    for _, feature in ipairs(TrackLayout.Generate().features) do
        if feature.river and distance > feature.distance - RIVER_MARGIN and distance < feature.distance + feature.length + RIVER_MARGIN then
            return true
        end
    end
    return false
end

-- Destino válido para o bicho andar: chão firme, sem água, sem paredão, dentro do corredor
local function validTarget(position)
    local distance, lateral = TrackLayout.Project(position)
    if math.abs(lateral) > MAX_LATERAL or distance < 10 or distance > TrackLayout.GetLength() - 10 or nearRiver(distance) then
        return nil
    end
    local hit = groundAt(position.X, position.Z, position.Y)
    if not hit or hit.Material == Enum.Material.Water or hit.Normal.Y < 0.8 then
        return nil
    end
    return hit.Position
end

local function getSpots()
    if spots then return spots end
    spots = {}
    for index, spot in ipairs(TrackLayout.Generate().animalSpots) do
        local point = TrackLayout.ToWorld(spot.distance, spot.x) + Vector3.new(0, surfaceY, 0)
        local hit = groundAt(point.X, point.Z, point.Y)
        spots[index] = {
            index = index, biome = spot.biome, distance = spot.distance,
            position = hit and hit.Position or point,
        }
    end
    return spots
end

-- ==================== RENDA ====================

local function sendIncome(player)
    local income = (incomeCache[player.UserId] or 0) * DataManager.MoneyMultiplier(player)
    Remotes.DataUpdated:FireClient(player, "income", income)
    for _, callback in ipairs(incomeListeners) do
        task.spawn(callback, player)
    end
end

-- callback(player) quando a renda do jogador muda
function AnimalManager.OnIncomeChanged(callback)
    table.insert(incomeListeners, callback)
end

-- Recalcula a renda do álbum salvo (quando entra ou captura um bicho)
function AnimalManager.RefreshIncome(player)
    local data = DataManager.GetData(player)
    incomeCache[player.UserId] = data and AnimalsConfig.TotalIncome(data.animals) or 0
    sendIncome(player)
end

-- Renda por segundo mostrada no HUD (com o passe 2x, se tiver)
function AnimalManager.GetIncome(player)
    return (incomeCache[player.UserId] or 0) * DataManager.MoneyMultiplier(player)
end

local function payIncome()
    for _, player in ipairs(Players:GetPlayers()) do
        local income = incomeCache[player.UserId]
        if income and income > 0 then
            local amount = income * DataManager.MoneyMultiplier(player) * AnimalsConfig.Income.payEvery
                + (incomeCarry[player.UserId] or 0)
            local whole = math.floor(amount)
            incomeCarry[player.UserId] = amount - whole
            if whole > 0 and DataManager.AddIncome(player, whole) > 0 then
                Remotes.DataUpdated:FireClient(player, "coins", DataManager.GetData(player).coins)
            end
        end
    end
end

-- ==================== BICHOS ====================

local function send(hunt, kind, data)
    Remotes.AnimalUpdate:FireClient(hunt.player, kind, data)
end

-- Põe um trecho novo a partir de t0 (descarta os que começariam depois) e avisa o cliente
local function pushLeg(hunt, animal, leg)
    for i = #animal.legs, 1, -1 do
        if animal.legs[i].t0 >= leg.t0 then
            table.remove(animal.legs, i)
        end
    end
    table.insert(animal.legs, leg)
    AnimalMotion.Prune(animal.legs, now())
    send(hunt, "move", { id = animal.id, leg = leg })
end

local function spawnAnimal(hunt, spot)
    local roll = hunt.rolls[spot.index]
    if not roll then
        -- Sorteio uma vez por lugar e por viagem, com a sorte da distância alcançada
        local luck = AnimalsConfig.LuckAt(hunt.run.distance)
        local forced = nil
        if HUNT.firstAnimalCommon and not hunt.gaveFirst and DataManager.CountAnimals(hunt.player) == 0 then
            forced = "comum"
            hunt.gaveFirst = true
        end
        local animalId, variantId, sizeId = AnimalsConfig.Roll(spot.biome, luck, hunt.rng, forced)
        if not animalId then return end
        roll = { animalId = animalId, variantId = variantId, sizeId = sizeId, luck = luck }
        hunt.rolls[spot.index] = roll
    end

    hunt.nextId += 1
    local t = now()
    local animal = {
        id = hunt.nextId, spot = spot, animalId = roll.animalId, variantId = roll.variantId,
        sizeId = roll.sizeId, luck = roll.luck, config = AnimalsConfig.Animals[roll.animalId],
        scale = AnimalsConfig.GetSize(roll.sizeId).scale, -- tamanho do alvo e do modelo
        bubblesLeft = AnimalsConfig.Bubbles(roll.animalId),
        legs = { { from = spot.position, to = spot.position, t0 = t, speed = 0, state = "idle" } },
        nextThink = t + hunt.rng:NextNumber(HUNT.idleTime[1], HUNT.idleTime[2]),
    }
    hunt.active[animal.id] = animal
    hunt.activeCount += 1
    spot.activeFor = spot.activeFor or {}
    spot.activeFor[hunt.player.UserId] = animal.id
    send(hunt, "spawn", {
        id = animal.id, animalId = animal.animalId, variantId = animal.variantId, sizeId = animal.sizeId,
        bubbles = animal.bubblesLeft, legs = animal.legs,
    })
end

local function removeAnimal(hunt, animal, reason)
    if not hunt.active[animal.id] then return end
    hunt.active[animal.id] = nil
    hunt.activeCount -= 1
    animal.spot.activeFor[hunt.player.UserId] = nil
    if reason then
        send(hunt, "remove", { id = animal.id, reason = reason })
    end
end

-- Foge para longe de `from`, a partir da hora t
local function flee(hunt, animal, position, from, t, speedFactor)
    local away = flat(position - from)
    away = away.Magnitude > 0.1 and away.Unit or Vector3.new(hunt.rng:NextNumber(-1, 1), 0, 1).Unit
    local speed = AnimalsConfig.FleeSpeed(animal.animalId) * (speedFactor or 1)
    local length = speed * HUNT.fleeTime
    -- Tenta reto para trás, depois desviando para os lados e mais curto (paredão, rio)
    for _, try in ipairs({ { 0, 1 }, { 35, 1 }, { -35, 1 }, { 70, 0.7 }, { -70, 0.7 }, { 120, 0.5 }, { -120, 0.5 } }) do
        local dir = CFrame.Angles(0, math.rad(try[1] + hunt.rng:NextNumber(-15, 15)), 0):VectorToWorldSpace(away)
        local target = validTarget(position + dir * length * try[2])
        if target then
            pushLeg(hunt, animal, { from = position, to = target, t0 = t, speed = speed, state = "flee" })
            animal.nextThink = AnimalMotion.LegEnd(animal.legs[#animal.legs]) + 0.5
            return
        end
    end
end

-- Passeio em volta do lugar (volta para perto se fugiu longe)
local function wander(hunt, animal, position, t)
    local home = animal.spot.position
    local center = flat(position - home).Magnitude > HUNT.homeRadius and home or position:Lerp(home, 0.3)
    for _ = 1, 4 do
        local angle = hunt.rng:NextNumber(0, math.pi * 2)
        local radius = hunt.rng:NextNumber(HUNT.wanderRadius * 0.4, HUNT.wanderRadius)
        local target = validTarget(center + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius))
        if target then
            pushLeg(hunt, animal, { from = position, to = target, t0 = t, speed = animal.config.walkSpeed, state = "walk" })
            animal.nextThink = AnimalMotion.LegEnd(animal.legs[#animal.legs])
            return
        end
    end
    animal.nextThink = t + 1
end

local function think(hunt, animal, t, playerPos, playerSpeed)
    if animal.trapped then return end
    local leg = AnimalMotion.LegAt(animal.legs, t)
    local position = AnimalMotion.LegPosition(leg, t)
    local rarity = AnimalsConfig.GetRarity(animal.config.rarity)
    local distance = flat(position - playerPos).Magnitude
    local fleeing = leg.state == "flee" and t < AnimalMotion.LegEnd(leg)

    if not fleeing and ((distance < rarity.alertRadius and playerSpeed > HUNT.sneakSpeed) or distance < HUNT.panicRadius) then
        flee(hunt, animal, position, playerPos, t)
    elseif t >= animal.nextThink then
        if leg.state ~= "idle" then
            pushLeg(hunt, animal, { from = position, to = position, t0 = t, speed = 0, state = "idle" })
            animal.nextThink = t + hunt.rng:NextNumber(HUNT.idleTime[1], HUNT.idleTime[2])
        else
            wander(hunt, animal, position, t)
        end
    end
end

-- Posição e velocidade de quem assusta: o personagem (a pé) ou o jipe (dirigindo)
local function playerState(hunt)
    local character = hunt.player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return nil, 0 end
    local velocity = root.AssemblyLinearVelocity
    return root.Position, flat(velocity).Magnitude
end

local function tickHunt(hunt)
    local playerPos, playerSpeed = playerState(hunt)
    if not playerPos then return end
    local t = now()

    -- Some quem ficou longe (o lugar guarda o sorteio)
    for _, animal in pairs(hunt.active) do
        if not animal.trapped and flat(AnimalMotion.PositionAt(animal.legs, t) - playerPos).Magnitude > HUNT.despawnRadius then
            removeAnimal(hunt, animal, "longe")
        end
    end

    -- Aparece nos lugares perto, do mais perto para o mais longe, até o teto
    if hunt.activeCount < HUNT.maxActive then
        local candidates = {}
        for _, spot in ipairs(getSpots()) do
            if not hunt.captured[spot.index] and not (spot.activeFor and spot.activeFor[hunt.player.UserId]) then
                local distance = flat(spot.position - playerPos).Magnitude
                if distance < HUNT.spawnRadius then
                    table.insert(candidates, { spot = spot, distance = distance })
                end
            end
        end
        table.sort(candidates, function(a, b) return a.distance < b.distance end)
        for _, candidate in ipairs(candidates) do
            if hunt.activeCount >= HUNT.maxActive then break end
            spawnAnimal(hunt, candidate.spot)
        end
    end

    for _, animal in pairs(hunt.active) do
        think(hunt, animal, t, playerPos, playerSpeed)
    end
end

-- ==================== BOLHAS ====================

-- Bicho capturado: entra no perfil já (o servidor decidiu); o "estouro" chega ao cliente depois
local function capture(hunt, animal, hitTime)
    animal.trapped = true
    hunt.captured[animal.spot.index] = true
    local player = hunt.player
    local total, variantCount = DataManager.AddAnimal(player, animal.animalId, animal.variantId, animal.sizeId)
    AnimalManager.RefreshIncome(player)
    table.insert(hunt.captures, { animalId = animal.animalId, variantId = animal.variantId, sizeId = animal.sizeId })
    -- Para a tela de captura: a chance "1 em N" e a sorte com que foi sorteado
    local oneIn = AnimalsConfig.OneIn(animal.spot.biome, animal.animalId, animal.variantId, animal.sizeId, animal.luck or 1)

    local delay = math.max(0, hitTime - now()) + HUNT.trapTime
    task.delay(delay, function()
        if hunts[player.UserId] == hunt then
            removeAnimal(hunt, animal, nil)
        end
        if player.Parent then
            Remotes.AnimalUpdate:FireClient(player, "capture", {
                id = animal.id, animalId = animal.animalId, variantId = animal.variantId, sizeId = animal.sizeId,
                total = total, variantCount = variantCount, luck = animal.luck or 1, oneIn = oneIn,
                income = AnimalsConfig.IncomeOf(animal.animalId, animal.variantId, animal.sizeId) * DataManager.MoneyMultiplier(player),
            })
        end
    end)
end

local losParams = RaycastParams.new()
losParams.FilterType = Enum.RaycastFilterType.Exclude
losParams.RespectCanCollide = true

-- Uma bolha. direction vem do cliente (mira dele ou assistida); o resto é do servidor
function AnimalManager.Shoot(player, direction, _targetHint, shotId)
    shotId = type(shotId) == "number" and shotId or nil -- só ecoado de volta (casa a bolha visual)
    local hunt = hunts[player.UserId]
    if not hunt then return end
    if typeof(direction) ~= "Vector3" or direction.Magnitude < 0.5 or direction.Magnitude ~= direction.Magnitude then return end
    direction = direction.Unit

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not root or humanoid.Health <= 0 or humanoid.SeatPart then return end

    -- Intervalo entre bolhas (com folga pequena para o atraso da rede)
    local clock = os.clock()
    if clock - hunt.lastShot < BLASTER.cooldown * 0.85 then return end
    hunt.lastShot = clock

    -- A pé e perto do jipe
    local chassis = hunt.run.chassis
    if not chassis or not chassis.Parent or flat(root.Position - chassis.Position).Magnitude > HUNT.leash + 12 then return end

    local origin = root.Position + Vector3.new(0, 0.6, 0)
    local t = now()
    local bubbleRadius = BLASTER.bubbleSize / 2
    local best, bestAlong, bestTime = nil, math.huge, 0
    for _, animal in pairs(hunt.active) do
        if not animal.trapped then
            -- Onde o bicho vai estar quando a bolha chegar (duas aproximações bastam)
            local height, radius = animal.config.height * animal.scale, animal.config.radius * animal.scale
            local center = AnimalMotion.PositionAt(animal.legs, t) + Vector3.new(0, height / 2, 0)
            local arrive = t
            for _ = 1, 2 do
                arrive = t + (center - origin).Magnitude / BLASTER.bubbleSpeed
                center = AnimalMotion.PositionAt(animal.legs, arrive) + Vector3.new(0, height / 2, 0)
            end
            local offset = center - origin
            local along = offset:Dot(direction)
            local reach = BLASTER.range + radius
            if along > 0 and along <= reach and along < bestAlong then
                local perpendicular = (offset - direction * along).Magnitude
                local size = math.max(radius, height / 2)
                if perpendicular <= bubbleRadius + size + BLASTER.hitTolerance then
                    best, bestAlong, bestTime = animal, along, arrive
                end
            end
        end
    end

    if best then
        -- Linha de visão: árvore, pedra ou morro no caminho estoura a bolha antes
        losParams.FilterDescendantsInstances = { character, Workspace:FindFirstChild("Runs") }
        local blocked = Workspace:Raycast(origin, direction * math.max(bestAlong - best.config.radius * best.scale - 0.5, 0.1), losParams)
        if blocked then best = nil end
    end

    if not best then
        send(hunt, "shot", { shotId = shotId, hit = nil })
        return
    end

    local impact = AnimalMotion.PositionAt(best.legs, bestTime)
    best.bubblesLeft -= 1
    if best.bubblesLeft <= 0 then
        local leg = { from = impact, to = impact, t0 = bestTime, speed = 0, state = "trapped" }
        for i = #best.legs, 1, -1 do
            if best.legs[i].t0 >= bestTime then table.remove(best.legs, i) end
        end
        table.insert(best.legs, leg)
        send(hunt, "shot", { shotId = shotId, hit = best.id, at = bestTime, result = "trap", left = 0, leg = leg })
        capture(hunt, best, bestTime)
    else
        -- Escapou da bolha: foge mais rápido a partir do ponto do acerto
        send(hunt, "shot", { shotId = shotId, hit = best.id, at = bestTime, result = "hit", left = best.bubblesLeft })
        flee(hunt, best, impact, origin, bestTime, 1.15)
    end
end

-- ==================== VIAGEM ====================

-- Começa a caçada da viagem (o RunManager chama na largada)
function AnimalManager.BeginRun(player, run)
    AnimalManager.EndRun(player)
    hunts[player.UserId] = {
        player = player, run = run, rng = Random.new(),
        rolls = {}, captured = {}, active = {}, activeCount = 0, nextId = 0,
        lastShot = 0, captures = {},
    }
    Remotes.AnimalUpdate:FireClient(player, "clear", {})
end

-- Fim da viagem: some com os bichos. Devolve a lista de capturados nesta viagem
function AnimalManager.EndRun(player)
    local hunt = hunts[player.UserId]
    if not hunt then return {} end
    hunts[player.UserId] = nil
    for _, spot in ipairs(getSpots()) do
        if spot.activeFor then spot.activeFor[player.UserId] = nil end
    end
    if player.Parent then
        Remotes.AnimalUpdate:FireClient(player, "clear", {})
    end
    return hunt.captures
end

-- Quantos bichos pegou na viagem atual (HUD)
function AnimalManager.RunCaptures(player)
    local hunt = hunts[player.UserId]
    return hunt and #hunt.captures or 0
end

-- ==================== RENDA COM O JOGO FECHADO ====================

-- Calcula a renda do tempo fora a partir do horário salvo na última saída. Só o servidor conta:
-- tempo negativo (relógio voltou) não rende; acima do teto, para no teto.
function AnimalManager.ComputeOffline(player, lastSeen)
    pendingOffline[player.UserId] = nil
    local offline = BasesConfig.Offline
    if type(lastSeen) ~= "number" or lastSeen <= 0 then return nil end
    local seconds = os.time() - lastSeen
    if seconds < offline.minSeconds then return nil end -- inclui relógio voltando (negativo)
    seconds = math.min(seconds, offline.maxSeconds)
    local perSecond = (incomeCache[player.UserId] or 0) * DataManager.MoneyMultiplier(player)
    local amount = math.floor(perSecond * seconds * offline.rate)
    if amount <= 0 then return nil end
    pendingOffline[player.UserId] = { amount = amount, seconds = seconds }
    return pendingOffline[player.UserId]
end

-- Renda do tempo fora ainda não coletada (para a tela "Enquanto você estava fora")
function AnimalManager.GetPendingOffline(player)
    return pendingOffline[player.UserId]
end

-- Botão Coletar: credita uma vez só. Devolve o valor creditado
function AnimalManager.ClaimOffline(player)
    local pending = pendingOffline[player.UserId]
    pendingOffline[player.UserId] = nil
    if not pending then return 0 end
    local credited = DataManager.AddIncome(player, pending.amount)
    local data = DataManager.GetData(player)
    if data then
        Remotes.DataUpdated:FireClient(player, "coins", data.coins)
    end
    return credited
end

function AnimalManager.OnPlayerAdded(player)
    incomeCarry[player.UserId] = 0
    AnimalManager.RefreshIncome(player)
end

function AnimalManager.OnPlayerRemoving(player)
    -- Quem saiu sem coletar não perde a renda do tempo fora: entra antes de salvar
    AnimalManager.ClaimOffline(player)
    AnimalManager.EndRun(player)
    incomeCache[player.UserId] = nil
    incomeCarry[player.UserId] = nil
end

function AnimalManager.Init(trackSurfaceY)
    surfaceY = trackSurfaceY or 0

    local thinkAccum, payAccum = 0, 0
    RunService.Heartbeat:Connect(function(dt)
        thinkAccum += dt
        payAccum += dt
        if thinkAccum >= THINK_EVERY then
            thinkAccum = 0
            for _, hunt in pairs(hunts) do
                local ok, err = pcall(tickHunt, hunt)
                if not ok then warn("[AnimalManager] " .. tostring(err)) end
            end
        end
        if payAccum >= AnimalsConfig.Income.payEvery then
            payAccum -= AnimalsConfig.Income.payEvery
            payIncome()
        end
    end)

    Remotes.ShootBubble.OnServerEvent:Connect(function(player, direction, targetId, shotId)
        AnimalManager.Shoot(player, direction, targetId, shotId)
    end)
end

return AnimalManager
