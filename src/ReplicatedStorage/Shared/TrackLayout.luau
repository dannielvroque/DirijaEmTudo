--[[
    TrackLayout.luau (ReplicatedStorage/Shared)
    Plano da pista: onde ficam obstáculos, moedas, checkpoints e cenário.

    Gerado a partir do BiomesConfig com semente fixa: servidor e cliente chegam
    exatamente ao mesmo plano. O servidor constrói o mundo, os checkpoints e os bichos;
    o cliente desenha os bichos de cada jogador (AnimalView).

    Coordenadas: a estrada segue a rota do BiomesConfig.Route (curvas, subidas e descidas) a partir
    de START. "distance" = studs andados pela estrada desde a largada, "x" = deslocamento lateral
    (0 = meio da estrada). ToWorld/Frame/Project convertem entre pista e mundo.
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

-- ==================== LINHA CENTRAL ====================
-- A estrada segue a rota do BiomesConfig.Route (curvas, subidas e descidas). Ela é amostrada a cada
-- SAMPLE studs de avanço em z (z sempre cresce ao longo da rota), com o comprimento de arco no plano
-- horizontal: "distance" = studs andados pela estrada desde a largada; "x" = deslocamento lateral
-- (positivo = o +X do mundo no começo da pista, que é a ESQUERDA de quem dirige para +Z).

local SAMPLE = 2
local route = nil -- { x = {}, z = {}, y = {}, d = {}, n = número de amostras }

local function catmullRom(p0, p1, p2, p3, t)
    local t2, t3 = t * t, t * t * t
    return 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
end

local function buildRoute()
    if route then return route end
    local cfg = BiomesConfig.Route
    local points, step, startS = cfg.points, cfg.step, cfg.startS
    local function at(s)
        local u = (s - startS) / step
        local i = math.clamp(math.floor(u) + 1, 2, #points - 2) -- índice do ponto antes de s (base 1)
        local t = u - (i - 1)
        local p0, p1, p2, p3 = points[i - 1], points[i], points[i + 1], points[i + 2]
        return catmullRom(p0[1], p1[1], p2[1], p3[1], t), catmullRom(p0[2], p1[2], p2[2], p3[2], t)
    end
    local sFrom = startS + step                     -- precisa de um ponto antes
    local sTo = startS + step * (#points - 2)       -- e de um depois
    route = { x = {}, z = {}, y = {}, d = {}, n = 0 }
    local s = sFrom
    local zeroIndex = 1
    while s <= sTo do
        local x, y = at(s)
        local n = route.n + 1
        route.n = n
        route.x[n] = TrackLayout.START.X + x
        route.z[n] = TrackLayout.START.Z + s
        route.y[n] = TrackLayout.START.Y + y
        if n == 1 then
            route.d[n] = 0
        else
            route.d[n] = route.d[n - 1] + math.sqrt((route.x[n] - route.x[n - 1]) ^ 2 + SAMPLE * SAMPLE)
        end
        if s <= 0 then zeroIndex = n end
        s += SAMPLE
    end
    -- distance = 0 na largada (s = 0)
    local offset = route.d[zeroIndex]
    for i = 1, route.n do
        route.d[i] -= offset
    end
    return route
end

-- Índice da amostra com distance <= d (busca binária)
local function indexForDistance(r, d)
    local lo, hi = 1, r.n
    if d <= r.d[1] then return 1 end
    if d >= r.d[hi] then return hi - 1 end
    while hi - lo > 1 do
        local mid = (lo + hi) // 2
        if r.d[mid] <= d then lo = mid else hi = mid end
    end
    return lo
end

-- Ponto da linha central e direção (horizontal, unitária) numa distância. Fora das pontas, segue reto.
local function centerAt(d)
    local r = buildRoute()
    local i = indexForDistance(r, d)
    local segment = r.d[i + 1] - r.d[i]
    local t = (d - r.d[i]) / segment
    local dx, dz = r.x[i + 1] - r.x[i], r.z[i + 1] - r.z[i]
    local length = math.sqrt(dx * dx + dz * dz)
    local px = r.x[i] + dx * t
    local pz = r.z[i] + dz * t
    local tc = math.clamp(t, 0, 1)
    local py = r.y[i] + (r.y[i + 1] - r.y[i]) * tc
    local slope = (r.y[i + 1] - r.y[i]) / segment
    return px, py, pz, dx / length, dz / length, slope
end

-- Altura da estrada (relativa ao chão da largada) numa distância
function TrackLayout.Elevation(distance)
    local _, py = centerAt(distance)
    return py - TrackLayout.START.Y
end

-- Ponto na superfície plana da estrada (centro + lateral), sem o relevo fora dela
function TrackLayout.RoadPoint(distance, x)
    local px, py, pz, tx, tz = centerAt(distance)
    x = x or 0
    -- Normal lateral: para a direção (0, 1) dá (1, 0), o +X do mundo
    return Vector3.new(px + tz * x, py, pz - tx * x)
end

-- Referencial da estrada: +Z local = para a frente (com a inclinação da subida), +X local = lateral
function TrackLayout.Frame(distance, x)
    local px, py, pz, tx, tz, slope = centerAt(distance)
    x = x or 0
    local forward = Vector3.new(tx, slope, tz).Unit
    local right = Vector3.new(tz, 0, -tx)
    local up = forward:Cross(right)
    return CFrame.fromMatrix(Vector3.new(px + tz * x, py, pz - tx * x), right, up, forward)
end

-- Mesmo referencial, só com o rumo (para postes, arcos e placas, que ficam de pé)
function TrackLayout.FlatFrame(distance, x)
    local px, py, pz, tx, tz = centerAt(distance)
    x = x or 0
    local forward = Vector3.new(tx, 0, tz)
    local right = Vector3.new(tz, 0, -tx)
    return CFrame.fromMatrix(Vector3.new(px + tz * x, py, pz - tx * x), right, Vector3.yAxis, forward)
end

-- Posição no mundo de um ponto da pista, no chão: na estrada, a superfície dela; fora, o relevo
-- (TerrainShape). O chão da largada fica em y = 0 (somar TrackSurfaceY para a altura real).
function TrackLayout.ToWorld(distance, x)
    local point = TrackLayout.RoadPoint(distance, x)
    if math.abs(x or 0) > TrackLayout.ROAD_WIDTH / 2 + 4 then
        local TerrainShape = require(script.Parent:WaitForChild("TerrainShape"))
        return Vector3.new(point.X, TrackLayout.START.Y + TerrainShape.HeightAt(distance, x, point.X, point.Z), point.Z)
    end
    return point
end

-- Distância e lateral de um ponto do mundo (só x e z contam). hint = índice de amostra para começar
-- a busca (acelera chamadas seguidas em pontos vizinhos, como no terreno). Devolve d, x, hint.
function TrackLayout.ProjectXZ(x, z, hint)
    local r = buildRoute()
    local n = r.n
    local rx, rz = r.x, r.z
    local i = hint or math.clamp(math.floor((z - rz[1]) / SAMPLE) + 1, 1, n)
    local function dist2(j)
        local dx, dz = x - rx[j], z - rz[j]
        return dx * dx + dz * dz
    end
    local best = dist2(i)
    local step = 16
    while step >= 1 do
        local moved = true
        while moved do
            moved = false
            if i - step >= 1 then
                local v = dist2(i - step)
                if v < best then best, i, moved = v, i - step, true end
            end
            if not moved and i + step <= n then
                local v = dist2(i + step)
                if v < best then best, i, moved = v, i + step, true end
            end
        end
        step //= 2
    end
    -- Projeta no segmento vizinho mais próximo (nas pontas, deixa passar do fim: segue reto)
    local bestD, bestX, bestErr = 0, 0, math.huge
    for j = math.max(1, i - 1), math.min(n - 1, i) do
        local ax, az = rx[j], rz[j]
        local sx, sz = rx[j + 1] - ax, rz[j + 1] - az
        local len2 = sx * sx + sz * sz
        local t = ((x - ax) * sx + (z - az) * sz) / len2
        if not (j == 1 and t < 0) and not (j == n - 1 and t > 1) then
            t = math.clamp(t, 0, 1)
        end
        local qx, qz = ax + sx * t, az + sz * t
        local len = math.sqrt(len2)
        local tx, tz = sx / len, sz / len
        local ex, ez = x - qx, z - qz
        local err = ex * ex + ez * ez
        if err < bestErr then
            bestErr = err
            bestD = r.d[j] + (r.d[j + 1] - r.d[j]) * t
            bestX = ex * tz - ez * tx -- componente na normal lateral (tz, -tx)
        end
    end
    return bestD, bestX, i
end

-- Distância e lateral de uma posição do mundo
function TrackLayout.Project(position)
    local d, x = TrackLayout.ProjectXZ(position.X, position.Z)
    return d, x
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
    local layout = { obstacles = {}, coins = {}, checkpoints = {}, decor = {}, features = {}, landmarks = {}, animalSpots = {},
        stunts = {}, fuelCans = {}, segments = BiomesConfig.GetTrackSegments() }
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
        -- Rampas e lombadas de manobra (posições fixas da config; não usam o sorteio)
        local stuntCfg = segment.config.stunts
        for _, item in ipairs(stuntCfg and stuntCfg.items or {}) do
            local shape = stuntCfg[item.type == "bumps" and "bump" or "kicker"] or {}
            local count = item.count or 1
            local length = item.type == "bumps" and (count - 1) * (shape.gap or 11) + (shape.diameter or 16) or (shape.length or 12)
            table.insert(layout.stunts, {
                type = item.type, distance = segment.startDistance + item.distance, x = item.x or 0,
                count = count, length = length, width = shape.width or 10, height = shape.height or 4,
                diameter = shape.diameter, gap = shape.gap, offroad = item.offroad, biome = segment.id,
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

    -- Perto de rampa/lombada não entra obstáculo (filtro depois do sorteio: as outras posições não mudam)
    local function nearStunt(distance, x, margin)
        for _, stunt in ipairs(layout.stunts) do
            -- Folga maior antes (a reta de chegada) e depois (o pouso)
            if distance > stunt.distance - stunt.length / 2 - margin - 18 and distance < stunt.distance + stunt.length / 2 + margin + 18
                and math.abs(x - stunt.x) < stunt.width / 2 + margin then
                return true
            end
        end
        return false
    end
    layout.NearStunt = nearStunt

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
                if not nearFeature(d) and not nearStunt(d, obstacle.x, 8) then
                    table.insert(layout.obstacles, obstacle)
                end
                d += (gen.obstacleEvery or 40) * rng:NextNumber(0.7, 1.3)
            end
        end

        -- Moedas: fileiras de 5, uma a cada ~coinEvery. Desde 2026-12-18 não são desenhadas nem pagas
        -- (o dinheiro vem dos bichos), mas o sorteio continua: tirar mudaria a posição dos obstáculos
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

    -- ==================== FORA DA ESTRADA (mapa aberto) ====================
    -- Sorteio próprio por bioma (depois de tudo da estrada): a trilha de moedas e os obstáculos da
    -- estrada continuam iguais. x = lateral; os limites vêm de BiomesConfig.Biomes[...].offroad.
    local function nearRiver(distance, margin)
        for _, feature in ipairs(layout.features) do
            if distance > feature.distance - margin and distance < feature.distance + feature.length + margin then
                return true
            end
        end
        return false
    end

    for _, segment in ipairs(layout.segments) do
        local off = segment.config.offroad
        if off then
            local orng = Random.new(TrackLayout.SEED + 101 + segment.index)
            local groupCenters = {}

            -- Moedas em grupos (desligadas, ver acima): o sorteio continua para os obstáculos e os
            -- lugares dos bichos não mudarem
            local cg = off.coinGroups
            if cg then
                local d = segment.startDistance + cg.start
                while d < segment.endDistance - 30 do
                    if not nearRiver(d, 26) then
                        local side = orng:NextNumber() < 0.5 and -1 or 1
                        local cx = side * orng:NextNumber(cg.from, cg.to)
                        local count = orng:NextInteger(cg.size[1], cg.size[2])
                        local ring = orng:NextNumber() < 0.5
                        table.insert(groupCenters, { d, cx })
                        for k = 1, count do
                            local dd, xx
                            if ring then
                                local a = (k - 1) / count * math.pi * 2
                                dd, xx = d + math.cos(a) * cg.radius, cx + math.sin(a) * cg.radius
                            else
                                dd, xx = d + (k - 1) * cg.spacing, cx + (k - 1) * side * 1.5
                            end
                            coinId += 1
                            table.insert(layout.coins, { id = coinId, distance = dd, x = xx, biome = segment.id, offroad = true })
                        end
                    end
                    d += cg.every * orng:NextNumber(0.75, 1.25)
                end
            end

            -- Obstáculos fora da estrada (pedras, troncos, lama), longe dos grupos de moedas
            local og = off.obstacles
            if og then
                local d = segment.startDistance + og.start
                while d < segment.endDistance - 30 do
                    local side = orng:NextNumber() < 0.5 and -1 or 1
                    local x = side * orng:NextNumber(og.from, og.to)
                    local kind = pickWeighted(orng, og.types).type
                    local clear = not nearRiver(d, 30)
                    for _, c in ipairs(groupCenters) do
                        if math.abs(c[1] - d) < 16 and math.abs(c[2] - x) < 16 then clear = false end
                    end
                    local obstacle
                    if kind == "mud" then
                        obstacle = { type = "mud", distance = d, x = x, width = orng:NextNumber(14, 22), length = orng:NextNumber(14, 22) }
                    elseif kind == "log" then
                        obstacle = { type = "log", distance = d, x = x, length = orng:NextNumber(10, 14), diameter = orng:NextNumber(1.8, 2.4),
                            rotation = orng:NextNumber(-60, 60) }
                    else
                        obstacle = { type = "rock", distance = d, x = x, count = orng:NextInteger(2, 4), seed = orng:NextInteger(1, 1e6) }
                    end
                    obstacle.offroad = true
                    if clear and not nearStunt(d, x, 12) then
                        table.insert(layout.obstacles, obstacle)
                    end
                    d += og.every * orng:NextNumber(0.7, 1.3)
                end
            end

            -- Lugares dos bichos (o AnimalManager sorteia quem aparece): perto e longe da estrada
            for _, spot in ipairs(off.animalSpots or {}) do
                for k = 1, spot.count do
                    local dd = segment.startDistance + (k - 0.5) * segment.length / spot.count + orng:NextNumber(-20, 20)
                    if nearRiver(dd, 26) then dd += 60 end
                    local side = (k % 2 == 0) and 1 or -1
                    table.insert(layout.animalSpots, {
                        distance = dd, x = side * orng:NextNumber(spot.from, spot.to), zone = spot.zone, biome = segment.id,
                    })
                end
            end
        end
    end

    -- ==================== GALÕES DE COMBUSTÍVEL ====================
    -- Sorteio próprio (não muda nada acima). O intervalo cresce de everyStart a everyEnd ao longo do
    -- bioma; a lateral foge de pedra, tronco e lama da estrada e das rampas.
    for _, segment in ipairs(layout.segments) do
        local fc = segment.config.fuelCans
        if fc then
            local frng = Random.new(TrackLayout.SEED + 303 + segment.index)
            local d = segment.startDistance + fc.start
            while d < segment.endDistance - 20 do
                local x = nil
                for attempt = 1, 24 do
                    if attempt % 8 == 0 then d += 12 end -- tudo ocupado aqui: um pouco mais à frente
                    local candidate = frng:NextNumber(-fc.lateral, fc.lateral)
                    local blocked = nearStunt(d, candidate, 3)
                    for _, obstacle in ipairs(layout.obstacles) do
                        if not obstacle.offroad and obstacle.type ~= "puddle"
                            and math.abs(obstacle.distance - d) < 12 and math.abs(obstacle.x - candidate) < 7 then
                            blocked = true
                        end
                    end
                    if not blocked then
                        x = candidate
                        break
                    end
                end
                table.insert(layout.fuelCans, { id = #layout.fuelCans + 1, distance = d, x = x or 0, biome = segment.id })
                local t = (d - segment.startDistance) / segment.length
                d += fc.everyStart + (fc.everyEnd - fc.everyStart) * t
            end
        end
    end

    cached = layout
    return layout
end

return TrackLayout
