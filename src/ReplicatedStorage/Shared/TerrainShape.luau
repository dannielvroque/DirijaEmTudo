--[[
    TerrainShape.luau (ReplicatedStorage/Shared)
    Forma do chão do mapa aberto, em coordenadas de pista (distância ao longo da estrada e lateral).
    Servidor (WorldBuilder, que escreve os voxels) e cliente (moedas fora da estrada) usam a mesma
    conta, então todo mundo concorda sobre a altura do chão sem raycast.

    - Estrada: plana na lateral, na altura da rota (TrackLayout.Elevation)
    - Corredor aberto: campo com ondulação suave (subidas leves), até CorridorHalf(d) de cada lado
    - Limite: paredões íngremes que o jipe não sobe, depois colinas e montanhas até o horizonte
    - Atrás da largada (d < 0): pátio plano com o funil e as 5 bases (BasesConfig); o paredão fica
      logo atrás do fundo das bases
    Altura devolvida = nível do terreno em relação ao chão da largada (a superfície fica ~2 acima, igual
    ao TrackSurfaceY). Rios e lamas são recortados à parte, no WorldBuilder.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BiomesConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("BiomesConfig"))
local BasesConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("BasesConfig"))
local TrackLayout = require(script.Parent:WaitForChild("TrackLayout"))

local TerrainShape = {}

TerrainShape.ROAD_FLAT = 18 -- até aqui (|lateral|) o chão é plano, na altura da estrada

local config = nil

local function smooth(t)
    t = math.clamp(t, 0, 1)
    return t * t * (3 - 2 * t)
end
TerrainShape.Smooth = smooth

local function getConfig()
    if config then return config end
    local first = BiomesConfig.GetTrackSegments()[1].config.terrain
    local corridor = first.corridor or {}
    config = {
        hills = first.hills or { height = 16, mountainHeight = 120 },
        half = corridor.half or 100,
        halfVariation = corridor.halfVariation or 15,
        wallWidth = corridor.wallWidth or 16,
        wallHeight = corridor.wallHeight or 34,
        roll = corridor.roll or 2.5,
        minD = BasesConfig.RowBack() - 6,           -- paredão logo atrás do fundo das bases
        plazaHalf = BasesConfig.RowHalf() + 16,      -- pátio das bases: largo o bastante para a fila
        maxD = TrackLayout.GetLength() + 40,
        seed = TrackLayout.SEED % 997 + 0.123,
    }
    return config
end

-- Meia largura do corredor andável numa distância (varia um pouco ao longo da pista)
function TerrainShape.CorridorHalf(distance)
    local c = getConfig()
    local half = c.half + c.halfVariation * math.noise(distance / 150, c.seed + 0.61)
    if distance < 0 then
        -- Pátio das bases: abre até a largura da fila (e volta ao corredor normal na largada)
        half = math.max(half, c.plazaHalf * TerrainShape.Smooth(-distance / 40))
    end
    return half
end

-- Quanto um ponto está fora do corredor (0 = dentro)
function TerrainShape.OutsideDistance(distance, lateral)
    local c = getConfig()
    local over = math.max(math.abs(lateral) - TerrainShape.CorridorHalf(distance), 0)
    local dz = math.max(c.minD - distance, 0, distance - c.maxD)
    return math.sqrt(over * over + dz * dz)
end

-- Nível do terreno em coordenadas de pista (x, z = posição no mundo, para o ruído)
function TerrainShape.HeightAt(distance, lateral, x, z)
    local c = getConfig()
    local seed = c.seed
    local road = TrackLayout.Elevation(math.clamp(distance, c.minD, c.maxD))
    local al = math.abs(lateral)
    local roll = 0
    if al > TerrainShape.ROAD_FLAT and distance > 0 then
        -- Atrás da largada o pátio é plano; a ondulação do campo começa aos poucos depois dela
        local k = smooth((al - TerrainShape.ROAD_FLAT) / 14) * smooth(distance / 30)
        roll = k * (c.roll * math.noise(x / 46, z / 46, seed + 0.11) + c.roll * 0.45 * math.noise(x / 19, z / 19, seed + 0.29))
    end
    local e = TerrainShape.OutsideDistance(distance, lateral)
    if e <= 0 then
        return road + roll
    end
    local hills = c.hills
    -- Pé do paredão: rampa curta e suave (o jipe perde velocidade antes de encostar na parte íngreme,
    -- em vez de bater de frente e capotar). Depois o paredão sobe rápido, mais do que o jipe vence.
    local foot = smooth(e / 10) * 4
    local wall = foot + smooth((e - 8) / c.wallWidth) * (c.wallHeight - 4) * (0.85 + 0.3 * math.noise(x / 40, z / 40, seed + 0.41))
    local hill = smooth((e - c.wallWidth) / 90) * hills.height * (0.55 + 0.6 * math.noise(x / 90, z / 90, seed + 0.31))
    local mountain = smooth((e - 120) / 200) * hills.mountainHeight * (0.65 + 0.5 * math.noise(x / 230, z / 230, seed + 0.77))
    local detail = smooth(e / 30) * 2.5 * math.noise(x / 28, z / 28, seed + 0.53)
    return road + roll * (1 - smooth(e / 8)) + wall + hill + mountain + detail
end

-- Nível do terreno num ponto do mundo (projeta na pista)
function TerrainShape.HeightAtXZ(x, z)
    local d, lateral = TrackLayout.ProjectXZ(x, z)
    return TerrainShape.HeightAt(d, lateral, x, z)
end

-- Altura da superfície no mundo (surfaceY = TrackSurfaceY, altura real do chão da largada)
function TerrainShape.GroundY(x, z, surfaceY)
    return (surfaceY or 2) + TerrainShape.HeightAtXZ(x, z)
end

return TerrainShape
