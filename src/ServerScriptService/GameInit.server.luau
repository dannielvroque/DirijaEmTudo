--[[
    GameInit.server.luau (ServerScriptService)
    Script principal. Ponto de entrada do servidor.

    Responsabilidades:
    1. Montar o mundo (WorldBuilder) e ligar as corridas (RunManager)
    2. Conectar eventos de jogadores (entrada e saída)
    3. Conectar os RemoteEvents/RemoteFunctions aos handlers
    4. Iniciar auto-save

    Este é o ÚNICO Script do ServerScriptService. O resto são ModuleScripts.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
local AnimalManager = require(ServerScriptService:WaitForChild("AnimalManager"))
local WorldBuilder = require(ServerScriptService:WaitForChild("WorldBuilder"))

-- ==================== MUNDO ====================

local surfaceY = WorldBuilder.Build()
RunManager.Init(surfaceY)
AnimalManager.Init(surfaceY)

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
    AnimalManager.OnPlayerAdded(player) -- renda por segundo dos bichos já capturados
    print("[GameInit] Jogador conectado: " .. player.Name .. " | Dinheiro: " .. data.coins)
end

-- ==================== JOGADOR SAIU ====================

local function onPlayerRemoving(player)
    -- Antes de salvar: a corrida em andamento entra no resultado
    RunManager.Cancel(player, "Saiu do jogo")
    AnimalManager.OnPlayerRemoving(player)
    DataManager.OnPlayerLeaving(player)
    print("[GameInit] Jogador desconectou: " .. player.Name)
end

-- ==================== GARAGEM ====================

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

-- Bichos: descer e voltar ao jipe (as bolhas são ligadas no AnimalManager.Init)
Remotes.ExitVehicle.OnServerEvent:Connect(function(player)
    RunManager.ExitVehicle(player)
end)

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
        vehicle = GarageManager.GetVehicleState(player),
        record = data.records.pista or 0,
        unlockedBiomes = data.unlockedBiomes,
        dailyStreak = data.dailyStreak,
        dailyReady = os.time() - (data.lastDailyReward or 0) >= 86400,
    }
end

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
        DataManager.SavePlayerData(player)
    end
    task.wait(3)
end)

print("[GameInit] Dirija por Tudo e Pegue Animais inicializado")
