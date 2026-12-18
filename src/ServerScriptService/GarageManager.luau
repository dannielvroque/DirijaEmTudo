--[[
    GarageManager.luau (ServerScriptService)
    Loja do jipe no servidor: veículo equipado, upgrades, cores e compra de veículos.
    (A garagem saiu em 2026-12-18: a Loja abre por um botão e o jipe fica estacionado na base;
    o BaseManager escuta OnStateChanged e refaz o jipe da vaga a cada compra.)

    SEGURANÇA: o cliente só pede "melhorar X", "comprar Y" ou "equipar Y".
    Posse, nível máximo, preço e dinheiro são checados aqui.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local VehicleStats = require(Shared:WaitForChild("VehicleStats"))
local VehiclesConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("VehiclesConfig"))
local CustomizationConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("CustomizationConfig"))
local DataManager = require(ServerScriptService:WaitForChild("DataManager"))

local GarageManager = {}

local stateListeners = {} -- callback(player) quando o veículo muda (upgrade, cor, compra, troca)

local function notify(player, errorType, message)
    Remotes.NotifyError:FireClient(player, errorType, message)
end

-- Veículo equipado, níveis e stats (nil se os dados ainda não carregaram)
function GarageManager.GetVehicleState(player)
    local vehicleId = DataManager.GetEquippedVehicle(player)
    if not vehicleId then return nil end
    if not VehicleStats.GetVehicle(vehicleId) or not DataManager.OwnsVehicle(player, vehicleId) then
        vehicleId = VehiclesConfig.DefaultVehicle
    end
    local levels = DataManager.GetUpgradeLevels(player, vehicleId)
    local colorId = DataManager.GetVehicleColor(player, vehicleId)
    local data = DataManager.GetData(player)
    local stage, stageName = VehicleStats.GetStage(levels)
    return {
        vehicleId = vehicleId,
        levels = levels,
        stats = VehicleStats.Calculate(vehicleId, levels),
        stage = stage,
        stageName = stageName,
        colorId = colorId,
        ownedColors = data.ownedColors,
        ownedVehicles = data.vehicles.owned,
    }
end

-- Cor de pintura atual do veículo (Color3) para o CarFactory
function GarageManager.GetPaint(state)
    local entry = CustomizationConfig.GetColor(state.colorId)
    return entry and entry.color or nil
end

-- Pinta o veículo equipado; se a cor ainda não é do jogador, compra antes
function GarageManager.SetColor(player, colorId)
    local entry = CustomizationConfig.GetColor(colorId)
    local state = GarageManager.GetVehicleState(player)
    if not entry or not state then
        notify(player, "PAINT", "Cor inválida")
        return false
    end

    if not DataManager.OwnsColor(player, colorId) then
        if entry.price > 0 and not DataManager.SpendCoins(player, entry.price) then
            notify(player, "PAINT", "Dinheiro insuficiente")
            return false
        end
        DataManager.AddColor(player, colorId)
        Remotes.DataUpdated:FireClient(player, "coins", DataManager.GetData(player).coins)
    end

    DataManager.SetVehicleColor(player, state.vehicleId, colorId)
    GarageManager.SendState(player)
    return true
end

-- Envia o veículo atual para o cliente e avisa quem escuta (o jipe da base)
function GarageManager.SendState(player)
    local state = GarageManager.GetVehicleState(player)
    if state then
        Remotes.VehicleUpdated:FireClient(player, state)
        for _, callback in ipairs(stateListeners) do
            task.spawn(callback, player)
        end
    end
end

-- callback(player) a cada mudança no veículo
function GarageManager.OnStateChanged(callback)
    table.insert(stateListeners, callback)
end

-- Melhora o veículo equipado em um nível, cobrando dinheiro
function GarageManager.Upgrade(player, upgradeId)
    local state = GarageManager.GetVehicleState(player)
    if not state or not VehicleStats.GetUpgrade(upgradeId) then
        notify(player, "UPGRADE", "Melhoria inválida")
        return false
    end

    local level = VehicleStats.GetLevel(state.levels, upgradeId)
    local cost = VehicleStats.UpgradeCost(upgradeId, level)
    if not cost then
        notify(player, "UPGRADE", "Nível máximo")
        return false
    end
    if not DataManager.SpendCoins(player, cost) then
        notify(player, "UPGRADE", "Dinheiro insuficiente")
        return false
    end

    DataManager.SetUpgradeLevel(player, state.vehicleId, upgradeId, level + 1)
    Remotes.DataUpdated:FireClient(player, "coins", DataManager.GetData(player).coins)
    GarageManager.SendState(player)
    return true
end

-- Compra um veículo e já equipa
function GarageManager.BuyVehicle(player, vehicleId)
    local vehicle = VehicleStats.GetVehicle(vehicleId)
    if not vehicle then
        notify(player, "SHOP", "Veículo inválido")
        return false
    end
    if DataManager.OwnsVehicle(player, vehicleId) then
        notify(player, "SHOP", "Você já tem este veículo")
        return false
    end
    if (vehicle.price or 0) > 0 and not DataManager.SpendCoins(player, vehicle.price) then
        notify(player, "SHOP", "Dinheiro insuficiente")
        return false
    end

    DataManager.AddVehicle(player, vehicleId)
    DataManager.SetEquippedVehicle(player, vehicleId)
    Remotes.DataUpdated:FireClient(player, "coins", DataManager.GetData(player).coins)
    GarageManager.SendState(player)
    return true
end

-- Equipa um veículo que o jogador já possui
function GarageManager.EquipVehicle(player, vehicleId)
    if not VehicleStats.GetVehicle(vehicleId) or not DataManager.OwnsVehicle(player, vehicleId) then
        notify(player, "SHOP", "Você não tem este veículo")
        return false
    end
    DataManager.SetEquippedVehicle(player, vehicleId)
    GarageManager.SendState(player)
    return true
end

return GarageManager
