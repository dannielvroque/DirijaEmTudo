--[[
    AnimalsConfig.luau
    Bichos da estrada: captura a pé com o Lançador de Bolhas (dono, 2026-12-18).

    O jogador para o jipe, desce e lança bolhas de sabão nos bichos. O bicho fica preso dentro da
    bolha, flutua, a bolha estoura com brilho e ele vai para o álbum. Cada bicho capturado rende
    dinheiro por segundo (sempre, mesmo na garagem). Nada de bala, sangue ou visual de arma real.

    COMO USAR:
    - Bicho novo: entrada nova em Animals (biome, rarity, base de renda, tamanho e peças do modelo)
    - Chances: weight em Rarities/Variants. A sorte (Luck) cresce com a distância na viagem e puxa
      as chances para cima (luckPower: quanto cada raridade/variante ganha com a sorte)
    - Renda: income (espécie) × Rarities[].incomeMultiplier × Variants[].incomeMultiplier
      × Sizes[].incomeMultiplier; repetidos (mesmo bicho, variante e tamanho) somam só
      duplicateFactor da renda cada (coleção vale mais que repetir)
    - Tamanho (Pequeno a Colossal): sorteado à parte, muda o modelo, o alvo e a renda
    - Lançador: Blaster (alcance, tamanho e velocidade da bolha, intervalo). Upgrades futuros mexem aqui
    - REGRA DO DONO: nunca vender sorte. Nada comprado com Robux muda estas chances.

    Desenho do bicho: mesh = receita da malha (Meshes, mais abaixo): até 4 MeshParts, ~700 a 1.900
    triângulos, cor por vértice, sem textura e sem upload (Shared/AnimalMesh + AnimalModel).
    radius/height = alvo da bolha e do cercado (medidos na malha, tamanho Normal).

    Peças antigas (reserva, se EditableMesh não estiver liberado; no máximo 12 por bicho, sem colisão):
      { forma, tamanho, posição, cor, rotação em graus (opcional) }
      forma: "Block", "Ball", "Cylinder" ou "Wedge"; cor: chave de colors ("main", "second",
      "accent", "nose") ou "eye" (preto). Posição: chão em y = 0, frente do bicho no +Z.
]]

local AnimalsConfig = {}

-- ==================== RARIDADES ====================
-- weight = chance relativa com sorte 1. bubbles = bolhas para prender. fleeSpeed = studs/s fugindo
-- (o boneco anda a 16). alertRadius = a que distância percebe alguém chegando correndo.
AnimalsConfig.Rarities = {
    { id = "comum", name = "Comum", color = Color3.fromRGB(200, 205, 215), weight = 60, luckPower = 0,
        bubbles = 1, fleeSpeed = 13, alertRadius = 13, incomeMultiplier = 1 },
    { id = "incomum", name = "Incomum", color = Color3.fromRGB(80, 210, 90), weight = 25, luckPower = 0.5,
        bubbles = 1, fleeSpeed = 16, alertRadius = 15, incomeMultiplier = 2 },
    { id = "raro", name = "Raro", color = Color3.fromRGB(60, 150, 255), weight = 10, luckPower = 1,
        bubbles = 2, fleeSpeed = 20, alertRadius = 18, incomeMultiplier = 5 },
    { id = "epico", name = "Épico", color = Color3.fromRGB(175, 90, 240), weight = 4, luckPower = 1.25,
        bubbles = 2, fleeSpeed = 22, alertRadius = 20, incomeMultiplier = 12 },
    { id = "lendario", name = "Lendário", color = Color3.fromRGB(255, 180, 30), weight = 1, luckPower = 1.5,
        bubbles = 3, fleeSpeed = 23, alertRadius = 22, incomeMultiplier = 30 },
}

-- ==================== VARIANTES ====================
-- Sorteadas à parte da raridade. Eventos podem trazer outras (entrada nova aqui).
AnimalsConfig.Variants = {
    { id = "normal", name = "Normal", weight = 90, luckPower = 0, incomeMultiplier = 1 },
    { id = "dourado", name = "Dourado", weight = 8, luckPower = 1, incomeMultiplier = 3,
        colors = { main = Color3.fromRGB(255, 200, 40), second = Color3.fromRGB(225, 160, 30), accent = Color3.fromRGB(255, 235, 140) },
        reflectance = 0.25, meshMaterial = Enum.Material.Metal, sparkle = true },
    { id = "arcoiris", name = "Arco-íris", weight = 2, luckPower = 1.5, incomeMultiplier = 10, rainbow = true, sparkle = true },
}

-- ==================== TAMANHOS ====================
-- Sorteado à parte (servidor). scale = tamanho do modelo e do alvo; incomeMultiplier entra na renda.
AnimalsConfig.Sizes = {
    { id = "pequeno", name = "Pequeno", weight = 25, luckPower = 0, scale = 0.75, incomeMultiplier = 0.75,
        color = Color3.fromRGB(170, 185, 220) },
    { id = "normal", name = "Normal", weight = 50, luckPower = 0, scale = 1, incomeMultiplier = 1,
        color = Color3.fromRGB(255, 255, 255) },
    { id = "grande", name = "Grande", weight = 18, luckPower = 0.6, scale = 1.3, incomeMultiplier = 1.5,
        color = Color3.fromRGB(90, 170, 255) },
    { id = "gigante", name = "Gigante", weight = 6, luckPower = 1, scale = 1.7, incomeMultiplier = 2.5,
        color = Color3.fromRGB(175, 90, 240) },
    { id = "colossal", name = "Colossal", weight = 1, luckPower = 1.4, scale = 2.2, incomeMultiplier = 5,
        color = Color3.fromRGB(255, 120, 60) },
}

-- ==================== SORTE ====================
-- Sorte = base + distância × perStud (até max). Volta ao valor base em cada viagem.
-- Com a Floresta de 1.500 studs: largada 1,0 · ponte (700) 1,7 · fim 2,5.
-- (Era até 4,0: com sorte 4 um Dourado saía em 1 de cada 4 capturas e a renda disparava.)
AnimalsConfig.Luck = {
    base = 1,
    perStud = 1 / 1000,
    max = 2.5,
}

-- ==================== RENDA ====================
AnimalsConfig.Income = {
    payEvery = 1,           -- segundos entre pagamentos (só o servidor paga)
    duplicateFactor = 0.1,  -- cada repetido (mesmo bicho e variante) soma 10% da renda dele (era 25%: repetir rendia demais)
}

-- ==================== LANÇADOR DE BOLHAS ====================
AnimalsConfig.Blaster = {
    name = "Lançador de Bolhas",
    range = 55,             -- studs
    bubbleSize = 2.6,       -- diâmetro da bolha voando (o servidor usa o raio no acerto)
    bubbleSpeed = 70,       -- studs/s
    cooldown = 0.5,         -- segundos entre bolhas (o servidor confere)
    aimAssistAngle = 40,    -- graus: mira assistida pega o bicho mais perto dentro deste cone
    hitTolerance = 1.5,     -- folga do acerto no servidor (atraso da rede)
    scopeFov = 28,          -- luneta: campo de visão com zoom (o normal é 70)
    scopeAssistAngle = 5,   -- graus: com a luneta, vai no bicho mais perto do centro dentro disto
}

-- ==================== TELA DE CAPTURA ====================
AnimalsConfig.CaptureScreen = {
    rollTime = 1.5,         -- segundos do sorteio rápido (com a sorte à vista)
    autoClose = 10,         -- fecha sozinha se ninguém tocar
}

-- ==================== CAÇADA ====================
AnimalsConfig.Hunt = {
    exitMaxSpeed = 4,       -- studs/s: o botão DESCER só aparece com o jipe quase parado
    leash = 80,             -- distância máxima a pé até o jipe
    leashWarn = 65,         -- a partir daqui avisa
    spawnRadius = 170,      -- bicho aparece quando o jogador chega a esta distância do lugar
    despawnRadius = 240,    -- e some quando se afasta mais que isto
    maxActive = 6,          -- teto de bichos ao mesmo tempo por jogador
    wanderRadius = 10,      -- passeio em volta do lugar
    homeRadius = 45,        -- depois de fugir, volta para perto do lugar
    sneakSpeed = 9,         -- abaixo desta velocidade o jogador não assusta (chegar devagar)
    panicRadius = 5,        -- perto demais assusta mesmo devagar
    fleeTime = 1.8,         -- segundos de cada fuga
    idleTime = { 1.5, 4 },  -- pausa entre passeios
    trapTime = 1.6,         -- segundos flutuando na bolha antes de estourar
    firstAnimalCommon = true, -- quem ainda não tem bicho: o primeiro sorteio é Comum (fácil de pegar)
    iconRange = 70,         -- ícone no HUD/bicho a partir desta distância
}

-- ==================== BICHOS ====================
local V = Vector3.new
local V2 = Vector2.new

-- ==================== MALHAS DOS BICHOS (receitas) ====================
-- Formas simples que o Shared/AnimalMesh junta numa malha com cor por vértice (sem upload de asset).
--   E(grupo, centro, raios, cor, rotação°?, gomos?)  elipsoide
--   L(grupo, { pontos }, { raios }, cor, lados?)     tubo afinado (raio número, Vector2 largura/altura, 0 = ponta)
-- Grupos (no máximo 4 peças por bicho): body, legsA, legsB, tail, ears, wingL, wingR.
-- Patas: legsA = dianteira esquerda + traseira direita, legsB = as outras duas (trote), ou frente/trás
-- (pulo do esquilo). pivots = ponto de giro da cauda, orelhas e asas.
-- stride/lift = passo das patas; hop = quanto o corpo pula ao andar (1 = pulo inteiro, como o coelho);
-- tailAmp/tailRate/tailAxis ("pitch" = cauda que sobe e desce) = como a cauda mexe.
local function E(group, center, radii, color, rotation, segments)
    return { "E", group, center, radii, color, rotation, segments }
end
local function L(group, points, radii, color, sides)
    return { "L", group, points, radii, color, sides }
end
local function B(group, center, size, color, rotation)
    return { "B", group, center, size, color, rotation }
end
-- Forma dos dois lados (x e −x). groups = { lado +x, lado −x } quando cada lado vai para um grupo
local function both(list, kind, groups, a, b, c, d, e)
    for index, side in ipairs({ 1, -1 }) do
        local group = type(groups) == "table" and groups[index] or groups
        if kind == "E" then
            table.insert(list, E(group, V(a.X * side, a.Y, a.Z), b, c, d and V(d.X, d.Y * side, d.Z * side) or nil, e))
        elseif kind == "B" then
            table.insert(list, B(group, V(a.X * side, a.Y, a.Z), b, c, d and V(d.X, d.Y * side, d.Z * side) or nil))
        else
            local points = {}
            for i, p in ipairs(a) do points[i] = V(p.X * side, p.Y, p.Z) end
            table.insert(list, L(group, points, b, c, d))
        end
    end
end

local Meshes = {}

-- ===== Peças de cara brava (valem para todos) =====
-- Olhos estreitos que brilham (Neon) com pupila de fenda. w, h = meia largura e meia altura
local function angryEyes(list, x, y, z, w, h)
    w, h = w * 1.3, h * 1.35 -- grandes o bastante para ler de longe
    both(list, "E", "eyes", V(x, y, z), V(w, h, w * 0.45), "eyeglow")
    both(list, "E", "eyes", V(x, y, z + w * 0.38), V(w * 0.22, h * 0.95, w * 0.12), "eye")
end
-- Sobrancelhas grossas em V (a ponta de dentro mais baixa)
local function brows(list, x, y, z, w, angle, thick)
    both(list, "B", "body", V(x, y, z), V(w, thick or 0.08, 0.09), "brow", V(0, 0, angle or 24))
end
-- Fileira de presas triangulares (brancas). down = apontando para baixo (de cima)
local function fangs(list, group, xs, y, z, size, down, tilt)
    for _, x in ipairs(xs) do
        local tip = V(x, y + (down and -size or size), z + (tilt or 0.02))
        table.insert(list, L(group, { V(x, y, z), tip }, { V2(size * 0.42, size * 0.24), 0 }, "tooth", 4))
    end
end
-- Garras: 3 presas curtas para a frente, nos dois lados
local function claws(list, group, x, y, z, size, spread, sides)
    for _, side in ipairs(sides or { 1, -1 }) do
        for k = -1, 1 do
            local base = V((x + k * (spread or 0.07)) * side, y, z)
            table.insert(list, L(group, { base, base + V(0, -size * 0.3, size) }, { size * 0.32, 0 }, "claw", 4))
        end
    end
end
-- Ponto na superfície de cima de uma elipsoide
local function onTop(center, radii, x, z, sink)
    local k = 1 - (x / radii.X) ^ 2 - (z / radii.Z) ^ 2
    return V(center.X + x, center.Y + radii.Y * math.sqrt(math.max(k, 0)) - (sink or 0), center.Z + z)
end

do -- 1. Espinhoto (Comum): broto bravo, folhas-espinho como chifres, sorriso de dentes pontudos, olhos vermelhos
    local p = {
        E("body", V(0, 0.66, -0.02), V(0.62, 0.6, 0.58), "main", V(10, 0, 0)),
        E("body", V(0, 0.52, 0.22), V(0.44, 0.36, 0.38), "accent"),
        E("body", V(0, 0.55, 0.47), V(0.38, 0.12, 0.12), "mouth"),
        E("jaw", V(0, 0.44, 0.4), V(0.4, 0.11, 0.2), "accent"),
        L("ears", { V(0, 1.12, -0.05), V(0, 1.45, -0.2), V(0, 1.68, -0.45) }, { 0.09, 0.06, 0 }, "thorn", 6),
    }
    angryEyes(p, 0.21, 0.86, 0.5, 0.14, 0.07)
    brows(p, 0.22, 0.97, 0.53, 0.3, 24, 0.09)
    fangs(p, "body", { -0.27, -0.16, -0.05, 0.06, 0.17, 0.28 }, 0.66, 0.55, 0.12, true)
    fangs(p, "jaw", { -0.21, -0.09, 0.03, 0.15 }, 0.46, 0.56, 0.1, false)
    both(p, "L", "ears", { V(0.22, 1.08, 0), V(0.42, 1.4, -0.08), V(0.52, 1.7, -0.3) }, { 0.1, 0.07, 0 }, "thorn", 6)
    both(p, "L", "body", { V(0.42, 0.95, -0.35), V(0.6, 1.1, -0.6) }, { 0.07, 0 }, "thorn", 5)
    both(p, "E", "body", V(0.27, 0.07, 0.15), V(0.15, 0.08, 0.2), "second")
    claws(p, "body", 0.27, 0.06, 0.33, 0.11, 0.07)
    both(p, "L", "body", { V(0.55, 0.62, 0.12), V(0.75, 0.45, 0.35) }, { 0.1, 0.075 }, "main", 6)
    claws(p, "body", 0.77, 0.43, 0.42, 0.09, 0.05)
    Meshes.coelho = { parts = p, hop = 1, pivots = { ears = V(0, 1.1, 0), jaw = V(0, 0.55, 0.2) }, jawOpen = 0.1, jawGrowl = 0.5 }
end

do -- 2. Cogumelo Tóxico (Comum): chapéu roxo com pintas verdes que brilham, presas e esporos no ar
    local cap, capR = V(0, 1.15, 0.05), V(0.8, 0.42, 0.8)
    local p = {
        L("body", { V(0, 0.12, 0), V(0, 0.58, 0.02), V(0, 1.0, 0) }, { 0.42, 0.44, 0.36 }, "stem", 10),
        E("body", cap, capR, "main", V(5, 0, 0)),
        E("body", V(0, 1.02, 0.06), V(0.72, 0.12, 0.72), "gill", V(5, 0, 0)),
        E("body", V(0, 0.52, 0.38), V(0.24, 0.11, 0.08), "mouth"),
        E("jaw", V(0, 0.42, 0.33), V(0.27, 0.09, 0.13), "stem"),
        E("glow", V(0.62, 1.62, 0.35), V(0.06, 0.06, 0.06), "glow"),
        E("glow", V(-0.58, 1.78, -0.12), V(0.07, 0.07, 0.07), "glow"),
        E("glow", V(0.22, 1.98, -0.42), V(0.05, 0.05, 0.05), "glow"),
        E("glow", V(-0.3, 2.12, 0.25), V(0.045, 0.045, 0.045), "glow"),
    }
    angryEyes(p, 0.16, 0.74, 0.39, 0.12, 0.06)
    brows(p, 0.17, 0.85, 0.41, 0.24, 26, 0.07)
    fangs(p, "body", { -0.12, 0.12 }, 0.62, 0.43, 0.16, true)
    fangs(p, "body", { -0.04, 0.04 }, 0.62, 0.44, 0.08, true)
    fangs(p, "jaw", { -0.14, 0, 0.14 }, 0.44, 0.44, 0.08, false)
    both(p, "L", "body", { V(0.4, 0.58, 0.05), V(0.62, 0.42, 0.28) }, { 0.09, 0.065 }, "stem", 6)
    claws(p, "body", 0.64, 0.4, 0.34, 0.08, 0.045)
    both(p, "E", "body", V(0.21, 0.07, 0.08), V(0.15, 0.07, 0.19), "foot")
    claws(p, "body", 0.21, 0.06, 0.25, 0.09, 0.06)
    for _, spot in ipairs({ { 0.38, 0.28, 0.14 }, { -0.32, 0.38, 0.12 }, { 0, -0.42, 0.14 }, { -0.45, -0.18, 0.11 }, { 0.08, 0.05, 0.12 }, { 0.45, -0.28, 0.1 } }) do
        table.insert(p, E("glow", onTop(cap, capR, spot[1], spot[2], 0.02), V(spot[3], 0.05, spot[3]), "glow"))
    end
    Meshes.esquilo = { parts = p, hop = 1, pivots = { jaw = V(0, 0.5, 0.15) }, jawOpen = 0.12, jawGrowl = 0.55 }
end

do -- 3. Corujão Sombrio (Incomum): tufos-chifre, olhos enormes amarelos, bico afiado, garras e asas abertas
    local p = {
        E("body", V(0, 1.0, 0), V(0.62, 0.82, 0.56), "main", V(12, 0, 0)),
        E("body", V(0, 0.86, 0.25), V(0.44, 0.6, 0.36), "accent", V(12, 0, 0)),
        E("body", V(0, 1.78, 0.14), V(0.62, 0.5, 0.52), "main"),
        L("body", { V(0, 1.7, 0.6), V(0, 1.55, 0.74), V(0, 1.4, 0.68) }, { V2(0.1, 0.09), V2(0.055, 0.05), 0 }, "beak", 6),
        E("body", V(0, 0.36, -0.46), V(0.32, 0.1, 0.3), "wing", V(30, 0, 0)),
        E("glow", V(0, 1.08, 0.6), V(0.11, 0.14, 0.05), "glow"),
    }
    both(p, "E", "body", V(0.23, 1.78, 0.46), V(0.27, 0.28, 0.13), "second")
    angryEyes(p, 0.23, 1.8, 0.57, 0.17, 0.1)
    brows(p, 0.25, 1.97, 0.6, 0.36, 26, 0.11)
    both(p, "L", "body", { V(0.32, 2.12, 0.1), V(0.56, 2.52, -0.05), V(0.64, 2.8, -0.28) }, { V2(0.14, 0.09), V2(0.08, 0.05), 0 }, "second", 6)
    for k = 0, 2 do
        both(p, "B", "body", V(0.12, 0.7 + k * 0.22, 0.6 - k * 0.02), V(0.16, 0.05, 0.03), "second", V(12, 0, -30))
    end
    both(p, "E", "body", V(0.19, 0.09, 0.22), V(0.14, 0.08, 0.16), "beak")
    claws(p, "body", 0.19, 0.07, 0.36, 0.13, 0.08)
    -- Asas abertas (um pouco para fora e para baixo) com pontas de pena
    for index, side in ipairs({ 1, -1 }) do
        local group = index == 1 and "wingL" or "wingR"
        table.insert(p, E(group, V(0.88 * side, 1.18, -0.05), V(0.56, 0.22, 0.44), "wing", V(0, 0, -24 * side)))
        for k = -1, 1 do
            local base = V(1.25 * side, 0.98, -0.05 + k * 0.25)
            table.insert(p, L(group, { base, base + V(0.32 * side, -0.22, k * 0.08) }, { V2(0.09, 0.04), 0 }, "wing", 4))
        end
    end
    Meshes.coruja = { parts = p, hop = 0, float = 0.25, floatRate = 2.4, glowEyes = true,
        pivots = { wingL = V(0.45, 1.35, -0.05), wingR = V(-0.45, 1.35, -0.05) } }
end

do -- 4. Rochamusgo (Incomum): brutamontes de pedra e musgo, queixo saliente com presas, rachaduras verdes
    local torso = CFrame.new(0, 1.35, 0) * CFrame.Angles(math.rad(15), 0, 0)
    local function onChest(a, b) return torso:PointToWorldSpace(V(a, b, 0.565)) end
    local p = {
        B("body", V(0, 1.35, 0), V(1.6, 1.2, 1.1), "main", V(15, 0, 0)),
        E("body", V(0, 2.0, -0.08), V(0.78, 0.26, 0.62), "moss"),
        B("body", V(0, 1.92, 0.6), V(0.76, 0.56, 0.62), "main", V(10, 0, 0)),
        B("body", V(0, 2.1, 0.9), V(0.84, 0.17, 0.22), "second", V(10, 0, 0)),
        B("jaw", V(0, 1.56, 0.82), V(0.88, 0.32, 0.6), "second"),
        B("glow", onChest(0.32, 0.2), V(0.42, 0.06, 0.02), "glow", V(15, 0, 35)),
        B("glow", onChest(0.5, -0.05), V(0.2, 0.06, 0.02), "glow", V(15, 0, -20)),
        B("glow", onChest(-0.36, -0.15), V(0.06, 0.48, 0.02), "glow", V(15, 0, 20)),
        B("glow", onChest(-0.2, 0.3), V(0.26, 0.06, 0.02), "glow", V(15, 0, -15)),
    }
    both(p, "E", "body", V(0.82, 1.78, 0.12), V(0.52, 0.46, 0.52), "main")
    both(p, "E", "body", V(0.82, 2.14, 0.1), V(0.4, 0.14, 0.4), "moss")
    angryEyes(p, 0.19, 1.96, 0.93, 0.1, 0.05)
    both(p, "L", "jaw", { V(0.32, 1.68, 1.08), V(0.38, 2.02, 1.12) }, { 0.075, 0 }, "tooth", 5)
    fangs(p, "jaw", { -0.14, 0, 0.14 }, 1.72, 1.12, 0.08, false)
    fangs(p, "body", { -0.2, -0.07, 0.07, 0.2 }, 1.66, 0.92, 0.07, true)
    both(p, "B", "body", V(1.02, 1.0, 0.38), V(0.44, 1.2, 0.46), "main", V(-20, 0, 8))
    both(p, "B", "body", V(1.07, 0.32, 0.62), V(0.62, 0.52, 0.62), "second")
    claws(p, "body", 1.07, 0.2, 0.92, 0.14, 0.17)
    both(p, "B", "glow", V(1.07, 0.4, 0.935), V(0.3, 0.06, 0.02), "glow", V(0, 0, 25))
    for index, side in ipairs({ 1, -1 }) do
        local leg = index == 1 and "legsA" or "legsB"
        table.insert(p, B(leg, V(0.45 * side, 0.36, -0.2), V(0.52, 0.72, 0.58), "second"))
    end
    Meshes.javali = { parts = p, hop = 0.2, sway = 0.07, stride = 0.2, lift = 0.15, stepRate = 0.8,
        pivots = { jaw = V(0, 1.68, 0.5) }, jawOpen = 0.06, jawGrowl = 0.35 }
end

do -- 5. Javacacto (Raro): javali em investida, presas curvas enormes, costas de espinhos, olhos vermelhos
    local p = {
        E("body", V(0, 1.15, -0.15), V(0.7, 0.66, 1.05), "main", V(8, 0, 0)),
        E("body", V(0, 1.38, 0.42), V(0.8, 0.84, 0.74), "main"),
        E("body", V(0, 0.9, 0.05), V(0.56, 0.4, 0.82), "accent"),
        L("body", { V(0, 1.28, 0.88), V(0, 0.98, 1.45), V(0, 0.78, 1.85) }, { V2(0.56, 0.56), V2(0.42, 0.4), V2(0.28, 0.25) }, "main"),
        E("body", V(0, 0.76, 1.92), V(0.23, 0.19, 0.08), "snout"),
        E("body", V(0, 0.68, 1.68), V(0.27, 0.09, 0.26), "mouth"),
        E("jaw", V(0, 0.58, 1.6), V(0.3, 0.1, 0.32), "main"),
        L("body", { V(0, 1.45, -1.1), V(0, 1.25, -1.35), V(0, 1.35, -1.5) }, { 0.06, 0.05, 0 }, "main", 5),
    }
    both(p, "E", "body", V(0.08, 0.78, 1.99), V(0.035, 0.045, 0.02), "eye")
    angryEyes(p, 0.27, 1.32, 1.36, 0.11, 0.055)
    brows(p, 0.28, 1.44, 1.38, 0.28, 24, 0.1)
    both(p, "L", "body", { V(0.22, 0.74, 1.74), V(0.44, 0.86, 1.96), V(0.53, 1.18, 1.96), V(0.44, 1.46, 1.8) }, { 0.09, 0.075, 0.05, 0 }, "tooth", 6)
    fangs(p, "jaw", { -0.12, 0, 0.12 }, 0.62, 1.86, 0.08, false)
    both(p, "L", "body", { V(0.32, 1.75, 1.0), V(0.5, 1.95, 0.75) }, { V2(0.13, 0.05), 0 }, "main", 6)
    for _, spine in ipairs({ { 0, 2.1, 0.72, 0.55 }, { 0, 2.2, 0.35, 0.6 }, { 0, 2.06, -0.02, 0.55 }, { 0, 1.92, -0.38, 0.48 }, { 0, 1.72, -0.72, 0.4 } }) do
        local base = V(spine[1], spine[2], spine[3])
        table.insert(p, L("glow", { base, base + V(0, spine[4], -0.28) }, { 0.1, 0 }, "glow", 5))
    end
    for _, spine in ipairs({ { 0.45, 1.85, 0.45 }, { 0.48, 1.65, -0.05 }, { 0.42, 1.48, -0.5 } }) do
        both(p, "L", "glow", { V(spine[1], spine[2], spine[3]), V(spine[1] + 0.3, spine[2] + 0.35, spine[3] - 0.2) }, { 0.08, 0 }, "glow", 5)
    end
    for index, side in ipairs({ 1, -1 }) do
        local front, back = index == 1 and "legsA" or "legsB", index == 1 and "legsB" or "legsA"
        table.insert(p, L(front, { V(0.4 * side, 0.95, 0.62), V(0.42 * side, 0.12, 0.72) }, { 0.22, 0.16 }, "main", 7))
        table.insert(p, E(front, V(0.42 * side, 0.08, 0.78), V(0.17, 0.08, 0.19), "hoof"))
        table.insert(p, L(back, { V(0.4 * side, 0.9, -0.7), V(0.4 * side, 0.12, -0.75) }, { 0.23, 0.16 }, "main", 7))
        table.insert(p, E(back, V(0.4 * side, 0.08, -0.7), V(0.17, 0.08, 0.19), "hoof"))
    end
    Meshes.veado = { parts = p, hop = 0.25, stride = 0.24, lift = 0.12, stepRate = 1.1,
        pivots = { jaw = V(0, 0.75, 1.3) }, jawOpen = 0.12, jawGrowl = 0.45 }
end

do -- 6. Raposa-Lume (Rara): sorriso afiado, cauda de chama de vaga-lumes, olhos de fenda brilhando
    local p = {
        E("body", V(0, 1.18, -0.05), V(0.38, 0.4, 0.9), "main", V(8, 0, 0)),
        E("body", V(0, 1.05, 0.6), V(0.3, 0.38, 0.32), "accent"),
        E("body", V(0, 1.36, 0.72), V(0.35, 0.4, 0.38), "main"),
        E("body", V(0, 1.6, 1.04), V(0.34, 0.29, 0.31), "main"),
        L("body", { V(0, 1.6, 1.2), V(0, 1.53, 1.6) }, { V2(0.18, 0.13), V2(0.07, 0.06) }, "main"),
        E("body", V(0, 1.53, 1.64), V(0.06, 0.05, 0.045), "nose"),
        E("body", V(0, 1.47, 1.36), V(0.14, 0.055, 0.2), "mouth"),
        L("jaw", { V(0, 1.43, 1.12), V(0, 1.41, 1.52) }, { V2(0.13, 0.055), V2(0.06, 0.035) }, "accent"),
        L("tailGlow", { V(0, 1.32, -0.85), V(0, 1.22, -1.3), V(0, 1.42, -1.75), V(0, 1.85, -1.98), V(0, 2.25, -1.9) }, { 0.12, 0.3, 0.28, 0.16, 0 }, "glow", 8),
        L("tailGlow", { V(0.1, 1.6, -1.6), V(0.32, 2.05, -1.65) }, { 0.1, 0 }, "glow", 5),
        L("tailGlow", { V(-0.1, 1.5, -1.45), V(-0.3, 1.9, -1.4) }, { 0.09, 0 }, "glow", 5),
        E("tailGlow", V(0.38, 2.15, -1.9), V(0.07, 0.07, 0.07), "glow"),
        E("tailGlow", V(-0.35, 2.0, -2.15), V(0.06, 0.06, 0.06), "glow"),
        E("tailGlow", V(0.15, 2.45, -1.75), V(0.05, 0.05, 0.05), "glow"),
    }
    angryEyes(p, 0.15, 1.69, 1.27, 0.09, 0.04)
    brows(p, 0.16, 1.77, 1.29, 0.17, 26, 0.06)
    for _, side in ipairs({ 1, -1 }) do
        for k = 0, 3 do
            local z = 1.24 + k * 0.1
            local x = (0.13 - k * 0.015) * side
            table.insert(p, L("body", { V(x, 1.51, z), V(x, 1.42, z + 0.01) }, { V2(0.03, 0.02), 0 }, "tooth", 4))
        end
    end
    fangs(p, "jaw", { -0.08, 0.08 }, 1.44, 1.42, 0.07, false)
    both(p, "L", "body", { V(0.17, 1.8, 0.98), V(0.26, 2.18, 0.9), V(0.3, 2.45, 0.85) }, { V2(0.16, 0.07), V2(0.1, 0.05), 0 }, "main", 6)
    both(p, "L", "body", { V(0.29, 2.3, 0.86), V(0.3, 2.45, 0.85) }, { V2(0.06, 0.03), 0 }, "glow", 4)
    for index, side in ipairs({ 1, -1 }) do
        local front, back = index == 1 and "legsA" or "legsB", index == 1 and "legsB" or "legsA"
        table.insert(p, L(front, { V(0.19 * side, 0.98, 0.6), V(0.2 * side, 0.5, 0.68), V(0.2 * side, 0.06, 0.72) }, { 0.11, 0.08, 0.075 }, "second", 6))
        table.insert(p, L(back, { V(0.2 * side, 1.02, -0.62), V(0.2 * side, 0.55, -0.8), V(0.2 * side, 0.06, -0.66) }, { 0.16, 0.09, 0.075 }, "second", 6))
    end
    claws(p, "legsA", 0.2, 0.04, 0.78, 0.07, 0.04, { 1 })
    claws(p, "legsB", 0.2, 0.04, 0.78, 0.07, 0.04, { -1 })
    Meshes.raposa = { parts = p, hop = 0.25, stride = 0.28, lift = 0.14, pivots = { tail = V(0, 1.32, -0.85), jaw = V(0, 1.5, 1.1) },
        tailAmp = 0.3, jawOpen = 0.1, jawGrowl = 0.45 }
end

do -- 7. Lobo Cristal (Épico): rosnando com dentes à mostra, cristais pontudos nas costas, postura curvada
    local p = {
        E("body", V(0, 1.68, -0.15), V(0.5, 0.58, 1.12), "main", V(10, 0, 0)),
        E("body", V(0, 1.45, -0.05), V(0.36, 0.3, 0.84), "accent"),
        E("body", V(0, 1.98, 0.68), V(0.6, 0.7, 0.6), "main"),
        E("body", V(0, 1.62, 0.92), V(0.32, 0.42, 0.3), "accent"),
        E("body", V(0, 2.12, 1.25), V(0.4, 0.36, 0.4), "main"),
        L("body", { V(0, 2.1, 1.42), V(0, 1.98, 1.92) }, { V2(0.25, 0.18), V2(0.15, 0.11) }, "main"),
        E("body", V(0, 2.04, 1.96), V(0.09, 0.07, 0.06), "nose"),
        E("body", V(0, 1.86, 1.62), V(0.2, 0.08, 0.28), "mouth"),
        L("jaw", { V(0, 1.84, 1.3), V(0, 1.8, 1.85) }, { V2(0.2, 0.08), V2(0.11, 0.05) }, "accent"),
        L("body", { V(0, 1.85, -1.18), V(0, 1.4, -1.55), V(0, 0.95, -1.68) }, { 0.13, 0.22, 0.1 }, "main", 7),
    }
    angryEyes(p, 0.19, 2.24, 1.5, 0.11, 0.045)
    brows(p, 0.2, 2.33, 1.52, 0.22, 26, 0.08)
    for _, side in ipairs({ 1, -1 }) do
        for k = 0, 4 do
            local z = 1.5 + k * 0.1
            local x = (0.2 - k * 0.022) * side
            local size = k == 0 and 0.13 or 0.06
            table.insert(p, L("body", { V(x, 1.94, z), V(x, 1.94 - size, z + 0.01) }, { V2(size * 0.4, size * 0.22), 0 }, "tooth", 4))
        end
    end
    fangs(p, "jaw", { -0.14, 0.14 }, 1.86, 1.62, 0.1, false)
    fangs(p, "jaw", { -0.07, 0, 0.07 }, 1.84, 1.78, 0.05, false)
    both(p, "L", "body", { V(0.22, 2.38, 1.12), V(0.3, 2.8, 1.0) }, { V2(0.17, 0.07), 0 }, "second", 6)
    table.insert(p, L("glow", { V(0, 2.4, 1.28), V(0, 2.78, 1.18) }, { 0.1, 0 }, "glow", 4))
    for _, crystal in ipairs({ { 0, 2.55, 0.55, 0.85, 0.2 }, { 0, 2.3, 0.1, 0.75, 0.18 }, { 0, 2.15, -0.35, 0.62, 0.15 }, { 0, 2.02, -0.75, 0.5, 0.12 } }) do
        local base = V(crystal[1], crystal[2], crystal[3])
        table.insert(p, L("glow", { base, base + V(0, crystal[4], -0.18) }, { crystal[5], 0 }, "glow", 4))
    end
    both(p, "L", "glow", { V(0.42, 2.35, 0.7), V(0.8, 2.85, 0.6) }, { 0.15, 0 }, "glow", 4)
    both(p, "L", "glow", { V(0.36, 2.08, 0.0), V(0.66, 2.5, -0.08) }, { 0.12, 0 }, "glow", 4)
    for index, side in ipairs({ 1, -1 }) do
        local front, back = index == 1 and "legsA" or "legsB", index == 1 and "legsB" or "legsA"
        table.insert(p, L(front, { V(0.3 * side, 1.5, 0.78), V(0.32 * side, 0.7, 0.9), V(0.32 * side, 0.08, 0.88) }, { 0.18, 0.12, 0.1 }, "main", 6))
        table.insert(p, E(front, V(0.32 * side, 0.07, 0.95), V(0.12, 0.07, 0.15), "accent"))
        table.insert(p, L(back, { V(0.28 * side, 1.55, -0.88), V(0.28 * side, 0.82, -1.18), V(0.28 * side, 0.08, -0.98) }, { 0.24, 0.12, 0.09 }, "main", 6))
        table.insert(p, E(back, V(0.28 * side, 0.07, -0.93), V(0.11, 0.07, 0.14), "accent"))
    end
    claws(p, "legsA", 0.32, 0.05, 1.06, 0.09, 0.05, { 1 })
    claws(p, "legsB", 0.32, 0.05, 1.06, 0.09, 0.05, { -1 })
    Meshes.lobo = { parts = p, hop = 0.2, stride = 0.38, lift = 0.18, glowEyes = true,
        pivots = { jaw = V(0, 1.92, 1.3) }, jawOpen = 0.14, jawGrowl = 0.45 }
end

do -- 8. Titã da Floresta (Lendário): colosso de pedra e árvore, galhos-chifre, punhos enormes, runa no peito, olhos de fogo
    local p = {
        E("body", V(0, 2.75, 0.05), V(1.15, 1.1, 0.85), "main", V(14, 0, 0)),
        E("body", V(0, 2.1, -0.05), V(0.85, 0.7, 0.68), "bark"),
        E("body", V(0, 3.75, 0.62), V(0.62, 0.55, 0.58), "main"),
        B("body", V(0, 3.98, 0.98), V(0.95, 0.18, 0.28), "stone", V(12, 0, 0)),
        E("body", V(0, 3.28, 0.92), V(0.48, 0.18, 0.2), "mouth"),
        E("jaw", V(0, 3.2, 0.86), V(0.55, 0.2, 0.34), "stone"),
        E("body", V(0, 4.25, 0.5), V(0.55, 0.16, 0.48), "moss"),
        E("glow", V(0, 2.82, 1.0), V(0.13, 0.15, 0.06), "glow"),
        B("glow", V(0, 2.82, 0.98), V(0.6, 0.6, 0.03), "glow", V(14, 0, 45)),
        B("body", V(0, 2.82, 1.0), V(0.44, 0.44, 0.03), "bark", V(14, 0, 45)),
        B("glow", V(-0.48, 2.4, 0.86), V(0.36, 0.06, 0.03), "glow", V(14, 0, 30)),
        B("glow", V(0.5, 2.3, 0.86), V(0.06, 0.4, 0.03), "glow", V(14, 0, -20)),
    }
    angryEyes(p, 0.25, 3.8, 1.13, 0.15, 0.065)
    brows(p, 0.27, 3.93, 1.16, 0.34, 24, 0.12)
    fangs(p, "body", { -0.3, -0.15, 0, 0.15, 0.3 }, 3.42, 1.06, 0.13, true)
    fangs(p, "jaw", { -0.26, -0.09, 0.09, 0.26 }, 3.3, 1.12, 0.12, false)
    -- Galhos-chifre com brotos que brilham
    both(p, "L", "body", { V(0.35, 4.15, 0.45), V(0.75, 4.7, 0.3), V(1.05, 5.15, 0.05), V(1.4, 5.35, -0.15) }, { 0.13, 0.1, 0.07, 0 }, "bark", 6)
    both(p, "L", "body", { V(0.78, 4.75, 0.28), V(0.6, 5.25, 0.1) }, { 0.06, 0 }, "bark", 5)
    both(p, "L", "body", { V(1.0, 5.05, 0.1), V(1.25, 5.45, 0.25) }, { 0.05, 0 }, "bark", 5)
    both(p, "E", "glow", V(1.26, 5.46, 0.25), V(0.07, 0.07, 0.07), "glow")
    both(p, "B", "glow", V(1.62, 2.25, 0.86), V(0.06, 0.5, 0.03), "glow", V(-20, 0, 15))
    both(p, "B", "glow", V(1.55, 1.3, 1.44), V(0.32, 0.06, 0.03), "glow", V(0, 0, -25))
    both(p, "E", "glow", V(1.08, 5.18, 0.05), V(0.11, 0.11, 0.11), "glow")
    both(p, "E", "glow", V(0.6, 5.26, 0.1), V(0.08, 0.08, 0.08), "glow")
    -- Ombros de pedra com musgo, braços de tronco, punhos enormes
    both(p, "E", "body", V(1.2, 3.3, 0.15), V(0.62, 0.55, 0.6), "stone")
    both(p, "E", "body", V(1.2, 3.75, 0.12), V(0.5, 0.17, 0.48), "moss")
    both(p, "L", "body", { V(1.4, 3.1, 0.25), V(1.55, 2.3, 0.55), V(1.55, 1.6, 0.8) }, { 0.36, 0.3, 0.32 }, "bark", 8)
    both(p, "E", "body", V(1.55, 1.25, 0.9), V(0.55, 0.5, 0.55), "stone")
    claws(p, "body", 1.55, 1.05, 1.35, 0.2, 0.18)
    both(p, "L", "body", { V(1.3, 3.0, 0.75), V(1.15, 2.2, 0.8), V(1.25, 1.6, 0.6) }, { 0.08, 0.07, 0.04 }, "root", 5)
    for index, side in ipairs({ 1, -1 }) do
        local leg = index == 1 and "legsA" or "legsB"
        table.insert(p, L(leg, { V(0.55 * side, 1.65, -0.1), V(0.62 * side, 0.9, 0.0), V(0.62 * side, 0.3, 0.05) }, { 0.45, 0.4, 0.42 }, "bark", 8))
        table.insert(p, E(leg, V(0.62 * side, 0.2, 0.2), V(0.5, 0.22, 0.62), "stone"))
        table.insert(p, L(leg, { V(1.0 * side, 1.3, 0.25), V(0.95 * side, 0.8, 0.4), V(1.05 * side, 0.35, 0.5) }, { 0.08, 0.06, 0.04 }, "root", 5))
    end
    Meshes.urso = { parts = p, hop = 0.12, sway = 0.05, stride = 0.32, lift = 0.28, stepRate = 0.7, glowEyes = true,
        pivots = { jaw = V(0, 3.35, 0.6) }, jawOpen = 0.12, jawGrowl = 0.45 }
end

-- MONSTROS DA FLORESTA (dono, 2026-12-18: o jogo virou "Dirija por Tudo e Capture Monstros").
-- Ferozes de desenho animado (dono: "não parecem monstros furiosos... capricha mais").
-- Os ids continuam os dos animais antigos (coelho = Espinhoto, esquilo = Cogumelo Tóxico, coruja = Corujão Sombrio,
-- javali = Rochamusgo, veado = Javacacto, raposa = Raposa-Lume, lobo = Lobo Cristal, urso = Titã da Floresta) para não
-- quebrar os saves (álbum salvo por id). "parts" = desenho antigo de reserva (sem EditableMesh).
AnimalsConfig.Animals = {
    coelho = {
        name = "Espinhoto", biome = "floresta", rarity = "comum", income = 1, walkSpeed = 5,
        radius = 0.75, height = 1.7, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(46, 110, 44), second = Color3.fromRGB(30, 72, 30), accent = Color3.fromRGB(110, 160, 60), thorn = Color3.fromRGB(120, 190, 70), brow = Color3.fromRGB(20, 44, 20), eyeglow = Color3.fromRGB(255, 40, 30), nose = Color3.fromRGB(30, 72, 30), tooth = Color3.fromRGB(250, 248, 238), claw = Color3.fromRGB(240, 236, 222), mouth = Color3.fromRGB(70, 14, 24) },
        mesh = Meshes.coelho,
        parts = {
            { "Ball", V(1.2, 1.0, 1.4), V(0, 0.6, 0), "main" },
            { "Ball", V(0.85, 0.8, 0.85), V(0, 1.25, 0.6), "main" },
            { "Block", V(0.2, 0.8, 0.3), V(-0.2, 1.9, 0.5), "main", V(0, 0, 10) },
            { "Block", V(0.2, 0.8, 0.3), V(0.2, 1.9, 0.5), "main", V(0, 0, -10) },
            { "Ball", V(0.5, 0.5, 0.5), V(0, 0.75, -0.75), "accent" },
            { "Block", V(0.3, 0.2, 0.6), V(-0.32, 0.1, 0.35), "second" },
            { "Block", V(0.3, 0.2, 0.6), V(0.32, 0.1, 0.35), "second" },
            { "Ball", V(0.16, 0.16, 0.16), V(-0.24, 1.35, 0.98), "eye" },
            { "Ball", V(0.16, 0.16, 0.16), V(0.24, 1.35, 0.98), "eye" },
            { "Ball", V(0.16, 0.14, 0.14), V(0, 1.18, 1.02), "nose" },
        },
    },
    esquilo = {
        name = "Cogumelo Tóxico", biome = "floresta", rarity = "comum", income = 1.2, walkSpeed = 6,
        radius = 0.8, height = 2.1, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(118, 40, 160), second = Color3.fromRGB(70, 22, 96), accent = Color3.fromRGB(196, 206, 186), stem = Color3.fromRGB(196, 206, 186), gill = Color3.fromRGB(64, 26, 84), foot = Color3.fromRGB(96, 80, 110), brow = Color3.fromRGB(50, 16, 70), eyeglow = Color3.fromRGB(150, 255, 60), glow = Color3.fromRGB(130, 255, 60), nose = Color3.fromRGB(70, 22, 96), tooth = Color3.fromRGB(250, 248, 238), claw = Color3.fromRGB(240, 236, 222), mouth = Color3.fromRGB(70, 14, 24) },
        mesh = Meshes.esquilo,
        parts = {
            { "Ball", V(0.8, 0.9, 1.0), V(0, 0.5, 0), "main" },
            { "Ball", V(0.55, 0.6, 0.3), V(0, 0.48, 0.38), "accent" },
            { "Ball", V(0.65, 0.62, 0.65), V(0, 1.05, 0.38), "main" },
            { "Block", V(0.14, 0.3, 0.15), V(-0.18, 1.42, 0.32), "second" },
            { "Block", V(0.14, 0.3, 0.15), V(0.18, 1.42, 0.32), "second" },
            { "Ball", V(0.5, 0.9, 0.55), V(0, 0.7, -0.62), "second" },
            { "Ball", V(0.6, 0.85, 0.65), V(0, 1.4, -0.58), "second" },
            { "Ball", V(0.13, 0.13, 0.13), V(-0.16, 1.12, 0.68), "eye" },
            { "Ball", V(0.13, 0.13, 0.13), V(0.16, 1.12, 0.68), "eye" },
            { "Ball", V(0.12, 0.1, 0.1), V(0, 1.0, 0.72), "nose" },
        },
    },
    coruja = {
        name = "Corujão Sombrio", biome = "floresta", rarity = "incomum", income = 1, walkSpeed = 4,
        radius = 0.9, height = 2.8, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(64, 36, 112), second = Color3.fromRGB(34, 18, 62), accent = Color3.fromRGB(124, 86, 182), wing = Color3.fromRGB(46, 24, 88), beak = Color3.fromRGB(240, 168, 48), brow = Color3.fromRGB(22, 10, 40), eyeglow = Color3.fromRGB(255, 225, 40), glow = Color3.fromRGB(255, 200, 50), nose = Color3.fromRGB(240, 168, 48), tooth = Color3.fromRGB(250, 248, 238), claw = Color3.fromRGB(240, 236, 222), mouth = Color3.fromRGB(70, 14, 24) },
        mesh = Meshes.coruja,
        parts = {
            { "Ball", V(1.1, 1.3, 1.0), V(0, 0.7, 0), "main" },
            { "Ball", V(0.8, 0.9, 0.4), V(0, 0.62, 0.36), "accent" },
            { "Ball", V(1.0, 0.85, 0.9), V(0, 1.5, 0.05), "main" },
            { "Wedge", V(0.2, 0.4, 0.3), V(-0.32, 2.0, 0.05), "second" },
            { "Wedge", V(0.2, 0.4, 0.3), V(0.32, 2.0, 0.05), "second" },
            { "Cylinder", V(0.08, 0.42, 0.42), V(-0.22, 1.56, 0.47), "accent", V(0, 90, 0) },
            { "Cylinder", V(0.08, 0.42, 0.42), V(0.22, 1.56, 0.47), "accent", V(0, 90, 0) },
            { "Ball", V(0.18, 0.18, 0.18), V(-0.22, 1.56, 0.53), "eye" },
            { "Ball", V(0.18, 0.18, 0.18), V(0.22, 1.56, 0.53), "eye" },
            { "Wedge", V(0.15, 0.22, 0.15), V(0, 1.38, 0.52), "nose", V(180, 0, 0) },
            { "Block", V(0.2, 0.9, 0.7), V(-0.58, 0.78, -0.05), "second" },
            { "Block", V(0.2, 0.9, 0.7), V(0.58, 0.78, -0.05), "second" },
        },
    },
    javali = {
        name = "Rochamusgo", biome = "floresta", rarity = "incomum", income = 1.25, walkSpeed = 5,
        radius = 1.1, height = 2.3, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(124, 118, 108), second = Color3.fromRGB(92, 88, 82), moss = Color3.fromRGB(56, 104, 42), brow = Color3.fromRGB(50, 48, 44), eyeglow = Color3.fromRGB(110, 255, 70), glow = Color3.fromRGB(110, 255, 70), accent = Color3.fromRGB(56, 104, 42), nose = Color3.fromRGB(50, 48, 44), tooth = Color3.fromRGB(250, 248, 238), claw = Color3.fromRGB(240, 236, 222), mouth = Color3.fromRGB(70, 14, 24) },
        mesh = Meshes.javali,
        parts = {
            { "Block", V(1.3, 1.2, 2.0), V(0, 1.2, 0), "main" },
            { "Block", V(1.0, 0.9, 0.9), V(0, 1.25, 1.3), "main" },
            { "Cylinder", V(0.3, 0.55, 0.55), V(0, 1.1, 1.86), "nose", V(0, 90, 0) },
            { "Block", V(0.12, 0.38, 0.12), V(-0.32, 1.0, 1.75), "accent", V(-20, 0, 0) },
            { "Block", V(0.12, 0.38, 0.12), V(0.32, 1.0, 1.75), "accent", V(-20, 0, 0) },
            { "Block", V(0.22, 0.32, 0.15), V(-0.36, 1.82, 1.12), "second" },
            { "Block", V(0.22, 0.32, 0.15), V(0.36, 1.82, 1.12), "second" },
            { "Block", V(1.0, 0.6, 0.3), V(0, 0.3, 0.7), "second" },
            { "Block", V(1.0, 0.6, 0.3), V(0, 0.3, -0.7), "second" },
            { "Block", V(0.3, 0.35, 1.6), V(0, 1.9, 0), "second" },
            { "Ball", V(0.16, 0.16, 0.16), V(-0.3, 1.45, 1.76), "eye" },
            { "Ball", V(0.16, 0.16, 0.16), V(0.3, 1.45, 1.76), "eye" },
        },
    },
    veado = {
        name = "Javacacto", biome = "floresta", rarity = "raro", income = 1, walkSpeed = 6,
        radius = 1.25, height = 2.6, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(62, 134, 84), second = Color3.fromRGB(40, 96, 60), accent = Color3.fromRGB(108, 160, 96), snout = Color3.fromRGB(164, 84, 84), hoof = Color3.fromRGB(40, 40, 36), brow = Color3.fromRGB(18, 46, 28), eyeglow = Color3.fromRGB(255, 36, 24), glow = Color3.fromRGB(255, 92, 20), nose = Color3.fromRGB(164, 84, 84), tooth = Color3.fromRGB(250, 248, 238), claw = Color3.fromRGB(240, 236, 222), mouth = Color3.fromRGB(70, 14, 24) },
        mesh = Meshes.veado,
        parts = {
            { "Block", V(1.4, 1.3, 2.8), V(0, 2.4, 0), "main" },
            { "Block", V(0.75, 1.4, 0.8), V(0, 3.3, 1.35), "main", V(-15, 0, 0) },
            { "Block", V(0.7, 0.55, 0.6), V(0, 3.75, 2.0), "second" },
            { "Block", V(0.35, 1.8, 0.35), V(-0.45, 0.9, 1.0), "second" },
            { "Block", V(0.35, 1.8, 0.35), V(0.45, 0.9, 1.0), "second" },
            { "Block", V(0.35, 1.8, 0.35), V(-0.45, 0.9, -1.0), "second" },
            { "Block", V(0.35, 1.8, 0.35), V(0.45, 0.9, -1.0), "second" },
            { "Block", V(0.15, 1.0, 0.15), V(-0.3, 4.5, 1.2), "nose", V(0, 0, 25) },
            { "Block", V(0.15, 1.0, 0.15), V(0.3, 4.5, 1.2), "nose", V(0, 0, -25) },
            { "Block", V(0.3, 0.45, 0.2), V(0, 2.75, -1.45), "accent" },
            { "Ball", V(0.18, 0.18, 0.18), V(-0.36, 3.95, 1.6), "eye" },
            { "Ball", V(0.18, 0.18, 0.18), V(0.36, 3.95, 1.6), "eye" },
        },
    },
    raposa = {
        name = "Raposa-Lume", biome = "floresta", rarity = "raro", income = 1.2, walkSpeed = 6,
        radius = 1.0, height = 2.5, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(54, 74, 162), second = Color3.fromRGB(26, 30, 68), accent = Color3.fromRGB(196, 200, 236), brow = Color3.fromRGB(10, 12, 30), eyeglow = Color3.fromRGB(255, 176, 30), glow = Color3.fromRGB(176, 255, 70), nose = Color3.fromRGB(12, 12, 20), tooth = Color3.fromRGB(250, 248, 238), claw = Color3.fromRGB(240, 236, 222), mouth = Color3.fromRGB(70, 14, 24) },
        mesh = Meshes.raposa,
        parts = {
            { "Block", V(0.9, 0.8, 1.8), V(0, 1.2, 0), "main" },
            { "Block", V(0.85, 0.75, 0.75), V(0, 1.7, 1.1), "main" },
            { "Block", V(0.45, 0.38, 0.55), V(0, 1.52, 1.68), "accent" },
            { "Ball", V(0.16, 0.16, 0.16), V(0, 1.62, 1.96), "nose" },
            { "Wedge", V(0.25, 0.45, 0.18), V(-0.26, 2.28, 1.0), "main" },
            { "Wedge", V(0.25, 0.45, 0.18), V(0.26, 2.28, 1.0), "main" },
            { "Block", V(0.75, 0.85, 0.25), V(0, 0.42, 0.6), "second" },
            { "Block", V(0.75, 0.85, 0.25), V(0, 0.42, -0.6), "second" },
            { "Block", V(0.45, 0.45, 1.2), V(0, 1.4, -1.3), "main", V(25, 0, 0) },
            { "Ball", V(0.55, 0.55, 0.55), V(0, 1.7, -1.92), "accent" },
            { "Ball", V(0.15, 0.15, 0.15), V(-0.24, 1.86, 1.48), "eye" },
            { "Ball", V(0.15, 0.15, 0.15), V(0.24, 1.86, 1.48), "eye" },
        },
    },
    lobo = {
        name = "Lobo Cristal", biome = "floresta", rarity = "epico", income = 1, walkSpeed = 7,
        radius = 1.3, height = 3.4, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(84, 100, 136), second = Color3.fromRGB(48, 58, 82), accent = Color3.fromRGB(170, 186, 206), brow = Color3.fromRGB(20, 24, 36), eyeglow = Color3.fromRGB(80, 255, 200), glow = Color3.fromRGB(70, 255, 130), nose = Color3.fromRGB(16, 18, 24), tooth = Color3.fromRGB(250, 248, 238), claw = Color3.fromRGB(240, 236, 222), mouth = Color3.fromRGB(70, 14, 24) },
        mesh = Meshes.lobo,
        parts = {
            { "Block", V(1.1, 1.0, 2.2), V(0, 1.6, 0), "main" },
            { "Block", V(0.95, 0.9, 0.9), V(0, 2.2, 1.35), "main" },
            { "Block", V(0.48, 0.42, 0.62), V(0, 2.0, 1.98), "accent" },
            { "Ball", V(0.2, 0.18, 0.18), V(0, 2.12, 2.3), "nose" },
            { "Wedge", V(0.26, 0.5, 0.2), V(-0.3, 2.88, 1.2), "second" },
            { "Wedge", V(0.26, 0.5, 0.2), V(0.3, 2.88, 1.2), "second" },
            { "Block", V(0.9, 1.1, 0.3), V(0, 0.55, 0.75), "second" },
            { "Block", V(0.9, 1.1, 0.3), V(0, 0.55, -0.75), "second" },
            { "Block", V(0.36, 0.36, 1.3), V(0, 1.75, -1.55), "main", V(30, 0, 0) },
            { "Block", V(1.15, 0.5, 0.5), V(0, 1.95, 0.85), "accent" },
            { "Ball", V(0.17, 0.17, 0.17), V(-0.28, 2.4, 1.81), "eye" },
            { "Ball", V(0.17, 0.17, 0.17), V(0.28, 2.4, 1.81), "eye" },
        },
    },
    urso = {
        name = "Titã da Floresta", biome = "floresta", rarity = "lendario", income = 1, walkSpeed = 5,
        radius = 1.8, height = 5.3, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(156, 144, 124), stone = Color3.fromRGB(128, 118, 102), bark = Color3.fromRGB(112, 76, 44), moss = Color3.fromRGB(84, 158, 64), root = Color3.fromRGB(92, 60, 34), brow = Color3.fromRGB(84, 76, 66), eyeglow = Color3.fromRGB(255, 110, 20), glow = Color3.fromRGB(255, 112, 20), accent = Color3.fromRGB(156, 144, 124), second = Color3.fromRGB(112, 76, 44), nose = Color3.fromRGB(30, 26, 22), tooth = Color3.fromRGB(250, 248, 238), claw = Color3.fromRGB(240, 236, 222), mouth = Color3.fromRGB(70, 14, 24) },
        mesh = Meshes.urso,
        parts = {
            { "Ball", V(2.4, 2.2, 3.0), V(0, 1.9, 0), "main" },
            { "Ball", V(1.6, 1.5, 1.5), V(0, 2.9, 1.6), "main" },
            { "Ball", V(0.8, 0.6, 0.7), V(0, 2.65, 2.3), "accent" },
            { "Ball", V(0.32, 0.26, 0.26), V(0, 2.82, 2.64), "nose" },
            { "Ball", V(0.55, 0.55, 0.4), V(-0.58, 3.6, 1.5), "main" },
            { "Ball", V(0.55, 0.55, 0.4), V(0.58, 3.6, 1.5), "main" },
            { "Block", V(1.8, 1.0, 0.7), V(0, 0.5, 0.9), "second" },
            { "Block", V(1.8, 1.0, 0.7), V(0, 0.5, -0.9), "second" },
            { "Ball", V(0.45, 0.45, 0.45), V(0, 2.1, -1.5), "second" },
            { "Ball", V(0.22, 0.22, 0.22), V(-0.38, 3.15, 2.22), "eye" },
            { "Ball", V(0.22, 0.22, 0.22), V(0.38, 3.15, 2.22), "eye" },
        },
    },
}

-- Ids em ordem (álbum e sorteios estáveis)
AnimalsConfig.Order = { "coelho", "esquilo", "coruja", "javali", "veado", "raposa", "lobo", "urso" }

-- ==================== FUNÇÕES ====================

local rarityById, variantById, sizeById = {}, {}, {}
for index, rarity in ipairs(AnimalsConfig.Rarities) do
    rarity.index = index
    rarityById[rarity.id] = rarity
end
for index, variant in ipairs(AnimalsConfig.Variants) do
    variant.index = index
    variantById[variant.id] = variant
end
for index, size in ipairs(AnimalsConfig.Sizes) do
    size.index = index
    sizeById[size.id] = size
end
for id, animal in pairs(AnimalsConfig.Animals) do
    animal.id = id
end

function AnimalsConfig.GetRarity(id)
    return rarityById[id]
end

function AnimalsConfig.GetVariant(id)
    return variantById[id]
end

function AnimalsConfig.GetSize(id)
    return sizeById[id] or sizeById.normal
end

-- Sorte numa distância da viagem
function AnimalsConfig.LuckAt(distance)
    local luck = AnimalsConfig.Luck
    return math.min(luck.base + math.max(distance, 0) * luck.perStud, luck.max)
end

-- Chances (0 a 1) de uma lista com weight/luckPower para uma sorte. Devolve { [id] = chance }
local function chances(list, luck)
    local weights, total = {}, 0
    for _, entry in ipairs(list) do
        local weight = entry.weight * luck ^ entry.luckPower
        weights[entry.id] = weight
        total += weight
    end
    for id, weight in pairs(weights) do
        weights[id] = weight / total
    end
    return weights
end

-- Chances visíveis (álbum/HUD): raridade, variante e tamanho com a sorte dada
function AnimalsConfig.RarityChances(luck)
    return chances(AnimalsConfig.Rarities, luck)
end

function AnimalsConfig.VariantChances(luck)
    return chances(AnimalsConfig.Variants, luck)
end

function AnimalsConfig.SizeChances(luck)
    return chances(AnimalsConfig.Sizes, luck)
end

local function roll(list, luck, rng)
    local odds = chances(list, luck)
    local pick = rng:NextNumber()
    for _, entry in ipairs(list) do
        pick -= odds[entry.id]
        if pick <= 0 then return entry end
    end
    return list[#list]
end

-- Bichos de um bioma com uma raridade
local function animalsOf(biomeId, rarityId)
    local options = {}
    for _, id in ipairs(AnimalsConfig.Order) do
        local animal = AnimalsConfig.Animals[id]
        if animal.biome == biomeId and animal.rarity == rarityId then
            table.insert(options, id)
        end
    end
    return options
end

-- Sorteia bicho, variante e tamanho num bioma com a sorte dada. Só o servidor chama.
-- Raridade primeiro; se o bioma não tiver bicho dessa raridade, desce até achar.
-- Devolve animalId, variantId, sizeId (ou nil)
function AnimalsConfig.Roll(biomeId, luck, rng, forceRarity)
    local rarity = forceRarity and rarityById[forceRarity] or roll(AnimalsConfig.Rarities, luck, rng)
    for index = rarity.index, 1, -1 do
        local options = animalsOf(biomeId, AnimalsConfig.Rarities[index].id)
        if #options > 0 then
            local variant = roll(AnimalsConfig.Variants, luck, rng)
            local size = roll(AnimalsConfig.Sizes, luck, rng)
            return options[rng:NextInteger(1, #options)], variant.id, size.id
        end
    end
    return nil, nil, nil
end

-- Chance "1 em N" de sair exatamente este bicho, nesta variante e neste tamanho, com a sorte dada
-- (o que a tela de captura mostra). Arredondada para inteiro, no mínimo 1.
function AnimalsConfig.OneIn(biomeId, animalId, variantId, sizeId, luck)
    local animal = AnimalsConfig.Animals[animalId]
    if not animal then return 1 end
    local options = animalsOf(biomeId, animal.rarity)
    local chance = AnimalsConfig.RarityChances(luck)[animal.rarity] / math.max(#options, 1)
        * (AnimalsConfig.VariantChances(luck)[variantId] or 1)
        * (AnimalsConfig.SizeChances(luck)[sizeId] or 1)
    return math.max(1, math.floor(1 / chance + 0.5))
end

-- Bolhas para prender e velocidade de fuga (o bicho pode sobrescrever a da raridade)
function AnimalsConfig.Bubbles(animalId)
    local animal = AnimalsConfig.Animals[animalId]
    return animal.bubbles or rarityById[animal.rarity].bubbles
end

function AnimalsConfig.FleeSpeed(animalId)
    local animal = AnimalsConfig.Animals[animalId]
    return animal.fleeSpeed or rarityById[animal.rarity].fleeSpeed
end

-- Renda por segundo de um bicho capturado (uma unidade):
-- espécie × raridade × variante × tamanho
function AnimalsConfig.IncomeOf(animalId, variantId, sizeId)
    local animal = AnimalsConfig.Animals[animalId]
    local variant = variantById[variantId]
    if not animal or not variant then return 0 end
    return animal.income * rarityById[animal.rarity].incomeMultiplier * variant.incomeMultiplier
        * AnimalsConfig.GetSize(sizeId).incomeMultiplier
end

-- Chave de um bicho no álbum salvo (variante + tamanho): "dourado|grande"
function AnimalsConfig.ItemKey(variantId, sizeId)
    return variantId .. "|" .. (sizeId or "normal")
end

function AnimalsConfig.SplitKey(key)
    local variantId, sizeId = string.match(key, "^([^|]+)|?(.*)$")
    return variantId, (sizeId ~= "" and sizeId) or "normal"
end

-- Renda total do álbum salvo: album[animalId].items["variante|tamanho"] = quantidade.
-- Repetidos do mesmo bicho, variante e tamanho somam duplicateFactor cada.
-- (Álbuns antigos só com .variants contam como tamanho Normal.)
function AnimalsConfig.TotalIncome(album)
    local total = 0
    for animalId, entry in pairs(album or {}) do
        local items = entry.items
        if not items then
            items = {}
            for variantId, count in pairs(entry.variants or {}) do
                items[AnimalsConfig.ItemKey(variantId, "normal")] = count
            end
        end
        for key, count in pairs(items) do
            if count > 0 then
                local variantId, sizeId = AnimalsConfig.SplitKey(key)
                total += AnimalsConfig.IncomeOf(animalId, variantId, sizeId) * (1 + AnimalsConfig.Income.duplicateFactor * (count - 1))
            end
        end
    end
    return total
end

return AnimalsConfig
