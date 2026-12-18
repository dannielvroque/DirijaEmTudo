--[[
    AnimalView.luau (StarterPlayerScripts)
    Desenha os bichos deste jogador e as bolhas do Lançador de Bolhas. Só visual: quem decide onde
    o bicho está, se a bolha acertou e se ele foi capturado é o servidor (AnimalManager).

    - Bicho: Model de poucas peças (AnimalsConfig, até 12), ancoradas, sem colisão, sem sombra e
      sem luz. Anda pelos trechos do servidor (AnimalMotion) com a hora do servidor; a altura vem de
      um raio no terreno. Pulinho ao andar, vira para onde vai.
    - Etiqueta (BillboardGui) com nome e cor da raridade, só de perto (AnimalsConfig.Hunt.iconRange).
    - Bolha: 1 esfera ForceField. Voa reto; quando o servidor responde que acertou, curva até o bicho
      e chega na hora prevista. Presa: a bolha cresce em volta do bicho, flutua e estoura com brilho
      (uma rajada curta de partículas). Errou: estoura no fim do alcance.
    - Dourado/Arco-íris: cores próprias e um brilho leve (2 partículas/s).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local AnimalsConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("AnimalsConfig"))
local AnimalMotion = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("AnimalMotion"))
local UIStyle = require(script.Parent:WaitForChild("UIStyle"))

local AnimalView = {}

local HUNT = AnimalsConfig.Hunt
local BLASTER = AnimalsConfig.Blaster
local SPARKLE_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local EYE_COLOR = Color3.fromRGB(22, 22, 28)
local BUBBLE_COLOR = Color3.fromRGB(150, 225, 255)
local TRAP_RISE = 3          -- studs que o bicho sobe dentro da bolha
local HIT_WRAP_TIME = 0.35   -- bolha que não prendeu fica isso em volta do bicho antes de estourar

local folder = nil
local animals = {}           -- id -> { model, parts, config, legs, billboard, y, heading, popped, ... }
local bubbles = {}           -- shotId -> bolha voando
local renderConnection = nil
local onCaptureVisual = nil  -- callback(animal) quando a bolha estoura com o bicho

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.IgnoreWater = false

local function serverNow()
    return Workspace:GetServerTimeNow()
end

-- ==================== MODELO ====================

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

local function buildModel(animalId, variantId, sizeId)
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

local function buildBillboard(animal, entry)
    local rarity = AnimalsConfig.GetRarity(animal.rarity)
    local variant = AnimalsConfig.GetVariant(entry.variantId)
    local gui = Instance.new("BillboardGui")
    gui.Size = UDim2.fromOffset(150, 44)
    -- Preso no corpo (primeira peça): sobe até acima da cabeça, sem girar junto
    gui.StudsOffsetWorldSpace = Vector3.new(0, (animal.height - animal.parts[1][3].Y) * entry.scale + 1.3, 0)
    gui.AlwaysOnTop = true
    gui.MaxDistance = HUNT.iconRange
    gui.LightInfluence = 0
    gui.ResetOnSpawn = false
    local name = animal.name
    if variant and variant.id ~= "normal" then
        name ..= " " .. variant.name
    end
    local size = AnimalsConfig.GetSize(entry.sizeId)
    if size.id ~= "normal" then
        name ..= " · " .. size.name
    end
    UIStyle.Label(gui, { text = name, size = 18, color = (variant and variant.id ~= "normal") and UIStyle.Colors.Gold or Color3.new(1, 1, 1), dims = UDim2.new(1, 0, 0, 20) })
    entry.rarityLabel = UIStyle.Label(gui, { text = rarity.name, size = 14, color = rarity.color, dims = UDim2.new(1, 0, 0, 16), pos = UDim2.new(0, 0, 0, 20) })
    return gui
end

local function refreshBubblesLabel(entry)
    if not entry.rarityLabel then return end
    local rarity = AnimalsConfig.GetRarity(entry.config.rarity)
    if entry.bubblesTotal > 1 then
        local filled = entry.bubblesTotal - entry.bubblesLeft
        entry.rarityLabel.Text = rarity.name .. "  " .. string.rep("●", filled) .. string.rep("○", entry.bubblesLeft)
    else
        entry.rarityLabel.Text = rarity.name
    end
end

-- ==================== EFEITOS ====================

-- Rajada curta de brilho num ponto (estouro da bolha)
local function burst(position, count, color)
    local holder = Instance.new("Part")
    holder.Anchored = true
    holder.CanCollide = false
    holder.CanQuery = false
    holder.CanTouch = false
    holder.Transparency = 1
    holder.Size = Vector3.one * 0.2
    holder.CFrame = CFrame.new(position)
    holder.Parent = folder
    local emitter = Instance.new("ParticleEmitter")
    emitter.Texture = SPARKLE_TEXTURE
    emitter.Rate = 0
    emitter.Lifetime = NumberRange.new(0.35, 0.6)
    emitter.Speed = NumberRange.new(6, 12)
    emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
    emitter.LightEmission = 0.7
    emitter.Color = ColorSequence.new(color or Color3.fromRGB(190, 240, 255))
    emitter.SpreadAngle = Vector2.new(180, 180)
    emitter.Drag = 4
    emitter.Parent = holder
    emitter:Emit(count)
    task.delay(0.8, function() holder:Destroy() end)
end

local function makeBubble(position, diameter)
    local part = Instance.new("Part")
    part.Name = "Bubble"
    part.Shape = Enum.PartType.Ball
    part.Size = Vector3.one * diameter
    part.Material = Enum.Material.ForceField
    part.Color = BUBBLE_COLOR
    part.Anchored = true
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.CastShadow = false
    part.CFrame = CFrame.new(position)
    part.Parent = folder
    return part
end

-- Estoura uma bolha (some num instante e solta brilho)
local function popBubble(part, count, color)
    if not part or not part.Parent then return end
    burst(part.Position, count or 10, color)
    local tween = TweenService:Create(part, TweenInfo.new(0.12), { Size = part.Size * 1.25, Transparency = 1 })
    tween:Play()
    task.delay(0.13, function() part:Destroy() end)
end

-- ==================== ANIMAÇÃO ====================

local function groundY(entry, x, z)
    -- Raio no terreno só quando andou um pouco (bicho parado não gasta raio)
    if entry.lastRay and math.abs(entry.lastRay.X - x) < 0.4 and math.abs(entry.lastRay.Z - z) < 0.4 then
        return entry.y
    end
    rayParams.FilterDescendantsInstances = { Workspace.Terrain }
    local hit = Workspace:Raycast(Vector3.new(x, entry.y + 30, z), Vector3.new(0, -80, 0), rayParams)
    if hit then
        entry.y = hit.Position.Y
    end
    entry.lastRay = Vector3.new(x, 0, z)
    return entry.y
end

local function trapSize(config, scale)
    return math.max(config.height, config.radius * 2) * 1.25 * (scale or 1)
end

-- Centro do bicho (onde a bolha mira e onde o servidor confere) numa hora do servidor
local function centerAt(entry, t)
    local position = AnimalMotion.PositionAt(entry.legs, t)
    return Vector3.new(position.X, entry.y, position.Z) + Vector3.new(0, entry.config.height * entry.scale / 2, 0)
end

local function updateAnimal(entry, t, dt)
    if entry.popped then return end
    AnimalMotion.Prune(entry.legs, t)
    local leg = AnimalMotion.LegAt(entry.legs, t)
    local position = AnimalMotion.LegPosition(leg, t)
    local y = groundY(entry, position.X, position.Z)

    local heading = AnimalMotion.Heading(leg)
    local moving = heading ~= nil and t < AnimalMotion.LegEnd(leg) and leg.state ~= "trapped"
    if moving then
        -- Vira suave para onde vai
        entry.heading = entry.heading and entry.heading:Lerp(heading, math.min(1, dt * 10)) or heading
    end
    local facing = entry.heading or Vector3.zAxis
    if facing.Magnitude < 1e-3 then facing = Vector3.zAxis end

    local hop, tilt = 0, 0
    if moving then
        local rate = leg.state == "flee" and 14 or 9
        entry.phase = (entry.phase or 0) + dt * rate
        hop = math.abs(math.sin(entry.phase)) * (leg.state == "flee" and 0.45 or 0.25) * math.min(entry.config.height * entry.scale / 2, 1.2)
        tilt = math.sin(entry.phase * 2) * 0.06
    end

    local base = Vector3.new(position.X, y + hop, position.Z)
    local cframe = CFrame.lookAt(base, base - facing) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(tilt, 0, 0)

    if leg.state == "trapped" then
        -- Preso: sobe dentro da bolha, girando devagar, e estoura no fim
        local elapsed = t - leg.t0
        if elapsed >= 0 then
            local alpha = math.clamp(elapsed / HUNT.trapTime, 0, 1)
            local rise = TRAP_RISE * (1 - (1 - alpha) ^ 2)
            cframe = CFrame.new(base + Vector3.new(0, rise, 0)) * CFrame.Angles(0, elapsed * 2, 0) * cframe.Rotation
            if not entry.trapBubble then
                entry.trapBubble = makeBubble(base + Vector3.new(0, entry.config.height * entry.scale / 2, 0), BLASTER.bubbleSize)
                TweenService:Create(entry.trapBubble, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = Vector3.one * trapSize(entry.config, entry.scale) }):Play()
            end
            local wobble = 1 + math.sin(elapsed * 9) * 0.04
            entry.trapBubble.CFrame = CFrame.new(base + Vector3.new(0, rise + entry.config.height * entry.scale / 2, 0))
            if entry.trapBubble.Size.X > BLASTER.bubbleSize then
                entry.trapBubble.Size = Vector3.one * trapSize(entry.config, entry.scale) * wobble
            end
            if elapsed >= HUNT.trapTime then
                AnimalView.PopCaptured(entry.id)
                return
            end
        end
    end

    entry.model:PivotTo(cframe)
end

local function updateBubble(bubble, now, dt)
    local entry = bubble.targetId and animals[bubble.targetId]
    if entry and bubble.hitAt and not entry.popped then
        -- O servidor disse que acerta: curva até o bicho e chega na hora prevista
        local target = centerAt(entry, bubble.hitAt)
        local remaining = bubble.hitAt - now
        if remaining <= 0 then
            bubble.part.CFrame = CFrame.new(target)
            return true
        end
        local position = bubble.part.Position
        bubble.part.CFrame = CFrame.new(position:Lerp(target, math.clamp(dt / remaining, 0, 1)))
        return false
    end
    -- Voando reto (ainda sem resposta, ou errou)
    bubble.traveled += BLASTER.bubbleSpeed * dt
    bubble.part.CFrame = CFrame.new(bubble.origin + bubble.direction * bubble.traveled)
    if bubble.traveled >= BLASTER.range or (bubble.missed and bubble.traveled >= bubble.missAt) then
        popBubble(bubble.part, 6)
        bubble.done = true
    end
    return false
end

local function arrive(bubble)
    local entry = animals[bubble.targetId]
    bubble.done = true
    if not entry then
        popBubble(bubble.part, 6)
        return
    end
    if bubble.result == "trap" then
        -- A bolha que prende é a do bicho (trapBubble); esta some
        bubble.part:Destroy()
    else
        -- Escapou: a bolha envolve um instante e estoura
        local part = bubble.part
        TweenService:Create(part, TweenInfo.new(0.15), { Size = Vector3.one * trapSize(entry.config, entry.scale) }):Play()
        task.delay(HIT_WRAP_TIME, function()
            popBubble(part, 8)
        end)
    end
end

local function render(dt)
    local t = serverNow()
    for _, entry in pairs(animals) do
        updateAnimal(entry, t, dt)
    end
    for shotId, bubble in pairs(bubbles) do
        if not bubble.part.Parent then
            bubbles[shotId] = nil
        elseif updateBubble(bubble, t, dt) then
            arrive(bubble)
            bubbles[shotId] = nil
        elseif bubble.done then
            bubbles[shotId] = nil
        end
    end
end

-- ==================== EVENTOS DO SERVIDOR ====================

local function clearAll()
    for _, entry in pairs(animals) do
        entry.model:Destroy()
        if entry.trapBubble then entry.trapBubble:Destroy() end
    end
    animals = {}
    for _, bubble in pairs(bubbles) do
        bubble.part:Destroy()
    end
    bubbles = {}
end

local function spawnAnimal(data)
    if animals[data.id] then animals[data.id].model:Destroy() end
    local config = AnimalsConfig.Animals[data.animalId]
    if not config then return end
    local model = buildModel(data.animalId, data.variantId, data.sizeId)
    local first = data.legs[1]
    local entry = {
        id = data.id, animalId = data.animalId, variantId = data.variantId, config = config,
        sizeId = data.sizeId, scale = AnimalsConfig.GetSize(data.sizeId).scale,
        model = model, legs = data.legs, y = first.from.Y,
        bubblesTotal = data.bubbles, bubblesLeft = data.bubbles,
    }
    entry.billboard = buildBillboard(config, entry)
    entry.billboard.Parent = model:FindFirstChildWhichIsA("BasePart")
    refreshBubblesLabel(entry)
    model.Parent = folder
    animals[data.id] = entry
    updateAnimal(entry, serverNow(), 0)
end

function AnimalView.Handle(kind, data)
    if not folder then return end
    if kind == "clear" then
        clearAll()
    elseif kind == "spawn" then
        spawnAnimal(data)
    elseif kind == "move" then
        local entry = animals[data.id]
        if entry then
            for i = #entry.legs, 1, -1 do
                if entry.legs[i].t0 >= data.leg.t0 then table.remove(entry.legs, i) end
            end
            table.insert(entry.legs, data.leg)
        end
    elseif kind == "remove" then
        local entry = animals[data.id]
        if entry and not entry.trapBubble then
            entry.model:Destroy()
            animals[data.id] = nil
        end
    elseif kind == "shot" then
        local bubble = data.shotId and bubbles[data.shotId]
        local entry = data.hit and animals[data.hit]
        if entry then
            entry.bubblesLeft = data.left or 0
            refreshBubblesLabel(entry)
            if data.leg then
                for i = #entry.legs, 1, -1 do
                    if entry.legs[i].t0 >= data.leg.t0 then table.remove(entry.legs, i) end
                end
                table.insert(entry.legs, data.leg)
            end
        end
        if bubble then
            if entry then
                bubble.targetId, bubble.hitAt, bubble.result = data.hit, data.at, data.result
            else
                bubble.missed = true
                bubble.missAt = math.min(BLASTER.range, bubble.traveled + 8)
            end
        end
    elseif kind == "capture" then
        -- O estouro normalmente já aconteceu (fim do tempo na bolha); garante a limpeza
        AnimalView.PopCaptured(data.id)
    end
end

-- ==================== API ====================

-- Modelo solto de um bicho (tela de captura, num ViewportFrame): mesmas peças, cores e tamanho
function AnimalView.BuildShowcase(animalId, variantId, sizeId)
    local model = buildModel(animalId, variantId, sizeId)
    return model
end

-- Estoura a bolha com o bicho dentro (brilho na cor da raridade) e some com ele
function AnimalView.PopCaptured(id)
    local entry = animals[id]
    if not entry or entry.popped then
        animals[id] = nil
        return
    end
    entry.popped = true
    local rarity = AnimalsConfig.GetRarity(entry.config.rarity)
    local center = entry.trapBubble and entry.trapBubble.Position or entry.model:GetPivot().Position
    if entry.trapBubble then
        popBubble(entry.trapBubble, 22, rarity.color)
    else
        burst(center, 22, rarity.color)
    end
    entry.model:Destroy()
    animals[id] = nil
    if onCaptureVisual then task.spawn(onCaptureVisual, entry) end
end

-- Lança a bolha visual (já, sem esperar o servidor). shotId casa com a resposta "shot"
function AnimalView.LaunchBubble(shotId, origin, direction)
    if not folder then return end
    bubbles[shotId] = {
        part = makeBubble(origin, BLASTER.bubbleSize), origin = origin, direction = direction.Unit,
        traveled = 0,
    }
end

-- Bichos vivos (para a mira assistida e o ícone do HUD): lista de { id, center, config, entry }
-- center = posição prevista na hora `t` (hora do servidor; padrão agora)
function AnimalView.GetAnimals(t)
    t = t or serverNow()
    local list = {}
    for id, entry in pairs(animals) do
        if not entry.popped then
            local leg = AnimalMotion.LegAt(entry.legs, t)
            if leg and leg.state ~= "trapped" then
                table.insert(list, { id = id, center = centerAt(entry, t), config = entry.config, entry = entry,
                    radius = entry.config.radius * entry.scale })
            end
        end
    end
    return list
end

-- Centro previsto de um bicho numa hora do servidor (mira com antecipação)
function AnimalView.PredictCenter(id, t)
    local entry = animals[id]
    return entry and centerAt(entry, t) or nil
end

function AnimalView.ServerNow()
    return serverNow()
end

function AnimalView.OnCaptureVisual(callback)
    onCaptureVisual = callback
end

function AnimalView.Start()
    AnimalView.Stop()
    folder = Instance.new("Folder")
    folder.Name = "MyAnimals"
    folder.Parent = Workspace
    renderConnection = RunService.RenderStepped:Connect(render)
end

function AnimalView.Stop()
    if renderConnection then
        renderConnection:Disconnect()
        renderConnection = nil
    end
    clearAll()
    if folder then
        folder:Destroy()
        folder = nil
    end
end

-- Contagem para medir desempenho (peças de bicho e bolhas agora)
function AnimalView.Stats()
    local count, parts = 0, 0
    for _, entry in pairs(animals) do
        count += 1
        parts += #entry.config.parts
    end
    return count, parts
end

return AnimalView
