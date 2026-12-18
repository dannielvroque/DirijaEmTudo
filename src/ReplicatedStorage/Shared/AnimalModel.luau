--[[
    AnimalModel.luau (ReplicatedStorage/Shared)
    Desenho de um bicho (AnimalsConfig): Model de até 4 MeshParts (corpo, patas A e B, cauda, orelhas
    ou asas), ancoradas, sem colisão, sem sombra e sem luz, nas cores da variante e escalado pelo tamanho
    (Pequeno a Colossal). Usado pelos bichos da estrada (AnimalView), pela tela de captura e pelo cercado
    das bases (BaseView). Só no cliente.

    - A malha sai da receita do AnimalsConfig (animal.mesh) pelo AnimalMesh e vira MeshPart com
      EditableMesh (sem upload), logo convertido em conteúdo fixo (CreateDataModelContentAsync) para
      não gastar a verba de EditableMesh do celular. Cada bicho+variante é feito uma vez (Preload) e
      depois só clonado: os clones dividem a mesma malha (memória de uma só).
    - Se EditableMesh falhar (no jogo publicado precisa de "Allow Mesh / Image APIs" ligado nas
      configurações da experiência), cai no desenho antigo de peças (animal.parts) e o jogo segue igual.
    - O WorldPivot fica no chão, no meio do bicho; a frente é o +Z do modelo (o AnimalView vira o modelo).
    - Pose(): patas balançando (trote ou pulo), cauda abanando, orelhas e asas mexendo. Só move as
      até 4 peças com BulkMoveTo (barato); quem chama decide se o bicho está perto da câmera.
]]

local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AnimalsConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("AnimalsConfig"))
local AnimalMesh = require(script.Parent:WaitForChild("AnimalMesh"))

local AnimalModel = {}

local SPARKLE_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local EYE_COLOR = Color3.fromRGB(22, 22, 28)
local PART_NAMES = {
    body = "Body", eyes = "Eyes", glow = "Glow", jaw = "Jaw", legsA = "LegsA", legsB = "LegsB", tail = "Tail",
    tailGlow = "TailGlow", ears = "Ears", wingL = "WingL", wingR = "WingR",
}
local GROUP_ORDER = { "body", "eyes", "glow", "jaw", "legsA", "legsB", "tail", "tailGlow", "ears", "wingL", "wingR" }
local GROWL_EVERY = { 4, 9 }  -- segundos entre rosnados (sozinho)
local GROWL_TIME = 0.95       -- duração do rosnado (abre a boca, tranco para a frente, treme)
local BLINK_TIME = 0.12    -- segundos de olho fechado
local BLINK_EVERY = { 2.5, 5.5 }
local LABEL_MARGIN = 0.3   -- o ponto da etiqueta fica um pouco acima do topo do bicho

local templates = {}       -- animalId -> variantId -> Model (malha pronta, tamanho Normal)
local meshMode = nil       -- nil = ainda não tentou; true = malhas; false = peças antigas
local preloading = false
local stats = { meshes = 0, triangles = {}, buildTime = 0, variantsTime = 0 }
local variantsReady = Instance.new("BindableEvent")

-- ==================== MALHA (EditableMesh) ====================

local function setupPart(part: BasePart)
    part.Anchored = true
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.CastShadow = false
    part.Massless = true
end

-- Faz o MeshPart de um grupo da receita (cores já da variante)
local function buildGroupPart(animal, variant, group, minV: Vector3, maxV: Vector3, glow: boolean): MeshPart
    local editable = AssetService:CreateEditableMesh({})
    local low = Vector3.one * math.huge
    local high = -Vector3.one * math.huge
    for _, position in ipairs(group.positions) do
        low = low:Min(position)
        high = high:Max(position)
    end
    local center = (low + high) / 2
    local vertexIds, normalIds, colorIds = {}, {}, {}
    for i, position in ipairs(group.positions) do
        local normal = group.normals[i]
        vertexIds[i] = editable:AddVertex(position - center)
        normalIds[i] = editable:AddNormal(normal)
        colorIds[i] = editable:AddColor(AnimalMesh.VertexColor(animal, variant, group.keys[i], position, normal, minV, maxV), 1)
    end
    local tris = group.tris
    for t = 1, #tris, 3 do
        local a, b, c = tris[t], tris[t + 1], tris[t + 2]
        local face = editable:AddTriangle(vertexIds[a], vertexIds[b], vertexIds[c])
        editable:SetFaceNormals(face, { normalIds[a], normalIds[b], normalIds[c] })
        editable:SetFaceColors(face, { colorIds[a], colorIds[b], colorIds[c] })
    end
    -- Malha pronta vira conteúdo fixo (opaco) e o EditableMesh é solto: no celular a verba de memória
    -- de EditableMesh é pequena (no Studio cabem só ~8 de uma vez); o conteúdo fixo não conta nela
    local content = Content.fromObject(editable)
    local result, fixed = AssetService:CreateDataModelContentAsync(content)
    if result == Enum.CreateContentResult.Success then
        content = fixed
    end
    local part = AssetService:CreateMeshPartAsync(content, {
        CollisionFidelity = Enum.CollisionFidelity.Box,
    })
    if result == Enum.CreateContentResult.Success then
        editable:Destroy()
    end
    setupPart(part)
    -- Dourado: material Metal (brilho de metal sem lavar a cor; Reflectance deixa a malha acinzentada)
    -- Partes que brilham (Neon, sem luz de verdade): cristais, olhos, vaga-lumes
    part.Material = glow and Enum.Material.Neon or (variant.meshMaterial or Enum.Material.SmoothPlastic)
    part.Color = Color3.new(1, 1, 1)
    part.Reflectance = 0
    part.CFrame = CFrame.new(center)
    stats.meshes += 1
    return part
end

local function buildTemplate(animalId: string, variant)
    local animal = AnimalsConfig.Animals[animalId]
    local groups, minV, maxV = AnimalMesh.Generate(animal.mesh)
    local model = Instance.new("Model")
    model.Name = animal.name
    local triangles = 0
    for _, groupName in ipairs(GROUP_ORDER) do
        local group = groups[groupName]
        if group then
            local glow = groupName == "glow" or groupName == "tailGlow" or (groupName == "eyes" and animal.mesh.glowEyes ~= false)
            local part = buildGroupPart(animal, variant, group, minV, maxV, glow)
            part.Name = PART_NAMES[groupName]
            part.Parent = model
            triangles += #group.tris / 3
            if groupName == "body" then
                model.PrimaryPart = part
                local top = Instance.new("Attachment")
                top.Name = "LabelPoint"
                top.WorldPosition = Vector3.new(0, maxV.Y + LABEL_MARGIN, (minV.Z + maxV.Z) / 2)
                top.Parent = part
            end
        end
    end
    -- Pivô no chão, no meio do bicho
    model.WorldPivot = CFrame.new()
    stats.triangles[animalId] = triangles
    return model
end

local function buildVariant(variant)
    for _, animalId in ipairs(AnimalsConfig.Order) do
        local animal = AnimalsConfig.Animals[animalId]
        if animal.mesh then
            templates[animalId] = templates[animalId] or {}
            templates[animalId][variant.id] = buildTemplate(animalId, variant)
            task.wait() -- um bicho por quadro: não trava a tela
        end
    end
end

-- Monta (uma vez) as malhas de todos os bichos. As do Normal ficam prontas antes de voltar (~1 s, uma
-- vez por sessão); Dourado e Arco-íris continuam em segundo plano e avisam por VariantsReady.
-- Se falhar, fica no desenho antigo de peças.
function AnimalModel.Preload()
    if meshMode ~= nil or preloading then
        while preloading do task.wait() end
        return meshMode
    end
    -- Teste de desempenho (Studio): atributo DebugAnimalParts no Workspace = desenho antigo de peças
    if Workspace:GetAttribute("DebugAnimalParts") then
        meshMode = false
        return meshMode
    end
    preloading = true
    local started = os.clock()
    local ok, err = pcall(buildVariant, AnimalsConfig.Variants[1])
    stats.buildTime = os.clock() - started
    if not ok then
        warn("[AnimalModel] malhas indisponíveis, usando peças: " .. tostring(err))
        for _, byVariant in pairs(templates) do
            for _, model in pairs(byVariant) do model:Destroy() end
        end
        templates = {}
    end
    meshMode = ok
    preloading = false
    if ok then
        task.spawn(function()
            local okRest, errRest = pcall(function()
                for index = 2, #AnimalsConfig.Variants do
                    buildVariant(AnimalsConfig.Variants[index])
                end
            end)
            stats.variantsTime = os.clock() - started
            if not okRest then
                warn("[AnimalModel] variantes sem malha, usando peças: " .. tostring(errRest))
            end
            variantsReady:Fire()
        end)
    end
    return meshMode
end

-- Sinal: malhas do Dourado e do Arco-íris prontas (quem já desenhou com peças pode refazer)
AnimalModel.VariantsReady = variantsReady.Event

-- ==================== PEÇAS ANTIGAS (reserva) ====================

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

local function buildLegacy(animal, variant)
    local model = Instance.new("Model")
    model.Name = animal.name
    local top = 0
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
                local mesh = Instance.new("SpecialMesh")
                mesh.MeshType = Enum.MeshType.Sphere
                mesh.Parent = part
            end
        end
        part.Size = size
        part.Color = partColor(animal, variant, key, index, #animal.parts)
        part.Material = Enum.Material.SmoothPlastic
        part.Reflectance = (key ~= "eye" and variant.reflectance) or 0
        setupPart(part)
        local cframe = CFrame.new(offset)
        if rotation then
            cframe *= CFrame.Angles(math.rad(rotation.X), math.rad(rotation.Y), math.rad(rotation.Z))
        end
        part.CFrame = cframe
        part.Name = index == 1 and "Body" or "Piece"
        part.Parent = model
        top = math.max(top, offset.Y + size.Y / 2)
        if index == 1 then model.PrimaryPart = part end
    end
    local point = Instance.new("Attachment")
    point.Name = "LabelPoint"
    point.WorldPosition = Vector3.new(0, top + LABEL_MARGIN, 0)
    point.Parent = model.PrimaryPart
    model.WorldPivot = CFrame.new()
    return model
end

-- ==================== MONTAR ====================

-- Devolve o Model, a lista de peças (a primeira é o corpo) e o "rig" para Pose().
-- extraScale: escala a mais (o cercado das bases mostra os bichos maiores)
function AnimalModel.Build(animalId, variantId, sizeId, extraScale)
    local animal = AnimalsConfig.Animals[animalId]
    local variant = AnimalsConfig.GetVariant(variantId) or AnimalsConfig.Variants[1]
    local template = templates[animalId] and templates[animalId][variant.id]
    local model
    if meshMode and template then
        model = template:Clone()
    else
        model = buildLegacy(animal, variant)
    end
    local body = model.PrimaryPart
    -- Pivô no chão também depois de mover só as peças (GetPivot segue o corpo)
    model.PrimaryPart = body
    body.PivotOffset = body.CFrame:Inverse()

    local scale = AnimalsConfig.GetSize(sizeId).scale * (extraScale or 1)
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
        emitter.Parent = body
    end

    -- Rig: posição de descanso de cada peça em relação ao pivô (já na escala final)
    local recipe = animal.mesh or {}
    local pivot = model:GetPivot()
    local parts, rest, kinds = {}, {}, {}
    table.insert(parts, body)
    for _, child in ipairs(model:GetChildren()) do
        if child:IsA("BasePart") and child ~= body then
            table.insert(parts, child)
        end
    end
    for i, part in ipairs(parts) do
        rest[i] = pivot:ToObjectSpace(part.CFrame)
        kinds[i] = part.Name
    end
    local rig = {
        model = model, parts = parts, rest = rest, kinds = kinds, scale = scale,
        legacy = not (meshMode and template), recipe = recipe,
        phase = math.random() * 6, move = 0, clock = math.random() * 10, cframes = table.create(#parts),
        labelPoint = body:FindFirstChild("LabelPoint"),
        eyes = model:FindFirstChild("Eyes"), nextBlink = math.random() * 3, blinking = false,
        nextGrowl = 1 + math.random() * GROWL_EVERY[2], growlAt = -10,
        glows = {},
    }
    if rig.eyes then rig.eyesSize = rig.eyes.Size end
    -- Partes que brilham pulsam (cor do Neon multiplicada de 70% a 100%)
    for _, part in ipairs(parts) do
        if part.Material == Enum.Material.Neon then table.insert(rig.glows, part) end
    end
    return model, parts, rig
end

-- ==================== MOVIMENTO ====================

local function around(pivot: Vector3, rotation: CFrame): CFrame
    return CFrame.new(pivot) * rotation * CFrame.new(-pivot)
end

-- Põe o bicho em `root` (pivô no chão, já virado) e mexe patas, cauda, orelhas e asas.
-- moving: andando agora; fast: fugindo (passo mais rápido)
function AnimalModel.Pose(rig, root: CFrame, dt: number, moving: boolean, fast: boolean?)
    if rig.legacy then
        rig.model:PivotTo(root)
        return
    end
    local recipe = rig.recipe
    local scale = rig.scale
    rig.clock += dt
    rig.move += ((moving and 1 or 0) - rig.move) * math.min(1, dt * 8)
    if moving then
        rig.phase += dt * (fast and 15 or 9) * (recipe.stepRate or 1)
    end
    local move = rig.move
    local phase, clock = rig.phase, rig.clock
    local stride = (recipe.stride or 0.3) * scale * move
    local lift = (recipe.lift or 0.12) * scale * move
    local pivots = recipe.pivots or {}
    local cframes = rig.cframes
    -- Corpo inteiro: flutuar (sobe e desce), balançar (de um lado para o outro) e respirar
    local float = (recipe.float or 0) * scale
    local sway = (recipe.sway or 0) * (0.5 + move)
    local bob = math.sin(clock * (recipe.floatRate or 2.2)) * float + float
    -- Rosnado: de tempos em tempos (e quando foge, AnimalModel.Growl) abre a boca, dá um tranco e treme
    if clock >= rig.nextGrowl then
        rig.growlAt = clock
        rig.nextGrowl = clock + GROWL_EVERY[1] + math.random() * (GROWL_EVERY[2] - GROWL_EVERY[1])
    end
    local g = clock - rig.growlAt
    local growl = 0
    if g >= 0 and g < GROWL_TIME then
        growl = g < 0.12 and g / 0.12 or (g > GROWL_TIME - 0.2 and (GROWL_TIME - g) / 0.2 or 1)
    end
    local breath = math.sin(clock * 2.4) -- respiração pesada
    local lunge = growl * 0.14 * scale
    local shake = math.sin(clock * 55) * 0.035 * growl
    root = root * CFrame.new(0, bob + (breath * 0.5 + 0.5) * 0.025 * scale, lunge)
        * CFrame.Angles(breath * 0.02 + growl * 0.08, shake, math.sin(clock * 2.6 + phase * 0.5) * sway + shake)
    -- Brilho pulsando (mais forte no rosnado)
    if #rig.glows > 0 then
        local level = math.clamp(0.78 + 0.22 * math.sin(clock * 3.2) + growl * 0.3, 0, 1)
        local color = Color3.new(level, level, level)
        for _, part in ipairs(rig.glows) do part.Color = color end
    end
    -- Piscar: olhos achatados por um instante
    if rig.eyes and rig.eyesSize then
        if not rig.blinking and clock >= rig.nextBlink then
            rig.blinking = true
            rig.eyes.Size = rig.eyesSize * Vector3.new(1, 0.15, 1)
        elseif rig.blinking and clock >= rig.nextBlink + BLINK_TIME then
            rig.blinking = false
            rig.eyes.Size = rig.eyesSize
            rig.nextBlink = clock + BLINK_EVERY[1] + math.random() * (BLINK_EVERY[2] - BLINK_EVERY[1])
        end
    end
    for i, part in ipairs(rig.parts) do
        local kind = rig.kinds[i]
        local offset = CFrame.identity
        if kind == "LegsA" or kind == "LegsB" then
            local s = math.sin(phase)
            local c = math.cos(phase)
            if kind == "LegsB" then s, c = -s, -c end
            offset = CFrame.new(0, math.max(c, 0) * lift, s * stride)
        elseif kind == "Jaw" then
            local p = (pivots.jaw or Vector3.zero) * scale
            local open = (recipe.jawOpen or 0.12) * (0.7 + 0.3 * breath) + (recipe.jawGrowl or 0.5) * growl
            offset = around(p, CFrame.Angles(open, 0, 0))
        elseif kind == "Tail" or kind == "TailGlow" then
            local p = (pivots.tail or Vector3.zero) * scale
            local speed = (fast and 16 or 6) * (recipe.tailRate or 1)
            local amp = (recipe.tailAmp or 0.25) * (0.6 + 0.8 * move)
            if recipe.tailAxis == "pitch" then
                offset = around(p, CFrame.Angles(-math.abs(math.sin(clock * speed)) * amp, 0, 0))
            else
                offset = around(p, CFrame.Angles(0, math.sin(clock * speed) * amp, 0))
            end
        elseif kind == "Ears" then
            local p = (pivots.ears or Vector3.zero) * scale
            local twitch = math.sin(clock * 1.7) ^ 16 * 0.35 + math.sin(phase) * 0.06 * move
            offset = around(p, CFrame.Angles(-twitch, 0, 0))
        elseif kind == "WingL" or kind == "WingR" then
            local p = (kind == "WingL" and pivots.wingL or pivots.wingR or Vector3.zero) * scale
            local flap = fast and (0.35 + 0.45 * math.abs(math.sin(clock * 20))) or (0.06 * move * math.abs(math.sin(phase)))
            if kind == "WingR" then flap = -flap end
            offset = around(p, CFrame.Angles(0, 0, flap))
        end
        cframes[i] = root * offset * rig.rest[i]
    end
    Workspace:BulkMoveTo(rig.parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Rosna agora (ex.: o jogador chegou perto e o monstro bufa antes de fugir)
function AnimalModel.Growl(rig)
    if rig and not rig.legacy and rig.clock - rig.growlAt > GROWL_TIME then
        rig.growlAt = rig.clock
    end
end

-- Quanto o corpo pula ao andar (o coelho pula todo; quem tem patas mexendo pula pouco)
function AnimalModel.HopFactor(animalId: string): number
    local animal = AnimalsConfig.Animals[animalId]
    if not meshMode or not animal or not animal.mesh then return 1 end
    return animal.mesh.hop or 0.35
end

function AnimalModel.UsingMeshes(): boolean
    return meshMode == true
end

-- Números para medir desempenho: malhas feitas, triângulos por bicho e tempo de montagem
function AnimalModel.Stats()
    return stats
end

return AnimalModel
