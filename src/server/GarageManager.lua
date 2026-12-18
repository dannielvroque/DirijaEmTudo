--[[
    GarageManager.lua (ServerScriptService)
    Gerencia a garagem de montagem de veículos.

    Responsabilidades:
    - Validar peças colocadas pelo jogador (tem a peça? cabe no grid?)
    - Manter o estado do veículo atual de cada jogador
    - Converter o build em um veículo funcional para a corrida
    - Comunicar com o cliente via Remotes

    SEGURANÇA: Toda validação é feita aqui. O cliente manda intenção,
    o servidor valida e executa.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

-- Módulos
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local PartsConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("PartsConfig"))
local VehicleBuilder = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("VehicleBuilder"))
local PartFactory = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PartFactory"))

local GarageManager = {}

-- Estado do build de cada jogador
local playerBuilds = {} -- userId -> VehicleBuilder instance
local playerVehicleModels = {} -- userId -> Model no workspace

-- ==================== CONFIG ====================

local GARAGE_CONFIG = {
    gridSize = PartFactory.GRID_SIZE, -- 2 studs
    gridWidth = 10, -- 10 slots de largura (20 studs)
    gridLength = 16, -- 16 slots de comprimento (32 studs)
    gridHeight = 6, -- 6 slots de altura (12 studs)
    buildPadOffset = Vector3.new(0, 5, 0), -- offset do chão
}

-- ==================== HELPERS ====================

-- Verificar se o jogador tem a peça desbloqueada
local function playerOwnsPart(player, partId, DataManager)
    local data = DataManager.GetData(player)
    if not data then return false end

    for _, id in ipairs(data.unlockedParts) do
        if id == partId then return true end
    end
    return false
end

-- Obter config de uma peça
local function getPartConfig(partId, category)
    local categoryTable = PartsConfig[category]
    if not categoryTable then return nil end
    return categoryTable[partId]
end

-- Validar posição no grid
local function isValidGridPosition(pos)
    local gx = pos.X / GARAGE_CONFIG.gridSize
    local gy = pos.Y / GARAGE_CONFIG.gridSize
    local gz = pos.Z / GARAGE_CONFIG.gridSize

    return gx >= 0 and gx < GARAGE_CONFIG.gridWidth
        and gy >= 0 and gy < GARAGE_CONFIG.gridHeight
        and gz >= 0 and gz < GARAGE_CONFIG.gridLength
end

-- Obter o Model do veículo no workspace para um jogador
local function getOrCreateVehicleModel(player)
    local userId = player.UserId

    if playerVehicleModels[userId] then
        return playerVehicleModels[userId]
    end

    -- Criar container do veículo no workspace
    local garageArea = workspace:FindFirstChild("Garages")
    if not garageArea then
        garageArea = Instance.new("Folder")
        garageArea.Name = "Garages"
        garageArea.Parent = workspace
    end

    local vehicleModel = Instance.new("Model")
    vehicleModel.Name = "Vehicle_" .. userId
    vehicleModel.Parent = garageArea

    playerVehicleModels[userId] = vehicleModel
    return vehicleModel
end

-- ==================== AÇÕES ====================

-- Inicializar garagem para um jogador
function GarageManager.InitPlayer(player)
    local userId = player.UserId
    playerBuilds[userId] = VehicleBuilder.new()
end

-- Colocar peça
function GarageManager.PlacePart(player, partId, category, gridPosition, rotation, DataManager)
    local userId = player.UserId
    local builder = playerBuilds[userId]

    if not builder then
        Remotes.NotifyError:FireClient(player, "BUILD", "Garagem não inicializada")
        return false
    end

    -- 1. Verificar se o jogador tem a peça
    if not playerOwnsPart(player, partId, DataManager) then
        Remotes.NotifyError:FireClient(player, "OWNERSHIP", "Você não possui esta peça")
        return false
    end

    -- 2. Verificar se a peça existe na config
    local config = getPartConfig(partId, category)
    if not config then
        Remotes.NotifyError:FireClient(player, "INVALID", "Peça inválida")
        return false
    end

    -- 3. Validar posição no grid
    if gridPosition and not isValidGridPosition(gridPosition) then
        Remotes.NotifyError:FireClient(player, "POSITION", "Posição fora do grid")
        return false
    end

    -- 4. Adicionar ao builder
    local success, errorMsg = builder:AddPart(partId, category, gridPosition, rotation)
    if not success then
        Remotes.NotifyError:FireClient(player, "BUILD", errorMsg)
        return false
    end

    -- 5. Criar modelo 3D
    local vehicleModel = getOrCreateVehicleModel(player)
    local partModel = PartFactory.Create(partId, category, config)

    if partModel then
        -- Posicionar no grid
        local worldPos = GARAGE_CONFIG.buildPadOffset + (gridPosition or Vector3.new(0, 0, 0)) * GARAGE_CONFIG.gridSize

        if partModel.PrimaryPart then
            partModel:PivotTo(CFrame.new(worldPos) * CFrame.Angles(
                math.rad(rotation and rotation.X or 0),
                math.rad(rotation and rotation.Y or 0),
                math.rad(rotation and rotation.Z or 0)
            ))
        end

        partModel.Parent = vehicleModel
    end

    -- 6. Notificar cliente
    Remotes.VehicleUpdated:FireClient(player, {
        parts = builder:Serialize(),
        isValid = builder.isValid,
        errors = builder.errors,
        partCounts = builder:GetPartCounts(),
    })

    return true
end

-- Remover peça
function GarageManager.RemovePart(player, slotIndex)
    local userId = player.UserId
    local builder = playerBuilds[userId]

    if not builder then return false end

    local success = builder:RemovePart(slotIndex)
    if not success then
        Remotes.NotifyError:FireClient(player, "REMOVE", "Índice inválido")
        return false
    end

    -- Reconstruir modelo 3D
    GarageManager.RebuildVehicleModel(player)

    -- Notificar
    Remotes.VehicleUpdated:FireClient(player, {
        parts = builder:Serialize(),
        isValid = builder.isValid,
        errors = builder.errors,
        partCounts = builder:GetPartCounts(),
    })

    return true
end

-- Limpar veículo
function GarageManager.ClearVehicle(player)
    local userId = player.UserId
    local builder = playerBuilds[userId]

    if builder then
        builder:Clear()
    end

    -- Limpar modelo 3D
    local vehicleModel = playerVehicleModels[userId]
    if vehicleModel then
        vehicleModel:ClearAllChildren()
    end

    Remotes.VehicleUpdated:FireClient(player, {
        parts = {},
        isValid = false,
        errors = {"Veículo vazio"},
        partCounts = {},
    })
end

-- Reconstruir modelo 3D completo
function GarageManager.RebuildVehicleModel(player)
    local userId = player.UserId
    local builder = playerBuilds[userId]
    local vehicleModel = getOrCreateVehicleModel(player)

    -- Limpar tudo
    vehicleModel:ClearAllChildren()

    if not builder then return end

    -- Recriar cada peça
    for _, partData in ipairs(builder.parts) do
        local config = getPartConfig(partData.id, partData.category)
        if config then
            local partModel = PartFactory.Create(partData.id, partData.category, config)
            if partModel and partModel.PrimaryPart then
                local worldPos = GARAGE_CONFIG.buildPadOffset
                    + partData.position * GARAGE_CONFIG.gridSize

                partModel:PivotTo(CFrame.new(worldPos) * CFrame.Angles(
                    math.rad(partData.rotation.X),
                    math.rad(partData.rotation.Y),
                    math.rad(partData.rotation.Z)
                ))
                partModel.Parent = vehicleModel
            end
        end
    end
end

-- Obter o builder de um jogador (para validação na corrida)
function GarageManager.GetBuilder(player)
    return playerBuilds[player.UserId]
end

-- Obter o modelo 3D do veículo de um jogador
function GarageManager.GetVehicleModel(player)
    return playerVehicleModels[player.UserId]
end

-- Verificar se o veículo está válido para corrida
function GarageManager.IsVehicleReady(player)
    local builder = playerBuilds[player.UserId]
    if not builder then return false, {"Sem veículo montado"} end
    return builder:Validate()
end

-- Limpar ao sair
function GarageManager.OnPlayerLeaving(player)
    local userId = player.UserId
    playerBuilds[userId] = nil

    if playerVehicleModels[userId] then
        playerVehicleModels[userId]:Destroy()
        playerVehicleModels[userId] = nil
    end
end

-- Exportar config
GarageManager.CONFIG = GARAGE_CONFIG

return GarageManager
