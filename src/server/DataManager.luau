--[[
    DataManager.lua (ServerScriptService)
    Gerencia dados do jogador: moedas, peças, recordes, progresso

    USA DataStoreService para persistência
    Toda lógica de moedas/dados roda NO SERVIDOR (segurança)
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local DataManager = {}
DataManager.__index = DataManager

local playerDataStore = DataStoreService:GetDataStore("DirijaEmTudo_PlayerData_v1")

-- Template de dados de um jogador novo
local DEFAULT_DATA = {
    coins = 100, -- moedas iniciais
    totalDistance = 0,

    -- Peças desbloqueadas (por ID)
    unlockedParts = {
        "bloco_madeira", "roda_basica", "motor_basico", "tanque_p", "placa_fina"
    },

    -- Veículos salvos (slots limitados)
    savedVehicles = {},
    maxVehicleSlots = 3,

    -- Recordes por bioma
    records = {
        -- floresta = 0, deserto = 0, neve = 0, etc
    },

    -- Biomas desbloqueados
    unlockedBiomes = { "floresta" },

    -- Game Passes comprados (verificados pelo servidor)
    gamePasses = {},

    -- Daily rewards
    lastDailyReward = 0,
    dailyStreak = 0,

    -- Missões diárias
    dailyMissions = {},
    lastMissionReset = 0,

    -- Estatísticas
    stats = {
        totalRuns = 0,
        totalCoinsEarned = 0,
        longestRun = 0,
        partsCollected = 0,
    },

    -- Timestamp
    lastSave = 0,
}

-- Cache de dados em memória (por jogador)
local playerCache = {}

-- Carregar dados do jogador
function DataManager.LoadPlayerData(player)
    local userId = player.UserId
    local success, data = pcall(function()
        return playerDataStore:GetAsync("Player_" .. userId)
    end)

    if success and data then
        -- Merge com template (para campos novos adicionados depois)
        for key, defaultValue in pairs(DEFAULT_DATA) do
            if data[key] == nil then
                data[key] = defaultValue
            end
        end
        playerCache[userId] = data
    else
        -- Jogador novo — usa dados padrão
        playerCache[userId] = table.clone(DEFAULT_DATA)
        playerCache[userId].records = {}
        playerCache[userId].unlockedBiomes = { "floresta" }
    end

    return playerCache[userId]
end

-- Salvar dados do jogador
function DataManager.SavePlayerData(player)
    local userId = player.UserId
    local data = playerCache[userId]
    if not data then return false end

    data.lastSave = os.time()

    local success, err = pcall(function()
        playerDataStore:SetAsync("Player_" .. userId, data)
    end)

    if not success then
        warn("[DataManager] Falha ao salvar dados do jogador " .. userId .. ": " .. tostring(err))
    end

    return success
end

-- Obter dados do cache (rápido, sem I/O)
function DataManager.GetData(player)
    return playerCache[player.UserId]
end

-- Adicionar moedas (com verificação de multiplicador)
function DataManager.AddCoins(player, amount)
    local data = playerCache[player.UserId]
    if not data then return 0 end

    -- Verificar game pass 2x moedas
    local multiplier = 1
    if data.gamePasses["coins_2x"] then
        multiplier = 2
    end

    local finalAmount = math.floor(amount * multiplier)
    data.coins = data.coins + finalAmount
    data.stats.totalCoinsEarned = data.stats.totalCoinsEarned + finalAmount

    return finalAmount
end

-- Gastar moedas (retorna true/false)
function DataManager.SpendCoins(player, amount)
    local data = playerCache[player.UserId]
    if not data then return false end
    if data.coins < amount then return false end

    data.coins = data.coins - amount
    return true
end

-- Registrar recorde de distância
function DataManager.UpdateRecord(player, biomeId, distance)
    local data = playerCache[player.UserId]
    if not data then return false end

    local currentRecord = data.records[biomeId] or 0
    if distance > currentRecord then
        data.records[biomeId] = distance
        data.totalDistance = 0
        for _, d in pairs(data.records) do
            data.totalDistance = data.totalDistance + d
        end
        if distance > data.stats.longestRun then
            data.stats.longestRun = distance
        end
        return true -- novo recorde!
    end
    return false
end

-- Desbloquear peça
function DataManager.UnlockPart(player, partId)
    local data = playerCache[player.UserId]
    if not data then return false end

    -- Verificar se já tem
    for _, id in ipairs(data.unlockedParts) do
        if id == partId then return false end
    end

    table.insert(data.unlockedParts, partId)
    data.stats.partsCollected = data.stats.partsCollected + 1
    return true
end

-- Verificar se bioma está desbloqueado
function DataManager.IsBiomeUnlocked(player, biomeId)
    local data = playerCache[player.UserId]
    if not data then return false end

    for _, id in ipairs(data.unlockedBiomes) do
        if id == biomeId then return true end
    end
    return false
end

-- Desbloquear bioma
function DataManager.UnlockBiome(player, biomeId)
    local data = playerCache[player.UserId]
    if not data then return false end

    if DataManager.IsBiomeUnlocked(player, biomeId) then return false end

    table.insert(data.unlockedBiomes, biomeId)
    return true
end

-- Limpar cache ao sair
function DataManager.OnPlayerLeaving(player)
    DataManager.SavePlayerData(player)
    playerCache[player.UserId] = nil
end

-- Auto-save periódico
function DataManager.StartAutoSave(intervalSeconds)
    intervalSeconds = intervalSeconds or 120 -- 2 min padrão

    task.spawn(function()
        while true do
            task.wait(intervalSeconds)
            for _, player in ipairs(Players:GetPlayers()) do
                DataManager.SavePlayerData(player)
            end
        end
    end)
end

return DataManager
