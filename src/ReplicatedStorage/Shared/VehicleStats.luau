--[[
    VehicleStats.luau (ReplicatedStorage/Shared)
    Stats de um veículo a partir dos níveis de upgrade, e custo dos upgrades.
    Servidor e cliente usam o mesmo cálculo.

    levels = { motor = 1, pneus = 3, ... } (nível 1 se não estiver na tabela)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Config")
local VehiclesConfig = require(Config:WaitForChild("VehiclesConfig"))
local UpgradesConfig = require(Config:WaitForChild("UpgradesConfig"))

local VehicleStats = {}

-- Pneus maiores a cada nível (visual e altura do chão)
local WHEEL_GROWTH_PER_LEVEL = 0.06

function VehicleStats.GetVehicle(vehicleId)
    return VehiclesConfig.Vehicles[vehicleId]
end

function VehicleStats.GetUpgrade(upgradeId)
    return UpgradesConfig.Upgrades[upgradeId]
end

-- Nível de um upgrade (1 a maxLevel)
function VehicleStats.GetLevel(levels, upgradeId)
    local upgrade = UpgradesConfig.Upgrades[upgradeId]
    if not upgrade then return 1 end
    return math.clamp(levels and levels[upgradeId] or 1, 1, upgrade.maxLevel)
end

-- Custo para subir do nível atual para o próximo (nil se já está no máximo)
function VehicleStats.UpgradeCost(upgradeId, level)
    local upgrade = UpgradesConfig.Upgrades[upgradeId]
    if not upgrade or level >= upgrade.maxLevel then return nil end
    return math.floor(upgrade.baseCost * upgrade.costGrowth ^ (level - 1))
end

-- Stats finais do veículo com os upgrades
function VehicleStats.Calculate(vehicleId, levels)
    local vehicle = VehiclesConfig.Vehicles[vehicleId] or VehiclesConfig.Vehicles[VehiclesConfig.DefaultVehicle]
    local base = vehicle.base

    -- Stat sem valor base no veículo começa em 1
    local stats = {}
    for _, upgradeId in ipairs(UpgradesConfig.Order) do
        local upgrade = UpgradesConfig.Upgrades[upgradeId]
        local level = VehicleStats.GetLevel(levels, upgradeId)
        stats[upgrade.stat] = (base[upgrade.stat] or 1) * (1 + upgrade.perLevel * (level - 1))
    end

    stats.wheelRadius = base.wheelRadius + WHEEL_GROWTH_PER_LEVEL * (VehicleStats.GetLevel(levels, "pneus") - 1)
    stats.winchUses = math.floor(stats.winch)
    stats.durability = math.floor(100 * stats.armor)
    return stats
end

-- Progresso total dos upgrades (0 = tudo nível 1, 1 = tudo no máximo)
function VehicleStats.GetProgress(levels)
    local done, total = 0, 0
    for _, upgradeId in ipairs(UpgradesConfig.Order) do
        local upgrade = UpgradesConfig.Upgrades[upgradeId]
        done += VehicleStats.GetLevel(levels, upgradeId) - 1
        total += upgrade.maxLevel - 1
    end
    return total > 0 and done / total or 0
end

-- Estágio de evolução do jipe: índice (1 a 5) e nome
function VehicleStats.GetStage(levels)
    local progress = VehicleStats.GetProgress(levels)
    local index = 1
    for i, stage in ipairs(UpgradesConfig.Stages) do
        if progress >= stage.minProgress then
            index = i
        end
    end
    return index, UpgradesConfig.Stages[index].name
end

return VehicleStats
