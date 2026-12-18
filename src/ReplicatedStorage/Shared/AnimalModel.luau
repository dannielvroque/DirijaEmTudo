--[[
    AnimalModel.luau (ReplicatedStorage/Shared)
    Desenho de um bicho (AnimalsConfig): Model de poucas peças (até 12), ancoradas, sem colisão, sem
    sombra e sem luz, nas cores da variante e escalado pelo tamanho (Pequeno a Colossal).
    Usado pelos bichos da estrada (AnimalView), pela tela de captura e pelo cercado das bases (BaseView).
    O WorldPivot fica no chão, no meio do bicho; a frente é o −Z (LookVector).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalsConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("AnimalsConfig"))

local AnimalModel = {}

local SPARKLE_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local EYE_COLOR = Color3.fromRGB(22, 22, 28)

local function partColor(animal, variant, key, index, count)
    if key == "eye" then return EYE_COLOR end
    if variant.rainbow and key ~= "nose" then
        return Color3.fromHSV(((index - 1) / math.max(count, 1) + 0.02) % 1, 0.55, 1)
    end
    if variant.colors and variant.colors[key] then
        return variant.colors[key]
    end
    return animal.colors[key] or animal.colors.main
end

-- Devolve o Model e a lista de peças (na ordem do AnimalsConfig)
function AnimalModel.Build(animalId, variantId, sizeId)
    local animal = AnimalsConfig.Animals[animalId]
    local variant = AnimalsConfig.GetVariant(variantId) or AnimalsConfig.Variants[1]
    local model = Instance.new("Model")
    model.Name = animal.name
    local parts = {}
    for index, spec in ipairs(animal.parts) do
        local shape, size, offset, key, rotation = spec[1], spec[2], spec[3], spec[4], spec[5]
        local part
        if shape == "Wedge" then
            part = Instance.new("WedgePart")
        else
            part = Instance.new("Part")
            if shape == "Cylinder" then
                part.Shape = Enum.PartType.Cylinder
            elseif shape == "Ball" then
                -- Bola achatada: bloco com malha de esfera (a forma Ball do Roblox só é redonda)
                local mesh = Instance.new("SpecialMesh")
                mesh.MeshType = Enum.MeshType.Sphere
                mesh.Parent = part
            end
        end
        part.Size = size
        part.Color = partColor(animal, variant, key, index, #animal.parts)
        part.Material = Enum.Material.SmoothPlastic
        part.Reflectance = (key ~= "eye" and variant.reflectance) or 0
        part.Anchored = true
        part.CanCollide = false
        part.CanQuery = false
        part.CanTouch = false
        part.CastShadow = false
        local local_ = CFrame.new(offset)
        if rotation then
            local_ *= CFrame.Angles(math.rad(rotation.X), math.rad(rotation.Y), math.rad(rotation.Z))
        end
        part.CFrame = local_
        part.Parent = model
        table.insert(parts, part)
    end
    model.WorldPivot = CFrame.new()
    -- Tamanho (Pequeno a Colossal): escala o modelo inteiro em volta do chão
    local scale = AnimalsConfig.GetSize(sizeId).scale
    if scale ~= 1 then model:ScaleTo(scale) end

    if variant.sparkle then
        local emitter = Instance.new("ParticleEmitter")
        emitter.Texture = SPARKLE_TEXTURE
        emitter.Rate = 2
        emitter.Lifetime = NumberRange.new(0.5, 0.8)
        emitter.Speed = NumberRange.new(0.5, 1)
        emitter.Size = NumberSequence.new(0.5, 0)
        emitter.LightEmission = 0.6
        emitter.Color = ColorSequence.new(variant.rainbow and Color3.fromRGB(255, 160, 240) or Color3.fromRGB(255, 225, 90))
        emitter.SpreadAngle = Vector2.new(180, 180)
        emitter.Parent = parts[1]
    end
    return model, parts
end

return AnimalModel
