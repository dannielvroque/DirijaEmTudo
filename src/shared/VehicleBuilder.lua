--[[
    VehicleBuilder.lua (ReplicatedStorage/Shared)
    Lógica de montagem de veículos — validação de peças e construção

    Este módulo é compartilhado:
    - Cliente usa para preview/UI
    - Servidor usa para validar builds
]]

local VehicleBuilder = {}
VehicleBuilder.__index = VehicleBuilder

local PartsConfig = require(script.Parent.Parent:WaitForChild("Config"):WaitForChild("PartsConfig"))

-- Regras de construção
local BUILD_RULES = {
    maxParts = 20,           -- máximo de peças por veículo
    requiresEngine = true,   -- precisa de pelo menos 1 motor
    requiresWheels = true,   -- precisa de pelo menos 2 rodas (ou equivalente)
    requiresFuel = true,     -- precisa de pelo menos 1 tanque
    requiresStructure = true,-- precisa de pelo menos 1 bloco estrutural
    minWheels = 2,
    maxWeight = 50,
}

-- Criar novo builder
function VehicleBuilder.new()
    local self = setmetatable({}, VehicleBuilder)
    self.parts = {}      -- lista de {id, category, position, rotation}
    self.isValid = false
    self.errors = {}
    return self
end

-- Adicionar peça ao veículo
function VehicleBuilder:AddPart(partId, category, position, rotation)
    -- Verificar limite
    if #self.parts >= BUILD_RULES.maxParts then
        return false, "Limite de peças atingido (" .. BUILD_RULES.maxParts .. ")"
    end

    -- Verificar se a peça existe na config
    local categoryTable = PartsConfig[category]
    if not categoryTable or not categoryTable[partId] then
        return false, "Peça não encontrada: " .. tostring(partId)
    end

    -- Adicionar
    table.insert(self.parts, {
        id = partId,
        category = category,
        position = position or Vector3.new(0, 0, 0),
        rotation = rotation or Vector3.new(0, 0, 0),
    })

    self:Validate()
    return true
end

-- Remover peça
function VehicleBuilder:RemovePart(index)
    if index < 1 or index > #self.parts then
        return false
    end
    table.remove(self.parts, index)
    self:Validate()
    return true
end

-- Limpar tudo
function VehicleBuilder:Clear()
    self.parts = {}
    self.isValid = false
    self.errors = {}
end

-- Validar veículo
function VehicleBuilder:Validate()
    self.errors = {}

    local hasEngine = false
    local hasStructure = false
    local hasFuel = false
    local wheelCount = 0
    local totalWeight = 0

    for _, part in ipairs(self.parts) do
        local config = PartsConfig[part.category] and PartsConfig[part.category][part.id]
        if config then
            totalWeight = totalWeight + (config.weight or 0)
        end

        if part.category == "Engines" then hasEngine = true end
        if part.category == "Structure" then hasStructure = true end
        if part.category == "Fuel" then hasFuel = true end
        if part.category == "Wheels" then wheelCount = wheelCount + 1 end
    end

    if BUILD_RULES.requiresEngine and not hasEngine then
        table.insert(self.errors, "Precisa de pelo menos 1 motor")
    end
    if BUILD_RULES.requiresStructure and not hasStructure then
        table.insert(self.errors, "Precisa de pelo menos 1 bloco estrutural")
    end
    if BUILD_RULES.requiresFuel and not hasFuel then
        table.insert(self.errors, "Precisa de pelo menos 1 tanque de combustível")
    end
    if BUILD_RULES.requiresWheels and wheelCount < BUILD_RULES.minWheels then
        table.insert(self.errors, "Precisa de pelo menos " .. BUILD_RULES.minWheels .. " rodas")
    end
    if totalWeight > BUILD_RULES.maxWeight then
        table.insert(self.errors, "Peso excede o limite (" .. totalWeight .. "/" .. BUILD_RULES.maxWeight .. ")")
    end

    self.isValid = #self.errors == 0
    return self.isValid, self.errors
end

-- Obter contagem de peças por categoria
function VehicleBuilder:GetPartCounts()
    local counts = {}
    for _, part in ipairs(self.parts) do
        counts[part.category] = (counts[part.category] or 0) + 1
    end
    return counts
end

-- Serializar para salvar
function VehicleBuilder:Serialize()
    local serialized = {}
    for _, part in ipairs(self.parts) do
        table.insert(serialized, {
            id = part.id,
            category = part.category,
            px = part.position.X,
            py = part.position.Y,
            pz = part.position.Z,
            rx = part.rotation.X,
            ry = part.rotation.Y,
            rz = part.rotation.Z,
        })
    end
    return serialized
end

-- Deserializar de dados salvos
function VehicleBuilder:Deserialize(data)
    self:Clear()
    for _, partData in ipairs(data) do
        self:AddPart(
            partData.id,
            partData.category,
            Vector3.new(partData.px or 0, partData.py or 0, partData.pz or 0),
            Vector3.new(partData.rx or 0, partData.ry or 0, partData.rz or 0)
        )
    end
end

return VehicleBuilder
