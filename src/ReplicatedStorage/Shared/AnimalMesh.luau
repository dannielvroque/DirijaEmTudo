--[[
    AnimalMesh.luau (ReplicatedStorage/Shared)
    Gera a malha de um bicho a partir da "receita" do AnimalsConfig (animal.mesh), sem upload de asset:
    a receita é uma lista de formas simples (elipsoides "E" e tubos afinados "L") que viram triângulos
    com cor por vértice, agrupados em no máximo 4 peças (corpo, patas A/B, cauda, orelhas ou asas).

    Só faz contas (vale para servidor e cliente). Quem transforma em MeshPart é o AnimalModel, no cliente,
    com EditableMesh. Também devolve a caixa do bicho (altura e raio) para conferir o AnimalsConfig.

    Formas da receita (posição: chão em y = 0, frente do bicho no +Z):
      { "E", grupo, centro, raios (Vector3), cor, rotação em graus (Vector3, opcional), gomos (opcional) }
      { "L", grupo, { pontos }, { raios }, cor, lados (opcional) }
         raio de cada ponto: número (redondo) ou Vector2 (largura, altura); raio 0 no fim = ponta (orelha, chifre)
    Cor: chave de animal.colors ("main", "second", "accent", "nose" ...) ou "eye" (preto).
]]

local AnimalMesh = {}

local EYE_COLOR = Color3.fromRGB(18, 18, 22)
local TAU = math.pi * 2

export type GroupData = {
    positions: { Vector3 },
    normals: { Vector3 },
    keys: { string },       -- chave de cor de cada vértice
    tris: { number },       -- índices (1-based), 3 por triângulo
}

local function newGroup(): GroupData
    return { positions = {}, normals = {}, keys = {}, tris = {} }
end

local function addVertex(group: GroupData, position: Vector3, normal: Vector3, key: string): number
    table.insert(group.positions, position)
    table.insert(group.normals, normal)
    table.insert(group.keys, key)
    return #group.positions
end

-- Triângulo virado para fora: confere a ordem com as normais dos vértices
local function addTri(group: GroupData, a: number, b: number, c: number)
    local pa, pb, pc = group.positions[a], group.positions[b], group.positions[c]
    local faceNormal = (pb - pa):Cross(pc - pa)
    local outward = group.normals[a] + group.normals[b] + group.normals[c]
    if faceNormal:Dot(outward) < 0 then
        b, c = c, b
    end
    table.insert(group.tris, a)
    table.insert(group.tris, b)
    table.insert(group.tris, c)
end

local function ellipsoid(group: GroupData, center: Vector3, radii: Vector3, key: string, rotation: Vector3?, segments: number?)
    local rot = CFrame.new()
    if rotation then
        rot = CFrame.Angles(math.rad(rotation.X), math.rad(rotation.Y), math.rad(rotation.Z))
    end
    local biggest = math.max(radii.X, radii.Y, radii.Z)
    local lon = segments or (biggest < 0.12 and 6 or (biggest < 0.3 and 8 or 10))
    local lat = math.max(4, math.floor(lon * 0.6 + 0.5))
    local function point(theta: number, phi: number): (Vector3, Vector3)
        local unit = Vector3.new(math.sin(theta) * math.cos(phi), math.cos(theta), math.sin(theta) * math.sin(phi))
        local position = center + rot:VectorToWorldSpace(unit * radii)
        local normal = rot:VectorToWorldSpace((unit / radii).Unit)
        return position, normal
    end
    local topPos, topNormal = point(0, 0)
    local top = addVertex(group, topPos, topNormal, key)
    local rings = {}
    for i = 1, lat - 1 do
        local ring = {}
        local theta = math.pi * i / lat
        for j = 0, lon - 1 do
            local position, normal = point(theta, TAU * j / lon)
            table.insert(ring, addVertex(group, position, normal, key))
        end
        table.insert(rings, ring)
    end
    local bottomPos, bottomNormal = point(math.pi, 0)
    local bottom = addVertex(group, bottomPos, bottomNormal, key)
    for j = 1, lon do
        local nextJ = j % lon + 1
        addTri(group, top, rings[1][j], rings[1][nextJ])
        local last = rings[#rings]
        addTri(group, bottom, last[nextJ], last[j])
    end
    for i = 1, #rings - 1 do
        local a, b = rings[i], rings[i + 1]
        for j = 1, lon do
            local nextJ = j % lon + 1
            addTri(group, a[j], b[j], b[nextJ])
            addTri(group, a[j], b[nextJ], a[nextJ])
        end
    end
end

local function radiusXY(value): (number, number)
    if typeof(value) == "Vector2" then
        return value.X, value.Y
    end
    return value, value
end

-- Tubo que passa pelos pontos, com o raio de cada ponto; pontas fechadas (cúpula curta ou bico)
local function loft(group: GroupData, points: { Vector3 }, radii: { any }, key: string, sides: number?)
    local count = #points
    local n = sides or 8
    local rings = {}
    local frames = {}
    for k = 1, count do
        local prev = points[math.max(k - 1, 1)]
        local nxt = points[math.min(k + 1, count)]
        local tangent = (nxt - prev).Unit
        local lateral = Vector3.yAxis:Cross(tangent)
        if lateral.Magnitude < 0.2 then
            lateral = Vector3.xAxis
        else
            lateral = lateral.Unit
        end
        -- Lado "esquerdo" sempre para +X (simetria entre os dois lados do bicho)
        if lateral.X < 0 then lateral = -lateral end
        local up = tangent:Cross(lateral).Unit
        if up.Y < 0 then up = -up end
        frames[k] = { tangent = tangent, lateral = lateral, up = up }
        local rw, rh = radiusXY(radii[k])
        if rw < 0.005 then
            rings[k] = addVertex(group, points[k], tangent * (k == 1 and -1 or 1), key)
        else
            local ring = {}
            for j = 0, n - 1 do
                local angle = TAU * j / n
                local c, s = math.cos(angle), math.sin(angle)
                local position = points[k] + lateral * (c * rw) + up * (s * rh)
                local normal = (lateral * (c / rw) + up * (s / rh)).Unit
                table.insert(ring, addVertex(group, position, normal, key))
            end
            rings[k] = ring
        end
    end
    for k = 1, count - 1 do
        local a, b = rings[k], rings[k + 1]
        local aTip, bTip = type(a) == "number", type(b) == "number"
        for j = 1, n do
            local nextJ = j % n + 1
            if aTip and not bTip then
                addTri(group, a :: number, b[j], b[nextJ])
            elseif bTip and not aTip then
                addTri(group, b :: number, a[nextJ], a[j])
            elseif not aTip and not bTip then
                addTri(group, a[j], b[j], b[nextJ])
                addTri(group, a[j], b[nextJ], a[nextJ])
            end
        end
    end
    -- Tampas em cúpula curta nas pontas abertas
    for _, k in ipairs({ 1, count }) do
        local ring = rings[k]
        if type(ring) == "table" then
            local rw, rh = radiusXY(radii[k])
            local outward = frames[k].tangent * (k == 1 and -1 or 1)
            local cap = addVertex(group, points[k] + outward * (math.min(rw, rh) * 0.55), outward, key)
            for j = 1, n do
                addTri(group, cap, ring[j], ring[j % n + 1])
            end
        end
    end
end

-- Bloco (visual blocado): 6 faces com normais retas, 12 triângulos
local CUBE_FACES = {
    { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis }, { -Vector3.xAxis, Vector3.yAxis, -Vector3.zAxis },
    { Vector3.yAxis, Vector3.zAxis, Vector3.xAxis }, { -Vector3.yAxis, Vector3.zAxis, -Vector3.xAxis },
    { Vector3.zAxis, Vector3.xAxis, Vector3.yAxis }, { -Vector3.zAxis, Vector3.xAxis, -Vector3.yAxis },
}
local function box(group: GroupData, center: Vector3, size: Vector3, key: string, rotation: Vector3?)
    local rot = CFrame.new()
    if rotation then
        rot = CFrame.Angles(math.rad(rotation.X), math.rad(rotation.Y), math.rad(rotation.Z))
    end
    local half = size / 2
    for _, face in ipairs(CUBE_FACES) do
        local n, u, v = face[1], face[2], face[3]
        local normal = rot:VectorToWorldSpace(n)
        local ids = {}
        for _, corner in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
            local localPoint = (n + u * corner[1] + v * corner[2]) * half
            table.insert(ids, addVertex(group, center + rot:VectorToWorldSpace(localPoint), normal, key))
        end
        addTri(group, ids[1], ids[2], ids[3])
        addTri(group, ids[1], ids[3], ids[4])
    end
end

-- Gera os grupos da receita. Devolve { [grupo] = GroupData }, mínimo (Vector3) e máximo (Vector3)
function AnimalMesh.Generate(recipe): ({ [string]: GroupData }, Vector3, Vector3)
    local groups: { [string]: GroupData } = {}
    for _, spec in ipairs(recipe.parts) do
        local kind, groupName = spec[1], spec[2]
        local group = groups[groupName]
        if not group then
            group = newGroup()
            groups[groupName] = group
        end
        if kind == "E" then
            ellipsoid(group, spec[3], spec[4], spec[5], spec[6], spec[7])
        elseif kind == "L" then
            loft(group, spec[3], spec[4], spec[5], spec[6])
        elseif kind == "B" then
            box(group, spec[3], spec[4], spec[5], spec[6])
        end
    end
    local minV = Vector3.one * math.huge
    local maxV = -Vector3.one * math.huge
    for _, group in pairs(groups) do
        for _, position in ipairs(group.positions) do
            minV = minV:Min(position)
            maxV = maxV:Max(position)
        end
    end
    return groups, minV, maxV
end

-- Caixa do bicho no tamanho Normal: altura (topo) e raio do alvo (metade da maior medida no chão)
function AnimalMesh.Bounds(recipe): (number, number, Vector3, Vector3)
    local _, minV, maxV = AnimalMesh.Generate(recipe)
    local size = maxV - minV
    return maxV.Y, math.max(size.X, size.Z) / 2, minV, maxV
end

-- ==================== CORES ====================

local function luminance(color: Color3): number
    return 0.3 * color.R + 0.59 * color.G + 0.11 * color.B
end

-- Cor de um vértice: chave de cor do bicho, variante (Dourado/Arco-íris) e sombra suave por baixo
-- (a barriga um pouco mais escura dá volume sem luz nem textura)
function AnimalMesh.VertexColor(animal, variant, key: string, position: Vector3, normal: Vector3, minV: Vector3, maxV: Vector3): Color3
    local shade = 0.8 + 0.2 * (normal.Y * 0.5 + 0.5)
    if key == "eye" then
        return EYE_COLOR
    elseif key == "white" then
        -- Branco do olho e brilhinho: igual em todas as variantes (o olhar continua expressivo)
        return Color3.new(1, 1, 1)
    end
    local base = animal.colors[key] or animal.colors.main
    if variant and variant.rainbow then
        local length = math.max(maxV.Z - minV.Z, 0.1)
        local height = math.max(maxV.Y - minV.Y, 0.1)
        local hue = ((position.Z - minV.Z) / length * 0.85 + (position.Y - minV.Y) / height * 0.25) % 1
        local value = 0.82 + 0.18 * math.clamp(luminance(base) * 1.6, 0, 1)
        return Color3.fromHSV(hue, 0.62, value * shade)
    elseif variant and variant.id == "dourado" then
        local l = math.clamp(luminance(base) * 0.9 + 0.35, 0, 1)
        local dark, bright = Color3.fromRGB(205, 138, 22), Color3.fromRGB(255, 218, 72)
        local gold = dark:Lerp(bright, l)
        return Color3.new(gold.R * shade, gold.G * shade, gold.B * shade)
    end
    return Color3.new(base.R * shade, base.G * shade, base.B * shade)
end

return AnimalMesh
