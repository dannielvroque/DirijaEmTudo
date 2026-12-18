--[[
    PartFactory.lua (ReplicatedStorage/Shared)
    Gera modelos 3D das peças a partir das configs.

    Estilo visual: blocos coloridos tipo LEGO, formas simples,
    materiais SmoothPlastic com bordas arredondadas.

    Cada peça é um Model com:
    - PrimaryPart = o bloco principal
    - Attachments nos pontos de encaixe
    - Atributos com stats da peça
]]

local PartFactory = {}

-- Referências
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Tamanho base do grid (em studs)
local GRID_SIZE = 2

-- Cores de raridade (borda/contorno da peça)
local RARITY_GLOW = {
    common = Color3.fromRGB(180, 180, 180),
    uncommon = Color3.fromRGB(76, 175, 80),
    rare = Color3.fromRGB(66, 165, 245),
    epic = Color3.fromRGB(156, 39, 176),
    legendary = Color3.fromRGB(255, 215, 0),
}

-- ==================== HELPERS ====================

-- Criar um bloco base com visual LEGO
local function createBlock(size, color, material)
    local part = Instance.new("Part")
    part.Size = size or Vector3.new(GRID_SIZE, GRID_SIZE, GRID_SIZE)
    part.Color = color or Color3.fromRGB(200, 200, 200)
    part.Material = material or Enum.Material.SmoothPlastic
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.Anchored = true -- desancorar quando o veículo rodar
    part.CanCollide = true
    return part
end

-- Adicionar "pinos" estilo LEGO no topo de um bloco
local function addStuds(parent, columns, rows)
    columns = columns or 1
    rows = rows or 1
    local studRadius = 0.3
    local studHeight = 0.2
    local spacing = GRID_SIZE / math.max(columns, 1)

    for col = 1, columns do
        for row = 1, rows do
            local stud = Instance.new("Part")
            stud.Shape = Enum.PartType.Cylinder
            stud.Size = Vector3.new(studHeight, studRadius * 2, studRadius * 2)
            stud.Color = parent.Color
            stud.Material = parent.Material
            stud.TopSurface = Enum.SurfaceType.Smooth
            stud.BottomSurface = Enum.SurfaceType.Smooth
            stud.Anchored = true
            stud.CanCollide = false

            local xOff = (col - (columns + 1) / 2) * spacing
            local zOff = (row - (rows + 1) / 2) * spacing
            stud.CFrame = parent.CFrame
                * CFrame.new(xOff, parent.Size.Y / 2 + studHeight / 2, zOff)
                * CFrame.Angles(0, 0, math.rad(90))

            local weld = Instance.new("WeldConstraint")
            weld.Part0 = parent
            weld.Part1 = stud
            weld.Parent = stud

            stud.Parent = parent.Parent
        end
    end
end

-- Adicionar attachments de encaixe (snap points)
local function addSnapPoints(model, primaryPart)
    -- Topo (para empilhar)
    local topAttach = Instance.new("Attachment")
    topAttach.Name = "SnapTop"
    topAttach.Position = Vector3.new(0, primaryPart.Size.Y / 2, 0)
    topAttach.Parent = primaryPart

    -- Base (para encaixar em cima de outro)
    local bottomAttach = Instance.new("Attachment")
    bottomAttach.Name = "SnapBottom"
    bottomAttach.Position = Vector3.new(0, -primaryPart.Size.Y / 2, 0)
    bottomAttach.Parent = primaryPart

    -- Laterais (para conectar peças ao lado)
    for _, dir in ipairs({"Front", "Back", "Left", "Right"}) do
        local attach = Instance.new("Attachment")
        attach.Name = "Snap" .. dir
        if dir == "Front" then
            attach.Position = Vector3.new(0, 0, -primaryPart.Size.Z / 2)
        elseif dir == "Back" then
            attach.Position = Vector3.new(0, 0, primaryPart.Size.Z / 2)
        elseif dir == "Left" then
            attach.Position = Vector3.new(-primaryPart.Size.X / 2, 0, 0)
        elseif dir == "Right" then
            attach.Position = Vector3.new(primaryPart.Size.X / 2, 0, 0)
        end
        attach.Parent = primaryPart
    end
end

-- Setar atributos da peça no model (para leitura rápida)
local function setPartAttributes(model, partId, category, config)
    model:SetAttribute("PartId", partId)
    model:SetAttribute("Category", category)
    model:SetAttribute("Rarity", config.rarity or "common")
    model:SetAttribute("Weight", config.weight or 0)
    model:SetAttribute("Durability", config.durability or 0)

    if config.speed then model:SetAttribute("Speed", config.speed) end
    if config.traction then model:SetAttribute("Traction", config.traction) end
    if config.fuelCapacity then model:SetAttribute("FuelCapacity", config.fuelCapacity) end
    if config.fuelConsumption then model:SetAttribute("FuelConsumption", config.fuelConsumption) end
    if config.special then model:SetAttribute("Special", config.special) end
end

-- ==================== GERADORES POR CATEGORIA ====================

-- Gerar bloco estrutural
function PartFactory.CreateStructure(partId, config)
    local model = Instance.new("Model")
    model.Name = config.name or partId

    local size = config.size or Vector3.new(GRID_SIZE, GRID_SIZE, GRID_SIZE * 2)
    local block = createBlock(size, config.color, config.material)
    block.Name = "Body"
    block.Parent = model
    model.PrimaryPart = block

    -- Pinos LEGO no topo
    local cols = math.max(1, math.floor(size.X / GRID_SIZE))
    local rows = math.max(1, math.floor(size.Z / GRID_SIZE))
    addStuds(block, cols, rows)
    addSnapPoints(model, block)
    setPartAttributes(model, partId, "Structure", config)

    return model
end

-- Gerar roda
function PartFactory.CreateWheel(partId, config)
    local model = Instance.new("Model")
    model.Name = config.name or partId

    -- Corpo da roda (cilindro)
    local wheel = Instance.new("Part")
    wheel.Shape = Enum.PartType.Cylinder
    wheel.Size = Vector3.new(1.5, GRID_SIZE, GRID_SIZE) -- largura, diâmetro, diâmetro
    wheel.Color = Color3.fromRGB(50, 50, 50) -- pneu preto
    wheel.Material = Enum.Material.SmoothPlastic
    wheel.TopSurface = Enum.SurfaceType.Smooth
    wheel.BottomSurface = Enum.SurfaceType.Smooth
    wheel.Anchored = true
    wheel.Name = "Tire"
    wheel.Parent = model

    -- Aro colorido (cilindro menor dentro)
    local hub = Instance.new("Part")
    hub.Shape = Enum.PartType.Cylinder
    hub.Size = Vector3.new(0.5, GRID_SIZE * 0.6, GRID_SIZE * 0.6)
    hub.Color = config.color or Color3.fromRGB(180, 180, 190)
    hub.Material = Enum.Material.Metal
    hub.TopSurface = Enum.SurfaceType.Smooth
    hub.BottomSurface = Enum.SurfaceType.Smooth
    hub.Anchored = true
    hub.CanCollide = false
    hub.Name = "Hub"
    hub.Parent = model

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = wheel
    weld.Part1 = hub
    weld.Parent = hub

    model.PrimaryPart = wheel

    -- Attachment para eixo
    local axle = Instance.new("Attachment")
    axle.Name = "AxlePoint"
    axle.Position = Vector3.new(0, 0, 0)
    axle.Parent = wheel

    setPartAttributes(model, partId, "Wheels", config)

    return model
end

-- Gerar motor
function PartFactory.CreateEngine(partId, config)
    local model = Instance.new("Model")
    model.Name = config.name or partId

    -- Bloco do motor
    local body = createBlock(
        Vector3.new(GRID_SIZE, GRID_SIZE, GRID_SIZE * 1.5),
        Color3.fromRGB(120, 120, 130),
        Enum.Material.DiamondPlate
    )
    body.Name = "Body"
    body.Parent = model
    model.PrimaryPart = body

    -- Detalhe: escape (cilindro pequeno atrás)
    local exhaust = Instance.new("Part")
    exhaust.Shape = Enum.PartType.Cylinder
    exhaust.Size = Vector3.new(1, 0.4, 0.4)
    exhaust.Color = Color3.fromRGB(80, 80, 80)
    exhaust.Material = Enum.Material.Metal
    exhaust.Anchored = true
    exhaust.CanCollide = false
    exhaust.Name = "Exhaust"
    exhaust.CFrame = body.CFrame * CFrame.new(0, 0.2, body.Size.Z / 2 + 0.3)
    exhaust.Parent = model

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = body
    weld.Part1 = exhaust
    weld.Parent = exhaust

    -- Cor baseada na raridade
    local rarityColor = RARITY_GLOW[config.rarity or "common"]
    if rarityColor then
        -- Detalhe colorido pela raridade
        local accent = Instance.new("Part")
        accent.Size = Vector3.new(body.Size.X + 0.1, 0.2, body.Size.Z + 0.1)
        accent.Color = rarityColor
        accent.Material = Enum.Material.Neon
        accent.Anchored = true
        accent.CanCollide = false
        accent.Transparency = 0.5
        accent.Name = "RarityAccent"
        accent.CFrame = body.CFrame * CFrame.new(0, body.Size.Y / 2 + 0.1, 0)
        accent.Parent = model

        local weld2 = Instance.new("WeldConstraint")
        weld2.Part0 = body
        weld2.Part1 = accent
        weld2.Parent = accent
    end

    addSnapPoints(model, body)
    setPartAttributes(model, partId, "Engines", config)

    return model
end

-- Gerar tanque de combustível
function PartFactory.CreateFuel(partId, config)
    local model = Instance.new("Model")
    model.Name = config.name or partId

    -- Tanque (bloco arredondado)
    local tank = createBlock(
        Vector3.new(GRID_SIZE, GRID_SIZE * 0.8, GRID_SIZE * 1.5),
        Color3.fromRGB(220, 60, 60), -- vermelho
        Enum.Material.SmoothPlastic
    )
    tank.Name = "Tank"
    tank.Parent = model
    model.PrimaryPart = tank

    -- Detalhe: tampa no topo
    local cap = Instance.new("Part")
    cap.Shape = Enum.PartType.Cylinder
    cap.Size = Vector3.new(0.3, 0.6, 0.6)
    cap.Color = Color3.fromRGB(180, 180, 180)
    cap.Material = Enum.Material.Metal
    cap.Anchored = true
    cap.CanCollide = false
    cap.Name = "Cap"
    cap.CFrame = tank.CFrame
        * CFrame.new(0.5, tank.Size.Y / 2 + 0.15, 0)
        * CFrame.Angles(0, 0, math.rad(90))
    cap.Parent = model

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = tank
    weld.Part1 = cap
    weld.Parent = cap

    addSnapPoints(model, tank)
    setPartAttributes(model, partId, "Fuel", config)

    return model
end

-- Gerar peça especial (genérica — bloco com cor da raridade)
function PartFactory.CreateSpecial(partId, config)
    local model = Instance.new("Model")
    model.Name = config.name or partId

    local rarityColor = RARITY_GLOW[config.rarity or "common"]
    local body = createBlock(
        Vector3.new(GRID_SIZE, GRID_SIZE * 0.6, GRID_SIZE),
        rarityColor or Color3.fromRGB(100, 200, 200),
        Enum.Material.SmoothPlastic
    )
    body.Name = "Body"
    body.Parent = model
    model.PrimaryPart = body

    -- Ícone visual baseado no special
    local special = config.special or ""
    if string.find(special, "float") or string.find(special, "water") then
        body.Color = Color3.fromRGB(0, 150, 220)
    elseif string.find(special, "heat") or string.find(special, "thermal") then
        body.Color = Color3.fromRGB(220, 80, 30)
    elseif string.find(special, "light") then
        body.Color = Color3.fromRGB(255, 230, 100)
        body.Material = Enum.Material.Neon
    elseif string.find(special, "shield") or string.find(special, "absorb") then
        body.Color = Color3.fromRGB(100, 200, 255)
        body.Material = Enum.Material.ForceField
    end

    addSnapPoints(model, body)
    setPartAttributes(model, partId, "Specials", config)

    return model
end

-- ==================== API PRINCIPAL ====================

-- Criar peça 3D a partir do ID e categoria
function PartFactory.Create(partId, category, config)
    local creators = {
        Structure = PartFactory.CreateStructure,
        Wheels = PartFactory.CreateWheel,
        Engines = PartFactory.CreateEngine,
        Fuel = PartFactory.CreateFuel,
        Specials = PartFactory.CreateSpecial,
    }

    local creator = creators[category]
    if not creator then
        warn("[PartFactory] Categoria desconhecida: " .. tostring(category))
        return nil
    end

    return creator(partId, config)
end

-- Criar peça "ghost" (preview transparente) para preview de colocação
function PartFactory.CreateGhost(partId, category, config)
    local model = PartFactory.Create(partId, category, config)
    if not model then return nil end

    for _, part in ipairs(model:GetDescendants()) do
        if part:IsA("BasePart") then
            part.Transparency = 0.6
            part.CanCollide = false
            part.Color = Color3.fromRGB(100, 200, 100) -- verde transparente
        end
    end

    model.Name = "Ghost_" .. partId
    return model
end

-- Constantes exportadas
PartFactory.GRID_SIZE = GRID_SIZE
PartFactory.RARITY_GLOW = RARITY_GLOW

return PartFactory
