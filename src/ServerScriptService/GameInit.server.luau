--[[
    GameInit.lua (ServerScriptService)
    Script principal — ponto de entrada do jogo.

    Responsabilidades:
    1. Inicializar todos os módulos do servidor
    2. Conectar eventos de jogadores (join/leave)
    3. Conectar RemoteEvents aos handlers
    4. Iniciar auto-save

    Este é o ÚNICO script que roda no ServerScriptService.
    Todo o resto são ModuleScripts chamados por ele.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

-- ==================== CARREGAR MÓDULOS ====================

-- Configs (ReplicatedStorage/Config)
local Config = ReplicatedStorage:WaitForChild("Config")
local BiomesConfig = require(Config:WaitForChild("BiomesConfig"))
local PartsConfig = require(Config:WaitForChild("PartsConfig"))
local ShopConfig = require(Config:WaitForChild("ShopConfig"))
local EventsConfig = require(Config:WaitForChild("EventsConfig"))

-- Shared (ReplicatedStorage/Shared)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Utils = require(Shared:WaitForChild("Utils"))

-- Server modules (ServerScriptService)
local ServerStorage = game:GetService("ServerScriptService")
local DataManager = require(ServerStorage:WaitForChild("DataManager"))
local GarageManager = require(ServerStorage:WaitForChild("GarageManager"))

-- ==================== JOGADOR ENTROU ====================

local function onPlayerAdded(player)
    -- 1. Carregar dados salvos
    local data = DataManager.LoadPlayerData(player)

    -- 2. Inicializar garagem
    GarageManager.InitPlayer(player)

    -- 3. Verificar Game Passes comprados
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

    -- 4. Verificar eventos ativos
    local activeEvents = EventsConfig.GetActiveEvents()
    if #activeEvents > 0 then
        for _, event in ipairs(activeEvents) do
            Remotes.DataUpdated:FireClient(player, "activeEvent", event.data)
        end
    end

    print("[GameInit] Jogador conectado: " .. player.Name .. " | Moedas: " .. data.coins)
end

-- ==================== JOGADOR SAIU ====================

local function onPlayerRemoving(player)
    -- Salvar dados
    DataManager.OnPlayerLeaving(player)

    -- Limpar garagem
    GarageManager.OnPlayerLeaving(player)

    print("[GameInit] Jogador desconectou: " .. player.Name)
end

-- ==================== CONECTAR REMOTES ====================

-- GARAGEM
Remotes.PlacePart.OnServerEvent:Connect(function(player, partId, category, gridPosition, rotation)
    -- Sanitizar inputs
    if type(partId) ~= "string" then return end
    if type(category) ~= "string" then return end
    if gridPosition and typeof(gridPosition) ~= "Vector3" then return end
    if rotation and typeof(rotation) ~= "Vector3" then return end

    GarageManager.PlacePart(player, partId, category, gridPosition, rotation, DataManager)
end)

Remotes.RemovePart.OnServerEvent:Connect(function(player, slotIndex)
    if type(slotIndex) ~= "number" then return end
    GarageManager.RemovePart(player, slotIndex)
end)

Remotes.ClearVehicle.OnServerEvent:Connect(function(player)
    GarageManager.ClearVehicle(player)
end)

-- DADOS
Remotes.GetPlayerData.OnServerInvoke = function(player)
    local data = DataManager.GetData(player)
    if not data then return nil end

    -- Retornar cópia segura (sem dados sensíveis)
    return {
        coins = data.coins,
        unlockedParts = data.unlockedParts,
        unlockedBiomes = data.unlockedBiomes,
        records = data.records,
        totalDistance = data.totalDistance,
        gamePasses = data.gamePasses,
        stats = data.stats,
        dailyStreak = data.dailyStreak,
    }
end

-- LOJA: Comprar peça com moedas
Remotes.BuyPart.OnServerEvent:Connect(function(player, partId, category)
    if type(partId) ~= "string" then return end
    if type(category) ~= "string" then return end

    -- Buscar config da peça
    local categoryTable = PartsConfig[category]
    if not categoryTable or not categoryTable[partId] then
        Remotes.NotifyError:FireClient(player, "SHOP", "Peça não encontrada")
        return
    end

    local config = categoryTable[partId]
    local price = config.price or 0

    -- Verificar se já tem
    local data = DataManager.GetData(player)
    if data then
        for _, id in ipairs(data.unlockedParts) do
            if id == partId then
                Remotes.NotifyError:FireClient(player, "SHOP", "Você já possui esta peça")
                return
            end
        end
    end

    -- Cobrar moedas
    if price > 0 then
        if not DataManager.SpendCoins(player, price) then
            Remotes.NotifyError:FireClient(player, "SHOP", "Moedas insuficientes")
            return
        end
    end

    -- Desbloquear peça
    DataManager.UnlockPart(player, partId)

    -- Confirmar
    local newData = DataManager.GetData(player)
    Remotes.PurchaseConfirmed:FireClient(player, partId, newData and newData.coins or 0)
    Remotes.DataUpdated:FireClient(player, "coins", newData and newData.coins or 0)

    print("[Shop] " .. player.Name .. " comprou: " .. partId .. " por " .. price .. " moedas")
end)

-- DAILY REWARD
Remotes.ClaimDailyReward.OnServerEvent:Connect(function(player)
    local data = DataManager.GetData(player)
    if not data then return end

    local now = os.time()
    local lastClaim = data.lastDailyReward or 0
    local daysSinceLastClaim = math.floor((now - lastClaim) / 86400)

    if daysSinceLastClaim < 1 then
        Remotes.NotifyError:FireClient(player, "DAILY", "Já coletou hoje! Volte amanhã.")
        return
    end

    -- Atualizar streak
    if daysSinceLastClaim > 2 then
        data.dailyStreak = 0 -- resetou
    end
    data.dailyStreak = data.dailyStreak + 1
    data.lastDailyReward = now

    -- Calcular recompensa
    local dayIndex = ((data.dailyStreak - 1) % #ShopConfig.DailyRewards) + 1
    local rewardConfig = ShopConfig.DailyRewards[dayIndex]

    if rewardConfig and rewardConfig.reward then
        local reward = rewardConfig.reward
        if reward.type == "coins" then
            -- Bônus por streak > 7 dias
            local streakBonus = data.dailyStreak > 7 and 1.5 or 1
            local amount = math.floor(reward.amount * streakBonus)
            DataManager.AddCoins(player, amount)
        elseif reward.type == "random_part" then
            -- Dar peça aleatória (implementar depois)
        end

        Remotes.DailyRewardClaimed:FireClient(player, rewardConfig.reward, data.dailyStreak)
    end
end)

-- GAME PASS: Processar compra
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, gamePassId, wasPurchased)
    if not wasPurchased then return end

    local data = DataManager.GetData(player)
    if not data then return end

    -- Encontrar qual pass foi comprado
    for passKey, passConfig in pairs(ShopConfig.GamePasses) do
        if passConfig.gamePassId == gamePassId then
            data.gamePasses[passKey] = true
            Remotes.DataUpdated:FireClient(player, "gamePasses", data.gamePasses)
            print("[Shop] " .. player.Name .. " comprou Game Pass: " .. passKey)
            break
        end
    end
end)

-- DEV PRODUCTS: Processar compra
MarketplaceService.ProcessReceipt = function(receiptInfo)
    local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
    if not player then return Enum.ProductPurchaseDecision.NotProcessedYet end

    local data = DataManager.GetData(player)
    if not data then return Enum.ProductPurchaseDecision.NotProcessedYet end

    -- Encontrar qual produto foi comprado
    for productKey, productConfig in pairs(ShopConfig.DevProducts) do
        if productConfig.productId == receiptInfo.ProductId then
            local reward = productConfig.reward
            if reward.type == "coins" then
                DataManager.AddCoins(player, reward.amount)
                Remotes.DataUpdated:FireClient(player, "coins", data.coins)
            elseif reward.type == "revive" then
                Remotes.DataUpdated:FireClient(player, "revive", true)
            end

            DataManager.SavePlayerData(player)
            print("[Shop] " .. player.Name .. " comprou produto: " .. productKey)
            return Enum.ProductPurchaseDecision.PurchaseGranted
        end
    end

    return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- ==================== INICIALIZAR ====================

-- Conectar eventos de jogadores
Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

-- Jogadores já conectados (caso o script carregue depois)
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

print("[GameInit] Dirija em Tudo v1.0 inicializado!")
print("[GameInit] Biomas carregados: " .. tostring(#BiomesConfig.Phases) .. " fases")
print("[GameInit] Eventos ativos: " .. tostring(#EventsConfig.GetActiveEvents()))
