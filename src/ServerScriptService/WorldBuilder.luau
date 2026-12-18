--[[
    WorldBuilder.luau (ServerScriptService)
    Monta o mundo uma vez, quando o servidor inicia:
    - Iluminação (dia ensolarado, cores saturadas)
    - Garagem (oficina com elevador onde o carro fica em exibição)
    - Pista: estrada de terra, cercas, arcos neon nos checkpoints, cenário e obstáculos
    - Terreno: cores da estrada e da grama (paleta do bioma) e colinas/montanhas até o horizonte

    Tudo vem do TrackLayout (que lê o BiomesConfig). Só peças e terreno do Roblox.
    Terrain não é salvo no lugar, então é refeito a cada servidor.
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local BiomesConfig = require(Config:WaitForChild("BiomesConfig"))
local GarageConfig = require(Config:WaitForChild("GarageConfig"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TrackLayout = require(Shared:WaitForChild("TrackLayout"))

local WorldBuilder = {}

local C = {
    Wood = Color3.fromRGB(150, 98, 52),
    WoodDark = Color3.fromRGB(105, 66, 34),
    Leaf = { Color3.fromRGB(70, 175, 55), Color3.fromRGB(95, 200, 60), Color3.fromRGB(55, 150, 50) },
    Rock = Color3.fromRGB(135, 138, 148),
    Neon = Color3.fromRGB(60, 230, 255),
    Yellow = Color3.fromRGB(255, 200, 30),
    Dark = Color3.fromRGB(40, 42, 50),
    White = Color3.fromRGB(245, 245, 250),
    Red = Color3.fromRGB(225, 50, 45),
    SignGreen = Color3.fromRGB(30, 110, 60),
    Water = Color3.fromRGB(80, 150, 220),
}

local VERTICAL = CFrame.Angles(0, 0, math.rad(90))

-- ==================== PRIMITIVAS ====================

local function part(parent, name, size, cframe, color, material, props)
    local p = Instance.new(props and props.class or "Part")
    p.Name = name
    p.Size = size
    p.CFrame = cframe
    p.Color = color
    p.Material = material or Enum.Material.SmoothPlastic
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Anchored = true
    p.CanCollide = props and props.collide or false
    p.CanTouch = false
    p.CanQuery = props and props.query or false
    p.CastShadow = not (props and props.noShadow)
    if props and props.shape then
        p.Shape = props.shape
    end
    p.Parent = parent
    return p
end

local function folder(parent, name)
    local f = parent:FindFirstChild(name)
    if f then f:Destroy() end
    f = Instance.new("Folder")
    f.Name = name
    f.Parent = parent
    return f
end

-- Texto cartoon numa face de uma peça
local function surfaceText(target, face, lines, color)
    local gui = Instance.new("SurfaceGui")
    gui.Face = face
    gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    gui.PixelsPerStud = 30
    gui.LightInfluence = 0
    gui.Parent = target

    local layout = Instance.new("UIListLayout")
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.Parent = gui

    for _, line in ipairs(lines) do
        local label = Instance.new("TextLabel")
        label.BackgroundTransparency = 1
        label.Size = UDim2.new(1, -20, line.height or 0.4, 0)
        label.Text = line.text
        label.TextScaled = true
        label.Font = Enum.Font.FredokaOne
        label.TextColor3 = line.color or color or C.White
        label.TextXAlignment = line.align or Enum.TextXAlignment.Center
        label.Parent = gui
        local stroke = Instance.new("UIStroke")
        stroke.Thickness = 3
        stroke.Parent = label
    end
    return gui
end

-- ==================== ILUMINAÇÃO ====================

local function buildLighting()
    -- LightingStyle = Realistic e PrioritizeLightingQuality ficam no default.project.json:
    -- scripts do jogo não têm permissão para mudar essas duas (só plugin/Studio).
    Lighting.ShadowSoftness = 0.3
    Lighting.ClockTime = 14.75 -- sol um pouco inclinado: sombras visíveis nas cercas e no jipe
    -- Sombra mais escura que o sol (contraste) e um pouco de brilho na pintura dos carros
    Lighting.Brightness = 3
    Lighting.Ambient = Color3.fromRGB(95, 100, 115)
    Lighting.OutdoorAmbient = Color3.fromRGB(140, 145, 160)
    Lighting.EnvironmentDiffuseScale = 1
    Lighting.EnvironmentSpecularScale = 0.8
    Lighting.GlobalShadows = true

    -- Efeitos que vieram do arquivo do lugar duplicam os nossos (bloom em dobro estoura o neon)
    for _, child in ipairs(Lighting:GetChildren()) do
        if child:IsA("PostEffect") and not child.Name:match("^Game") then
            child:Destroy()
        end
    end

    local function effect(className, name)
        local existing = Lighting:FindFirstChild(name)
        if existing then existing:Destroy() end
        local instance = Instance.new(className)
        instance.Name = name
        instance.Parent = Lighting
        return instance
    end

    local atmosphere = effect("Atmosphere", "GameAtmosphere")
    -- Névoa leve no horizonte: dá profundidade e suaviza o fim do mapa
    atmosphere.Density = 0.32
    atmosphere.Offset = 0.2
    atmosphere.Color = Color3.fromRGB(205, 225, 245)
    atmosphere.Decay = Color3.fromRGB(120, 160, 205)
    atmosphere.Glare = 0.25
    atmosphere.Haze = 1.6

    local color = effect("ColorCorrectionEffect", "GameColor")
    color.Saturation = 0.22
    color.Contrast = 0.12
    color.Brightness = 0.02
    color.TintColor = Color3.fromRGB(255, 248, 235) -- sol levemente quente

    local bloom = effect("BloomEffect", "GameBloom")
    -- Bloom contido: só o neon mais forte brilha, sem estourar a imagem
    bloom.Intensity = 0.35
    bloom.Size = 20
    bloom.Threshold = 1.9

    local rays = effect("SunRaysEffect", "GameSunRays")
    rays.Intensity = 0.08
    rays.Spread = 0.5

    if not Lighting:FindFirstChildOfClass("Sky") then
        Instance.new("Sky").Parent = Lighting
    end
end

-- ==================== GARAGEM ====================

local function buildGarage()
    local root = folder(Workspace, "GarageRoom")
    local floorY = 1
    local center = GarageConfig.displayPosition
    local wallHeight, halfWidth, backZ, frontZ = 16, 20, -24, 24
    local wallColor = Color3.fromRGB(70, 78, 98)

    -- Paredes, teto e portão aberto na frente
    part(root, "BackWall", Vector3.new(halfWidth * 2, wallHeight, 1), CFrame.new(0, floorY + wallHeight / 2, backZ), wallColor, nil, { collide = true })
    for _, side in ipairs({ -1, 1 }) do
        part(root, "SideWall", Vector3.new(1, wallHeight, frontZ - backZ), CFrame.new(side * halfWidth, floorY + wallHeight / 2, 0), wallColor, nil, { collide = true })
        part(root, "WallStripe", Vector3.new(1.1, 1, frontZ - backZ), CFrame.new(side * halfWidth, floorY + 3, 0), C.Yellow)
    end
    part(root, "BackStripe", Vector3.new(halfWidth * 2, 1, 1.1), CFrame.new(0, floorY + 3, backZ), C.Yellow)
    part(root, "Ceiling", Vector3.new(halfWidth * 2, 1, frontZ - backZ), CFrame.new(0, floorY + wallHeight, 0), Color3.fromRGB(50, 55, 70))
    part(root, "DoorFrame", Vector3.new(halfWidth * 2, 3, 1), CFrame.new(0, floorY + wallHeight - 1.5, frontZ), C.Dark)

    -- Luminárias no teto
    for _, x in ipairs({ -8, 0, 8 }) do
        for _, z in ipairs({ -12, 0, 12 }) do
            local lamp = part(root, "Lamp", Vector3.new(4, 0.3, 1), CFrame.new(x, floorY + wallHeight - 0.65, z), C.White, Enum.Material.Neon, { noShadow = true })
            local light = Instance.new("PointLight")
            light.Brightness = 1.2
            light.Range = 22
            light.Color = Color3.fromRGB(255, 248, 235)
            light.Parent = lamp
        end
    end

    -- Elevador: base metálica com faixas amarelas e pretas
    local liftSize = Vector3.new(12, 0.6, 16)
    part(root, "Lift", liftSize, CFrame.new(center.X, floorY + 0.3, center.Z), Color3.fromRGB(90, 95, 110), Enum.Material.DiamondPlate, { collide = true })
    for i = 0, 15 do
        local stripeColor = i % 2 == 0 and C.Yellow or C.Dark
        local z = center.Z - liftSize.Z / 2 + 0.5 + i
        for _, side in ipairs({ -1, 1 }) do
            part(root, "LiftStripe", Vector3.new(0.8, 0.62, 1), CFrame.new(center.X + side * (liftSize.X / 2 - 0.4), floorY + 0.31, z), stripeColor)
        end
    end
    for _, side in ipairs({ -1, 1 }) do
        part(root, "LiftPost", Vector3.new(1, 9, 1), CFrame.new(center.X + side * 7.5, floorY + 4.5, center.Z), C.Yellow, nil, { collide = true })
    end

    -- Oficina: armários, bancada, pilha de pneus e tambores
    for i = 0, 3 do
        local x = -15 + i * 3.2
        part(root, "Cabinet", Vector3.new(3, 5, 2), CFrame.new(x, floorY + 2.5, backZ + 1.6), C.Red, nil, { collide = true })
        for d = 0, 2 do
            part(root, "Drawer", Vector3.new(2.6, 0.08, 0.1), CFrame.new(x, floorY + 1.2 + d * 1.4, backZ + 2.62), C.Dark)
        end
    end
    part(root, "Workbench", Vector3.new(8, 0.5, 3), CFrame.new(10, floorY + 3, backZ + 2), C.Wood, Enum.Material.WoodPlanks, { collide = true })
    for i = 0, 4 do
        part(root, "TireStack", Vector3.new(1.1, 2.6, 2.6), CFrame.new(16, floorY + 0.6 + i * 1.1, -14) * VERTICAL, Color3.fromRGB(30, 30, 34), nil, { shape = Enum.PartType.Cylinder, collide = true })
    end
    for _, z in ipairs({ -8, -5 }) do
        part(root, "Barrel", Vector3.new(3, 2, 2), CFrame.new(-16.5, floorY + 1.5, z) * VERTICAL, Color3.fromRGB(40, 110, 220), nil, { shape = Enum.PartType.Cylinder, collide = true })
    end

    local sign = part(root, "GarageSign", Vector3.new(16, 3, 0.5), CFrame.new(0, floorY + 10, backZ + 0.8), C.Dark)
    surfaceText(sign, Enum.NormalId.Front, { { text = "GARAGEM", height = 0.9, color = C.Yellow } })
end

-- ==================== TERRENO ====================
-- A pista é uma faixa plana (estrada + grama dos lados) com uma camada de voxels: célula de y = -4 a 0,
-- que o Roblox desenha com a superfície em y ≈ 2. Fora dela, colinas e montanhas até o horizonte.
-- As cores vêm de slots de material de terreno personalizados (Terrain:SetMaterialSlot): os métodos
-- Fill não pintam slots, então a pintura lê e reescreve SolidMaterialIndex/SolidOccupancy por região.

local VOXEL = 4
-- Faixa plana da pista (alinhada à grade de voxels): x de -52 a 52, z da estrada de trás até depois do fim
local STRIP_HALF = 52
-- Até onde o terreno vai (horizonte)
local WORLD_HALF_X = 452
local WORLD_MIN_Z = 272          -- antes disso fica a garagem (Baseplate vai até z = 256)
local WORLD_EXTRA_Z = 280        -- além do fim da faixa
local CHUNK = 64                 -- tamanho de cada bloco escrito de uma vez (em studs)

local terrainSlots = {}          -- chave "material|cor" -> índice do slot

-- Índice do slot padrão de um material (slots 2 a 22)
local function defaultSlot(material)
    local terrain = Workspace.Terrain
    for index = 2, 22 do
        local base, variant = terrain:GetMaterialSlot(index)
        if base == material and (variant == nil or variant == "") then
            return index
        end
    end
    return nil
end

-- Slot de uma entrada da paleta ({ material, color }); cria na primeira vez
local function materialSlot(spec, fallbackMaterial)
    if not spec then
        return defaultSlot(fallbackMaterial or Enum.Material.Grass)
    end
    local key = spec.material.Name .. "|" .. spec.color:ToHex()
    if terrainSlots[key] then
        return terrainSlots[key]
    end
    local terrain = Workspace.Terrain
    for index = 23, 63 do
        if terrain:GetMaterialSlot(index) == nil then
            terrain:SetMaterialSlot(index, spec.material, spec.variant or "", spec.color)
            terrainSlots[key] = index
            return index
        end
    end
    warn("[WorldBuilder] Sem slots de material de terreno livres; usando o material padrão")
    return defaultSlot(spec.material)
end

-- Cor de reserva: sem o Expanded Terrain ativo, o Roblox desenha um slot personalizado como o material
-- base com a cor global desse material (testado no Studio em 2026-12-18: o slot com cor própria saiu
-- com a cor do SetMaterialColor). A primeira entrada de cada material base, nesta ordem, define a cor.
local PALETTE_ORDER = { "road", "mud", "grass", "grassDark", "rock", "pebbles", "roadDark", "cliff", "ruts", "edge" }
local coloredBases = {}

local function applyFallbackColors(palette)
    local terrain = Workspace.Terrain
    for _, key in ipairs(PALETTE_ORDER) do
        local spec = palette[key]
        if spec and not coloredBases[spec.material] then
            coloredBases[spec.material] = true
            terrain:SetMaterialColor(spec.material, spec.color)
        end
    end
end

-- Índices de todos os materiais da paleta de um bioma (sem paleta = materiais padrão do bioma)
local function resolvePalette(biomeTerrain)
    local palette = biomeTerrain.palette or {}
    applyFallbackColors(palette)
    local road = biomeTerrain.roadMaterial or biomeTerrain.material or Enum.Material.Ground
    local side = biomeTerrain.sideMaterial or biomeTerrain.material or Enum.Material.Grass
    local ids = {}
    ids.road = materialSlot(palette.road, road)
    ids.roadDark = palette.roadDark and materialSlot(palette.roadDark) or ids.road
    ids.ruts = palette.ruts and materialSlot(palette.ruts) or ids.roadDark
    ids.pebbles = palette.pebbles and materialSlot(palette.pebbles) or ids.road
    ids.grass = materialSlot(palette.grass, side)
    ids.grassDark = palette.grassDark and materialSlot(palette.grassDark) or ids.grass
    ids.edge = palette.edge and materialSlot(palette.edge) or ids.grass
    ids.cliff = palette.cliff and materialSlot(palette.cliff) or ids.grassDark
    ids.rock = materialSlot(palette.rock, Enum.Material.Rock)
    ids.mud = materialSlot(palette.mud, Enum.Material.Mud)
    return ids
end

local function smooth(t)
    t = math.clamp(t, 0, 1)
    return t * t * (3 - 2 * t)
end

-- Material de uma célula da faixa plana pela distância ao meio da estrada.
-- Estrada: terra com trechos escuros, marcas de pneu e cascalho; bordas: terra misturada com grama.
local function stripMaterial(ids, cx, cz, seed)
    local ax = math.abs(cx)
    if ax <= 10 then
        if ax == 6 and math.noise(cz / 30, cx / 7, seed) > 0.02 then
            return ids.ruts
        elseif math.noise(cx / 9.3, cz / 9.3, seed + 3.1) > 0.4 then
            return ids.pebbles
        elseif math.noise(cx / 41, cz / 41, seed + 1.7) > 0.34 then
            return ids.roadDark
        end
        return ids.road
    elseif ax <= 14 then
        -- Célula da cerca: quase toda terra, com tufos de grama
        return math.noise(cx / 6, cz / 13, seed + 5.3) > 0.28 and ids.grass or ids.edge
    elseif ax <= 18 then
        return math.noise(cx / 6, cz / 11, seed + 7.9) > 0.12 and ids.edge or ids.grass
    end
    return math.noise(cx / 47, cz / 47, seed + 9.4) > 0.12 and ids.grassDark or ids.grass
end

-- Repinta a camada da faixa plana entre startZ e endZ (a estrada continua na mesma altura)
local function paintStrip(startZ, endZ, ids, seed)
    local terrain = Workspace.Terrain
    local region = Region3.new(Vector3.new(-STRIP_HALF, -VOXEL, startZ), Vector3.new(STRIP_HALF, 0, endZ)):ExpandToGrid(VOXEL)
    local voxels = terrain:ReadVoxelChannels(region, VOXEL, { "SolidMaterialIndex", "SolidOccupancy" })
    local size = voxels.Size
    local min = region.CFrame.Position - region.Size / 2
    for xi = 1, size.X do
        local cx = min.X + (xi - 0.5) * VOXEL
        for zi = 1, size.Z do
            local cz = min.Z + (zi - 0.5) * VOXEL
            local index = stripMaterial(ids, cx, cz, seed)
            for yi = 1, size.Y do
                if voxels.SolidOccupancy[xi][yi][zi] > 0 then
                    voxels.SolidMaterialIndex[xi][yi][zi] = index
                    -- A célula da cerca fica meio cheia (dois FillBlock dividem a mesma célula) e afundava 1 stud
                    voxels.SolidOccupancy[xi][yi][zi] = 1
                end
            end
        end
    end
    terrain:WriteVoxelChannels(region, VOXEL, { SolidMaterialIndex = voxels.SolidMaterialIndex, SolidOccupancy = voxels.SolidOccupancy })
end

-- Altura do terreno fora da faixa (0 = nível da pista). stripMinZ/stripMaxZ = limites da faixa.
local function hillHeight(x, z, hills, stripMinZ, stripMaxZ, seed)
    local dx = math.max(-STRIP_HALF - x, 0, x - STRIP_HALF)
    local dz = math.max(stripMinZ - z, 0, z - stripMaxZ)
    local e = math.sqrt(dx * dx + dz * dz)
    if e <= 0 then
        return 0
    end
    local ramp = smooth(e / 60) * 4
    local hill = smooth((e - 8) / 90) * hills.height * (0.55 + 0.6 * math.noise(x / 90, z / 90, seed + 0.31))
    local mountain = smooth((e - 140) / 200) * hills.mountainHeight * (0.65 + 0.5 * math.noise(x / 230, z / 230, seed + 0.77))
    local detail = smooth(e / 40) * 2.5 * math.noise(x / 28, z / 28, seed + 0.53)
    return math.max(0, ramp + hill + mountain + detail)
end

-- Escreve um bloco de colinas (x0..x1, z0..z1 alinhados à grade). Altura h vira ocupação por célula.
local function writeHillChunk(x0, x1, z0, z1, heightAt, ids, hills, seed)
    local nx, nz = (x1 - x0) / VOXEL, (z1 - z0) / VOXEL
    local heights, maxH = {}, 0
    for i = 0, nx + 1 do
        heights[i] = {}
        for k = 0, nz + 1 do
            local h = heightAt(x0 + (i - 0.5) * VOXEL, z0 + (k - 0.5) * VOXEL)
            heights[i][k] = h
            if i >= 1 and i <= nx and k >= 1 and k <= nz and h > maxH then
                maxH = h
            end
        end
    end

    local bottom = -2 * VOXEL
    local top = math.ceil(maxH / VOXEL) * VOXEL + VOXEL
    local ny = (top - bottom) / VOXEL
    local materials, occupancy = table.create(nx), table.create(nx)
    for i = 1, nx do
        local matX, occX = table.create(ny), table.create(ny)
        materials[i], occupancy[i] = matX, occX
        for j = 1, ny do
            matX[j], occX[j] = table.create(nz, 0), table.create(nz, 0)
        end
        local cx = x0 + (i - 0.5) * VOXEL
        for k = 1, nz do
            local cz = z0 + (k - 0.5) * VOXEL
            local h = heights[i][k]
            local slope = math.max(math.abs(heights[i + 1][k] - heights[i - 1][k]), math.abs(heights[i][k + 1] - heights[i][k - 1])) / (2 * VOXEL)
            local surface
            if slope > 1.15 or h > hills.mountainHeight * 0.8 then
                surface = ids.rock
            elseif slope > 0.78 then
                surface = ids.cliff
            elseif math.noise(cx / 47, cz / 47, seed + 9.4) > 0.12 then
                surface = ids.grassDark
            else
                surface = ids.grass
            end
            for j = 1, ny do
                local cellBottom = bottom + (j - 1) * VOXEL
                local fill = math.clamp((h - cellBottom) / VOXEL, 0, 1)
                if fill > 0 then
                    occupancy[i][j][k] = fill
                    -- Só a casca de cima aparece; por dentro, rocha
                    materials[i][j][k] = (cellBottom + VOXEL >= h - VOXEL) and surface or ids.rock
                end
            end
        end
    end

    local region = Region3.new(Vector3.new(x0, bottom, z0), Vector3.new(x1, top, z1))
    Workspace.Terrain:WriteVoxelChannels(region, VOXEL, { SolidMaterialIndex = materials, SolidOccupancy = occupancy })
end

-- Divide [a, b] em pedaços de até CHUNK studs
local function chunkEdges(a, b)
    local edges = {}
    local v = a
    while v < b do
        local nextV = math.min(v + CHUNK, b)
        table.insert(edges, { v, nextV })
        v = nextV
    end
    return edges
end

-- Colinas e montanhas em volta da faixa plana, até o horizonte (sem tocar na faixa)
local function buildHills(biomeTerrain, stripMinZ, stripMaxZ, seed)
    local hills = biomeTerrain.hills
    if not hills then return end
    local ids = resolvePalette(biomeTerrain)
    local maxZ = stripMaxZ + WORLD_EXTRA_Z
    local function heightAt(x, z)
        return hillHeight(x, z, hills, stripMinZ, stripMaxZ, seed)
    end
    -- Faixas em volta: esquerda, direita, frente (atrás da largada) e fundo (depois do fim)
    local bands = {
        { -WORLD_HALF_X, -STRIP_HALF, WORLD_MIN_Z, maxZ },
        { STRIP_HALF, WORLD_HALF_X, WORLD_MIN_Z, maxZ },
        { -STRIP_HALF, STRIP_HALF, WORLD_MIN_Z, stripMinZ },
        { -STRIP_HALF, STRIP_HALF, stripMaxZ, maxZ },
    }
    local written = 0
    for _, band in ipairs(bands) do
        for _, xs in ipairs(chunkEdges(band[1], band[2])) do
            for _, zs in ipairs(chunkEdges(band[3], band[4])) do
                writeHillChunk(xs[1], xs[2], zs[1], zs[2], heightAt, ids, hills, seed)
                written += 1
                if written % 8 == 0 then
                    RunService.Heartbeat:Wait() -- não travar o servidor
                end
            end
        end
    end
end

-- Lama no nível da estrada: repinta as células do retângulo e afunda um pouco (sem calombo nem rampa)
local MUD_SINK = 0.88 -- ocupação da célula de lama (1 = nível da estrada; menos = mais funda)

local function paintMud(item, ids)
    local pos = TrackLayout.ToWorld(item.distance, item.x)
    local halfW, halfL = item.width / 2, item.length / 2
    local terrain = Workspace.Terrain
    local region = Region3.new(
        Vector3.new(pos.X - halfW - VOXEL, -VOXEL, pos.Z - halfL - VOXEL),
        Vector3.new(pos.X + halfW + VOXEL, 0, pos.Z + halfL + VOXEL)
    ):ExpandToGrid(VOXEL)
    local voxels = terrain:ReadVoxelChannels(region, VOXEL, { "SolidMaterialIndex", "SolidOccupancy" })
    local size = voxels.Size
    local min = region.CFrame.Position - region.Size / 2
    for xi = 1, size.X do
        local cx = min.X + (xi - 0.5) * VOXEL
        for zi = 1, size.Z do
            local cz = min.Z + (zi - 0.5) * VOXEL
            local inside = math.abs(cx - pos.X) <= halfW - 1 and math.abs(cz - pos.Z) <= halfL - 1
            local border = math.abs(cx - pos.X) <= halfW + 2 and math.abs(cz - pos.Z) <= halfL + 2
            -- Só dentro da estrada (não pinta a cerca nem a grama)
            if math.abs(cx) <= 10 then
                for yi = 1, size.Y do
                    if voxels.SolidOccupancy[xi][yi][zi] > 0 then
                        if inside then
                            voxels.SolidMaterialIndex[xi][yi][zi] = ids.mud
                            voxels.SolidOccupancy[xi][yi][zi] = MUD_SINK
                        elseif border then
                            voxels.SolidMaterialIndex[xi][yi][zi] = ids.ruts -- terra molhada em volta
                        end
                    end
                end
            end
        end
    end
    terrain:WriteVoxelChannels(region, VOXEL, { SolidMaterialIndex = voxels.SolidMaterialIndex, SolidOccupancy = voxels.SolidOccupancy })
end

-- Rio atravessando o vale (feature "bridge" com river): cava só as colunas do canal e dos barrancos,
-- enche de água de terreno abaixo da pista. A ponte cobre o canal inteiro, então a pista não ganha degrau.
local RIVER_BED = -9          -- nível do fundo (superfície ≈ nível + 2)
local RIVER_WATER = -2.5      -- nível da água (superfície ≈ 0,5, abaixo do tabuleiro em 2)

local function riverCenterZ(feature)
    return TrackLayout.START.Z + feature.distance + feature.length / 2
end

local RIVER_MEANDER = 9       -- quanto o rio serpenteia longe da estrada (perto da ponte fica reto)

-- Desvio do meio do rio em z e meia largura em cada x (o lado sem cachoeira afina até virar riacho)
local function riverShape(river, x)
    local away = smooth((math.abs(x) - 30) / 40)
    local offset = math.sin(x / 37) * RIVER_MEANDER * away
    local half = river.halfWidth
    if river.waterfallSide and math.sign(x) ~= river.waterfallSide then
        half *= 1 - 0.7 * smooth((math.abs(x) - (river.extent - 50)) / 50)
    end
    return offset, half
end

local function carveRiver(feature, biomeTerrain, stripMinZ, stripMaxZ, seed)
    local river = feature.river
    local ids = resolvePalette(biomeTerrain)
    local hills = biomeTerrain.hills
    local centerZ = riverCenterZ(feature)
    local outer = river.halfWidth + river.bank
    local extent = river.extent
    local terrain = Workspace.Terrain

    -- Altura máxima do chão original na área (para o tamanho da região)
    local maxBase = 0
    for x = -extent, extent, VOXEL do
        for z = centerZ - outer - RIVER_MEANDER, centerZ + outer + RIVER_MEANDER, VOXEL do
            local h = hills and hillHeight(x, z, hills, stripMinZ, stripMaxZ, seed) or 0
            maxBase = math.max(maxBase, h)
        end
    end
    local region = Region3.new(
        Vector3.new(-extent, -3 * VOXEL, centerZ - outer - RIVER_MEANDER - VOXEL),
        Vector3.new(extent, math.ceil(maxBase / VOXEL) * VOXEL + 2 * VOXEL, centerZ + outer + RIVER_MEANDER + VOXEL)
    ):ExpandToGrid(VOXEL)
    local voxels = terrain:ReadVoxelChannels(region, VOXEL, { "SolidMaterialIndex", "SolidOccupancy", "LiquidOccupancy" })
    local size = voxels.Size
    local min = region.CFrame.Position - region.Size / 2

    for xi = 1, size.X do
        local cx = min.X + (xi - 0.5) * VOXEL
        local offset, half = riverShape(river, cx)
        for zi = 1, size.Z do
            local cz = min.Z + (zi - 0.5) * VOXEL
            local base = (hills and math.abs(cx) > STRIP_HALF) and hillHeight(cx, cz, hills, stripMinZ, stripMaxZ, seed) or 0
            local t = math.abs(cz - (centerZ + offset))
            if t <= half + river.bank then
                local level
                if t <= half then
                    level = RIVER_BED
                else
                    level = RIVER_BED + (base - RIVER_BED) * smooth((t - half) / river.bank)
                end
                local material = t <= half and ids.cliff or ids.edge
                for yi = 1, size.Y do
                    local cellBottom = min.Y + (yi - 1) * VOXEL
                    local solid = math.clamp((level - cellBottom) / VOXEL, 0, 1)
                    local liquid = math.clamp((RIVER_WATER - cellBottom) / VOXEL, 0, 1)
                    voxels.SolidOccupancy[xi][yi][zi] = solid
                    voxels.SolidMaterialIndex[xi][yi][zi] = solid > 0 and material or 0
                    voxels.LiquidOccupancy[xi][yi][zi] = math.max(0, liquid - solid)
                end
            end
        end
    end
    terrain:WriteVoxelChannels(region, VOXEL, {
        SolidMaterialIndex = voxels.SolidMaterialIndex,
        SolidOccupancy = voxels.SolidOccupancy,
        LiquidOccupancy = voxels.LiquidOccupancy,
    })
end

-- ==================== PISTA ====================

local function fillRoad(startZ, length, roadMaterial, sideMaterial)
    local terrain = Workspace.Terrain
    local centerZ = startZ + length / 2
    local road, side = TrackLayout.ROAD_WIDTH, TrackLayout.SIDE_WIDTH
    terrain:FillBlock(CFrame.new(0, -2, centerZ), Vector3.new(road, 4, length), roadMaterial)
    for _, s in ipairs({ -1, 1 }) do
        terrain:FillBlock(CFrame.new(s * (road / 2 + side / 2), -2, centerZ), Vector3.new(side, 4, length), sideMaterial)
    end
end

-- Altura real do chão da pista (o terreno arredonda a altura pedida).
-- O terreno recém-criado demora alguns quadros para responder a raycast, então tenta de novo.
local SURFACE_FALLBACK = 2

local function measureSurface()
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = { Workspace.Terrain }
    local origin = TrackLayout.ToWorld(5, 0) + Vector3.new(0, 50, 0)
    for _ = 1, 60 do
        local hit = Workspace:Raycast(origin, Vector3.new(0, -100, 0), params)
        if hit then
            return hit.Position.Y
        end
        RunService.Heartbeat:Wait()
    end
    warn("[WorldBuilder] Não achei o chão da pista; usando altura padrão")
    return SURFACE_FALLBACK
end

-- ==================== AMBIENTE ====================
-- Cercas, ponte, cachoeiras, torre de vigia, barraca, estandarte e placas.
-- Sem luzes dinâmicas: lampiões e detalhes brilhantes usam Neon.

local FENCE_POST_EVERY = 16
local FENCE_RAIL_LENGTH = 48

-- Cerca de madeira dos dois lados da estrada (segura o carro na pista).
-- Trilhos longos e poucos postes: ~340 peças em vez de 730. gaps = trechos sem cerca (ponte)
local function buildFences(root, fromDistance, toDistance, surfaceY, gaps)
    local fences = Instance.new("Model")
    fences.Name = "Fences"
    fences.Parent = root
    local x = TrackLayout.ROAD_WIDTH / 2 + 0.8

    -- Trechos contínuos de cerca (fora das falhas)
    local runs = { { fromDistance, toDistance } }
    for _, gap in ipairs(gaps or {}) do
        local nextRuns = {}
        for _, run in ipairs(runs) do
            if gap[2] <= run[1] or gap[1] >= run[2] then
                table.insert(nextRuns, run)
            else
                if gap[1] > run[1] then table.insert(nextRuns, { run[1], gap[1] }) end
                if gap[2] < run[2] then table.insert(nextRuns, { gap[2], run[2] }) end
            end
        end
        runs = nextRuns
    end

    for _, side in ipairs({ -1, 1 }) do
        for _, run in ipairs(runs) do
            local a, b = run[1], run[2]
            local d = a
            while d <= b + 0.01 do
                local pos = TrackLayout.ToWorld(d, side * x)
                part(fences, "FencePost", Vector3.new(0.9, 3, 0.9), CFrame.new(pos.X, surfaceY + 1.5, pos.Z), C.Wood, Enum.Material.WoodPlanks, { collide = true })
                d += FENCE_POST_EVERY
            end
            d = a
            while d < b - 0.5 do
                local length = math.min(FENCE_RAIL_LENGTH, b - d)
                local pos = TrackLayout.ToWorld(d + length / 2, side * x)
                for _, y in ipairs({ 1.0, 2.1 }) do
                    part(fences, "FenceRail", Vector3.new(0.4, 0.5, length), CFrame.new(pos.X, surfaceY + y, pos.Z), C.WoodDark, Enum.Material.WoodPlanks, { collide = true })
                end
                d += length
            end
        end
    end
end

-- Bandeira quadriculada (painel com xadrez em SurfaceGui: 2 peças em vez de dezenas)
local function checkeredFlag(parent, cframe, mirrored)
    part(parent, "FlagPole", Vector3.new(0.25, 4.5, 0.25), cframe * CFrame.new(0, 2.25, 0), C.Dark, Enum.Material.Metal, { noShadow = true })
    local panel = part(parent, "Flag", Vector3.new(2.6, 1.7, 0.08), cframe * CFrame.new((mirrored and -1 or 1) * 1.4, 3.6, 0), C.White, Enum.Material.Fabric, { noShadow = true })
    for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
        local gui = Instance.new("SurfaceGui")
        gui.Face = face
        gui.CanvasSize = Vector2.new(6, 4)
        gui.LightInfluence = 1
        gui.Parent = panel
        local grid = Instance.new("UIGridLayout")
        grid.CellSize = UDim2.new(1 / 6, 0, 1 / 4, 0)
        grid.CellPadding = UDim2.new(0, 0, 0, 0)
        grid.Parent = gui
        for row = 0, 3 do
            for col = 0, 5 do
                local cell = Instance.new("Frame")
                cell.BorderSizePixel = 0
                cell.BackgroundColor3 = ((row + col) % 2 == 0) and C.Dark or C.White
                cell.Parent = gui
            end
        end
    end
end

-- Ponte de madeira com corrimão de corda e lampiões (referências 07 e 09). O tabuleiro fica exatamente
-- na altura da pista e passa 2 studs para dentro da estrada em cada ponta: sem degrau.
local ROPE = Color3.fromRGB(214, 180, 120)

local function buildBridge(root, feature, surfaceY)
    local bridge = Instance.new("Model")
    bridge.Name = "Bridge"
    bridge.Parent = root
    local fromZ = TrackLayout.START.Z + feature.distance - 2
    local toZ = TrackLayout.START.Z + feature.distance + feature.length + 2
    local length = toZ - fromZ
    local centerZ = (fromZ + toZ) / 2
    local halfWidth = TrackLayout.ROAD_WIDTH / 2 + 1
    local deckThickness = 0.8

    -- Tabuleiro: colide e aparece no raycast (os efeitos de pista não espirram água por baixo)
    local deck = part(bridge, "Deck", Vector3.new(halfWidth * 2, deckThickness, length), CFrame.new(0, surfaceY - deckThickness / 2, centerZ),
        Color3.fromRGB(150, 100, 58), Enum.Material.WoodPlanks, { collide = true, query = true })
    deck.CastShadow = true
    -- Vigas por baixo e tábuas mais escuras de enfeite
    for _, x in ipairs({ -halfWidth + 2, halfWidth - 2 }) do
        part(bridge, "Beam", Vector3.new(1.2, 1.4, length), CFrame.new(x, surfaceY - deckThickness - 0.7, centerZ), C.WoodDark, Enum.Material.Wood, { noShadow = true })
    end
    for i = 1, 4 do
        local z = fromZ + i * length / 5
        part(bridge, "Plank", Vector3.new(halfWidth * 2 - 0.2, 0.06, 1.2), CFrame.new(0, surfaceY + 0.03, z), Color3.fromRGB(118, 76, 42), Enum.Material.WoodPlanks, { noShadow = true })
    end

    for _, side in ipairs({ -1, 1 }) do
        local x = side * (halfWidth - 0.5)
        -- Postes do corrimão
        local posts = 6
        for i = 0, posts do
            local z = fromZ + 1 + i * (length - 2) / posts
            part(bridge, "RailPost", Vector3.new(0.9, 3.2, 0.9), CFrame.new(x, surfaceY + 1.6, z), C.WoodDark, Enum.Material.WoodPlanks)
        end
        -- Cordas
        for _, y in ipairs({ 1.3, 2.6 }) do
            part(bridge, "Rope", Vector3.new(length - 2, 0.3, 0.3), CFrame.new(x, surfaceY + y, centerZ) * CFrame.Angles(0, math.rad(90), 0),
                ROPE, Enum.Material.Fabric, { shape = Enum.PartType.Cylinder, noShadow = true })
        end
        -- Parede invisível: segura o carro na ponte
        local wall = part(bridge, "Guard", Vector3.new(0.6, 4, length), CFrame.new(x, surfaceY + 2, centerZ), C.White, nil, { collide = true, noShadow = true })
        wall.Transparency = 1
        -- Lampiões nas quatro pontas (Neon, sem luz dinâmica)
        for _, z in ipairs({ fromZ - 1, toZ + 1 }) do
            part(bridge, "LampPost", Vector3.new(0.6, 6, 0.6), CFrame.new(side * (halfWidth + 0.8), surfaceY + 3, z), C.Dark, Enum.Material.Metal, { collide = true })
            part(bridge, "LampArm", Vector3.new(1.4, 0.3, 0.3), CFrame.new(side * (halfWidth + 0.3), surfaceY + 5.9, z), C.Dark, Enum.Material.Metal, { noShadow = true })
            part(bridge, "Lamp", Vector3.new(0.8, 1, 0.8), CFrame.new(side * (halfWidth - 0.3), surfaceY + 5.3, z), Color3.fromRGB(255, 205, 110), Enum.Material.Neon, { noShadow = true })
        end
    end
end

-- Cachoeira: paredão de rocha, cortina de água animada (ForceField) e névoa leve na base
local function waterfallSheet(parent, topCenter, height, width, facing)
    -- facing = direção para onde a água "olha" (normal da cortina)
    local look = CFrame.lookAt(topCenter - Vector3.new(0, height / 2, 0), topCenter - Vector3.new(0, height / 2, 0) + facing)
    local sheet = part(parent, "WaterfallSheet", Vector3.new(width, height, 0.4), look, Color3.fromRGB(150, 205, 245), Enum.Material.SmoothPlastic, { noShadow = true })
    sheet.Transparency = 0.15
    local shimmer = part(parent, "WaterfallShimmer", Vector3.new(width * 0.9, height, 0.2), look * CFrame.new(0, 0, -0.35), Color3.fromRGB(235, 248, 255), Enum.Material.ForceField, { noShadow = true })
    shimmer.Transparency = 0.2
    -- Espuma e névoa na base (emissor do servidor, taxa baixa)
    local foamPos = topCenter - Vector3.new(0, height, 0) + facing * 2
    local foam = part(parent, "Foam", Vector3.new(0.4, width * 0.9, width * 0.9), CFrame.new(foamPos) * VERTICAL, C.White, Enum.Material.SmoothPlastic, { shape = Enum.PartType.Cylinder, noShadow = true })
    foam.Transparency = 0.35
    local attachment = Instance.new("Attachment")
    attachment.Parent = foam
    local mist = Instance.new("ParticleEmitter")
    mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
    mist.Color = ColorSequence.new(Color3.fromRGB(240, 248, 255))
    mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 6) })
    mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.6), NumberSequenceKeypoint.new(1, 1) })
    mist.Lifetime = NumberRange.new(1, 1.6)
    mist.Rate = 6
    mist.Speed = NumberRange.new(2, 4)
    mist.SpreadAngle = Vector2.new(40, 40)
    mist.EmissionDirection = Enum.NormalId.Right -- a espuma é um cilindro deitado: Right = para cima
    mist.Parent = attachment
end

local LANDMARKS = {}

-- Torre de vigia de madeira com telhado vermelho e lampião (referência 11)
function LANDMARKS.watchtower(root, item, ground)
    local tower = Instance.new("Model")
    tower.Name = "Watchtower"
    tower.Parent = root
    local cf = CFrame.new(ground) * CFrame.Angles(0, math.rad(item.rotation or 0), 0)
    local legH = 12
    for _, offset in ipairs({ Vector3.new(-2.6, 0, -2.6), Vector3.new(2.6, 0, -2.6), Vector3.new(-2.6, 0, 2.6), Vector3.new(2.6, 0, 2.6) }) do
        part(tower, "Leg", Vector3.new(0.8, legH, 0.8), cf * CFrame.new(offset + Vector3.new(0, legH / 2, 0)), C.WoodDark, Enum.Material.WoodPlanks)
    end
    part(tower, "Brace", Vector3.new(6.4, 0.4, 0.4), cf * CFrame.new(0, 4.5, -2.6) * CFrame.Angles(0, 0, math.rad(35)), C.WoodDark, Enum.Material.WoodPlanks, { noShadow = true })
    part(tower, "Brace", Vector3.new(6.4, 0.4, 0.4), cf * CFrame.new(0, 4.5, 2.6) * CFrame.Angles(0, 0, math.rad(-35)), C.WoodDark, Enum.Material.WoodPlanks, { noShadow = true })
    part(tower, "Platform", Vector3.new(7.4, 0.6, 7.4), cf * CFrame.new(0, legH, 0), C.Wood, Enum.Material.WoodPlanks)
    for _, wall in ipairs({ { Vector3.new(7.4, 1.4, 0.4), Vector3.new(0, legH + 1, -3.5) }, { Vector3.new(7.4, 1.4, 0.4), Vector3.new(0, legH + 1, 3.5) },
        { Vector3.new(0.4, 1.4, 6.6), Vector3.new(-3.5, legH + 1, 0) }, { Vector3.new(0.4, 1.4, 6.6), Vector3.new(3.5, legH + 1, 0) } }) do
        part(tower, "Railing", wall[1], cf * CFrame.new(wall[2]), C.Wood, Enum.Material.WoodPlanks)
    end
    for _, offset in ipairs({ Vector3.new(-3.2, 0, -3.2), Vector3.new(3.2, 0, -3.2), Vector3.new(-3.2, 0, 3.2), Vector3.new(3.2, 0, 3.2) }) do
        part(tower, "RoofPost", Vector3.new(0.4, 3.6, 0.4), cf * CFrame.new(offset + Vector3.new(0, legH + 2.1, 0)), C.WoodDark, Enum.Material.WoodPlanks, { noShadow = true })
    end
    -- Telhado de duas águas (cunhas)
    local roofY = legH + 4.6
    part(tower, "Roof", Vector3.new(8.6, 2.2, 4.6), cf * CFrame.new(0, roofY, -2.3), Color3.fromRGB(190, 54, 44), Enum.Material.SmoothPlastic, { class = "WedgePart" })
    part(tower, "Roof", Vector3.new(8.6, 2.2, 4.6), cf * CFrame.new(0, roofY, 2.3) * CFrame.Angles(0, math.rad(180), 0), Color3.fromRGB(190, 54, 44), Enum.Material.SmoothPlastic, { class = "WedgePart" })
    part(tower, "Lantern", Vector3.new(0.8, 1, 0.8), cf * CFrame.new(0, legH + 2.6, 0), Color3.fromRGB(255, 205, 110), Enum.Material.Neon, { noShadow = true })
end

-- Barraca laranja de acampamento
function LANDMARKS.tent(root, item, ground)
    local tent = Instance.new("Model")
    tent.Name = "Tent"
    tent.Parent = root
    local cf = CFrame.new(ground) * CFrame.Angles(0, math.rad(item.rotation or 0), 0)
    local orange = Color3.fromRGB(240, 140, 40)
    part(tent, "TentSide", Vector3.new(6, 3.6, 2.6), cf * CFrame.new(0, 1.8, -1.3), orange, Enum.Material.Fabric, { class = "WedgePart" })
    part(tent, "TentSide", Vector3.new(6, 3.6, 2.6), cf * CFrame.new(0, 1.8, 1.3) * CFrame.Angles(0, math.rad(180), 0), Color3.fromRGB(220, 120, 30), Enum.Material.Fabric, { class = "WedgePart" })
    part(tent, "Door", Vector3.new(0.1, 2.4, 1.6), cf * CFrame.new(3.02, 1.2, 0), Color3.fromRGB(90, 50, 20), Enum.Material.Fabric, { noShadow = true })
end

-- Estandarte vermelho com montanha branca (referência 11)
function LANDMARKS.banner(root, item, ground)
    local banner = Instance.new("Model")
    banner.Name = "Banner"
    banner.Parent = root
    part(banner, "Pole", Vector3.new(0.4, 9, 0.4), CFrame.new(ground + Vector3.new(0, 4.5, 0)), C.WoodDark, Enum.Material.Wood)
    part(banner, "Arm", Vector3.new(0.3, 0.3, 3.2), CFrame.new(ground + Vector3.new(0, 8.6, 1.5)), C.WoodDark, Enum.Material.Wood, { noShadow = true })
    local cloth = part(banner, "Cloth", Vector3.new(0.1, 4, 2.8), CFrame.new(ground + Vector3.new(0, 6.5, 1.6)), Color3.fromRGB(200, 40, 40), Enum.Material.Fabric)
    surfaceText(cloth, item.x > 0 and Enum.NormalId.Left or Enum.NormalId.Right, { { text = "▲", height = 0.8, color = C.White } })
end

-- Placa de madeira com texto virado para a estrada
function LANDMARKS.sign(root, item, ground)
    local sign = Instance.new("Model")
    sign.Name = "Sign"
    sign.Parent = root
    part(sign, "Post", Vector3.new(0.5, 4.5, 0.5), CFrame.new(ground + Vector3.new(0, 2.25, 0)), C.WoodDark, Enum.Material.Wood)
    local board = part(sign, "Board", Vector3.new(0.3, 1.8, 5), CFrame.new(ground + Vector3.new(0, 4.2, 0)) * CFrame.Angles(0, math.rad(item.x > 0 and -20 or 20), 0),
        C.Wood, Enum.Material.WoodPlanks)
    surfaceText(board, item.x > 0 and Enum.NormalId.Left or Enum.NormalId.Right, { { text = item.text or "", height = 0.8, color = C.Yellow } })
end

-- Paredão de rocha (terreno) com cachoeira virada para a estrada. Núcleo de bloco + bolas de rocha
-- nos cantos (silhueta orgânica). A cortina fica 3 studs à frente da face: o terreno arredonda a face
-- do bloco para fora (grade de 4 studs) e engoliria uma cortina colada nela.
function LANDMARKS.waterfall_cliff(root, item, ground)
    local model = Instance.new("Model")
    model.Name = "WaterfallCliff"
    model.Parent = root
    local height = item.height or 40
    local facing = Vector3.new(item.x > 0 and -1 or 1, 0, 0)
    local back = -facing.X
    local terrain = Workspace.Terrain
    terrain:FillBlock(CFrame.new(ground + Vector3.new(back * 11, height / 2 - 4, 0)), Vector3.new(22, height + 8, 30), Enum.Material.Limestone)
    for _, dz in ipairs({ -12, 0, 12 }) do
        terrain:FillBall(ground + Vector3.new(back * 13, height - 2, dz), 10, Enum.Material.Limestone)
    end
    for _, dz in ipairs({ -19, 19 }) do
        terrain:FillBall(ground + Vector3.new(back * 8, 4, dz), 12, Enum.Material.Limestone)
        terrain:FillBall(ground + Vector3.new(back * 10, height * 0.55, dz * 0.8), 9, Enum.Material.Limestone)
    end
    -- Laguinho na base
    terrain:FillBlock(CFrame.new(ground + Vector3.new(facing.X * 7, -1, 0)), Vector3.new(14, 3, 16), Enum.Material.Water)
    waterfallSheet(model, ground + Vector3.new(facing.X * 3, height - 2, 0), height - 2, 9, facing)
end

-- Arco neon atravessando a estrada
local function buildArch(root, distance, surfaceY, color, lines)
    local half = TrackLayout.ROAD_WIDTH / 2 - 0.5
    local height = 10
    local pos = TrackLayout.ToWorld(distance, 0)
    for _, side in ipairs({ -1, 1 }) do
        part(root, "ArchPillar", Vector3.new(1, height, 1), CFrame.new(side * half, surfaceY + height / 2, pos.Z), color, Enum.Material.Neon, { noShadow = true })
    end
    local top = part(root, "ArchTop", Vector3.new(half * 2 + 1, 1.4, 1), CFrame.new(0, surfaceY + height, pos.Z), color, Enum.Material.Neon, { noShadow = true })
    -- Bandeiras quadriculadas cruzadas nas pontas do arco (referências 08 e 11)
    for _, side in ipairs({ -1, 1 }) do
        checkeredFlag(root, CFrame.new(side * (half - 0.5), surfaceY + height + 0.7, pos.Z) * CFrame.Angles(0, 0, math.rad(-side * 18)), side < 0)
    end
    if lines then
        local board = part(root, "ArchBoard", Vector3.new(14, 3, 0.4), CFrame.new(0, surfaceY + height + 2.2, pos.Z), C.Dark)
        surfaceText(board, Enum.NormalId.Front, lines)
    end
    return top
end

-- ==================== VEGETAÇÃO ====================
-- Poucos modelos bem feitos, montados UMA vez (em ServerStorage) e clonados: 5 árvores e 4 miudezas.
-- Cada modelo é montado em volta da origem, com o pé no chão (y = 0). Clonar + PivotTo + ScaleTo.
-- Miudezas e troncos sem sombra; só as copas das árvores do meio fazem sombra.

local LEAF = {
    bright = Color3.fromRGB(96, 196, 64),
    mid = Color3.fromRGB(70, 168, 52),
    dark = Color3.fromRGB(46, 128, 44),
    pine = Color3.fromRGB(38, 110, 52),
    young = Color3.fromRGB(128, 206, 72),
}
local TRUNK = Color3.fromRGB(122, 78, 44)
local TRUNK_DARK = Color3.fromRGB(92, 58, 34)

local templates = nil

local function templatePart(model, name, size, cframe, color, material, shadow)
    return part(model, name, size, cframe, color, material, { noShadow = not shadow })
end

local function newTemplate(parent, name, build)
    local model = Instance.new("Model")
    model.Name = name
    build(model)
    model.PrimaryPart = model:FindFirstChild("Base") or model:FindFirstChildWhichIsA("BasePart")
    model.Parent = parent
    return model
end

local function buildTemplates()
    if templates then return templates end
    local storage = folder(ServerStorage, "DecorTemplates")
    templates = {}
    local G = Enum.Material.Grass

    -- Carvalho: tronco grosso e três cubos de copa empilhados
    templates.tree_oak = newTemplate(storage, "TreeOak", function(m)
        templatePart(m, "Base", Vector3.new(2, 8, 2), CFrame.new(0, 4, 0), TRUNK, Enum.Material.Wood)
        templatePart(m, "Leaves", Vector3.new(8, 5.5, 8), CFrame.new(0, 9.5, 0), LEAF.mid, G, true)
        templatePart(m, "Leaves", Vector3.new(6, 4, 6), CFrame.new(0.6, 13.2, -0.4), LEAF.bright, G, true)
        templatePart(m, "Leaves", Vector3.new(3.4, 2.6, 3.4), CFrame.new(-0.4, 16.2, 0.5), LEAF.mid, G, true)
    end)
    -- Copa larga com cipós pendurados (referência 09)
    templates.tree_wide = newTemplate(storage, "TreeWide", function(m)
        templatePart(m, "Base", Vector3.new(2.6, 7.5, 2.6), CFrame.new(0, 3.75, 0), TRUNK_DARK, Enum.Material.Wood)
        templatePart(m, "Leaves", Vector3.new(13, 4, 11), CFrame.new(0, 9, 0), LEAF.dark, G, true)
        templatePart(m, "Leaves", Vector3.new(8, 3, 7), CFrame.new(1, 12.4, 0.5), LEAF.mid, G, true)
        templatePart(m, "Vine", Vector3.new(0.4, 4.5, 0.4), CFrame.new(5.6, 5.2, 3.6), LEAF.dark, Enum.Material.LeafyGrass)
        templatePart(m, "Vine", Vector3.new(0.4, 3.2, 0.4), CFrame.new(-5.2, 5.8, -3.8), LEAF.dark, Enum.Material.LeafyGrass)
    end)
    -- Pinheiro: três degraus de copa escura
    templates.tree_pine = newTemplate(storage, "TreePine", function(m)
        templatePart(m, "Base", Vector3.new(1.6, 6, 1.6), CFrame.new(0, 3, 0), TRUNK_DARK, Enum.Material.Wood)
        templatePart(m, "Leaves", Vector3.new(8, 3.4, 8), CFrame.new(0, 6.5, 0), LEAF.pine, G)
        templatePart(m, "Leaves", Vector3.new(5.6, 3.4, 5.6), CFrame.new(0, 9.6, 0), LEAF.pine, G)
        templatePart(m, "Leaves", Vector3.new(3, 3.4, 3), CFrame.new(0, 12.7, 0), LEAF.dark, G)
    end)
    -- Árvore jovem: tronco fino, copa clara
    templates.tree_young = newTemplate(storage, "TreeYoung", function(m)
        templatePart(m, "Base", Vector3.new(1, 6, 1), CFrame.new(0, 3, 0), TRUNK, Enum.Material.Wood)
        templatePart(m, "Leaves", Vector3.new(4.4, 4, 4.4), CFrame.new(0, 7.5, 0), LEAF.young, G, true)
        templatePart(m, "Leaves", Vector3.new(2.6, 2, 2.6), CFrame.new(0.5, 10.2, -0.3), LEAF.bright, G, true)
    end)
    -- Gigante de fundo: poucas peças grandes (é visto de longe)
    templates.tree_giant = newTemplate(storage, "TreeGiant", function(m)
        templatePart(m, "Base", Vector3.new(3.2, 15, 3.2), CFrame.new(0, 7.5, 0), TRUNK_DARK, Enum.Material.Wood)
        templatePart(m, "Leaves", Vector3.new(15, 7, 15), CFrame.new(0, 17, 0), LEAF.dark, G)
        templatePart(m, "Leaves", Vector3.new(9, 5, 9), CFrame.new(1, 22.5, -1), LEAF.mid, G)
    end)
    -- Arbusto
    templates.bush = newTemplate(storage, "Bush", function(m)
        templatePart(m, "Base", Vector3.new(3, 2.2, 3), CFrame.new(0, 1.1, 0), LEAF.mid, G)
        templatePart(m, "Leaves", Vector3.new(2, 1.4, 2), CFrame.new(0.5, 2.4, 0.3), LEAF.bright, G)
    end)
    -- Samambaia: três folhas inclinadas para fora
    templates.fern = newTemplate(storage, "Fern", function(m)
        for i = 0, 2 do
            local angle = math.rad(i * 120)
            local cf = CFrame.Angles(0, angle, 0) * CFrame.new(0, 0.9, 0.7) * CFrame.Angles(math.rad(35), 0, 0)
            templatePart(m, i == 0 and "Base" or "Leaf", Vector3.new(1.2, 0.2, 2.6), cf, i == 1 and LEAF.bright or LEAF.mid, Enum.Material.LeafyGrass)
        end
    end)
    -- Flores vermelhas sobre folhagem (referências 08 e 09)
    templates.flower = newTemplate(storage, "Flower", function(m)
        templatePart(m, "Base", Vector3.new(1.8, 0.6, 1.8), CFrame.new(0, 0.3, 0), LEAF.dark, Enum.Material.LeafyGrass)
        templatePart(m, "Bloom", Vector3.new(0.9, 0.5, 0.9), CFrame.new(0.3, 0.9, 0.2) * CFrame.Angles(0, math.rad(45), 0), C.Red, Enum.Material.SmoothPlastic)
        templatePart(m, "Bloom", Vector3.new(0.7, 0.4, 0.7), CFrame.new(-0.5, 0.75, -0.4) * CFrame.Angles(0, math.rad(20), 0), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic)
    end)
    -- Cogumelo vermelho com bolinha branca
    templates.mushroom = newTemplate(storage, "Mushroom", function(m)
        local stem = templatePart(m, "Base", Vector3.new(1.6, 0.7, 0.7), CFrame.new(0, 0.8, 0) * VERTICAL, C.White, nil)
        stem.Shape = Enum.PartType.Cylinder
        local cap = templatePart(m, "Cap", Vector3.new(0.7, 2.2, 2.2), CFrame.new(0, 1.8, 0) * VERTICAL, C.Red, nil)
        cap.Shape = Enum.PartType.Cylinder
        templatePart(m, "Dot", Vector3.new(0.45, 0.1, 0.45), CFrame.new(0.4, 2.17, 0.2), C.White, nil)
    end)
    return templates
end

-- Coloca uma cópia de um modelo no chão (pivô do modelo = pé, na origem do molde)
local function placeTemplate(root, template, pos, scale, rotation)
    local clone = template:Clone()
    clone.WorldPivot = CFrame.new()
    clone:PivotTo(CFrame.new(pos) * CFrame.Angles(0, math.rad(rotation or 0), 0))
    if scale and math.abs(scale - 1) > 0.01 then
        clone:ScaleTo(scale)
    end
    clone.Parent = root
    return clone
end

local DECOR = {}

-- Pedra grande (1 peça, forma sorteada)
function DECOR.boulder(root, pos, scale, rotation, rng)
    local size = Vector3.new(rng:NextNumber(3, 5), rng:NextNumber(2, 3.5), rng:NextNumber(3, 5)) * scale
    part(root, "Boulder", size, CFrame.new(pos + Vector3.new(0, size.Y / 2 - 0.4, 0)) * CFrame.Angles(0, math.rad(rotation), rng:NextNumber(-0.2, 0.2)),
        Color3.fromRGB(132, 128, 122), Enum.Material.Slate)
end

-- Pedrinha baixa perto da cerca (1 peça, sem sombra)
function DECOR.rock_small(root, pos, scale, rotation, rng)
    local size = Vector3.new(rng:NextNumber(1.2, 2), rng:NextNumber(0.8, 1.3), rng:NextNumber(1.2, 2)) * scale
    part(root, "SmallRock", size, CFrame.new(pos + Vector3.new(0, size.Y / 2 - 0.3, 0)) * CFrame.Angles(0, math.rad(rotation), 0),
        Color3.fromRGB(140, 136, 128), Enum.Material.Slate, { noShadow = true })
end

-- Tipos antigos do BiomesConfig.decor continuam funcionando
local DECOR_ALIAS = { tree = "tree_oak" }

local function placeDecor(root, item, pos, rng)
    local kind = DECOR_ALIAS[item.type] or item.type
    if DECOR[kind] then
        DECOR[kind](root, pos, item.scale or 1, item.rotation or 0, rng)
        return
    end
    local template = buildTemplates()[kind]
    if template then
        placeTemplate(root, template, pos, item.scale, item.rotation)
    end
end

-- Obstáculos na estrada (os que colidem ficam CanCollide)
local OBSTACLES = {}

function OBSTACLES.mud(root, item, surfaceY)
    local pos = TrackLayout.ToWorld(item.distance, item.x)
    -- Antes era um FillBlock de Mud, que formava um calombo acima da estrada; agora só repinta e afunda
    paintMud(item, resolvePalette(BiomesConfig.GetSegmentAt(item.distance).config.terrain))
    local sign = part(root, "MudSign", Vector3.new(2.4, 2.4, 0.2), CFrame.new(TrackLayout.ROAD_WIDTH / 2 - 1.5, surfaceY + 3.2, pos.Z - item.length / 2 - 3) * CFrame.Angles(0, 0, math.rad(45)), C.Yellow)
    surfaceText(sign, Enum.NormalId.Front, { { text = "!", height = 0.9, color = C.Dark } })
end

function OBSTACLES.rock(root, item, surfaceY)
    local rng = Random.new(item.seed)
    for i = 1, item.count do
        local size = Vector3.new(rng:NextNumber(2, 3.4), rng:NextNumber(1.4, 2.4), rng:NextNumber(2, 3.4))
        local pos = TrackLayout.ToWorld(item.distance + rng:NextNumber(-2, 2), item.x + (i - 1) * rng:NextNumber(-3, 3))
        part(root, "Rock", size, CFrame.new(pos.X, surfaceY + size.Y / 2 - 0.4, pos.Z) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)),
            C.Rock, Enum.Material.Slate, { collide = true })
    end
end

function OBSTACLES.log(root, item, surfaceY)
    local pos = TrackLayout.ToWorld(item.distance, item.x)
    local cf = CFrame.new(pos.X, surfaceY + item.diameter / 2 - 0.2, pos.Z) * CFrame.Angles(0, math.rad(8), 0)
    part(root, "Log", Vector3.new(item.length, item.diameter, item.diameter), cf, C.Wood, Enum.Material.Wood, { shape = Enum.PartType.Cylinder, collide = true })
    for _, side in ipairs({ -1, 1 }) do
        part(root, "LogEnd", Vector3.new(0.1, item.diameter * 0.85, item.diameter * 0.85), cf * CFrame.new(side * item.length / 2, 0, 0), Color3.fromRGB(215, 175, 115), Enum.Material.Wood, { shape = Enum.PartType.Cylinder })
    end
end

function OBSTACLES.ramp(root, item, surfaceY)
    local pos = TrackLayout.ToWorld(item.distance, item.x)
    -- Cunha sobe em direção a +Z (sentido da corrida)
    part(root, "Ramp", Vector3.new(item.width, item.height, item.length), CFrame.new(pos.X, surfaceY + item.height / 2 - 0.05, pos.Z),
        Color3.fromRGB(240, 170, 40), Enum.Material.WoodPlanks, { class = "WedgePart", collide = true })
    for i = -1, 1 do
        part(root, "RampStripe", Vector3.new(0.6, 0.1, item.length * 0.9), CFrame.new(pos.X + i * 3, surfaceY + item.height / 2, pos.Z) * CFrame.Angles(-math.atan(item.height / item.length), 0, 0),
            C.Red, nil, { noShadow = true })
    end
end

function OBSTACLES.puddle(root, item, surfaceY)
    local pos = TrackLayout.ToWorld(item.distance, item.x)
    local puddle = part(root, "Puddle", Vector3.new(0.1, item.radius * 2, item.radius * 1.4 * 2), CFrame.new(pos.X, surfaceY + 0.05, pos.Z) * VERTICAL,
        C.Water, Enum.Material.Glass, { shape = Enum.PartType.Cylinder, noShadow = true, query = true })
    puddle.Transparency = 0.25
    puddle.Reflectance = 0.2
    -- O DriveEffects (cliente) lê o chão por raycast: a poça é atravessável (CanCollide = false),
    -- mas aparece no raycast e força o respingo de água
    puddle:SetAttribute("DriveEffect", "splash")
end

local function buildTrack()
    local root = folder(Workspace, "Track")
    local layout = TrackLayout.Generate()
    local total = TrackLayout.GetLength()
    local first = layout.segments[1].config

    -- Chão: estrada no meio e grama dos lados, por bioma
    fillRoad(TrackLayout.START.Z - TrackLayout.BACK_LENGTH, TrackLayout.BACK_LENGTH, first.terrain.roadMaterial or Enum.Material.Ground, first.terrain.sideMaterial or Enum.Material.Grass)
    for _, segment in ipairs(layout.segments) do
        local terrain = segment.config.terrain
        fillRoad(TrackLayout.START.Z + segment.startDistance, segment.length, terrain.roadMaterial or terrain.material, terrain.sideMaterial or terrain.material)
    end
    -- Um pouco de chão depois do fim, para a barreira não ficar no vazio
    fillRoad(TrackLayout.START.Z + total, 40, first.terrain.sideMaterial or Enum.Material.Grass, first.terrain.sideMaterial or Enum.Material.Grass)

    -- Colinas e montanhas até o horizonte, em volta da faixa plana (bioma do primeiro trecho)
    local stripMinZ = TrackLayout.START.Z - TrackLayout.BACK_LENGTH
    local stripMaxZ = TrackLayout.START.Z + total + 40
    local hillSeed = TrackLayout.SEED % 997 + 0.123
    buildHills(first.terrain, stripMinZ, stripMaxZ, hillSeed)

    -- Grama animada do terreno (Terrain.Decoration) fica ligada no default.project.json: scripts do jogo
    -- não podem mudá-la ("lacking capability PluginOrOpenCloud"). Só aparece no material Grass.

    -- Cores da estrada e da grama por trecho (terra marrom, trechos escuros, marcas de pneu, bordas)
    for _, segment in ipairs(layout.segments) do
        local fromZ = TrackLayout.START.Z + segment.startDistance
        local toZ = TrackLayout.START.Z + segment.endDistance
        if segment.index == 1 then fromZ = stripMinZ end
        if segment.index == #layout.segments then toZ = stripMaxZ end
        paintStrip(fromZ, toZ, resolvePalette(segment.config.terrain), TrackLayout.SEED % 991 + segment.index * 0.37)
    end

    -- Rios embaixo das pontes (cava o canal depois de pintar a estrada)
    for _, feature in ipairs(layout.features) do
        if feature.river then
            local biome = BiomesConfig.Biomes[feature.biome] or first
            carveRiver(feature, biome.terrain, stripMinZ, stripMaxZ, hillSeed)
        end
    end

    local surfaceY = measureSurface()
    Workspace:SetAttribute("TrackSurfaceY", surfaceY)

    local fenceGaps = {}
    for _, feature in ipairs(layout.features) do
        table.insert(fenceGaps, { feature.distance - 2, feature.distance + feature.length + 2 })
    end
    buildFences(root, -TrackLayout.BACK_LENGTH, total, surfaceY, fenceGaps)

    -- Altura do chão em qualquer ponto (faixa plana ou colinas)
    local function groundAt(x, z)
        if first.terrain.hills and math.abs(x) > STRIP_HALF then
            return surfaceY + hillHeight(x, z, first.terrain.hills, stripMinZ, stripMaxZ, hillSeed)
        end
        return surfaceY
    end

    -- Ponte sobre o rio, com a cachoeira onde o rio nasce
    local landmarkRoot = Instance.new("Model")
    landmarkRoot.Name = "Landmarks"
    landmarkRoot.Parent = root
    local clearings = {} -- áreas sem cenário: { distância mínima, máxima, x mínimo, máximo }
    for _, feature in ipairs(layout.features) do
        if feature.type == "bridge" then
            buildBridge(root, feature, surfaceY)
            table.insert(clearings, { feature.distance - 24, feature.distance + feature.length + 24, -math.huge, math.huge })
            local river = feature.river
            if river and river.waterfallSide then
                local x = river.waterfallSide * (river.extent - 6) -- face do paredão dentro do canal
                local z = riverCenterZ(feature) + riverShape(river, x)
                LANDMARKS.waterfall_cliff(landmarkRoot, { x = x, height = 28 }, Vector3.new(x, RIVER_WATER + 2, z))
            end
        end
    end
    for _, item in ipairs(layout.landmarks) do
        local builder = LANDMARKS[item.type]
        if builder then
            local pos = TrackLayout.ToWorld(item.distance, item.x)
            builder(landmarkRoot, item, Vector3.new(pos.X, groundAt(pos.X, pos.Z), pos.Z))
            local radius = item.type == "waterfall_cliff" and 32 or 12
            table.insert(clearings, { item.distance - radius, item.distance + radius, item.x - radius, item.x + radius })
        end
    end

    -- Largada, checkpoints e fim
    buildArch(root, 0, surfaceY, Color3.fromRGB(80, 230, 90), { { text = "LARGADA", height = 0.9, color = C.Yellow } })
    for _, checkpoint in ipairs(layout.checkpoints) do
        buildArch(root, checkpoint.distance, surfaceY, C.Neon, { { text = checkpoint.distance .. " m", height = 0.9 } })
    end
    local comingSoon = BiomesConfig.Biomes[BiomesConfig.ComingSoon]
    local endPos = TrackLayout.ToWorld(total, 0)
    local barrier = part(root, "EndBarrier", Vector3.new(TrackLayout.ROAD_WIDTH + 2, 6, 2), CFrame.new(0, surfaceY + 3, endPos.Z + 4), C.Yellow, nil, { collide = true })
    surfaceText(barrier, Enum.NormalId.Front, { { text = "EM BREVE: " .. string.upper(comingSoon and comingSoon.name or "?"), height = 0.8, color = C.Dark } })
    buildArch(root, total, surfaceY, Color3.fromRGB(255, 160, 40), { { text = "FIM DA ESTRADA", height = 0.9, color = C.Yellow } })

    -- Placa "PRÓXIMOS BIOMAS" perto da largada
    local signPos = TrackLayout.ToWorld(18, TrackLayout.ROAD_WIDTH / 2 + 6)
    part(root, "SignPost", Vector3.new(0.6, 9, 0.6), CFrame.new(signPos.X, surfaceY + 4.5, signPos.Z), C.Dark, nil, { collide = true })
    local board = part(root, "BiomeSign", Vector3.new(0.4, 6, 9), CFrame.new(signPos.X - 0.3, surfaceY + 8, signPos.Z), C.SignGreen)
    local lines = { { text = "PRÓXIMOS BIOMAS", height = 0.2, color = C.White } }
    for _, entry in ipairs({ "floresta", "deserto", "neve", "vulcao" }) do
        local biome = BiomesConfig.Biomes[entry]
        if biome then
            table.insert(lines, { text = biome.name, height = 0.17, color = C.Yellow })
        end
    end
    table.insert(lines, { text = "E outros!", height = 0.15, color = C.White })
    surfaceText(board, Enum.NormalId.Left, lines)

    -- Cenário (posições do TrackLayout, detalhes sorteados com semente fixa), agrupado em Models por faixa
    local decorRoot = folder(root, "Decor")
    local rng = Random.new(TrackLayout.SEED + 1)
    local zoneModels = {}
    for index, item in ipairs(layout.decor) do
        local cleared = false
        for _, c in ipairs(clearings) do
            if item.distance >= c[1] and item.distance <= c[2] and item.x >= c[3] and item.x <= c[4] then
                cleared = true
                break
            end
        end
        if cleared then continue end
        local zone = item.zone or 0
        local model = zoneModels[zone]
        if not model then
            model = Instance.new("Model")
            model.Name = ({ "Perto", "Meio", "Fundo" })[zone] or "Cenario"
            model.Parent = decorRoot
            zoneModels[zone] = model
        end
        local pos = TrackLayout.ToWorld(item.distance, item.x)
        -- Fora da faixa plana o chão sobe com as colinas (mesma conta do terreno); enterra um pouco o pé
        local ground = groundAt(pos.X, pos.Z)
        if math.abs(pos.X) > STRIP_HALF then
            ground -= 1.2 -- enterra um pouco o pé nas encostas
        end
        placeDecor(model, item, Vector3.new(pos.X, ground, pos.Z), rng)
        if index % 100 == 0 then
            RunService.Heartbeat:Wait() -- não travar o servidor
        end
    end

    local obstacleRoot = folder(root, "Obstacles")
    for _, item in ipairs(layout.obstacles) do
        local builder = OBSTACLES[item.type]
        if builder then
            builder(obstacleRoot, item, surfaceY)
        end
    end

    return surfaceY
end

-- ==================== API ====================

-- Monta tudo. Retorna a altura do chão da pista
function WorldBuilder.Build()
    buildLighting()
    buildGarage()
    return buildTrack()
end

return WorldBuilder
