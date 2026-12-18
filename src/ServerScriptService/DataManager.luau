--[[
    DataManager.luau (ServerScriptService)
    Dados do jogador: dinheiro, veículos, upgrades, recordes, bichos capturados e progresso.
    (O dinheiro fica salvo no campo `coins`: o nome interno não mudou quando a moeda virou "$".)

    USA DataStoreService para persistência.
    Toda lógica de moedas/dados roda NO SERVIDOR (segurança).

    PROTEÇÃO: se o carregamento do DataStore falhar, o jogador joga com dados
    padrão MAS não salva por cima dos dados reais (evita apagar progresso).
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Utils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utils"))
local Config = ReplicatedStorage:WaitForChild("Config")
local VehiclesConfig = require(Config:WaitForChild("VehiclesConfig"))
local CustomizationConfig = require(Config:WaitForChild("CustomizationConfig"))

local DataManager = {}

-- Prefixo + UserId: exigido pela exclusão automática de dados (RTBF)
local KEY_PREFIX = "User_"
local LOAD_ATTEMPTS = 3
local SCHEMA_VERSION = 2

-- GetDataStore falha em lugares não publicados no Studio
local playerDataStore = nil
local storeOk, storeResult = pcall(function()
    return DataStoreService:GetDataStore("DirijaEmTudo_PlayerData_v2")
end)
if storeOk then
    playerDataStore = storeResult
else
    warn("[DataManager] DataStore indisponível (publique o lugar na web): " .. tostring(storeResult))
end

-- Template de dados de um jogador novo
local DEFAULT_DATA = {
    schemaVersion = SCHEMA_VERSION,
    coins = 0, -- dinheiro inicial (2026-12-18: o primeiro upgrade vem do primeiro bicho, ver AnimalsConfig)
    totalDistance = 0,

    -- Veículos: possuídos, equipado e nível de cada upgrade por veículo
    vehicles = {
        owned = { VehiclesConfig.DefaultVehicle },
        equipped = VehiclesConfig.DefaultVehicle,
    },
    upgrades = {}, -- [vehicleId] = { motor = 2, pneus = 1, ... }

    -- Personalização: cores compradas e cor de cada veículo
    ownedColors = { CustomizationConfig.DefaultColor },
    vehicleColors = {}, -- [vehicleId] = colorId

    -- Recordes (records.pista = maior distância na estrada)
    records = {},

    -- Bichos capturados (álbum simples): animals[animalId] = { total = n, variants = { normal = n, ... },
    --   sizes = { grande = n, ... }, items = { ["dourado|grande"] = n, ... } }
    -- A raridade é fixa por bicho (AnimalsConfig), então bicho + variante bastam para contar tudo.
    -- A renda por segundo sai daqui (AnimalsConfig.TotalIncome), calculada só no servidor.
    animals = {},

    -- Biomas alcançados
    unlockedBiomes = { "floresta" },

    -- Game Passes comprados (verificados pelo servidor)
    gamePasses = {},

    -- Daily rewards
    lastDailyReward = 0,
    dailyStreak = 0,

    -- Estatísticas
    stats = {
        totalRuns = 0,
        totalCoinsEarned = 0,
        longestRun = 0,
        coinsCollected = 0,
        animalsCaught = 0,
    },

    -- Timestamp
    lastSave = 0,
    -- os.time() da última saída do jogo (renda com o jogo fechado; ver AnimalManager.ComputeOffline)
    lastLogout = 0,
}

-- Cache de dados em memória (por jogador)
local playerCache = {}
-- Só salva dados de jogadores que carregaram do DataStore com sucesso
local saveAllowed = {}

-- Lê do DataStore com algumas tentativas. Retorna (ok, dadosOuNil)
local function readFromStore(userId)
    if not playerDataStore then
        return false, nil
    end

    for attempt = 1, LOAD_ATTEMPTS do
        local ok, result = pcall(function()
            return playerDataStore:GetAsync(KEY_PREFIX .. userId)
        end)
        if ok then
            return true, result
        end
        warn("[DataManager] Tentativa " .. attempt .. " de carregar " .. userId .. " falhou: " .. tostring(result))
        task.wait(attempt)
    end

    return false, nil
end

-- Completa campos novos do template em dados antigos (sem compartilhar tabelas)
local function mergeDefaults(data)
    for key, defaultValue in pairs(DEFAULT_DATA) do
        if data[key] == nil then
            data[key] = Utils.DeepClone(defaultValue)
        end
    end
    data.schemaVersion = SCHEMA_VERSION
    return data
end

-- Carregar dados do jogador
function DataManager.LoadPlayerData(player)
    local userId = player.UserId
    local ok, stored = readFromStore(userId)

    if ok and stored then
        playerCache[userId] = mergeDefaults(stored)
    else
        playerCache[userId] = Utils.DeepClone(DEFAULT_DATA)
    end

    -- Jogador novo (ok e sem dados) pode salvar; falha de leitura não pode
    saveAllowed[userId] = ok
    return playerCache[userId]
end

-- Salvar dados do jogador. Retorna true se gravou no DataStore
function DataManager.SavePlayerData(player)
    local userId = player.UserId
    local data = playerCache[userId]
    if not data then return false end

    if not saveAllowed[userId] then
        warn("[DataManager] Save bloqueado para " .. player.Name .. " (dados não carregaram do DataStore)")
        return false
    end

    data.lastSave = os.time()

    local success, err = pcall(function()
        playerDataStore:SetAsync(KEY_PREFIX .. userId, data, { userId })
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

-- ==================== DINHEIRO (campo coins) ====================

-- Adicionar dinheiro (com verificação de multiplicador). Retorna o valor creditado
function DataManager.AddCoins(player, amount)
    local data = playerCache[player.UserId]
    if not data then return 0 end

    local multiplier = data.gamePasses["coins_2x"] and 2 or 1
    local finalAmount = math.floor(amount * multiplier)
    data.coins += finalAmount
    data.stats.totalCoinsEarned += finalAmount

    return finalAmount
end

-- Multiplicador de dinheiro do jogador (passe "2x Dinheiro"; não mexe em sorte)
function DataManager.MoneyMultiplier(player)
    local data = playerCache[player.UserId]
    return (data and data.gamePasses["coins_2x"]) and 2 or 1
end

-- Renda dos bichos já com o multiplicador (o valor vem inteiro do AnimalManager). Retorna o creditado
function DataManager.AddIncome(player, amount)
    local data = playerCache[player.UserId]
    if not data or amount <= 0 then return 0 end
    data.coins += amount
    data.stats.totalCoinsEarned += amount
    return amount
end

-- Gastar dinheiro (retorna true/false)
function DataManager.SpendCoins(player, amount)
    local data = playerCache[player.UserId]
    if not data then return false end
    if data.coins < amount then return false end

    data.coins -= amount
    return true
end

-- ==================== VEÍCULOS ====================

function DataManager.OwnsVehicle(player, vehicleId)
    local data = playerCache[player.UserId]
    return data ~= nil and table.find(data.vehicles.owned, vehicleId) ~= nil
end

function DataManager.AddVehicle(player, vehicleId)
    local data = playerCache[player.UserId]
    if not data or DataManager.OwnsVehicle(player, vehicleId) then return false end
    table.insert(data.vehicles.owned, vehicleId)
    return true
end

function DataManager.GetEquippedVehicle(player)
    local data = playerCache[player.UserId]
    return data and data.vehicles.equipped or nil
end

function DataManager.SetEquippedVehicle(player, vehicleId)
    local data = playerCache[player.UserId]
    if not data then return false end
    data.vehicles.equipped = vehicleId
    return true
end

-- Níveis de upgrade de um veículo (tabela viva do cache)
function DataManager.GetUpgradeLevels(player, vehicleId)
    local data = playerCache[player.UserId]
    if not data then return nil end
    data.upgrades[vehicleId] = data.upgrades[vehicleId] or {}
    return data.upgrades[vehicleId]
end

function DataManager.SetUpgradeLevel(player, vehicleId, upgradeId, level)
    local levels = DataManager.GetUpgradeLevels(player, vehicleId)
    if not levels then return false end
    levels[upgradeId] = level
    return true
end

-- ==================== PERSONALIZAÇÃO ====================

function DataManager.OwnsColor(player, colorId)
    local data = playerCache[player.UserId]
    return data ~= nil and table.find(data.ownedColors, colorId) ~= nil
end

function DataManager.AddColor(player, colorId)
    local data = playerCache[player.UserId]
    if not data or DataManager.OwnsColor(player, colorId) then return false end
    table.insert(data.ownedColors, colorId)
    return true
end

-- Cor de um veículo (a padrão se nunca escolheu)
function DataManager.GetVehicleColor(player, vehicleId)
    local data = playerCache[player.UserId]
    return data and data.vehicleColors[vehicleId] or CustomizationConfig.DefaultColor
end

function DataManager.SetVehicleColor(player, vehicleId, colorId)
    local data = playerCache[player.UserId]
    if not data then return false end
    data.vehicleColors[vehicleId] = colorId
    return true
end

-- ==================== PROGRESSO ====================

-- Registrar recorde de distância. Retorna true se foi recorde
function DataManager.UpdateRecord(player, key, distance)
    local data = playerCache[player.UserId]
    if not data then return false end

    if distance > (data.records[key] or 0) then
        data.records[key] = distance
        data.stats.longestRun = math.max(data.stats.longestRun, distance)
        return true
    end
    return false
end

-- Lateral do ponto do recorde (bandeira "SEU RECORDE" no lugar exato). Fica em records[key .. "_x"]
function DataManager.SetRecordLateral(player, key, lateral)
    local data = playerCache[player.UserId]
    if not data or type(lateral) ~= "number" or lateral ~= lateral then return end
    data.records[key .. "_x"] = math.floor(lateral * 10 + 0.5) / 10
end

function DataManager.IsBiomeUnlocked(player, biomeId)
    local data = playerCache[player.UserId]
    return data ~= nil and table.find(data.unlockedBiomes, biomeId) ~= nil
end

-- Desbloquear bioma. Retorna true se era novo
function DataManager.UnlockBiome(player, biomeId)
    local data = playerCache[player.UserId]
    if not data or DataManager.IsBiomeUnlocked(player, biomeId) then return false end

    table.insert(data.unlockedBiomes, biomeId)
    return true
end

-- ==================== BICHOS ====================

-- Registra um bicho capturado. Retorna o total desse bicho e dessa variante (ou nil).
-- items["variante|tamanho"] guarda cada combinação: é dali que sai a renda e é o que o
-- cercado (próxima fase) vai expor.
function DataManager.AddAnimal(player, animalId, variantId, sizeId)
    local data = playerCache[player.UserId]
    if not data then return nil end
    local entry = data.animals[animalId]
    if not entry then
        entry = { total = 0, variants = {}, sizes = {}, items = {} }
        data.animals[animalId] = entry
    end
    entry.sizes = entry.sizes or {}
    if not entry.items then
        -- Álbum de antes dos tamanhos: o que já tinha conta como Normal
        entry.items = {}
        for oldVariant, count in pairs(entry.variants) do
            entry.items[oldVariant .. "|normal"] = count
        end
    end
    sizeId = sizeId or "normal"
    entry.total += 1
    entry.variants[variantId] = (entry.variants[variantId] or 0) + 1
    entry.sizes[sizeId] = (entry.sizes[sizeId] or 0) + 1
    local key = variantId .. "|" .. sizeId
    entry.items[key] = (entry.items[key] or 0) + 1
    data.stats.animalsCaught = (data.stats.animalsCaught or 0) + 1
    return entry.total, entry.variants[variantId]
end

-- Quantos bichos o jogador já tem (todos)
function DataManager.CountAnimals(player)
    local data = playerCache[player.UserId]
    local count = 0
    for _, entry in pairs(data and data.animals or {}) do
        count += entry.total or 0
    end
    return count
end

-- ==================== CICLO DE VIDA ====================

-- Horário da última vez que o jogador esteve no jogo (saída salva; se o servidor caiu sem salvar a
-- saída, o último salvamento automático). Zera a saída para a mesma conta não render duas vezes.
function DataManager.TakeLastSeen(player)
    local data = playerCache[player.UserId]
    if not data then return nil end
    local lastSeen = (data.lastLogout or 0) > 0 and data.lastLogout or data.lastSave
    data.lastLogout = 0
    return lastSeen
end

-- Marca a saída (antes do último salvamento)
function DataManager.MarkLogout(player)
    local data = playerCache[player.UserId]
    if data then
        data.lastLogout = os.time()
    end
end

-- Limpar cache ao sair
function DataManager.OnPlayerLeaving(player)
    DataManager.MarkLogout(player)
    DataManager.SavePlayerData(player)
    playerCache[player.UserId] = nil
    saveAllowed[player.UserId] = nil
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
