--[[
    WorldBuilder.luau (ServerScriptService)
    Monta o mundo uma vez, quando o servidor inicia:
    - Iluminação (dia ensolarado, cores saturadas)
    - Começo do mapa (croqui do dono): 5 lotes de base em fila, virados para o pátio em funil que
      afunila até a largada (BasesConfig). Quem ocupa cada base é o BaseManager.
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
local BasesConfig = require(Config:WaitForChild("BasesConfig"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TrackLayout = require(Shared:WaitForChild("TrackLayout"))
local TerrainShape = require(Shared:WaitForChild("TerrainShape"))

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

-- ==================== TERRENO ====================
-- A pista é uma faixa plana (estrada + grama dos lados) com uma camada de voxels: célula de y = -4 a 0,
-- que o Roblox desenha com a superfície em y ≈ 2. Fora dela, colinas e montanhas até o horizonte.
-- As cores vêm de slots de material de terreno personalizados (Terrain:SetMaterialSlot): os métodos
-- Fill não pintam slots, então a pintura lê e reescreve SolidMaterialIndex/SolidOccupancy por região.

local VOXEL = 4
-- Até onde o terreno vai (horizonte). O resto (estrada, corredor, paredões) segue a rota da pista.
local WORLD_HALF_X = 384
local WORLD_MIN_Z = 64           -- atrás das bases: paredão e colinas (as bases ficam em z ~ 224 a 270)
local WORLD_EXTRA_Z = 240        -- além do fim da pista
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

-- Material da estrada pela lateral (terra, trechos escuros, marcas de pneu, pedrinhas e bordas)
local function stripMaterial(ids, lateral, distance, seed)
    local al = math.abs(lateral)
    if al <= 10.5 then
        if al > 4 and al <= 8 and math.noise(distance / 30, lateral > 0 and 0.37 or 1.37, seed) > 0.02 then
            return ids.ruts
        elseif math.noise(lateral / 9.3, distance / 9.3, seed + 3.1) > 0.4 then
            return ids.pebbles
        elseif math.noise(lateral / 41, distance / 41, seed + 1.7) > 0.34 then
            return ids.roadDark
        end
        return ids.road
    elseif al <= 14.5 then
        -- Borda: quase toda terra, com tufos de grama
        return math.noise(lateral / 6, distance / 13, seed + 5.3) > 0.28 and ids.grass or ids.edge
    end
    return math.noise(lateral / 6, distance / 11, seed + 7.9) > 0.12 and ids.edge or ids.grass
end

-- Funil (início da rua): terra clara com marcas de pneu que se abrem rumo às bases e pedrinhas;
-- sem os trechos escuros da estrada (vistos do alto, no funil largo, viravam manchas grandes)
local function funnelMaterial(ids, lateral, half, distance, seed)
    local scaled = lateral * 14.5 / half
    local al = math.abs(scaled)
    if al > 12.5 then
        return math.noise(lateral / 6, distance / 13, seed + 5.3) > 0.28 and ids.grass or ids.edge
    elseif al > 4.5 and al <= 7.5 and math.noise(distance / 30, scaled > 0 and 0.37 or 1.37, seed) > 0.3 then
        return ids.ruts
    elseif math.noise(lateral / 9.3, distance / 9.3, seed + 3.1) > 0.45 then
        return ids.pebbles
    end
    return ids.road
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

-- Lama: afunda um pouco no terreno (sem calombo nem rampa), na estrada e no campo
local MUD_DROP = 0.5

-- Rio atravessando o vale (feature "bridge" com river): canal em coordenadas de pista (segue a normal
-- da estrada na ponte), serpenteia longe da estrada, afina do lado sem cachoeira e tem um vau raso.
local RIVER_BED = -9          -- nível do fundo em relação à estrada na ponte (superfície ≈ nível + 2)
local RIVER_WATER = -2.5      -- nível da água (superfície ≈ 0,5 abaixo do tabuleiro)
local RIVER_MEANDER = 9       -- quanto o rio serpenteia longe da estrada (perto da ponte fica reto)
local FORD_DEPTH = 1.4        -- profundidade da água no vau (o jipe passa espirrando, sem afundar)

local function riverCenter(feature)
    return feature.distance + feature.length / 2
end

-- Desvio do meio do rio (em distância) e meia largura numa lateral
local function riverShape(river, lateral)
    local away = smooth((math.abs(lateral) - 30) / 40)
    local offset = math.sin(lateral / 37) * RIVER_MEANDER * away
    local half = river.halfWidth
    if river.waterfallSide and math.sign(lateral) ~= river.waterfallSide then
        half *= 1 - 0.7 * smooth((math.abs(lateral) - (river.extent - 50)) / 50)
    end
    return offset, half
end

-- Terreno inteiro num escritor só: estrada (seguindo a rota), campo aberto, paredões, colinas,
-- montanhas, rio, vau e lamas. Tudo em coordenadas de pista (TrackLayout.ProjectXZ + TerrainShape).
local function buildWorldTerrain(layout, biomeTerrain)
    local ids = resolvePalette(biomeTerrain)
    local hills = biomeTerrain.hills or { height = 16, mountainHeight = 120 }
    local seed = TrackLayout.SEED % 991 + 0.37
    local noiseSeed = TrackLayout.SEED % 997 + 0.123
    local total = TrackLayout.GetLength()

    -- Lamas agrupadas por faixa de distância (consulta rápida por coluna)
    local BUCKET = 32
    local mudBuckets = {}
    for _, o in ipairs(layout.obstacles) do
        if o.type == "mud" then
            local m = { d = o.distance, x = o.x, halfL = o.length / 2, halfW = o.width / 2, offroad = o.offroad }
            for b = math.floor((o.distance - m.halfL - 3) / BUCKET), math.floor((o.distance + m.halfL + 3) / BUCKET) do
                mudBuckets[b] = mudBuckets[b] or {}
                table.insert(mudBuckets[b], m)
            end
        end
    end
    local rivers = {}
    for _, feature in ipairs(layout.features) do
        if feature.river then
            local center = riverCenter(feature)
            table.insert(rivers, { river = feature.river, center = center, base = TrackLayout.Elevation(center) })
        end
    end

    -- Nível, tipo, material e água de uma coluna. kind: "road", "field", "mud" ou "river"
    local function column(cx, cz, hint)
        local d, l, newHint = TrackLayout.ProjectXZ(cx, cz, hint)
        local level = TerrainShape.HeightAt(d, l, cx, cz)
        local al = math.abs(l)
        local kind, material = "field", nil
        if d < 0 then
            -- Atrás da largada: o funil (início da rua) é de terra, abrindo até as bases; as faixas e
            -- marcas de pneu se abrem junto (lateral escalada para a meia largura da rua)
            if d >= BasesConfig.RowFront - 2 then
                local half = BasesConfig.FunnelHalf(d)
                if al <= half + 0.5 then
                    kind, material = "road", funnelMaterial(ids, l, half, d, seed)
                end
            elseif al <= BasesConfig.RowHalf() + BasesConfig.Funnel.margin + 4 then
                -- Embaixo das bases: terra (a grama animada do terreno atravessava os pisos)
                kind, material = "road", ids.edge
            end
        elseif al <= TerrainShape.ROAD_FLAT + 0.5 and TerrainShape.OutsideDistance(d, l) <= 0 then
            kind, material = "road", stripMaterial(ids, l, d, seed)
        end
        local bucket = mudBuckets[math.floor(d / BUCKET)]
        if bucket then
            for _, m in ipairs(bucket) do
                local dd, dl = math.abs(d - m.d), math.abs(l - m.x)
                if dd <= m.halfL - 1 and dl <= m.halfW - 1 then
                    level -= MUD_DROP
                    kind, material = "mud", ids.mud
                    break
                elseif kind == "road" and not m.offroad and al <= 10.5 and dd <= m.halfL + 2 and dl <= m.halfW + 2 then
                    material = ids.ruts -- terra molhada em volta da lama
                end
            end
        end
        local water = nil
        for _, r in ipairs(rivers) do
            local river = r.river
            if al <= river.extent then
                local offset, half = riverShape(river, l)
                local t = math.abs(d - (r.center + offset))
                local ford = 0
                if river.ford then
                    ford = 1 - smooth((math.abs(l - river.ford.x) - river.ford.half) / 8)
                end
                local bank = river.bank + 8 * ford
                if t <= half + bank then
                    local waterLevel = r.base + RIVER_WATER
                    local bed = r.base + RIVER_BED
                    -- A superfície da água fica no nível do líquido; a do chão, ~2 acima do nível sólido
                    bed += ((waterLevel - 2 - FORD_DEPTH) - bed) * ford
                    if t <= half then
                        level = bed
                    else
                        level = bed + (level - bed) * smooth((t - half) / bank)
                    end
                    kind = "river"
                    material = t <= half and (ford > 0.5 and ids.pebbles or ids.cliff) or ids.edge
                    water = waterLevel
                end
            end
        end
        return level, kind, material, water, newHint
    end

    local function writeChunk(x0, x1, z0, z1)
        local nx, nz = (x1 - x0) / VOXEL, (z1 - z0) / VOXEL
        local levels, kinds, mats, waters = {}, {}, {}, {}
        local minLevel, maxLevel = math.huge, -math.huge
        local rowHint = nil
        for i = 0, nx + 1 do
            levels[i], kinds[i], mats[i], waters[i] = {}, {}, {}, {}
            local cx = x0 + (i - 0.5) * VOXEL
            local hint = rowHint
            for k = 0, nz + 1 do
                local cz = z0 + (k - 0.5) * VOXEL
                local level, kind, material, water, newHint = column(cx, cz, hint)
                hint = newHint
                if k == 0 then rowHint = newHint end
                levels[i][k] = level
                if i >= 1 and i <= nx and k >= 1 and k <= nz then
                    kinds[i][k], mats[i][k], waters[i][k] = kind, material, water
                    minLevel = math.min(minLevel, level)
                    maxLevel = math.max(maxLevel, level, water or level)
                end
            end
        end

        local bottom = math.floor((minLevel - 8) / VOXEL) * VOXEL
        local top = math.ceil((maxLevel + 4) / VOXEL) * VOXEL
        local ny = (top - bottom) / VOXEL
        local materials, occupancy, liquid = table.create(nx), table.create(nx), table.create(nx)
        for i = 1, nx do
            local matX, occX, liqX = table.create(ny), table.create(ny), table.create(ny)
            materials[i], occupancy[i], liquid[i] = matX, occX, liqX
            for j = 1, ny do
                matX[j], occX[j], liqX[j] = table.create(nz, 0), table.create(nz, 0), table.create(nz, 0)
            end
            local cx = x0 + (i - 0.5) * VOXEL
            for k = 1, nz do
                local cz = z0 + (k - 0.5) * VOXEL
                local h = levels[i][k]
                local surface = mats[i][k]
                if kinds[i][k] == "field" then
                    local slope = math.max(math.abs(levels[i + 1][k] - levels[i - 1][k]), math.abs(levels[i][k + 1] - levels[i][k - 1])) / (2 * VOXEL)
                    if slope > 1.15 or h > hills.mountainHeight * 0.8 then
                        surface = ids.rock
                    elseif slope > 0.78 then
                        surface = ids.cliff
                    elseif math.noise(cx / 47, cz / 47, noiseSeed + 9.4) > 0.12 then
                        surface = ids.grassDark
                    else
                        surface = ids.grass
                    end
                end
                local water = waters[i][k]
                for j = 1, ny do
                    local cellBottom = bottom + (j - 1) * VOXEL
                    local fill = math.clamp((h - cellBottom) / VOXEL, 0, 1)
                    if fill > 0 then
                        occupancy[i][j][k] = fill
                        -- Só a casca de cima aparece; por dentro, rocha
                        materials[i][j][k] = (cellBottom + VOXEL >= h - VOXEL) and surface or ids.rock
                    end
                    if water then
                        local wet = math.clamp((water - cellBottom) / VOXEL, 0, 1)
                        liquid[i][j][k] = math.max(0, wet - fill)
                    end
                end
            end
        end
        local region = Region3.new(Vector3.new(x0, bottom, z0), Vector3.new(x1, top, z1))
        Workspace.Terrain:WriteVoxelChannels(region, VOXEL, { SolidMaterialIndex = materials, SolidOccupancy = occupancy, LiquidOccupancy = liquid })
    end

    local maxZ = math.ceil((TrackLayout.RoadPoint(total + 40, 0).Z + WORLD_EXTRA_Z) / VOXEL) * VOXEL
    local written = 0
    for _, xs in ipairs(chunkEdges(-WORLD_HALF_X, WORLD_HALF_X)) do
        for _, zs in ipairs(chunkEdges(WORLD_MIN_Z, maxZ)) do
            writeChunk(xs[1], xs[2], zs[1], zs[2])
            written += 1
            if written % 6 == 0 then
                RunService.Heartbeat:Wait() -- não travar o servidor
            end
        end
    end
end

-- ==================== PISTA ====================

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

-- Cercas de enfeite dos dois lados da estrada, só em trechos curtos (largada, ponte). No mapa aberto
-- elas não são barreira. Os postes seguem a curva; cada trilho liga dois postes vizinhos.
local function buildFences(root, segments, surfaceY)
    if #segments == 0 then return end
    local fences = Instance.new("Model")
    fences.Name = "Fences"
    fences.Parent = root
    local x = TrackLayout.ROAD_WIDTH / 2 + 0.8
    local lift = Vector3.new(0, surfaceY, 0)
    for _, side in ipairs({ -1, 1 }) do
        for _, segment in ipairs(segments) do
            local previous = nil
            local d = segment[1]
            while d <= segment[2] + 0.01 do
                local frame = TrackLayout.FlatFrame(d, side * x) + lift
                part(fences, "FencePost", Vector3.new(0.9, 3, 0.9), frame * CFrame.new(0, 1.5, 0), C.Wood, Enum.Material.WoodPlanks, { collide = true })
                local here = frame.Position
                if previous then
                    local length = (here - previous).Magnitude
                    local middle = (here + previous) / 2
                    for _, y in ipairs({ 1.0, 2.1 }) do
                        part(fences, "FenceRail", Vector3.new(0.4, 0.5, length), CFrame.lookAt(middle, here) + Vector3.new(0, y, 0),
                            C.WoodDark, Enum.Material.WoodPlanks, { collide = true })
                    end
                end
                previous = here
                d += FENCE_POST_EVERY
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

-- Ponte de madeira com corrimão de corda e lampiões (referências 07 e 09). O tabuleiro segue o
-- referencial da estrada no meio da ponte, na altura dela, e passa 2 studs para dentro da estrada em
-- cada ponta: sem degrau.
local ROPE = Color3.fromRGB(214, 180, 120)

local function buildBridge(root, feature, surfaceY)
    local bridge = Instance.new("Model")
    bridge.Name = "Bridge"
    bridge.Parent = root
    local length = feature.length + 4
    local cf = TrackLayout.Frame(feature.distance + feature.length / 2) + Vector3.new(0, surfaceY, 0)
    local halfWidth = TrackLayout.ROAD_WIDTH / 2 + 1
    local deckThickness = 0.8

    -- Tabuleiro: colide e aparece no raycast (os efeitos de pista não espirram água por baixo)
    local deck = part(bridge, "Deck", Vector3.new(halfWidth * 2, deckThickness, length), cf * CFrame.new(0, -deckThickness / 2, 0),
        Color3.fromRGB(150, 100, 58), Enum.Material.WoodPlanks, { collide = true, query = true })
    deck.CastShadow = true
    -- Vigas por baixo e tábuas mais escuras de enfeite
    for _, x in ipairs({ -halfWidth + 2, halfWidth - 2 }) do
        part(bridge, "Beam", Vector3.new(1.2, 1.4, length), cf * CFrame.new(x, -deckThickness - 0.7, 0), C.WoodDark, Enum.Material.Wood, { noShadow = true })
    end
    for i = 1, 4 do
        part(bridge, "Plank", Vector3.new(halfWidth * 2 - 0.2, 0.06, 1.2), cf * CFrame.new(0, 0.03, -length / 2 + i * length / 5),
            Color3.fromRGB(118, 76, 42), Enum.Material.WoodPlanks, { noShadow = true })
    end

    for _, side in ipairs({ -1, 1 }) do
        local x = side * (halfWidth - 0.5)
        -- Postes do corrimão
        local posts = 6
        for i = 0, posts do
            part(bridge, "RailPost", Vector3.new(0.9, 3.2, 0.9), cf * CFrame.new(x, 1.6, -length / 2 + 1 + i * (length - 2) / posts), C.WoodDark, Enum.Material.WoodPlanks)
        end
        -- Cordas
        for _, y in ipairs({ 1.3, 2.6 }) do
            part(bridge, "Rope", Vector3.new(length - 2, 0.3, 0.3), cf * CFrame.new(x, y, 0) * CFrame.Angles(0, math.rad(90), 0),
                ROPE, Enum.Material.Fabric, { shape = Enum.PartType.Cylinder, noShadow = true })
        end
        -- Parede invisível: segura o carro na ponte
        local wall = part(bridge, "Guard", Vector3.new(0.6, 4, length), cf * CFrame.new(x, 2, 0), C.White, nil, { collide = true, noShadow = true })
        wall.Transparency = 1
        -- Lampiões nas quatro pontas (Neon, sem luz dinâmica)
        for _, z in ipairs({ -length / 2 - 1, length / 2 + 1 }) do
            part(bridge, "LampPost", Vector3.new(0.6, 6, 0.6), cf * CFrame.new(side * (halfWidth + 0.8), 3, z), C.Dark, Enum.Material.Metal, { collide = true })
            part(bridge, "LampArm", Vector3.new(1.4, 0.3, 0.3), cf * CFrame.new(side * (halfWidth + 0.3), 5.9, z), C.Dark, Enum.Material.Metal, { noShadow = true })
            part(bridge, "Lamp", Vector3.new(0.8, 1, 0.8), cf * CFrame.new(side * (halfWidth - 0.3), 5.3, z), Color3.fromRGB(255, 205, 110), Enum.Material.Neon, { noShadow = true })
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

-- Todos recebem cf = posição no chão já virada no rumo da estrada (+ rotation do item)

-- Torre de vigia de madeira com telhado vermelho e lampião (referência 11)
function LANDMARKS.watchtower(root, item, cf)
    local tower = Instance.new("Model")
    tower.Name = "Watchtower"
    tower.Parent = root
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
function LANDMARKS.tent(root, item, cf)
    local tent = Instance.new("Model")
    tent.Name = "Tent"
    tent.Parent = root
    local orange = Color3.fromRGB(240, 140, 40)
    part(tent, "TentSide", Vector3.new(6, 3.6, 2.6), cf * CFrame.new(0, 1.8, -1.3), orange, Enum.Material.Fabric, { class = "WedgePart" })
    part(tent, "TentSide", Vector3.new(6, 3.6, 2.6), cf * CFrame.new(0, 1.8, 1.3) * CFrame.Angles(0, math.rad(180), 0), Color3.fromRGB(220, 120, 30), Enum.Material.Fabric, { class = "WedgePart" })
    part(tent, "Door", Vector3.new(0.1, 2.4, 1.6), cf * CFrame.new(3.02, 1.2, 0), Color3.fromRGB(90, 50, 20), Enum.Material.Fabric, { noShadow = true })
end

-- Estandarte vermelho com montanha branca (referência 11)
function LANDMARKS.banner(root, item, cf)
    local banner = Instance.new("Model")
    banner.Name = "Banner"
    banner.Parent = root
    part(banner, "Pole", Vector3.new(0.4, 9, 0.4), cf * CFrame.new(0, 4.5, 0), C.WoodDark, Enum.Material.Wood)
    part(banner, "Arm", Vector3.new(0.3, 0.3, 3.2), cf * CFrame.new(0, 8.6, 1.5), C.WoodDark, Enum.Material.Wood, { noShadow = true })
    local cloth = part(banner, "Cloth", Vector3.new(0.1, 4, 2.8), cf * CFrame.new(0, 6.5, 1.6), Color3.fromRGB(200, 40, 40), Enum.Material.Fabric)
    surfaceText(cloth, item.x > 0 and Enum.NormalId.Left or Enum.NormalId.Right, { { text = "▲", height = 0.8, color = C.White } })
end

-- Placa de madeira com texto virado para a estrada
function LANDMARKS.sign(root, item, cf)
    local sign = Instance.new("Model")
    sign.Name = "Sign"
    sign.Parent = root
    part(sign, "Post", Vector3.new(0.5, 4.5, 0.5), cf * CFrame.new(0, 2.25, 0), C.WoodDark, Enum.Material.Wood)
    local board = part(sign, "Board", Vector3.new(0.3, 1.8, 5), cf * CFrame.new(0, 4.2, 0) * CFrame.Angles(0, math.rad(item.x > 0 and -20 or 20), 0),
        C.Wood, Enum.Material.WoodPlanks)
    surfaceText(board, item.x > 0 and Enum.NormalId.Left or Enum.NormalId.Right, { { text = item.text or "", height = 0.8, color = C.Yellow } })
end

-- Paredão de rocha (terreno) com cachoeira virada para a estrada. Núcleo de bloco + bolas de rocha
-- nos cantos (silhueta orgânica). A cortina fica 3 studs à frente da face: o terreno arredonda a face
-- do bloco para fora (grade de 4 studs) e engoliria uma cortina colada nela.
function LANDMARKS.waterfall_cliff(root, item, cf)
    local model = Instance.new("Model")
    model.Name = "WaterfallCliff"
    model.Parent = root
    local height = item.height or 40
    local ground = cf.Position
    local facing = (item.x > 0 and -1 or 1) * cf.RightVector -- para a estrada
    local back = -facing
    local along = cf.LookVector
    local up = Vector3.yAxis
    local rotation = cf.Rotation
    local terrain = Workspace.Terrain
    terrain:FillBlock(CFrame.new(ground + back * 11 + up * (height / 2 - 4)) * rotation, Vector3.new(22, height + 8, 30), Enum.Material.Limestone)
    for _, dz in ipairs({ -12, 0, 12 }) do
        terrain:FillBall(ground + back * 13 + up * (height - 2) + along * dz, 10, Enum.Material.Limestone)
    end
    for _, dz in ipairs({ -19, 19 }) do
        terrain:FillBall(ground + back * 8 + up * 4 + along * dz, 12, Enum.Material.Limestone)
        terrain:FillBall(ground + back * 10 + up * (height * 0.55) + along * (dz * 0.8), 9, Enum.Material.Limestone)
    end
    -- Laguinho na base
    terrain:FillBlock(CFrame.new(ground + facing * 7 - up) * rotation, Vector3.new(14, 3, 16), Enum.Material.Water)
    waterfallSheet(model, ground + facing * 3 + up * (height - 2), height - 2, 9, facing)
end

-- Arco neon atravessando a estrada (de pé, virado no rumo da estrada)
local function buildArch(root, distance, surfaceY, color, lines)
    local half = TrackLayout.ROAD_WIDTH / 2 - 0.5
    local height = 10
    local cf = TrackLayout.FlatFrame(distance) + Vector3.new(0, surfaceY, 0)
    for _, side in ipairs({ -1, 1 }) do
        part(root, "ArchPillar", Vector3.new(1, height, 1), cf * CFrame.new(side * half, height / 2, 0), color, Enum.Material.Neon, { noShadow = true })
    end
    local top = part(root, "ArchTop", Vector3.new(half * 2 + 1, 1.4, 1), cf * CFrame.new(0, height, 0), color, Enum.Material.Neon, { noShadow = true })
    -- Bandeiras quadriculadas cruzadas nas pontas do arco (referências 08 e 11)
    for _, side in ipairs({ -1, 1 }) do
        checkeredFlag(root, cf * CFrame.new(side * (half - 0.5), height + 0.7, 0) * CFrame.Angles(0, 0, math.rad(-side * 18)), side < 0)
    end
    if lines then
        local board = part(root, "ArchBoard", Vector3.new(14, 3, 0.4), cf * CFrame.new(0, height + 2.2, 0), C.Dark)
        surfaceText(board, Enum.NormalId.Front, lines)
    end
    return top
end

-- ==================== BASES E FUNIL ====================
-- Croqui do dono (docs/referencias-visuais/12): 5 bases em fila, viradas para um pátio em funil que
-- afunila até a largada. Aqui só o que é fixo (chão, cercadinho, placa, vaga do jipe); quem ocupa a
-- base, o jipe estacionado e os textos da placa ficam com o BaseManager, e os bichos com o BaseView
-- (cliente). Tudo ancorado, sem luz, poucas peças por base.

local HEDGE = Color3.fromRGB(64, 150, 58)
local PAD = Color3.fromRGB(150, 154, 166)
local BASE_FLOOR = Color3.fromRGB(226, 206, 160)
local PEN_GRASS = Color3.fromRGB(120, 196, 76)

-- Referencial no chão de um ponto atrás da largada (d < 0), virado para a largada
local function plazaFrame(distance, lateral, surfaceY)
    return TrackLayout.FlatFrame(distance, lateral) + Vector3.new(0, surfaceY, 0)
end

-- Cerca entre dois pontos do chão (postes a cada `every` studs e dois trilhos)
local function fenceLine(parent, a, b, every, color, railColor)
    local length = (b - a).Magnitude
    local count = math.max(1, math.ceil(length / every))
    local previous = nil
    for i = 0, count do
        local here = a:Lerp(b, i / count)
        part(parent, "FencePost", Vector3.new(0.9, 3, 0.9), CFrame.new(here + Vector3.new(0, 1.5, 0)), color, Enum.Material.WoodPlanks, { collide = true })
        if previous then
            local middle = (here + previous) / 2
            for _, y in ipairs({ 1.0, 2.1 }) do
                part(parent, "FenceRail", Vector3.new(0.4, 0.5, (here - previous).Magnitude), CFrame.lookAt(middle, here) + Vector3.new(0, y, 0),
                    railColor, Enum.Material.WoodPlanks, { collide = true })
            end
        end
        previous = here
    end
end

-- Bordas inclinadas do funil: das bases de fora até a cerca da estrada, na largada
local function buildFunnel(root, surfaceY)
    local model = Instance.new("Model")
    model.Name = "Funnel"
    model.Parent = root
    local wide = BasesConfig.RowHalf() + BasesConfig.Funnel.margin
    for _, side in ipairs({ -1, 1 }) do
        local from = plazaFrame(BasesConfig.RowFront, side * wide, surfaceY).Position
        local to = plazaFrame(0, side * (TrackLayout.ROAD_WIDTH / 2 + 0.8), surfaceY).Position
        fenceLine(model, from, to, FENCE_POST_EVERY, C.Wood, C.WoodDark)
        -- Fecha o lado da fila até o paredão (a base de fora não fica aberta para o mato)
        local back = plazaFrame(BasesConfig.RowBack() - 2, side * wide, surfaceY).Position
        fenceLine(model, back, from, FENCE_POST_EVERY, C.Wood, C.WoodDark)
    end
    -- Faixa de largada pintada no chão do funil (a linha vermelha do croqui é o arco LARGADA)
    part(model, "StartStripe", Vector3.new(TrackLayout.ROAD_WIDTH, 0.12, 1.6), plazaFrame(-0.8, 0, surfaceY) * CFrame.new(0, 0.06, 0), C.White, nil, { noShadow = true })

    -- Enfeites (o funil era um terrão vazio): trilha de pedras claras no meio, das bases até a
    -- largada; flores junto às cercas; bandeirinhas nas bordas. Tudo sem colisão nem sombra (~60 peças)
    local decor = Instance.new("Model")
    decor.Name = "FunnelDecor"
    decor.Parent = model
    local rng = Random.new(1207)
    for d = BasesConfig.RowFront + 8, -6, 7 do
        part(decor, "PathStone", Vector3.new(3.2, 0.14, 2.2), plazaFrame(d, rng:NextNumber(-0.6, 0.6), surfaceY) * CFrame.new(0, 0.07, 0) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), 0),
            Color3.fromRGB(214, 200, 170), Enum.Material.Slate, { noShadow = true })
    end
    local FLOWERS = { Color3.fromRGB(255, 90, 120), Color3.fromRGB(255, 210, 60), Color3.fromRGB(245, 245, 250), Color3.fromRGB(170, 110, 255) }
    local BUNTING = { C.Red, C.Yellow, Color3.fromRGB(60, 160, 255), Color3.fromRGB(80, 200, 90) }
    for _, side in ipairs({ -1, 1 }) do
        for i = 1, 6 do
            local d = BasesConfig.RowFront * (i - 0.5) / 6
            local inner = side * (BasesConfig.FunnelHalf(d) - 2.5)
            for k = 1, 3 do
                part(decor, "Flower", Vector3.new(1.1, 1.1, 1.1), plazaFrame(d + rng:NextNumber(-1.5, 1.5), inner + rng:NextNumber(-1, 1), surfaceY) * CFrame.new(0, 0.4 + k * 0.05, 0),
                    FLOWERS[rng:NextInteger(1, #FLOWERS)], Enum.Material.SmoothPlastic, { noShadow = true })
            end
            if i % 2 == 0 then
                local pole = plazaFrame(d, side * (BasesConfig.FunnelHalf(d) - 0.8), surfaceY)
                part(decor, "FlagPole", Vector3.new(0.45, 10, 0.45), pole * CFrame.new(0, 5, 0), C.White, nil, { noShadow = true })
                part(decor, "Flag", Vector3.new(0.15, 2.4, 3.6), pole * CFrame.new(0, 8.6, 1.8), BUNTING[(i / 2 + (side > 0 and 1 or 0)) % #BUNTING + 1], Enum.Material.Fabric, { noShadow = true })
            end
        end
    end

    -- Placa de ranking do servidor (pedido do dono): lado direito do funil para quem olha da base
    -- para a largada (lateral negativa = direita do motorista). A frente (−Z) olha para as bases.
    -- O servidor só monta a placa; o BaseUI (cliente) escreve os nomes e rendas, como no ranking da tela.
    local rd = BasesConfig.RowFront * 0.62
    local rankFrame = plazaFrame(rd, -(BasesConfig.FunnelHalf(rd) - 7), surfaceY) * CFrame.Angles(0, math.rad(-20), 0)
    local rankModel = Instance.new("Model")
    rankModel.Name = "RankingBoard"
    rankModel.Parent = model
    -- Grande: é lida de dentro das bases, a ~60 studs
    for _, x in ipairs({ -10.5, 10.5 }) do
        part(rankModel, "Post", Vector3.new(1, 19, 1), rankFrame * CFrame.new(x, 9.5, 0.5), C.WoodDark, Enum.Material.WoodPlanks, { collide = true })
    end
    local board = part(rankModel, "Board", Vector3.new(22, 13, 0.6), rankFrame * CFrame.new(0, 11.5, 0), C.Dark, nil, { collide = true })
    part(rankModel, "Roof", Vector3.new(23.5, 0.7, 1.8), rankFrame * CFrame.new(0, 18.4, 0.2), C.Yellow, nil, {})
    local gui = Instance.new("SurfaceGui")
    gui.Name = "Ranking"
    gui.Face = Enum.NormalId.Front
    gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    gui.PixelsPerStud = 24
    gui.LightInfluence = 0
    gui.MaxDistance = BasesConfig.SignMaxDistance
    gui.Parent = board
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 4)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = gui
    for i = 0, BasesConfig.Count do
        local label = Instance.new("TextLabel")
        label.Name = i == 0 and "Title" or ("Row" .. i)
        label.LayoutOrder = i
        label.BackgroundTransparency = 1
        label.Size = UDim2.new(0.94, 0, i == 0 and 0.18 or 0.115, 0)
        label.Text = i == 0 and "RANKING  $/s" or ""
        label.TextScaled = true
        label.Font = Enum.Font.FredokaOne
        label.TextColor3 = i == 0 and C.Yellow or C.White
        label.TextXAlignment = i == 0 and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
        label.Parent = gui
        local stroke = Instance.new("UIStroke")
        stroke.Thickness = 3
        stroke.Parent = label
    end
end

-- Um lote de base (sem dono): chão, faixa colorida, cercadinho, placa, vaga e ponto de nascer.
-- Atributos lidos pelo BaseManager (servidor) e pelo BaseView (cliente).
local function buildBasePlot(root, index, surfaceY)
    local lateral = BasesConfig.LateralOf(index)
    local centerD = BasesConfig.RowFront - BasesConfig.Depth / 2
    local origin = plazaFrame(centerD, lateral, surfaceY) -- +Z local = para a frente (o funil)
    local width, depth = BasesConfig.Width, BasesConfig.Depth

    local model = Instance.new("Model")
    model.Name = "Base_" .. index
    model.WorldPivot = origin
    model:SetAttribute("Index", index)
    model:SetAttribute("OwnerId", 0)
    model:SetAttribute("OwnerName", "")
    model:SetAttribute("Income", 0)
    model:SetAttribute("Display", "[]")
    model.Parent = root

    -- Chão de terra batida clara e faixa na cor da base em volta (fica cinza quando vazia)
    part(model, "Floor", Vector3.new(width, 0.4, depth), origin * CFrame.new(0, 0.1, 0), BASE_FLOOR, Enum.Material.Sand, { collide = true, query = true })
    local trim = Instance.new("Model")
    trim.Name = "Trim"
    trim.Parent = model
    for _, spec in ipairs({
        { Vector3.new(width, 0.5, 1), CFrame.new(0, 0.15, -depth / 2 + 0.5) },
        { Vector3.new(1, 0.5, depth), CFrame.new(-width / 2 + 0.5, 0.15, 0) },
        { Vector3.new(1, 0.5, depth), CFrame.new(width / 2 - 0.5, 0.15, 0) },
    }) do
        part(trim, "Trim", spec[1], origin * spec[2], BasesConfig.NeutralColor, nil, { noShadow = true })
    end

    -- Vaga do jipe: placa de concreto com duas faixas brancas, virada para a LARGADA. Reta para o funil,
    -- quem saía de uma base de lado acelerando reto prendia no poste do arco da largada
    local parking = BasesConfig.Parking
    local parkPos = (origin * CFrame.new(parking.X, 0, parking.Z)).Position
    local toStart = plazaFrame(0, 0, surfaceY).Position - parkPos
    toStart = Vector3.new(toStart.X, 0, toStart.Z).Unit
    local parkFrame = CFrame.lookAt(parkPos, parkPos - toStart) -- +Z (frente do jipe) aponta para a largada
    part(model, "ParkingPad", Vector3.new(12, 0.42, 14), parkFrame * CFrame.new(0, 0.12, 0), PAD, Enum.Material.Concrete, { collide = true, query = true, noShadow = true })
    for _, side in ipairs({ -1, 1 }) do
        part(model, "ParkingLine", Vector3.new(0.5, 0.44, 13), parkFrame * CFrame.new(side * 5.4, 0.13, 0), C.White, nil, { noShadow = true })
    end

    -- Cercadinho: grama por dentro, cerca de madeira colorida em volta (sem portão: os bichos são só visuais)
    local pen = BasesConfig.Pen
    local penCenter = origin * CFrame.new(pen.center.X, 0, pen.center.Y)
    part(model, "PenGrass", Vector3.new(pen.size.X, 0.44, pen.size.Y), penCenter * CFrame.new(0, 0.14, 0), PEN_GRASS, Enum.Material.Grass, { collide = true, query = true, noShadow = true })
    local fence = Instance.new("Model")
    fence.Name = "PenFence"
    fence.Parent = model
    local hx, hz = pen.size.X / 2, pen.size.Y / 2
    local corners = {
        (penCenter * CFrame.new(-hx, 0.3, -hz)).Position, (penCenter * CFrame.new(hx, 0.3, -hz)).Position,
        (penCenter * CFrame.new(hx, 0.3, hz)).Position, (penCenter * CFrame.new(-hx, 0.3, hz)).Position,
    }
    for i = 1, 4 do
        fenceLine(fence, corners[i], corners[i % 4 + 1], 8, C.White, BasesConfig.NeutralColor)
    end
    model:SetAttribute("PenCFrame", penCenter * CFrame.new(0, 0.36, 0)) -- chão de dentro do cercado
    model:SetAttribute("PenSize", pen.size)

    -- Placa grande atrás do cercado: nome e renda (o BaseManager escreve)
    local sign = BasesConfig.Sign
    local signBase = origin * CFrame.new(sign.center)
    for _, side in ipairs({ -1, 1 }) do
        part(model, "SignPost", Vector3.new(0.8, sign.height, 0.8), signBase * CFrame.new(side * (sign.size.X / 2 - 1.5), sign.height / 2, 0), C.WoodDark, Enum.Material.WoodPlanks, { collide = true })
    end
    local board = part(model, "SignBoard", Vector3.new(sign.size.X, sign.size.Y, 0.6), signBase * CFrame.new(0, sign.height, 0), BasesConfig.NeutralColor, nil, { collide = true })
    local gui = Instance.new("SurfaceGui")
    gui.Name = "SignGui"
    gui.Face = Enum.NormalId.Front
    -- A frente de uma peça é o −Z dela; a placa precisa olhar para o funil (+Z da base)
    board.CFrame = board.CFrame * CFrame.Angles(0, math.pi, 0)
    gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    gui.PixelsPerStud = 24
    gui.LightInfluence = 0
    gui.MaxDistance = BasesConfig.SignMaxDistance
    gui.Parent = board
    local function signLabel(name, text, y, h, color)
        local label = Instance.new("TextLabel")
        label.Name = name
        label.BackgroundTransparency = 1
        label.Size = UDim2.new(1, -24, h, 0)
        label.Position = UDim2.new(0, 12, y, 0)
        label.Text = text
        label.TextScaled = true
        label.Font = Enum.Font.FredokaOne
        label.TextColor3 = color
        label.Parent = gui
        local stroke = Instance.new("UIStroke")
        stroke.Thickness = 4
        stroke.Parent = label
        return label
    end
    signLabel("OwnerName", "BASE LIVRE", 0.06, 0.5, C.White)
    signLabel("Income", "", 0.56, 0.38, Color3.fromRGB(150, 255, 120))

    -- Sebe baixa entre esta base e a próxima (do fundo até a frente do cercado; a vaga fica aberta)
    if index < BasesConfig.Count then
        local x = width / 2 + BasesConfig.Gap / 2
        local length = depth * 0.62
        part(model, "Hedge", Vector3.new(2.4, 2.4, length), origin * CFrame.new(x, 1.2, -depth / 2 + length / 2), HEDGE, Enum.Material.Grass, { collide = true })
    end

    -- Onde o dono nasce e onde o jipe estaciona (o BaseManager usa)
    -- (virado para o funil, como o jipe: o −Z do CFrame é a frente do boneco)
    model:SetAttribute("SpawnCFrame", origin * CFrame.new(BasesConfig.Spawn) * CFrame.new(0, 3.2, 0) * CFrame.Angles(0, math.pi, 0))
    model:SetAttribute("ParkingCFrame", parkFrame * CFrame.new(0, 0.33, 0)) -- topo da vaga, virado para a largada
    return model
end

local function buildBases(surfaceY)
    local root = folder(Workspace, "Bases")
    for index = 1, BasesConfig.Count do
        buildBasePlot(root, index, surfaceY)
    end
    -- Nascer de reserva (quem fica sem base): no funil, perto da largada
    local spawn = Instance.new("SpawnLocation")
    spawn.Name = "FunnelSpawn"
    spawn.Size = Vector3.new(6, 0.4, 6)
    spawn.CFrame = plazaFrame(-40, 0, surfaceY) * CFrame.new(0, 0.2, 0)
    spawn.Anchored = true
    spawn.CanCollide = false
    spawn.Transparency = 1
    spawn.Duration = 0
    spawn.Neutral = true
    for _, child in ipairs(spawn:GetChildren()) do
        if child:IsA("Decal") then child:Destroy() end
    end
    spawn.Parent = root
    return root
end

-- Ponto atrás da largada que está no funil ou nas bases (sem cenário em cima)
local function inPlaza(distance, lateral)
    if distance >= 0 then return false end
    if distance >= BasesConfig.RowFront then
        return math.abs(lateral) <= BasesConfig.FunnelHalf(distance) + 6
    end
    return math.abs(lateral) <= BasesConfig.RowHalf() + BasesConfig.Funnel.margin + 6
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

-- Pedra grande (1 peça, forma sorteada). solid = colide (no campo aberto)
function DECOR.boulder(root, pos, scale, rotation, rng, solid)
    local size = Vector3.new(rng:NextNumber(3, 5), rng:NextNumber(2, 3.5), rng:NextNumber(3, 5)) * scale
    part(root, "Boulder", size, CFrame.new(pos + Vector3.new(0, size.Y / 2 - 0.4, 0)) * CFrame.Angles(0, math.rad(rotation), rng:NextNumber(-0.2, 0.2)),
        Color3.fromRGB(132, 128, 122), Enum.Material.Slate, { collide = solid })
end

-- Pedrinha baixa perto da estrada (1 peça, sem sombra, sem colisão)
function DECOR.rock_small(root, pos, scale, rotation, rng)
    local size = Vector3.new(rng:NextNumber(1.2, 2), rng:NextNumber(0.8, 1.3), rng:NextNumber(1.2, 2)) * scale
    part(root, "SmallRock", size, CFrame.new(pos + Vector3.new(0, size.Y / 2 - 0.3, 0)) * CFrame.Angles(0, math.rad(rotation), 0),
        Color3.fromRGB(140, 136, 128), Enum.Material.Slate, { noShadow = true })
end

-- Tipos antigos do BiomesConfig.decor continuam funcionando
local DECOR_ALIAS = { tree = "tree_oak" }

-- solid = só o tronco (Base) colide: no campo aberto o jipe bate na árvore em vez de atravessar
local function placeDecor(root, item, pos, rng, solid)
    local kind = DECOR_ALIAS[item.type] or item.type
    if DECOR[kind] then
        DECOR[kind](root, pos, item.scale or 1, item.rotation or 0, rng, solid)
        return
    end
    local template = buildTemplates()[kind]
    if template then
        local clone = placeTemplate(root, template, pos, item.scale, item.rotation)
        if solid and kind:match("^tree") and clone:FindFirstChild("Base") then
            clone.Base.CanCollide = true
        end
    end
end

-- Obstáculos (na estrada e no campo). Os que colidem ficam CanCollide. Posições pelo TrackLayout:
-- ToWorld já dá o chão (estrada ou relevo); somar surfaceY para a altura real.
local OBSTACLES = {}

function OBSTACLES.mud(root, item, surfaceY)
    -- A lama é recortada no terreno (buildWorldTerrain). Na estrada ganha a placa de aviso.
    if item.offroad then return end
    local cf = TrackLayout.FlatFrame(item.distance - item.length / 2 - 3, TrackLayout.ROAD_WIDTH / 2 - 1.5) + Vector3.new(0, surfaceY, 0)
    local sign = part(root, "MudSign", Vector3.new(2.4, 2.4, 0.2), cf * CFrame.new(0, 3.2, 0) * CFrame.Angles(0, 0, math.rad(45)), C.Yellow)
    surfaceText(sign, Enum.NormalId.Front, { { text = "!", height = 0.9, color = C.Dark } })
end

function OBSTACLES.rock(root, item, surfaceY)
    local rng = Random.new(item.seed)
    for i = 1, item.count do
        local size = Vector3.new(rng:NextNumber(2, 3.4), rng:NextNumber(1.4, 2.4), rng:NextNumber(2, 3.4))
        local pos = TrackLayout.ToWorld(item.distance + rng:NextNumber(-2, 2), item.x + (i - 1) * rng:NextNumber(-3, 3))
        part(root, "Rock", size, CFrame.new(pos.X, surfaceY + pos.Y + size.Y / 2 - 0.4, pos.Z) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)),
            C.Rock, Enum.Material.Slate, { collide = true })
    end
end

function OBSTACLES.log(root, item, surfaceY)
    local pos = TrackLayout.ToWorld(item.distance, item.x)
    local heading = TrackLayout.FlatFrame(item.distance).Rotation
    local cf = CFrame.new(pos.X, surfaceY + pos.Y + item.diameter / 2 - 0.2, pos.Z) * heading * CFrame.Angles(0, math.rad(item.rotation or 8), 0)
    part(root, "Log", Vector3.new(item.length, item.diameter, item.diameter), cf, C.Wood, Enum.Material.Wood, { shape = Enum.PartType.Cylinder, collide = true })
    for _, side in ipairs({ -1, 1 }) do
        part(root, "LogEnd", Vector3.new(0.1, item.diameter * 0.85, item.diameter * 0.85), cf * CFrame.new(side * item.length / 2, 0, 0), Color3.fromRGB(215, 175, 115), Enum.Material.Wood, { shape = Enum.PartType.Cylinder })
    end
end

function OBSTACLES.ramp(root, item, surfaceY)
    -- Cunha sobe para a frente da estrada (+Z do referencial), acompanhando a inclinação dela
    local cf = TrackLayout.Frame(item.distance, item.x) + Vector3.new(0, surfaceY, 0)
    part(root, "Ramp", Vector3.new(item.width, item.height, item.length), cf * CFrame.new(0, item.height / 2 - 0.05, 0),
        Color3.fromRGB(240, 170, 40), Enum.Material.WoodPlanks, { class = "WedgePart", collide = true })
    for i = -1, 1 do
        part(root, "RampStripe", Vector3.new(0.6, 0.1, item.length * 0.9), cf * CFrame.new(i * 3, item.height / 2, 0) * CFrame.Angles(-math.atan(item.height / item.length), 0, 0),
            C.Red, nil, { noShadow = true })
    end
end

function OBSTACLES.puddle(root, item, surfaceY)
    local cf = TrackLayout.Frame(item.distance, item.x) + Vector3.new(0, surfaceY, 0)
    local puddle = part(root, "Puddle", Vector3.new(0.1, item.radius * 2, item.radius * 1.4 * 2), cf * CFrame.new(0, 0.05, 0) * VERTICAL,
        C.Water, Enum.Material.Glass, { shape = Enum.PartType.Cylinder, noShadow = true, query = true })
    puddle.Transparency = 0.25
    puddle.Reflectance = 0.2
    -- O DriveEffects (cliente) lê o chão por raycast: a poça é atravessável (CanCollide = false),
    -- mas aparece no raycast e força o respingo de água
    puddle:SetAttribute("DriveEffect", "splash")
end

-- Rampas e lombadas de manobra (TripConfig paga; posições no BiomesConfig.stunts). Peças simples e
-- lisas: o jipe roda em esferas, então rampa sem quina e lombada redonda não fazem tropeçar.
local STUNTS = {}

-- Chão (relativo à largada) num ponto da pista: estrada plana ou relevo do campo
local function groundAt(d, x)
    return TrackLayout.ToWorld(d, x).Y
end

function STUNTS.kicker(root, item, surfaceY)
    -- O pé fica no ponto mais baixo do chão embaixo da rampa (no campo o chão ondula): nada flutua
    local half = item.length / 2
    local low = math.min(groundAt(item.distance - half, item.x), groundAt(item.distance, item.x), groundAt(item.distance + half, item.x))
    local center = TrackLayout.ToWorld(item.distance, item.x)
    -- Na estrada a rampa acompanha a subida/descida dela; no campo fica nivelada (numa descida da
    -- estrada a rampa do campo ficava quase plana e não lançava)
    local heading = item.offroad and TrackLayout.FlatFrame(item.distance).Rotation or TrackLayout.Frame(item.distance).Rotation
    local base = CFrame.new(center.X, surfaceY + low - 0.3, center.Z) * heading
    local height = item.height + (groundAt(item.distance + half, item.x) - low) + 0.3
    local ramp = part(root, "StuntRamp", Vector3.new(item.width, height, item.length), base * CFrame.new(0, height / 2, 0),
        Color3.fromRGB(240, 170, 40), Enum.Material.WoodPlanks, { class = "WedgePart", collide = true })
    ramp:SetAttribute("Stunt", true)
    -- Faixas amarelo/vermelho na subida (só visual, sem colisão)
    local slope = math.atan(height / item.length)
    for i = -1, 1, 2 do
        part(root, "StuntStripe", Vector3.new(1, 0.1, item.length * 1.02 / math.cos(slope) * 0.95), base * CFrame.new(i * item.width * 0.3, height / 2 + 0.06, 0) * CFrame.Angles(-slope, 0, 0),
            C.Red, nil, { noShadow = true })
    end
end

function STUNTS.bumps(root, item, surfaceY)
    -- Cilindro deitado atravessado na estrada, quase todo enterrado: só a corcova aparece
    local radius = item.diameter / 2
    for i = 0, item.count - 1 do
        local d = item.distance - (item.count - 1) * item.gap / 2 + i * item.gap
        local pos = TrackLayout.ToWorld(d, item.x)
        local cf = CFrame.new(pos.X, surfaceY + pos.Y - radius + item.height, pos.Z) * TrackLayout.FlatFrame(d).Rotation
        part(root, "StuntBump", Vector3.new(item.width, item.diameter, item.diameter), cf,
            i % 2 == 0 and Color3.fromRGB(150, 98, 58) or Color3.fromRGB(240, 170, 40), Enum.Material.Ground,
            { shape = Enum.PartType.Cylinder, collide = true, noShadow = true })
    end
end

local function buildTrack()
    local root = folder(Workspace, "Track")
    local layout = TrackLayout.Generate()
    local total = TrackLayout.GetLength()
    local first = layout.segments[1].config

    -- Terreno inteiro: estrada seguindo a rota (curvas, subidas e descidas), campo aberto, paredões,
    -- colinas, montanhas, rio, vau e lamas. A grama animada (Terrain.Decoration) fica no
    -- default.project.json: scripts do jogo não podem mudá-la.
    buildWorldTerrain(layout, first.terrain)

    local surfaceY = measureSurface()
    Workspace:SetAttribute("TrackSurfaceY", surfaceY)
    local lift = Vector3.new(0, surfaceY, 0)

    -- Cercas de enfeite (trechos curtos: largada e ponte)
    local fenceSegments = {}
    for _, segment in ipairs(layout.segments) do
        for _, f in ipairs(segment.config.fenceSegments or {}) do
            table.insert(fenceSegments, { segment.startDistance + f[1], segment.startDistance + f[2] })
        end
    end
    buildFences(root, fenceSegments, surfaceY)
    buildFunnel(root, surfaceY)

    -- Áreas sem cenário: { distância mínima, máxima, lateral mínima, máxima }
    local clearings = {}
    local function clear(d, x, radius)
        table.insert(clearings, { d - radius, d + radius, x - radius, x + radius })
    end

    -- Ponte sobre o rio, com a cachoeira onde o rio nasce
    local landmarkRoot = Instance.new("Model")
    landmarkRoot.Name = "Landmarks"
    landmarkRoot.Parent = root
    local function landmarkFrame(d, x, rotation)
        local pos = TrackLayout.ToWorld(d, x)
        return CFrame.new(pos + lift) * TrackLayout.FlatFrame(d).Rotation * CFrame.Angles(0, math.rad(rotation or 0), 0)
    end
    for _, feature in ipairs(layout.features) do
        if feature.type == "bridge" then
            buildBridge(root, feature, surfaceY)
            table.insert(clearings, { feature.distance - 24, feature.distance + feature.length + 24, -math.huge, math.huge })
            local river = feature.river
            if river and river.waterfallSide then
                local x = river.waterfallSide * (river.extent - 6) -- face do paredão dentro do canal
                local d = riverCenter(feature) + riverShape(river, x)
                local center = TrackLayout.RoadPoint(d, x)
                local waterY = surfaceY + TrackLayout.Elevation(riverCenter(feature)) + RIVER_WATER
                local cf = CFrame.new(center.X, waterY, center.Z) * TrackLayout.FlatFrame(d).Rotation
                LANDMARKS.waterfall_cliff(landmarkRoot, { x = x, height = 28 }, cf)
            end
        end
    end
    for _, item in ipairs(layout.landmarks) do
        local builder = LANDMARKS[item.type]
        if builder then
            builder(landmarkRoot, item, landmarkFrame(item.distance, item.x, item.rotation))
            clear(item.distance, item.x, item.type == "waterfall_cliff" and 32 or 12)
        end
    end

    -- Largada, checkpoints e fim
    buildArch(root, 0, surfaceY, Color3.fromRGB(80, 230, 90), { { text = "LARGADA", height = 0.9, color = C.Yellow } })
    for _, checkpoint in ipairs(layout.checkpoints) do
        buildArch(root, checkpoint.distance, surfaceY, C.Neon, { { text = checkpoint.distance .. " m", height = 0.9 } })
    end
    local comingSoon = BiomesConfig.Biomes[BiomesConfig.ComingSoon]
    local barrier = part(root, "EndBarrier", Vector3.new(TrackLayout.ROAD_WIDTH + 2, 6, 2), (TrackLayout.FlatFrame(total + 4) + lift) * CFrame.new(0, 3, 0), C.Yellow, nil, { collide = true })
    surfaceText(barrier, Enum.NormalId.Front, { { text = "EM BREVE: " .. string.upper(comingSoon and comingSoon.name or "?"), height = 0.8, color = C.Dark } })
    buildArch(root, total, surfaceY, Color3.fromRGB(255, 160, 40), { { text = "FIM DA ESTRADA", height = 0.9, color = C.Yellow } })

    -- Placa "PRÓXIMOS BIOMAS" perto da largada
    local signFrame = TrackLayout.FlatFrame(18, TrackLayout.ROAD_WIDTH / 2 + 6) + lift
    part(root, "SignPost", Vector3.new(0.6, 9, 0.6), signFrame * CFrame.new(0, 4.5, 0), C.Dark, nil, { collide = true })
    local board = part(root, "BiomeSign", Vector3.new(0.4, 6, 9), signFrame * CFrame.new(-0.3, 8, 0), C.SignGreen)
    local lines = { { text = "PRÓXIMOS BIOMAS", height = 0.2, color = C.White } }
    for _, entry in ipairs({ "floresta", "deserto", "neve", "vulcao" }) do
        local biome = BiomesConfig.Biomes[entry]
        if biome then
            table.insert(lines, { text = biome.name, height = 0.17, color = C.Yellow })
        end
    end
    table.insert(lines, { text = "E outros!", height = 0.15, color = C.White })
    surfaceText(board, Enum.NormalId.Left, lines)
    clear(18, TrackLayout.ROAD_WIDTH / 2 + 6, 5)

    -- Nada de árvore em cima de moedas, obstáculos ou lugares de bicho fora da estrada
    for _, coin in ipairs(layout.coins) do
        if coin.offroad then clear(coin.distance, coin.x, 5) end
    end
    for _, obstacle in ipairs(layout.obstacles) do
        if obstacle.offroad then clear(obstacle.distance, obstacle.x, 12) end
    end
    for _, spot in ipairs(layout.animalSpots) do
        clear(spot.distance, spot.x, 7)
    end
    for _, stunt in ipairs(layout.stunts) do
        if stunt.offroad then
            -- Rampa do campo: sem árvore na subida nem no pouso
            table.insert(clearings, { stunt.distance - stunt.length - 10, stunt.distance + stunt.length + 30, stunt.x - 12, stunt.x + 12 })
        end
    end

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
        if cleared or inPlaza(item.distance, item.x) then continue end
        local zone = item.zone or 0
        local model = zoneModels[zone]
        if not model then
            model = Instance.new("Model")
            model.Name = ({ "Perto", "Campo", "Fundo" })[zone] or "Cenario"
            model.Parent = decorRoot
            zoneModels[zone] = model
        end
        local biome = BiomesConfig.Biomes[item.biome]
        local zoneConfig = biome and biome.decorZones and biome.decorZones[zone]
        local pos = TrackLayout.ToWorld(item.distance, item.x)
        -- Enterra um pouco o pé no relevo (mais nas encostas)
        local sink = 0
        if math.abs(item.x) > TerrainShape.ROAD_FLAT then
            sink = TerrainShape.OutsideDistance(item.distance, item.x) > 0 and 1.2 or 0.4
        end
        placeDecor(model, item, pos + lift - Vector3.new(0, sink, 0), rng, zoneConfig and zoneConfig.solidTrunks)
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

    local stuntRoot = folder(root, "Stunts")
    for _, item in ipairs(layout.stunts) do
        local builder = STUNTS[item.type]
        if builder then
            builder(stuntRoot, item, surfaceY)
        end
    end

    return surfaceY
end

-- ==================== API ====================

-- Monta tudo. Retorna a altura do chão da pista
function WorldBuilder.Build()
    buildLighting()
    local surfaceY = buildTrack()
    buildBases(surfaceY)
    return surfaceY
end

return WorldBuilder
