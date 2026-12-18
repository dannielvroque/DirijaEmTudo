--[[
    RunManager.luau (ServerScriptService)
    Corrida: o jipe estacionado na base do jogador vira carro físico na vaga e ele sai dirigindo
    pelo funil até a largada e pela estrada (W/S acelera e freia, A/D vira). A distância só conta
    a partir da largada. No fim (ou ao desistir) o jogador volta para a base e o jipe estaciona de
    novo (BaseManager). O servidor cuida de tudo que vale dinheiro:

    - Motor, direção, combustível e estabilidade (suspensão)
    - Lama: o motor perde força se os pneus forem fracos
    - Checkpoints (posições do TrackLayout)
    - Distância (com limite de velocidade, para teleporte não render metros)
    - Descer do jipe e voltar (captura de bichos a pé, ver AnimalManager): a pé o combustível não
      gasta e o relógio da viagem para; o jogador fica a no máximo AnimalsConfig.Hunt.leash do jipe
    - Fim da corrida, recompensa, recorde e biomas alcançados

    As moedas da estrada saíram em 2026-12-18 (pedido do dono): o dinheiro vem da renda dos bichos;
    a viagem paga só um prêmio pequeno de distância e checkpoints, para quem ainda não tem bicho.
    O cliente só mostra o HUD e manda "desistir".
]]

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local PhysicsService = game:GetService("PhysicsService")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local BiomesConfig = require(Config:WaitForChild("BiomesConfig"))
local UpgradesConfig = require(Config:WaitForChild("UpgradesConfig"))
local VehiclesConfig = require(Config:WaitForChild("VehiclesConfig"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local CarFactory = require(Shared:WaitForChild("CarFactory"))
local TrackLayout = require(Shared:WaitForChild("TrackLayout"))
local GarageManager = require(ServerScriptService:WaitForChild("GarageManager"))
local DataManager = require(ServerScriptService:WaitForChild("DataManager"))
local AnimalManager = require(ServerScriptService:WaitForChild("AnimalManager"))
local AnimalsConfig = require(Config:WaitForChild("AnimalsConfig"))
local BaseManager = require(ServerScriptService:WaitForChild("BaseManager"))
local RecordBoard = require(ServerScriptService:WaitForChild("RecordBoard"))
local TripConfig = require(Config:WaitForChild("TripConfig"))

local RunManager = {}

-- Carros de jogadores diferentes não colidem entre si nem com os personagens (jogo sem interação
-- entre jogadores; os personagens também não se empurram)
local CAR_GROUP = "Cars"
local CHARACTER_GROUP = "Characters"

local RUN = {
    recordKey = "pista",               -- chave em data.records
    dropHeight = 0.5,                  -- o carro nasce com as rodas um pouco acima do chão e assenta
    winchLift = 1,                     -- folga extra ao guinchar (o lugar pode ter lama afundada ou pedra)
    -- Suspensão (studs e massas do Roblox)
    hubMass = 2,                       -- massa do cubo de cada roda
    suspensionSag = 0.35,              -- quanto a mola comprime só com o peso do carro
    suspensionDroop = 0.7,             -- quanto a roda desce quando o carro sobe
    suspensionBump = 0.6,              -- quanto a roda sobe num tronco antes de bater no limite
    suspensionDampingRatio = 0.55,     -- 1 = sem quicar; menor = mais macio
    springTop = 2,                     -- altura do topo da mola acima do centro da roda
    ballastMass = 30,                  -- peso baixo que segura o jipe em pé
    driverMass = 14,                   -- massa aproximada do avatar sentado (medida no Studio)
    ballastHeight = 0.6,               -- altura do peso em relação ao centro da roda (1 = no eixo)
    fuelIdleRate = 0.15,               -- consumo parado com o motorista no banco (a pé: zero)
    maxSeconds = 240,
    fallBelow = -25,                   -- abaixo do chão da pista = caiu
    progressInterval = 0.2,
    leashTeleport = 25,                -- além da coleira + isto, o servidor traz o personagem de volta
    motorRadPerSecond = 11,            -- velocidade angular das rodas no speed 1
    motorTorque = 14000,               -- forte demais empina o jipe e ajuda a capotar no impacto
    motorMaxAcceleration = 50,         -- rad/s²: arrancada sem tranco
    steerMaxAngle = 24,                -- graus, com o carro quase parado
    steerMinAngleFactor = 0.45,        -- na velocidade máxima a roda vira só 45% do ângulo (menos sensível)
    steerSpeed = 1.8,                  -- rad/s com que as rodas da frente viram (virar devagar = mais controle)
    steerReturnSpeed = 3,              -- rad/s com que as rodas voltam ao centro ao soltar A/D
    uprightTorquePerSuspension = 6000, -- força que mantém o carro em pé, por ponto de suspensão
    mudBaseFactor = 0.5,               -- força do motor na lama com pneus nível 1 (0,25 freava demais)
    mudFactorPerGrip = 0.45,           -- quanto cada ponto de aderência acima de 1 recupera
    speedDisplayFactor = 1.3,          -- studs/s -> "km/h" do HUD
    impactThreshold = 9,               -- queda de velocidade num quadro (studs/s) que conta como batida
    impactDamage = 3,                  -- dano por studs/s acima do limite (dividido pela blindagem)
    turboFuelRate = 1.6,               -- consumo durante o turbo
}

local TURBO = UpgradesConfig.Turbo

local activeRuns = {} -- userId -> run
local keepNearCar -- definida mais abaixo (usa doorSpot)
local surfaceY = 0

-- ==================== HELPERS ====================

local function notify(player, errorType, message)
    Remotes.NotifyError:FireClient(player, errorType, message)
end

local function getFolder(name)
    local folder = Workspace:FindFirstChild(name)
    if not folder then
        folder = Instance.new("Folder")
        folder.Name = name
        folder.Parent = Workspace
    end
    return folder
end

-- Attachment em `part` na posição/orientação do mundo `world`
local function attachAt(part, world)
    local attachment = Instance.new("Attachment")
    attachment.CFrame = part.CFrame:ToObjectSpace(world)
    attachment.Parent = part
    return attachment
end

-- ==================== CARRO ====================

-- Dobradiça com motor: a roda gira em volta do eixo X do attachment (X do mundo = eixo da roda)
local function driveHinge(base, tire)
    local axle = CFrame.new(tire.Position)
    local hinge = Instance.new("HingeConstraint")
    hinge.Attachment0 = attachAt(base, axle)
    hinge.Attachment1 = attachAt(tire, axle)
    hinge.ActuatorType = Enum.ActuatorType.Motor
    hinge.MotorMaxTorque = RUN.motorTorque
    hinge.MotorMaxAcceleration = RUN.motorMaxAcceleration
    hinge.AngularVelocity = 0
    hinge.Parent = base
    return hinge
end

-- Roda com suspensão: cubo invisível que desliza na vertical (PrismaticConstraint) segurado por
-- uma mola (SpringConstraint); a roda gira no cubo (motor). O cubo tem massa de verdade: peça leve
-- demais ligada a uma roda pesada deixa a roda balançando (já aconteceu com a antiga manga de eixo).
-- Retorna o motor e o attachment do chassi que a direção gira (eixo X dele aponta para cima).
local function suspendedWheel(chassis, tire, springLoad)
    local hub = Instance.new("Part")
    hub.Name = "Hub_" .. tire.Name
    hub.Size = Vector3.one
    hub.Transparency = 1
    hub.CanCollide = false
    hub.CanQuery = false
    hub.CanTouch = false
    hub.CustomPhysicalProperties = PhysicalProperties.new(RUN.hubMass, 0.3, 0)
    hub.CollisionGroup = CAR_GROUP
    hub.CFrame = CFrame.new(tire.Position)
    hub.Parent = tire.Parent

    -- Eixo X dos attachments apontando para cima: o cubo só sobe e desce
    local vertical = CFrame.new(tire.Position) * CFrame.Angles(0, 0, math.rad(90))
    local slide = Instance.new("PrismaticConstraint")
    slide.Attachment0 = attachAt(chassis, vertical)
    slide.Attachment1 = attachAt(hub, vertical)
    slide.LimitsEnabled = true
    slide.LowerLimit = -RUN.suspensionDroop
    slide.UpperLimit = RUN.suspensionBump
    slide.Parent = chassis

    -- Mola presa acima da roda; comprimida o bastante para segurar o carro na altura de projeto
    local stiffness = springLoad / RUN.suspensionSag
    local sprungMass = springLoad / Workspace.Gravity
    local spring = Instance.new("SpringConstraint")
    spring.Attachment0 = attachAt(chassis, CFrame.new(tire.Position + Vector3.new(0, RUN.springTop, 0)))
    spring.Attachment1 = slide.Attachment1
    spring.Stiffness = stiffness
    spring.Damping = 2 * RUN.suspensionDampingRatio * math.sqrt(stiffness * sprungMass)
    spring.FreeLength = RUN.springTop + RUN.suspensionSag
    spring.MaxForce = math.huge
    spring.Parent = chassis

    -- Quem encosta no chão é uma esfera invisível: cilindro tem quina viva, "tropeça" em tronco e
    -- quica. O pneu desenhado vira só visual, soldado à esfera (gira junto).
    local roller = Instance.new("Part")
    roller.Name = "Roller_" .. tire.Name
    roller.Shape = Enum.PartType.Ball
    roller.Size = Vector3.one * tire.Size.Y
    roller.Transparency = 1
    roller.CanQuery = false
    roller.CanTouch = false
    roller.CustomPhysicalProperties = PhysicalProperties.new(
        tire.CustomPhysicalProperties.Density, tire.CustomPhysicalProperties.Friction, 0, 2, 100)
    roller.CollisionGroup = CAR_GROUP
    roller.CFrame = tire.CFrame
    roller.Parent = tire.Parent
    tire.CanCollide = false
    tire.Massless = true
    local tireWeld = Instance.new("WeldConstraint")
    tireWeld.Part0 = roller
    tireWeld.Part1 = tire
    tireWeld.Parent = roller

    return driveHinge(hub, roller), slide.Attachment0, roller
end

-- Peso baixo e invisível no chassi: centro de massa perto do chão, o jipe capota menos
local function addBallast(chassis, wheelCenterY)
    local ballast = Instance.new("Part")
    ballast.Name = "Ballast"
    ballast.Size = Vector3.new(2, 0.4, 4)
    ballast.Transparency = 1
    ballast.CanCollide = false
    ballast.CanQuery = false
    ballast.CanTouch = false
    local volume = ballast.Size.X * ballast.Size.Y * ballast.Size.Z
    ballast.CustomPhysicalProperties = PhysicalProperties.new(RUN.ballastMass / volume, 0.3, 0)
    ballast.CollisionGroup = CAR_GROUP
    ballast.CFrame = CFrame.new(chassis.Position.X, wheelCenterY * RUN.ballastHeight, chassis.Position.Z)
    ballast.Parent = chassis.Parent

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = chassis
    weld.Part1 = ballast
    weld.Parent = ballast
end

-- Mantém o carro em pé com força proporcional à suspensão (suspensão fraca = capota mais fácil)
local function addStability(chassis, suspension)
    -- No AlignOrientation o eixo principal é o Y do attachment (diferente da dobradiça, que usa o X).
    -- Sem rotação, esse Y é o "teto" do carro, e a constraint mantém o teto apontando para cima.
    local up = Instance.new("Attachment")
    up.Name = "UprightAttachment"
    up.Parent = chassis

    local align = Instance.new("AlignOrientation")
    align.Name = "Upright"
    align.Mode = Enum.OrientationAlignmentMode.OneAttachment
    align.AlignType = Enum.AlignType.PrimaryAxisParallel
    align.PrimaryAxis = Vector3.yAxis
    align.Attachment0 = up
    align.MaxTorque = RUN.uprightTorquePerSuspension * suspension
    align.Responsiveness = 12
    align.MaxAngularVelocity = 4 -- ajuda a endireitar sem dar trancos que viram saltos
    align.Parent = chassis
end

-- Monta o carro do jogador (o mesmo desenho do jipe da base) e liga motor, direção e estabilidade.
-- spawnFrame = chão da vaga da base (virado para o funil)
local function buildCar(player, state, spawnFrame)
    local car, info = CarFactory.Build(state.vehicleId, state.levels, { color = GarageManager.GetPaint(state) })
    car.Name = "Car_" .. player.UserId

    for _, descendant in ipairs(car:GetDescendants()) do
        if descendant:IsA("BasePart") then
            descendant.Anchored = false
            descendant.CollisionGroup = CAR_GROUP
        end
    end

    local chassis = info.chassis

    -- Assento invisível no banco desenhado do motorista
    local seat = Instance.new("VehicleSeat")
    seat.Name = "DriverSeat"
    seat.Size = Vector3.new(1.6, 0.4, 1.6)
    seat.Transparency = 1
    seat.CanCollide = false
    seat.Massless = true
    seat.HeadsUpDisplay = false
    seat.CollisionGroup = CAR_GROUP
    -- Sem sentar ao encostar: a solda do assento puxava o jipe até o personagem em pé e afundava as
    -- rodas no chão. Entrar de novo é pelo prompt "Entrar", que sobe o personagem antes (ver sitDriver)
    seat.CanTouch = false
    -- A frente do jipe fica no +Z do chassi, mas o "olhar" de uma peça é o -Z: gira o assento 180°
    -- para o motorista olhar para a estrada (a câmera do Roblox fica atrás do assento)
    seat.CFrame = chassis:FindFirstChild("SeatSpot").WorldCFrame * CFrame.Angles(0, math.pi, 0)
    seat.Parent = car

    local seatWeld = Instance.new("WeldConstraint")
    seatWeld.Part0 = chassis
    seatWeld.Part1 = seat
    seatWeld.Parent = seat

    -- Centro de massa baixo (com o carro ainda na altura de projeto: chão em y = 0)
    addBallast(chassis, info.radius)

    -- Peso que cada mola segura: tudo que tem massa e não é roda, dividido pelas rodas.
    -- (AssemblyMass ainda não vale aqui: o carro só entra no Workspace no fim.)
    local isTire = {}
    for _, wheel in ipairs(info.tires) do
        isTire[wheel.part] = true
    end
    local sprungMass = RUN.driverMass -- o personagem sentado entra na mesma montagem do chassi
    for _, part in ipairs(car:GetDescendants()) do
        if part:IsA("BasePart") and not part.Massless and not isTire[part] then
            sprungMass += part:GetMass()
        end
    end
    local springLoad = sprungMass * Workspace.Gravity / #info.tires

    -- Rodas da frente viram; todas têm motor e suspensão
    local driveHinges, steerHinges, rollers = {}, {}, {}
    for _, wheel in ipairs(info.tires) do
        local drive, mount, roller = suspendedWheel(chassis, wheel.part, springLoad)
        table.insert(driveHinges, drive)
        table.insert(rollers, roller)
        if wheel.front then
            table.insert(steerHinges, { attachment = mount, base = mount.CFrame, angle = 0 })
        end
    end

    -- Só agora leva o carro para a vaga da base (as peças acima foram montadas com o chão em y = 0),
    -- virado para o funil (a frente do jipe é o +Z do chassi, como o +Z do referencial da pista)
    car:PivotTo(spawnFrame * CFrame.new(0, info.groundOffset + RUN.dropHeight, 0))

    addStability(chassis, state.stats.suspension)

    -- Manobras (2026-12-18): no ar o jipe flutua um pouco e gira com acelerar/ré e virar, como no
    -- jogo de referência. Quem liga e desliga é o cliente do motorista (dono da física, AirControl);
    -- o servidor só cria desligado. Com as rodas no chão nada disso age.
    local airAttachment = Instance.new("Attachment")
    airAttachment.Name = "AirAttachment"
    airAttachment.Parent = chassis
    local airLift = Instance.new("VectorForce")
    airLift.Name = "AirLift"
    airLift.Attachment0 = airAttachment
    airLift.RelativeTo = Enum.ActuatorRelativeTo.World
    airLift.ApplyAtCenterOfMass = true
    airLift.Force = Vector3.zero
    airLift.Enabled = false
    airLift.Parent = chassis
    local airSpin = Instance.new("AngularVelocity")
    airSpin.Name = "AirSpin"
    airSpin.Attachment0 = airAttachment
    airSpin.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
    airSpin.MaxTorque = TripConfig.Stunts.air.spinTorque
    airSpin.AngularVelocity = Vector3.zero
    airSpin.Enabled = false
    airSpin.Parent = chassis

    -- Chama do turbo na traseira (acesa só durante a arrancada)
    local flamePart = Instance.new("Part")
    flamePart.Name = "TurboFlame"
    flamePart.Size = Vector3.new(0.5, 0.5, 0.5)
    flamePart.Transparency = 1
    flamePart.CanCollide = false
    flamePart.CanQuery = false
    flamePart.Massless = true
    flamePart.CollisionGroup = CAR_GROUP
    flamePart.CFrame = chassis.CFrame * CFrame.new(1.6, -0.2, -chassis.Size.Z / 2 - 1.2)
    flamePart.Parent = car
    local flameWeld = Instance.new("WeldConstraint")
    flameWeld.Part0 = chassis
    flameWeld.Part1 = flamePart
    flameWeld.Parent = flamePart
    local flame = Instance.new("Fire")
    flame.Size = 4
    flame.Heat = 10
    flame.Color = Color3.fromRGB(80, 170, 255)
    flame.SecondaryColor = Color3.fromRGB(255, 140, 30)
    flame.Enabled = false
    flame.Parent = flamePart

    car.Parent = getFolder("Runs")

    return car, chassis, seat, driveHinges, steerHinges, info.radius, flame, info.groundOffset, rollers
end

-- ==================== REGRAS DA ESTRADA ====================

-- O carro está em cima de uma poça de lama?
local function inMud(position)
    local layout = TrackLayout.Generate()
    local distance, x = TrackLayout.Project(position) -- vale para as lamas da estrada e do campo
    for _, obstacle in ipairs(layout.obstacles) do
        if obstacle.type == "mud"
            and math.abs(distance - obstacle.distance) <= obstacle.length / 2
            and math.abs(x - obstacle.x) <= obstacle.width / 2 then
            return true
        end
    end
    return false
end

-- Força do motor na lama, pela aderência dos pneus
local function mudFactor(grip)
    return math.clamp(RUN.mudBaseFactor + RUN.mudFactorPerGrip * (grip - 1), RUN.mudBaseFactor, 1)
end

-- Checkpoints alcançados pela distância
local function reachCheckpoints(run)
    local layout = TrackLayout.Generate()
    for _, checkpoint in ipairs(layout.checkpoints) do
        if run.distance >= checkpoint.distance and not run.checkpoints[checkpoint.index] then
            run.checkpoints[checkpoint.index] = true
            local biome = BiomesConfig.Biomes[checkpoint.biome]
            local bonus = biome and biome.rewards.checkpointCoins or 0
            run.checkpointEarnings += bonus
            Remotes.CheckpointReached:FireClient(run.player, checkpoint.index, bonus)
        end
    end
end

-- Próximo checkpoint (ou o fim da estrada)
local function nextCheckpoint(distance)
    for _, checkpoint in ipairs(TrackLayout.Generate().checkpoints) do
        if checkpoint.distance > distance then
            return checkpoint.distance
        end
    end
    return TrackLayout.GetLength()
end

-- Moedas pela distância em cada bioma (coinsPerStud de cada um)
local function distanceCoins(distance)
    local coins = 0
    for _, segment in ipairs(BiomesConfig.GetTrackSegments()) do
        local covered = math.clamp(distance - segment.startDistance, 0, segment.length)
        coins += covered * (segment.config.rewards.coinsPerStud or 0)
    end
    return math.floor(coins)
end

-- ==================== GALÕES ====================
-- Só o servidor confere: distância do chassi ao galão, uma vez por viagem, e nunca num quadro em que
-- o carro "pulou" (teleporte) nem logo depois do guincho. O cliente só desenha (FuelCans).

local FUEL = TripConfig.Fuel
local STUNTS = TripConfig.Stunts

local function canWorldPosition(can)
    return TrackLayout.ToWorld(can.distance, can.x) + Vector3.new(0, surfaceY, 0)
end

local function collectFuelCans(run, position, now)
    if now < run.warpBlockUntil then return end
    for _, can in ipairs(TrackLayout.Generate().fuelCans) do
        if not run.cansTaken[can.id] and math.abs(can.distance - run.progress) < 20 then
            local offset = position - canWorldPosition(can)
            if Vector3.new(offset.X, 0, offset.Z).Magnitude <= FUEL.pickupRadius and math.abs(offset.Y) < 7 then
                run.cansTaken[can.id] = true
                run.cansCount += 1
                local added = math.min(run.maxFuel - run.fuel, run.maxFuel * FUEL.refill)
                run.fuel += added
                run.fuelFromCans += added
                Remotes.FuelCanCollected:FireClient(run.player, can.id, added, run.fuel, run.maxFuel)
            end
        end
    end
end

-- Próximo galão à frente (distância em metros até ele), ou nil
local function nextFuelCan(run)
    for _, can in ipairs(TrackLayout.Generate().fuelCans) do
        if not run.cansTaken[can.id] and can.distance > run.progress - 2 then
            return math.max(0, math.floor(can.distance - run.progress))
        end
    end
    return nil
end

-- ==================== MANOBRAS ====================
-- O servidor detecta pela posição e rotação do chassi (a física é do cliente, mas replica): tempo
-- no ar (as 4 rodas sem chão embaixo, por raycast), giros completos e pouso de pé. Paga pouco
-- (TripConfig.Stunts.pay) e o combo multiplica. Anti-trapaça: só dirigindo na viagem, intervalo
-- mínimo entre pousos pagos, teto de tempo no ar, nada depois de guincho/teleporte, voo = nada.

local function groundedWheels(run)
    local count = 0
    for _, roller in ipairs(run.rollers) do
        local reach = roller.Size.Y / 2 + STUNTS.air.groundProbe
        if Workspace:Raycast(roller.Position, Vector3.new(0, -reach, 0), run.rayParams) then
            count += 1
        end
    end
    return count
end

local function stuntPay(player, rule, units)
    local base = rule.base * DataManager.MoneyMultiplier(player)
    local fromIncome = AnimalManager.GetIncome(player) * rule.incomeSeconds -- renda já vem com o 2x
    return (base + fromIncome) * units
end

-- "1,8" (vírgula, como no resto do jogo)
local function seconds(value)
    return (string.format("%.1f", value):gsub("%.", ","))
end

local function landed(run, now)
    local air = run.air
    run.air = nil
    local airTime = now - air.start
    if airTime < STUNTS.air.minSeconds or airTime > STUNTS.air.voidSeconds then return end
    if air.maxY - air.startY > STUNTS.air.maxRise then return end -- subiu demais: voo, não pulo
    if now < run.warpBlockUntil or now - run.lastStuntAt < STUNTS.minInterval then return end

    local player = run.player
    local pay = STUNTS.pay
    local tricks = {}
    local paidAir = math.min(airTime, STUNTS.air.maxSeconds)
    table.insert(tricks, { kind = "air", text = "NO AR " .. seconds(airTime) .. " s!", amount = stuntPay(player, pay.airPerSecond, paidAir) })

    local full = 2 * math.pi
    local function flips(angle)
        return math.min(math.floor((math.abs(angle) + STUNTS.flip.tolerance) / full), STUNTS.flip.maxCount)
    end
    local pitchFlips, rollFlips = flips(air.pitch), flips(air.roll)
    if pitchFlips > 0 then
        -- Rotação positiva no X do chassi baixa o bico (+Z): mortal para a frente
        local name = air.pitch > 0 and "MORTAL PARA A FRENTE" or "MORTAL PARA TRÁS"
        table.insert(tricks, { kind = "flip", text = "GIRO! " .. name .. (pitchFlips > 1 and (" x" .. pitchFlips) or ""), amount = stuntPay(player, pay.flip, pitchFlips) })
    end
    if rollFlips > 0 then
        table.insert(tricks, { kind = "flip", text = "GIRO! PIÃO DE LADO" .. (rollFlips > 1 and (" x" .. rollFlips) or ""), amount = stuntPay(player, pay.flip, rollFlips) })
    end
    if airTime >= STUNTS.landing.minAir and run.chassis.CFrame.UpVector.Y >= STUNTS.landing.minUp then
        table.insert(tricks, { kind = "landing", text = "POUSO PERFEITO!", amount = stuntPay(player, pay.landing, 1) })
    end

    -- Combo: manobra dentro da janela soma; o multiplicador vale para esta manobra
    local combo = STUNTS.combo
    run.combo = (now - run.lastStuntAt <= combo.window) and run.combo + 1 or 1
    local multiplier = math.min(1 + combo.step * (run.combo - 1), combo.maxMultiplier)
    local sum = 0
    for _, trick in ipairs(tricks) do
        trick.amount = math.max(1, math.floor(trick.amount))
        sum += trick.amount
    end
    local total = math.floor(sum * multiplier)
    run.lastStuntAt = now
    run.stuntCount += 1
    local credited = DataManager.AddIncome(player, total)
    run.stuntEarnings += credited
    local data = DataManager.GetData(player)
    if data then
        Remotes.DataUpdated:FireClient(player, "coins", data.coins)
    end
    Remotes.StuntEvent:FireClient(player, {
        tricks = tricks, total = credited, combo = run.combo, multiplier = multiplier, window = combo.window,
    })
end

-- Um quadro de manobras (só com o motorista no banco e depois da largada)
local function updateStunts(run, now, occupied)
    if not occupied or run.progress < 0 or now < run.warpBlockUntil then
        run.air = nil
    else
        local cf = run.chassis.CFrame
        if groundedWheels(run) == 0 then
            local air = run.air
            if not air then
                run.air = { start = now, pitch = 0, roll = 0, lastCFrame = cf, startY = cf.Y, maxY = cf.Y }
            else
                local rx, _, rz = air.lastCFrame:ToObjectSpace(cf):ToEulerAnglesXYZ()
                air.pitch += rx
                air.roll += rz
                air.lastCFrame = cf
                air.maxY = math.max(air.maxY, cf.Y)
            end
        elseif run.air then
            landed(run, now)
        end
    end
    -- Combo acaba depois de alguns segundos sem manobra
    if run.combo > 0 and now - run.lastStuntAt > STUNTS.combo.window then
        run.combo = 0
        Remotes.StuntEvent:FireClient(run.player, { comboEnded = true })
    end
end

-- ==================== CORRIDA ====================

-- Encerra a corrida: paga, salva, limpa e manda o resultado pro cliente
local function finishRun(run, reason)
    local player = run.player
    if activeRuns[player.UserId] ~= run then return end
    activeRuns[player.UserId] = nil

    local distance = math.floor(run.distance)

    -- Biomas alcançados
    local unlocked = {}
    for _, segment in ipairs(BiomesConfig.GetTrackSegments()) do
        if distance >= segment.startDistance and DataManager.UnlockBiome(player, segment.id) then
            table.insert(unlocked, segment.name)
        end
    end

    local captures = AnimalManager.EndRun(player)
    local fromDistance = distanceCoins(distance)
    local total = fromDistance + run.checkpointEarnings
    local credited = total > 0 and DataManager.AddCoins(player, total) or 0
    local newRecord = DataManager.UpdateRecord(player, RUN.recordKey, distance)
    if newRecord then
        -- Bandeira "SEU RECORDE" no ponto exato onde o recorde foi feito
        DataManager.SetRecordLateral(player, RUN.recordKey, run.recordLateral)
        RecordBoard.Publish(player)
    end

    local data = DataManager.GetData(player)
    if data then
        data.stats.totalRuns += 1
        data.totalDistance += distance
        Remotes.DataUpdated:FireClient(player, "coins", data.coins)
        Remotes.DataUpdated:FireClient(player, "record", data.records[RUN.recordKey] or 0)
    end
    DataManager.SavePlayerData(player)

    -- Tira o motorista do carro e leva de volta para a base; o jipe estaciona de novo na vaga
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.Sit = false
    end
    if run.car.Parent then
        run.car:Destroy()
    end
    if character and character.Parent then
        character:PivotTo(BaseManager.SpawnCFrame(player))
    end
    if player.Parent then
        BaseManager.SetOnTheRoad(player, false)
    end

    local animals = {}
    for _, capture in ipairs(captures) do
        local animal = AnimalsConfig.Animals[capture.animalId]
        local variant = AnimalsConfig.GetVariant(capture.variantId)
        local size = AnimalsConfig.GetSize(capture.sizeId)
        table.insert(animals, (animal and animal.name or "?") .. ((variant and variant.id ~= "normal") and (" " .. variant.name) or "")
            .. (size.id ~= "normal" and (" " .. size.name) or ""))
    end

    Remotes.RunResults:FireClient(player, {
        distance = distance,
        coins = credited,
        breakdown = {
            distance = fromDistance,
            checkpoints = run.checkpointEarnings,
            stunts = run.stuntEarnings,       -- já creditado na hora de cada manobra
            stuntCount = run.stuntCount,
            fuelCans = run.cansCount,
        },
        animals = animals,
        income = AnimalManager.GetIncome(player),
        newRecord = newRecord,
        record = data and math.floor(data.records[RUN.recordKey] or 0) or distance,
        reason = reason,
        unlocked = unlocked,
    })
end

-- Ao lado da porta do motorista, no chão (descer do jipe e coleira)
local function doorSpot(run)
    local chassis = run.chassis
    local seatSpot = chassis:FindFirstChild("SeatSpot")
    local seatLocal = seatSpot and seatSpot.Position or Vector3.zero
    local side = seatLocal.X >= 0 and 1 or -1
    local halfWidth = run.car:GetExtentsSize().X / 2
    local point = chassis.CFrame:PointToWorldSpace(Vector3.new(side * (halfWidth + 2.5), 0, seatLocal.Z))
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { getFolder("Runs"), run.player.Character }
    local hit = Workspace:Raycast(point + Vector3.new(0, 20, 0), Vector3.new(0, -60, 0), params)
    local ground = hit and hit.Position or point
    -- Olhando para a frente do jipe (o +Z do chassi)
    local forward = chassis.CFrame:VectorToWorldSpace(Vector3.zAxis)
    forward = Vector3.new(forward.X, 0, forward.Z).Unit
    local stand = ground + Vector3.new(0, 3, 0)
    return CFrame.lookAt(stand, stand + forward)
end

-- Coleira: o cliente avisa e puxa de volta com suavidade (HuntUI). Aqui é só a rede de segurança:
-- muito além do limite (lag ou trapaça), o personagem volta para a porta do jipe.
keepNearCar = function(run)
    local character = run.player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local offset = root.Position - run.chassis.Position
    if Vector3.new(offset.X, 0, offset.Z).Magnitude > AnimalsConfig.Hunt.leash + RUN.leashTeleport then
        character:PivotTo(doorSpot(run))
    end
end

-- Um quadro da corrida
local function tickRun(run, dt)
    if not run.car.Parent or not run.player.Parent then
        finishRun(run, "carro perdido")
        return
    end

    -- Debug*: atributos para testes automatizados. Só o servidor consegue definir
    -- (atributos mudados no cliente não replicam), então não servem para trapaça.
    local seat = run.seat
    local occupied = seat.Occupant ~= nil
    local throttle, steer = seat.ThrottleFloat, seat.SteerFloat
    -- Celular: pedais e direção próprios chegam pelo DriveInput (o analógico padrão parava de acelerar)
    if run.touchThrottle then
        throttle, steer = run.touchThrottle, run.touchSteer
    end
    throttle = seat:GetAttribute("DebugThrottle") or (occupied and throttle) or 0
    steer = seat:GetAttribute("DebugSteer") or (occupied and steer) or 0

    local now = os.clock()
    local boosting = now < run.turboUntil
    if run.flame.Enabled ~= boosting then
        run.flame.Enabled = boosting
    end

    -- A pé (banco vazio) o jipe fica estacionado: não gasta combustível e o relógio da viagem para.
    -- Antes de cruzar a largada (saindo da base pelo funil) também não gasta
    local moving = math.abs(throttle) > 0.1
    local burn = moving and (boosting and RUN.turboFuelRate or 1) or (occupied and RUN.fuelIdleRate or 0)
    if run.distance <= 0 and TrackLayout.Project(run.chassis.Position) < 0 then
        burn = 0
    end
    run.fuel -= dt * burn
    if not occupied then
        run.footSeconds += dt
        keepNearCar(run)
    end
    if run.fuel <= 0 then
        finishRun(run, "Acabou o combustível")
        return
    end

    -- Batidas: queda brusca de velocidade horizontal num quadro tira vida (blindagem reduz)
    local velocity = run.chassis.AssemblyLinearVelocity
    local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
    local drop = run.lastSpeed - speed
    if drop > RUN.impactThreshold then
        run.hp -= (drop - RUN.impactThreshold) * RUN.impactDamage / run.armor
        if run.hp <= 0 then
            finishRun(run, "O jipe quebrou! Melhore a Blindagem")
            return
        end
    end
    run.lastSpeed = speed

    local position = run.chassis.Position
    local mud = inMud(position)
    local power = (mud and mudFactor(run.grip) or 1) * (boosting and run.turboBoost or 1)

    -- Com o eixo em +X, rotação positiva empurra o carro para a frente
    for _, hinge in ipairs(run.driveHinges) do
        hinge.AngularVelocity = throttle * run.motorSpeed * power
    end
    -- Steer positivo (D) vira para a direita (rotação negativa no eixo vertical)
    -- Quanto mais rápido, menos a roda vira: um toque em A/D não joga o carro na cerca
    local speedRatio = math.clamp(speed / math.max(run.maxLinearSpeed, 1), 0, 1)
    local angleFactor = 1 - (1 - RUN.steerMinAngleFactor) * speedRatio
    local target = -steer * math.rad(RUN.steerMaxAngle) * angleFactor
    local step = (steer == 0 and RUN.steerReturnSpeed or RUN.steerSpeed) * dt
    for _, wheel in ipairs(run.steerHinges) do
        local angle = wheel.angle + math.clamp(target - wheel.angle, -step, step)
        if angle ~= wheel.angle then
            wheel.angle = angle
            -- O X do attachment da suspensão aponta para cima: girar nele vira a roda
            wheel.attachment.CFrame = wheel.base * CFrame.Angles(angle, 0, 0)
        end
    end

    -- Distância = maior avanço ao longo da estrada (voltar não soma). Só cresce na velocidade que o
    -- carro consegue andar: teleporte não rende metros
    local progress, lateral = TrackLayout.Project(position)
    local maxStep = (run.maxLinearSpeed * 1.6 + 20) * dt + 0.5
    if progress > run.distance then
        run.distance = math.min(progress, run.distance + maxStep)
        run.recordLateral = lateral -- onde o maior avanço aconteceu (bandeira de recorde)
    end
    run.progress = progress

    -- Anti-teleporte: o carro andou mais do que consegue num quadro = nada de galão nem manobra
    if (position - run.lastPosition).Magnitude > maxStep then
        run.warpBlockUntil = now + STUNTS.blockAfterWarp
        run.air = nil
    end
    run.lastPosition = position
    collectFuelCans(run, position, now)
    updateStunts(run, now, occupied)

    reachCheckpoints(run)

    if run.distance >= run.trackLength then
        finishRun(run, "Fim da estrada! Deserto em breve")
        return
    end
    if position.Y < surfaceY + TrackLayout.Elevation(progress) + RUN.fallBelow then
        finishRun(run, "Caiu da estrada")
        return
    end
    if os.clock() - run.startedAt - run.footSeconds > RUN.maxSeconds then
        finishRun(run, "Tempo esgotado")
        return
    end

    if os.clock() - run.lastSent >= RUN.progressInterval then
        run.lastSent = os.clock()
        local segment = BiomesConfig.GetSegmentAt(run.distance)
        Remotes.RunProgress:FireClient(run.player, {
            distance = math.floor(run.distance),
            speed = math.floor(run.chassis.AssemblyLinearVelocity.Magnitude * RUN.speedDisplayFactor),
            fuel = math.max(0, run.fuel),
            maxFuel = run.maxFuel,
            biome = segment.name,
            earned = distanceCoins(run.distance) + run.checkpointEarnings,
            animals = AnimalManager.RunCaptures(run.player),
            onFoot = not occupied,
            nextCheckpoint = nextCheckpoint(run.distance),
            inMud = mud,
            mudPower = mud and mudFactor(run.grip) or nil,
            hp = math.max(0, run.hp),
            maxHp = run.maxHp,
            turboActive = boosting,
            turboReadyIn = math.max(0, run.turboReadyAt - now),
            winchLeft = run.winchLeft,
            nextFuelCan = nextFuelCan(run),
        })
    end
end

-- ==================== AÇÕES ====================

-- Leva o personagem até o carro antes de sentar. Sem isso, a solda do assento puxa
-- o carro até onde o personagem está (a física do personagem é do cliente) e afunda as rodas.
local function sitDriver(run, humanoid)
    local character = humanoid.Parent
    character:PivotTo(run.seat.CFrame + Vector3.new(0, 3, 0))
    task.wait(0.1)
    if run.seat.Parent and not run.seat.Occupant then
        run.seat:Sit(humanoid)
    end
end

-- Voltar ao jipe (botão VOLTAR AO JIPE): sempre pelo sitDriver, que sobe o personagem antes de
-- sentar (senão a solda puxa o jipe para dentro do chão)
function RunManager.ReturnToVehicle(player)
    local run = activeRuns[player.UserId]
    if not run or run.seat.Occupant then return false end
    local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return false end
    sitDriver(run, humanoid)
    return true
end

-- Inicia uma corrida com o veículo equipado
function RunManager.Start(player)
    if activeRuns[player.UserId] then
        notify(player, "RUN", "Você já está na estrada")
        return false
    end

    local state = GarageManager.GetVehicleState(player)
    if not state then
        notify(player, "RUN", "Dados ainda carregando")
        return false
    end

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then
        notify(player, "RUN", "Personagem indisponível")
        return false
    end

    -- O jipe sai da vaga da base; sem base (servidor acima do limite), sai do funil
    local spawnFrame = BaseManager.ParkingCFrame(player)
        or (TrackLayout.FlatFrame(-30) + Vector3.new(0, surfaceY + 0.2, 0))
    BaseManager.SetOnTheRoad(player, true) -- o jipe parado some: o da corrida nasce no mesmo lugar
    local ok, car, chassis, seat, driveHinges, steerHinges, radius, flame, groundOffset, rollers = pcall(buildCar, player, state, spawnFrame)
    if not ok then
        warn("[RunManager] Falha ao montar o carro: " .. tostring(car))
        BaseManager.SetOnTheRoad(player, false)
        notify(player, "RUN", "Não foi possível montar o carro")
        return false
    end

    -- Velocidade na estrada = giro × raio. Pneu maior não pode deixar o jipe mais rápido (isso é
    -- papel do Motor), então o giro é compensado pelo raio em relação ao pneu de fábrica.
    local baseRadius = VehiclesConfig.Vehicles[state.vehicleId].base.wheelRadius
    local motorSpeed = math.max(state.stats.speed, 0.5) * RUN.motorRadPerSecond * baseRadius / radius
    local turboLevel = state.levels.turbo or 1
    local turboBoost = 1 + (TURBO.boost - 1) * state.stats.turbo
    local run = {
        player = player,
        car = car,
        chassis = chassis,
        seat = seat,
        driveHinges = driveHinges,
        steerHinges = steerHinges,
        flame = flame,
        groundOffset = groundOffset,
        motorSpeed = motorSpeed,
        maxLinearSpeed = motorSpeed * radius * turboBoost,
        grip = state.stats.grip,
        armor = state.stats.armor,
        hp = state.stats.durability,
        maxHp = state.stats.durability,
        lastSpeed = 0,
        turboBoost = turboBoost,
        turboDuration = TURBO.duration + TURBO.durationPerLevel * (turboLevel - 1),
        turboUntil = 0,
        turboReadyAt = 0,
        winchLeft = state.stats.winchUses,
        distance = 0,
        trackLength = TrackLayout.GetLength(),
        fuel = state.stats.fuel,
        maxFuel = state.stats.fuel,
        checkpoints = {},
        footSeconds = 0,
        checkpointEarnings = 0,
        startedAt = os.clock(),
        lastSent = 0,
        -- Galões, manobras e recorde (TripConfig)
        rollers = rollers,
        rayParams = nil,
        lastPosition = chassis.Position,
        progress = 0,
        recordLateral = 0,
        warpBlockUntil = 0,
        cansTaken = {},
        cansCount = 0,
        fuelFromCans = 0,
        air = nil,
        combo = 0,
        lastStuntAt = -math.huge,
        stuntEarnings = 0,
        stuntCount = 0,
    }
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.FilterDescendantsInstances = { getFolder("Runs"), character }
    rayParams.IgnoreWater = false
    run.rayParams = rayParams
    activeRuns[player.UserId] = run

    sitDriver(run, humanoid)
    AnimalManager.BeginRun(player, run)

    -- Quem desceu do jipe volta pelo prompt (toque no celular, E no teclado, botão no controle)
    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = "Entrar"
    prompt.ObjectText = "Jipe"
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.HoldDuration = 0
    prompt.MaxActivationDistance = 12
    prompt.RequiresLineOfSight = false
    prompt.Enabled = false
    prompt.Parent = seat
    run.enterPrompt = prompt
    prompt.Triggered:Connect(function(who)
        local hum = who == player and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 and not seat.Occupant and activeRuns[player.UserId] == run then
            sitDriver(run, hum)
        end
    end)
    seat:GetPropertyChangedSignal("Occupant"):Connect(function()
        prompt.Enabled = seat.Occupant == nil
    end)

    Remotes.RunStarted:FireClient(player, {
        maxFuel = run.maxFuel,
        trackLength = run.trackLength,
        biome = BiomesConfig.GetSegmentAt(0).name,
        nextCheckpoint = nextCheckpoint(0),
        income = AnimalManager.GetIncome(player), -- dinheiro por segundo dos bichos (HUD)
    })
    return true
end

-- Pedais e direção do celular. Só entrada do jogador (não dá vantagem): valores fora de -1..1
-- são cortados. Sem números, volta a ler o assento (teclado/controle)
function RunManager.SetDriveInput(player, throttle, steer)
    local run = activeRuns[player.UserId]
    if not run then return end
    if type(throttle) ~= "number" or type(steer) ~= "number" or throttle ~= throttle or steer ~= steer then
        run.touchThrottle, run.touchSteer = nil, nil
        return
    end
    run.touchThrottle = math.clamp(throttle, -1, 1)
    run.touchSteer = math.clamp(steer, -1, 1)
end

-- Turbo: arrancada por alguns segundos, depois recarrega
function RunManager.UseTurbo(player)
    local run = activeRuns[player.UserId]
    if not run then return false end
    local now = os.clock()
    if now < run.turboReadyAt then return false end

    run.turboUntil = now + run.turboDuration
    run.turboReadyAt = now + TURBO.cooldown
    return true
end

-- Lugar seguro para o guincho: chão plano perto de onde o carro estava (um pouco à frente na
-- estrada), longe de água e de obstáculos. Se não achar, volta para a estrada. Devolve o CFrame do
-- carro de pé e virado para a frente da estrada.
local function winchSpot(run, position)
    local distance, lateral = TrackLayout.Project(position)
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.FilterDescendantsInstances = { getFolder("Runs") }
    rayParams.IgnoreWater = false
    local overlap = OverlapParams.new()
    overlap.FilterType = Enum.RaycastFilterType.Exclude
    overlap.FilterDescendantsInstances = { getFolder("Runs") }
    overlap.RespectCanCollide = true

    local function tryAt(d, x)
        local point = TrackLayout.RoadPoint(d, x)
        local hit = Workspace:Raycast(Vector3.new(point.X, point.Y + surfaceY + 80, point.Z), Vector3.new(0, -200, 0), rayParams)
        if not hit or hit.Material == Enum.Material.Water or hit.Normal.Y < 0.94 then
            return nil
        end
        -- Nada que colida no espaço do jipe (pedras, troncos, árvores, postes)
        local box = CFrame.new(hit.Position + Vector3.new(0, 3, 0))
        if #Workspace:GetPartBoundsInBox(box, Vector3.new(9, 4, 11), overlap) > 0 then
            return nil
        end
        return CFrame.new(hit.Position + Vector3.new(0, run.groundOffset + RUN.winchLift, 0)) * TrackLayout.FlatFrame(d).Rotation
    end

    -- Perto de onde estava: um pouco à frente, depois em volta, aproximando da estrada
    for _, offset in ipairs({ { 8, 0 }, { 8, -5 }, { 8, 5 }, { 14, 0 }, { 0, -8 }, { 0, 8 }, { 14, -10 }, { 14, 10 } }) do
        local x = lateral + offset[2] - math.sign(lateral) * math.min(math.abs(lateral), 6)
        local spot = tryAt(distance + offset[1], x)
        if spot then return spot end
    end
    -- Senão, na estrada
    for _, ahead in ipairs({ 8, 16, 24, 0 }) do
        local x = math.clamp(lateral, -TrackLayout.LANE_HALF + 3, TrackLayout.LANE_HALF - 3)
        local spot = tryAt(distance + ahead, x) or tryAt(distance + ahead, 0)
        if spot then return spot end
    end
    local road = TrackLayout.RoadPoint(distance + 8, 0)
    return CFrame.new(road + Vector3.new(0, surfaceY + run.groundOffset + RUN.winchLift, 0)) * TrackLayout.FlatFrame(distance + 8).Rotation
end

-- Guincho: desatola, desvira ou destrava o carro, levando-o um pouco à frente e de pé
function RunManager.UseWinch(player)
    local run = activeRuns[player.UserId]
    if not run then return false end
    if run.winchLeft <= 0 then
        notify(player, "WINCH", "Sem usos de guincho. Melhore o Guincho na Loja")
        return false
    end

    local chassis = run.chassis
    local position = chassis.Position
    local flipped = chassis.CFrame.UpVector.Y < 0.5
    local stuck = chassis.AssemblyLinearVelocity.Magnitude < 4
    if not (flipped or stuck or inMud(position)) then
        notify(player, "WINCH", "O guincho é para quando o carro está preso ou capotado")
        return false
    end

    run.winchLeft -= 1
    run.warpBlockUntil = os.clock() + STUNTS.blockAfterWarp -- guincho não paga manobra nem pega galão
    run.air = nil
    run.car:PivotTo(winchSpot(run, position))
    for _, part in ipairs(run.car:GetDescendants()) do
        if part:IsA("BasePart") then
            part.AssemblyLinearVelocity = Vector3.zero
            part.AssemblyAngularVelocity = Vector3.zero
        end
    end
    run.lastSpeed = 0
    return true
end

-- Encerra a corrida a pedido do jogador (desistir) ou ao sair do jogo
function RunManager.Cancel(player, reason)
    local run = activeRuns[player.UserId]
    if run then
        finishRun(run, reason or "Desistiu")
    end
end

-- Personagem no grupo que não colide com carros nem com outros personagens (inclusive acessórios
-- que chegam depois)
function RunManager.SetupCharacter(character)
    local function apply(descendant)
        if descendant:IsA("BasePart") then
            descendant.CollisionGroup = CHARACTER_GROUP
        end
    end
    for _, descendant in ipairs(character:GetDescendants()) do
        apply(descendant)
    end
    character.DescendantAdded:Connect(apply)
end

-- Liga o loop de corridas. trackSurfaceY = altura do chão da pista (do WorldBuilder)
function RunManager.Init(trackSurfaceY)
    surfaceY = trackSurfaceY or 0
    PhysicsService:RegisterCollisionGroup(CAR_GROUP)
    PhysicsService:RegisterCollisionGroup(CHARACTER_GROUP)
    PhysicsService:CollisionGroupSetCollidable(CAR_GROUP, CAR_GROUP, false)
    PhysicsService:CollisionGroupSetCollidable(CAR_GROUP, CHARACTER_GROUP, false)
    PhysicsService:CollisionGroupSetCollidable(CHARACTER_GROUP, CHARACTER_GROUP, false)

    RunService.Heartbeat:Connect(function(dt)
        for _, run in pairs(activeRuns) do
            tickRun(run, dt)
        end
    end)
end

return RunManager
