--[[
    GameInit.server.luau (ServerScriptService)
    Script principal. Ponto de entrada do servidor.

    Responsabilidades:
    1. Montar o mundo (WorldBuilder) e ligar as corridas (RunManager) e as bases (BaseManager)
    2. Conectar eventos de jogadores (entrada e saída): base livre ao entrar, personagem só depois
       que o aparelho carregou (Player.Presence), renda do tempo fora, base liberada ao sair
    3. Conectar os RemoteEvents/RemoteFunctions aos handlers
    4. Iniciar auto-save

    Este é o ÚNICO Script do ServerScriptService. O resto são ModuleScripts.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local MarketplaceService = game:GetService("MarketplaceService")

-- ==================== CARREGAR MÓDULOS ====================

local Config = ReplicatedStorage:WaitForChild("Config")
local ShopConfig = require(Config:WaitForChild("ShopConfig"))
local EventsConfig = require(Config:WaitForChild("EventsConfig"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local DataManager = require(ServerScriptService:WaitForChild("DataManager"))
local GarageManager = require(ServerScriptService:WaitForChild("GarageManager"))
local RunManager = require(ServerScriptService:WaitForChild("RunManager"))
local RecordBoard = require(ServerScriptService:WaitForChild("RecordBoard"))
local AnimalManager = require(ServerScriptService:WaitForChild("AnimalManager"))
local WorldBuilder = require(ServerScriptService:WaitForChild("WorldBuilder"))
local BaseManager = require(ServerScriptService:WaitForChild("BaseManager"))

-- O personagem só nasce quando a base do jogador está pronta e o aparelho terminou de carregar
-- (também desligado no default.project.json)
Players.CharacterAutoLoads = false

local RESPAWN_DELAY = 3

-- ==================== MUNDO ====================

local surfaceY = WorldBuilder.Build()
RunManager.Init(surfaceY)
AnimalManager.Init(surfaceY)
BaseManager.Init()

-- ==================== PERSONAGEM ====================

-- Nasce ao lado do jipe, na própria base; não colide com carros nem com os outros personagens
local function onCharacterAdded(player, character)
    RunManager.SetupCharacter(character)
    -- O Roblox põe o personagem no SpawnLocation logo depois do CharacterAdded: espera o corpo
    -- existir e leva para a base no quadro seguinte
    character:WaitForChild("HumanoidRootPart", 10)
    task.wait()
    if character.Parent then
        character:PivotTo(BaseManager.SpawnCFrame(player))
    end
    local humanoid = character:WaitForChild("Humanoid", 10)
    if humanoid then
        humanoid.Died:Connect(function()
            RunManager.Cancel(player, "O personagem caiu")
            task.wait(RESPAWN_DELAY)
            if player.Parent then
                player:LoadCharacterAsync()
            end
        end)
    end
end

-- Espera o aparelho carregar o jogo (e o anúncio de abertura, no celular) antes de começar
local function waitUntilConnected(player)
    local ok, presence = pcall(function() return player.Presence end)
    if not ok then return end -- versão sem Presence: segue
    local started = os.clock()
    while player.Parent and presence ~= Enum.PlayerPresence.Connected and os.clock() - started < 60 do
        player:GetPropertyChangedSignal("Presence"):Wait()
        presence = player.Presence
    end
end

-- ==================== JOGADOR ENTROU ====================

local function onPlayerAdded(player)
    local data = DataManager.LoadPlayerData(player)

    -- Game Passes comprados (verificados pelo servidor)
    for passKey, passConfig in pairs(ShopConfig.GamePasses) do
        if passConfig.gamePassId > 0 then
            local ownsPass = false
            pcall(function()
                ownsPass = MarketplaceService:UserOwnsGamePassAsync(player.UserId, passConfig.gamePassId)
            end)
            if ownsPass then
                data.gamePasses[passKey] = true
            end
        end
    end

    for _, event in ipairs(EventsConfig.GetActiveEvents()) do
        Remotes.DataUpdated:FireClient(player, "activeEvent", event.data)
    end

    GarageManager.SendState(player)
    RecordBoard.Publish(player) -- bandeira de recorde na estrada (todos veem, ninguém interage)
    AnimalManager.OnPlayerAdded(player) -- renda por segundo dos bichos já capturados
    -- Renda do tempo fora (fica pendente até o jogador tocar em Coletar)
    AnimalManager.ComputeOffline(player, DataManager.TakeLastSeen(player))

    -- Base livre: cercadinho com os bichos, jipe estacionado e placa
    BaseManager.Assign(player)
    if not BaseManager.GetIndex(player) then
        Remotes.NotifyError:FireClient(player, "BASE", "Servidor cheio: você está sem base nesta partida")
    end

    player.CharacterAdded:Connect(function(character)
        onCharacterAdded(player, character)
    end)
    waitUntilConnected(player)
    if player.Parent and not player.Character then
        player:LoadCharacterAsync()
    end
    print("[GameInit] Jogador conectado: " .. player.Name .. " | Dinheiro: " .. data.coins
        .. " | Base: " .. tostring(BaseManager.GetIndex(player)))
end

-- ==================== JOGADOR SAIU ====================

local function onPlayerRemoving(player)
    -- Antes de salvar: a corrida em andamento entra no resultado
    RunManager.Cancel(player, "Saiu do jogo")
    RecordBoard.Remove(player)
    AnimalManager.OnPlayerRemoving(player)
    BaseManager.Release(player) -- a base volta a ficar vazia e neutra
    DataManager.OnPlayerLeaving(player)
    print("[GameInit] Jogador desconectou: " .. player.Name)
end

-- ==================== LOJA DO JIPE ====================

Remotes.UpgradeVehicle.OnServerEvent:Connect(function(player, upgradeId)
    if type(upgradeId) ~= "string" then return end
    GarageManager.Upgrade(player, upgradeId)
end)

Remotes.BuyVehicle.OnServerEvent:Connect(function(player, vehicleId)
    if type(vehicleId) ~= "string" then return end
    GarageManager.BuyVehicle(player, vehicleId)
end)

Remotes.EquipVehicle.OnServerEvent:Connect(function(player, vehicleId)
    if type(vehicleId) ~= "string" then return end
    GarageManager.EquipVehicle(player, vehicleId)
end)

Remotes.SetVehicleColor.OnServerEvent:Connect(function(player, colorId)
    if type(colorId) ~= "string" then return end
    GarageManager.SetColor(player, colorId)
end)

-- ==================== CORRIDA ====================

Remotes.StartRun.OnServerEvent:Connect(function(player)
    RunManager.Start(player)
end)

Remotes.EndRun.OnServerEvent:Connect(function(player)
    RunManager.Cancel(player, "Desistiu")
end)

Remotes.UseTurbo.OnServerEvent:Connect(function(player)
    RunManager.UseTurbo(player)
end)

Remotes.UseWinch.OnServerEvent:Connect(function(player)
    RunManager.UseWinch(player)
end)

Remotes.DriveInput.OnServerEvent:Connect(function(player, throttle, steer)
    RunManager.SetDriveInput(player, throttle, steer)
end)

-- Bichos: voltar ao jipe (descer é no cliente, ver HuntUI; as bolhas são ligadas no AnimalManager.Init)

Remotes.ReturnToVehicle.OnServerEvent:Connect(function(player)
    RunManager.ReturnToVehicle(player)
end)

-- ==================== DADOS ====================

Remotes.GetPlayerData.OnServerInvoke = function(player)
    local data = DataManager.GetData(player)
    if not data then return nil end

    -- Só o que a UI precisa; nada de dados internos
    return {
        coins = data.coins,
        income = AnimalManager.GetIncome(player), -- dinheiro por segundo dos bichos
        offline = AnimalManager.GetPendingOffline(player), -- { amount, seconds } ou nil
        baseIndex = BaseManager.GetIndex(player),
        vehicle = GarageManager.GetVehicleState(player),
        record = data.records.pista or 0,
        unlockedBiomes = data.unlockedBiomes,
        dailyStreak = data.dailyStreak,
        dailyReady = os.time() - (data.lastDailyReward or 0) >= 86400,
    }
end

-- Renda do tempo fora: o servidor já sabe o valor; o cliente só pede para coletar
Remotes.ClaimOfflineIncome.OnServerEvent:Connect(function(player)
    AnimalManager.ClaimOffline(player)
end)

-- DAILY REWARD
Remotes.ClaimDailyReward.OnServerEvent:Connect(function(player)
    local data = DataManager.GetData(player)
    if not data then return end

    local now = os.time()
    local daysSinceLastClaim = math.floor((now - (data.lastDailyReward or 0)) / 86400)

    if daysSinceLastClaim < 1 then
        Remotes.NotifyError:FireClient(player, "DAILY", "Já coletou hoje! Volte amanhã.")
        return
    end

    if daysSinceLastClaim > 2 then
        data.dailyStreak = 0 -- quebrou a sequência
    end
    data.dailyStreak += 1
    data.lastDailyReward = now

    local dayIndex = ((data.dailyStreak - 1) % #ShopConfig.DailyRewards) + 1
    local reward = table.clone(ShopConfig.DailyRewards[dayIndex].reward)

    if reward.type == "coins" then
        local streakBonus = data.dailyStreak > 7 and 1.5 or 1
        reward.amount = DataManager.AddCoins(player, math.floor(reward.amount * streakBonus))
        Remotes.DataUpdated:FireClient(player, "coins", data.coins)
    end

    DataManager.SavePlayerData(player)
    Remotes.DailyRewardClaimed:FireClient(player, reward, data.dailyStreak)
end)

-- GAME PASS: processar compra
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, gamePassId, wasPurchased)
    if not wasPurchased then return end

    local data = DataManager.GetData(player)
    if not data then return end

    for passKey, passConfig in pairs(ShopConfig.GamePasses) do
        if passConfig.gamePassId == gamePassId then
            data.gamePasses[passKey] = true
            Remotes.DataUpdated:FireClient(player, "gamePasses", data.gamePasses)
            print("[Shop] " .. player.Name .. " comprou Game Pass: " .. passKey)
            break
        end
    end
end)

-- DEV PRODUCTS: processar compra
-- Só confirma a compra depois de gravar. Se não gravar, desfaz o crédito e o Roblox tenta de novo.
MarketplaceService.ProcessReceipt = function(receiptInfo)
    local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
    if not player then return Enum.ProductPurchaseDecision.NotProcessedYet end

    local data = DataManager.GetData(player)
    if not data then return Enum.ProductPurchaseDecision.NotProcessedYet end

    for productKey, productConfig in pairs(ShopConfig.DevProducts) do
        if productConfig.productId == receiptInfo.ProductId then
            local reward = productConfig.reward
            local credited = 0

            if reward.type == "coins" then
                credited = DataManager.AddCoins(player, reward.amount)
            end

            if not DataManager.SavePlayerData(player) then
                if credited > 0 then
                    DataManager.SpendCoins(player, credited)
                end
                return Enum.ProductPurchaseDecision.NotProcessedYet
            end

            if reward.type == "coins" then
                Remotes.DataUpdated:FireClient(player, "coins", data.coins)
            end

            print("[Shop] " .. player.Name .. " comprou produto: " .. productKey)
            return Enum.ProductPurchaseDecision.PurchaseGranted
        end
    end

    return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- ==================== INICIALIZAR ====================

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

-- Jogadores que já estavam no servidor (script carregou depois)
for _, player in ipairs(Players:GetPlayers()) do
    task.spawn(onPlayerAdded, player)
end

-- Auto-save a cada 2 minutos
DataManager.StartAutoSave(120)

-- Salvar todos ao fechar o servidor
game:BindToClose(function()
    for _, player in ipairs(Players:GetPlayers()) do
        AnimalManager.ClaimOffline(player)
        DataManager.MarkLogout(player)
        DataManager.SavePlayerData(player)
    end
    task.wait(3)
end)

-- ==================== TESTE (só no Studio) ====================
-- O DataStore não funciona no arquivo local e não dá para abrir 5 contas: estes ganchos enchem as
-- bases livres com jogadores falsos (para medir o desempenho) e simulam a volta depois de um tempo
-- fora. Não existem no jogo publicado (RunService:IsStudio).
if RunService:IsStudio() then
    local AnimalsConfig = require(Config:WaitForChild("AnimalsConfig"))
    local UpgradesConfig = require(Config:WaitForChild("UpgradesConfig"))
    local CustomizationConfig = require(Config:WaitForChild("CustomizationConfig"))

    -- Álbum de teste: `count` combinações variadas (inclui Pequeno e Colossal)
    local function testAlbum(rng, count)
        local album = {}
        local sizes = { "pequeno", "normal", "grande", "gigante", "colossal" }
        local variants = { "normal", "normal", "normal", "dourado", "arcoiris" }
        for _ = 1, count do
            local animalId = AnimalsConfig.Order[rng:NextInteger(1, #AnimalsConfig.Order)]
            local key = AnimalsConfig.ItemKey(variants[rng:NextInteger(1, #variants)], sizes[rng:NextInteger(1, #sizes)])
            local entry = album[animalId] or { total = 0, variants = {}, sizes = {}, items = {} }
            album[animalId] = entry
            entry.total += 1
            entry.items[key] = (entry.items[key] or 0) + 1
        end
        return album
    end

    local function testVehicle(rng)
        local levels = {}
        for _, upgradeId in ipairs(UpgradesConfig.Order) do
            levels[upgradeId] = rng:NextInteger(1, UpgradesConfig.Upgrades[upgradeId].maxLevel)
        end
        local colors = CustomizationConfig.Colors
        return { vehicleId = "jipe", levels = levels, colorId = colors[rng:NextInteger(1, #colors)].id }
    end

    local function firstPlayerData()
        local player = Players:GetPlayers()[1]
        return player, player and DataManager.GetData(player)
    end

    local hooks = ServerStorage:FindFirstChild("DebugHooks") or Instance.new("Folder")
    hooks.Name = "DebugHooks"
    hooks.Parent = ServerStorage
    local hook = hooks:FindFirstChild("Bases") or Instance.new("BindableFunction")
    hook.Name = "Bases"
    hook.Parent = hooks
    hook.OnInvoke = function(command, arg)
        if command == "fill" then
            -- Bases livres com jogadores falsos (arg = combinações por base, padrão 20)
            local rng = Random.new(7)
            local filled = 0
            for index = 1, 5 do
                local fake = { name = "Teste" .. index, animals = testAlbum(rng, arg or 20), vehicle = testVehicle(rng) }
                if BaseManager.SetFake(index, fake) then filled += 1 end
            end
            return filled
        elseif command == "clear" then
            for index = 1, 5 do BaseManager.SetFake(index, nil) end
            return true
        elseif command == "album" then
            -- Dá ao jogador um álbum de teste (bichos de tamanhos diferentes no cercado)
            local player, data = firstPlayerData()
            if not data then return false end
            data.animals = testAlbum(Random.new(arg or 3), 16)
            AnimalManager.RefreshIncome(player)
            return AnimalManager.GetIncome(player)
        elseif command == "offline" then
            -- Simula a volta depois de `arg` segundos fora: refaz a conta e mostra a tela
            local player, data = firstPlayerData()
            if not data then return false end
            data.lastLogout = os.time() - (arg or 3600)
            local pending = AnimalManager.ComputeOffline(player, DataManager.TakeLastSeen(player))
            Remotes.DataUpdated:FireClient(player, "offline", pending)
            return pending and pending.amount or 0
        elseif command == "flag" then
            -- Bandeira de recorde de um jogador falso: arg = { name, distance, lateral } (distance nil apaga)
            RecordBoard.SetFake(arg.name, arg.distance, arg.lateral)
            return true
        elseif command == "levels" then
            -- Todos os upgrades do primeiro jogador no nível arg (1 = jipe novo, 10 = máximo)
            local player, data = firstPlayerData()
            if not data then return false end
            for upgradeId, upgrade in pairs(require(ReplicatedStorage.Config.UpgradesConfig).Upgrades) do
                DataManager.SetUpgradeLevel(player, "jipe", upgradeId, math.clamp(arg or 1, 1, upgrade.maxLevel))
            end
            GarageManager.SendState(player)
            return true
        elseif command == "record" then
            -- Muda o recorde do primeiro jogador: arg = { distance, lateral }
            local player, data = firstPlayerData()
            if not data then return false end
            data.records.pista = arg.distance
            data.records.pista_x = arg.lateral or 0
            RecordBoard.Publish(player)
            return true
        elseif command == "coins" then
            local player, data = firstPlayerData()
            if not data then return false end
            data.coins += arg or 1000
            Remotes.DataUpdated:FireClient(player, "coins", data.coins)
            return data.coins
        end
        return nil
    end
end

print("[GameInit] Dirija por Tudo e Capture Monstros inicializado")
