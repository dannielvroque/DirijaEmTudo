--[[
    TrackLayout.luau (ReplicatedStorage/Shared)
    Plano da pista: onde ficam obstáculos, moedas, checkpoints e cenário.

    Gerado a partir do BiomesConfig com semente fixa: servidor e cliente chegam
    exatamente ao mesmo plano. O servidor constrói o mundo e valida moedas;
    o cliente desenha as moedas de cada jogador.

    Coordenadas: a pista corre em +Z a partir de START. "distance" = studs desde a largada,
    "x" = deslocamento lateral (0 = meio da estrada).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BiomesConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("BiomesConfig"))

local TrackLayout = {}

TrackLayout.START = Vector3.new(0, 0, 420)  -- largada; o chão da pista fica em y = 0
TrackLayout.ROAD_WIDTH = 28                   -- estrada de terra
TrackLayout.LANE_HALF = 11                    -- metade útil da estrada (obstáculos e moedas)
TrackLayout.SIDE_WIDTH = 40                   -- grama de cada lado
TrackLayout.BACK_LENGTH = 60                  -- estrada atrás da largada
TrackLayout.SEED = 20261218

local cached = nil

local function pickWeighted(rng, list)
    local total = 0
    for _, item in ipairs(list) do
        total += item.weight or 1
    end
    local roll = rng:NextNumber() * total
    for _, item in ipairs(list) do
        roll -= item.weight or 1
        if roll <= 0 then
            return item
        end
    end
    return list[#list]
end

-- Posição no mundo de um ponto da pista (no chão)
function TrackLayout.ToWorld(distance, x)
    return Vector3.new(TrackLayout.START.X + (x or 0), TrackLayout.START.Y, TrackLayout.START.Z + distance)
end

-- Comprimento total da pista
function TrackLayout.GetLength()
    local segments = BiomesConfig.GetTrackSegments()
    return segments[#segments].endDistance
end

-- Obstáculo de um tipo, com tamanho e posição sorteados dentro da estrada
local function makeObstacle(rng, kind, distance)
    local lane = TrackLayout.LANE_HALF
    if kind == "mud" then
        local width = rng:NextNumber(10, 16)
        return { type = kind, distance = distance, x = rng:NextNumber(-lane + width / 2, lane - width / 2),
            width = width, length = rng:NextNumber(10, 16) }
    elseif kind == "log" then
        -- Tronco de um lado da estrada: o outro lado fica livre para desviar
        local side = rng:NextNumber() < 0.5 and -1 or 1
        return { type = kind, distance = distance, x = side * rng:NextNumber(4, 6),
            length = rng:NextNumber(11, 14), diameter = rng:NextNumber(1.6, 2.2) }
    elseif kind == "rock" then
        return { type = kind, distance = distance, x = rng:NextNumber(-lane + 3, lane - 3),
            count = rng:NextInteger(1, 3), seed = rng:NextInteger(1, 1e6) }
    elseif kind == "ramp" then
        return { type = kind, distance = distance, x = rng:NextNumber(-lane + 5, lane - 5), width = 9, length = 7, height = 2.2 }
    else -- puddle
        return { type = "puddle", distance = distance, x = rng:NextNumber(-lane + 4, lane - 4), radius = rng:NextNumber(3, 5) }
    end
end

-- Plano completo (calculado uma vez)
function TrackLayout.Generate()
    if cached then return cached end

    local rng = Random.new(TrackLayout.SEED)
    local layout = { obstacles = {}, coins = {}, checkpoints = {}, decor = {}, features = {}, landmarks = {}, segments = BiomesConfig.GetTrackSegments() }
    local coinId = 0

    -- Estruturas fixas (ponte etc.) com uma folga onde não entram obstáculos
    local function nearFeature(distance)
        for _, feature in ipairs(layout.features) do
            if distance > feature.distance - 18 and distance < feature.distance + feature.length + 18 then
                return true
            end
        end
        return false
    end

    for _, segment in ipairs(layout.segments) do
        for _, feature in ipairs(segment.config.features or {}) do
            table.insert(layout.features, {
                type = feature.type, distance = segment.startDistance + feature.distance,
                length = feature.length or 20, biome = segment.id, river = feature.river,
            })
        end
        -- Marcos fora da estrada: só posição (não entram no nearFeature, não usam o sorteio)
        for _, landmark in ipairs(segment.config.landmarks or {}) do
            local copy = table.clone(landmark)
            copy.distance = segment.startDistance + landmark.distance
            copy.biome = segment.id
            table.insert(layout.landmarks, copy)
        end
    end

    for _, segment in ipairs(layout.segments) do
        local biome = segment.config
        local gen = biome.generation or {}

        -- Obstáculos
        local obstacleTypes = biome.obstacles or {}
        if #obstacleTypes > 0 then
            local d = segment.startDistance + (gen.obstacleStart or 60)
            while d < segment.endDistance - 20 do
                local kind = pickWeighted(rng, obstacleTypes).type
                local obstacle = makeObstacle(rng, kind, d)
                if not nearFeature(d) then
                    table.insert(layout.obstacles, obstacle)
                end
                d += (gen.obstacleEvery or 40) * rng:NextNumber(0.7, 1.3)
            end
        end

        -- Moedas: fileiras de 5, uma a cada ~coinEvery
        local d = segment.startDistance + 25
        while d < segment.endDistance - 10 do
            local x = rng:NextNumber(-TrackLayout.LANE_HALF + 2, TrackLayout.LANE_HALF - 2)
            for i = 0, 4 do
                coinId += 1
                table.insert(layout.coins, { id = coinId, distance = d + i * 4, x = x, biome = segment.id })
            end
            d += (gen.coinEvery or 30) * rng:NextNumber(0.8, 1.4)
        end

        -- Checkpoints (arcos neon)
        local every = gen.checkpointEvery or 250
        for cp = segment.startDistance + every, segment.endDistance - 1, every do
            table.insert(layout.checkpoints, { index = #layout.checkpoints + 1, distance = cp, biome = segment.id })
        end

        -- Cenário dos dois lados. Com decorZones (perto/meio/fundo), em grupos e com gerador próprio:
        -- o cenário nunca altera as posições de obstáculos, moedas e checkpoints.
        local decorTypes = biome.decor or {}
        if biome.decorZones then
            local decorRng = Random.new(TrackLayout.SEED + 7 + segment.index)
            local from = segment.index == 1 and -TrackLayout.BACK_LENGTH or segment.startDistance
            for zoneIndex, zone in ipairs(biome.decorZones) do
                for _, side in ipairs({ -1, 1 }) do
                    local dd = from + decorRng:NextNumber(0, zone.every)
                    while dd < segment.endDistance do
                        local center = decorRng:NextNumber(zone.from, zone.to)
                        local count = decorRng:NextInteger(zone.group[1], zone.group[2])
                        for _ = 1, count do
                            local kind = pickWeighted(decorRng, zone.types).type
                            local x = math.clamp(center + decorRng:NextNumber(-zone.spread, zone.spread), zone.from, zone.to)
                            table.insert(layout.decor, {
                                type = kind, distance = dd + decorRng:NextNumber(-zone.spread, zone.spread), x = side * x,
                                scale = decorRng:NextNumber(zone.scale[1], zone.scale[2]),
                                rotation = decorRng:NextNumber(0, 360), biome = segment.id, zone = zoneIndex,
                            })
                        end
                        dd += zone.every * decorRng:NextNumber(0.7, 1.3)
                    end
                end
            end
        elseif #decorTypes > 0 then
            local from = segment.index == 1 and -TrackLayout.BACK_LENGTH or segment.startDistance
            local dd = from
            while dd < segment.endDistance do
                for _, side in ipairs({ -1, 1 }) do
                    local kind = pickWeighted(rng, decorTypes).type
                    local offset = TrackLayout.ROAD_WIDTH / 2 + 4 + rng:NextNumber() * (TrackLayout.SIDE_WIDTH - 8)
                    table.insert(layout.decor, {
                        type = kind, distance = dd + rng:NextNumber(-4, 4), x = side * offset,
                        scale = rng:NextNumber(0.8, 1.4), rotation = rng:NextNumber(0, 360), biome = segment.id,
                    })
                end
                dd += (gen.decorEvery or 12) * rng:NextNumber(0.7, 1.3)
            end
        end
    end

    cached = layout
    return layout
end

return TrackLayout
