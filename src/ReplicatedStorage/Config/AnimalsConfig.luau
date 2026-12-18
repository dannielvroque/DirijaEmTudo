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

-- Olhos grandes (fofos): branco, pupila e brilhinho, nos dois lados. r = raio do olho
local function eyes(list, x, y, z, r, group)
    group = group or "eyes"
    both(list, "E", group, V(x, y, z), V(r, r * 1.12, r * 0.6), "white")
    both(list, "E", group, V(x * 0.97, y - r * 0.08, z + r * 0.42), V(r * 0.58, r * 0.68, r * 0.32), "eye")
    both(list, "E", group, V(x * 0.97 + r * 0.18, y + r * 0.28, z + r * 0.62), V(r * 0.2, r * 0.2, r * 0.1), "white")
end

-- Ponto na superfície de cima de uma elipsoide (para pôr pintas, flores e espinhos em cima)
local function onTop(center, radii, x, z, sink)
    local k = 1 - (x / radii.X) ^ 2 - (z / radii.Z) ^ 2
    return V(center.X + x, center.Y + radii.Y * math.sqrt(math.max(k, 0)) - (sink or 0), center.Z + z)
end

do -- Brotinho (Comum): bolinha de folha com dois brotos na cabeça e um botão que brilha
    local p = {
        E("body", V(0, 0.62, 0), V(0.62, 0.58, 0.58), "main"),
        E("body", V(0, 0.5, 0.24), V(0.42, 0.38, 0.38), "accent"),
        E("body", V(0, 0.4, 0.555), V(0.08, 0.03, 0.03), "eye"),
        L("ears", { V(0, 1.08, 0), V(0, 1.3, 0) }, { 0.045, 0.035 }, "second", 5),
        E("glow", V(0, 1.34, 0), V(0.09, 0.09, 0.09), "glow"),
    }
    eyes(p, 0.2, 0.78, 0.44, 0.16)
    both(p, "E", "body", V(0.37, 0.54, 0.42), V(0.11, 0.07, 0.05), "cheek")
    both(p, "E", "body", V(0.25, 0.06, 0.12), V(0.14, 0.07, 0.18), "second")
    both(p, "E", "body", V(0.58, 0.45, 0.1), V(0.09, 0.16, 0.1), "main", V(0, 0, 25))
    both(p, "E", "ears", V(0.24, 1.38, 0), V(0.13, 0.38, 0.22), "leaf", V(0, 0, -40))
    Meshes.coelho = { parts = p, hop = 1, pivots = { ears = V(0, 1.1, 0) } }
end

do -- Cogumelito (Comum): cogumelo saltitante, chapéu vermelho com pintas que brilham
    local cap, capR = V(0, 1.18, 0), V(0.72, 0.42, 0.72)
    local p = {
        L("body", { V(0, 0.12, 0), V(0, 0.6, 0), V(0, 1.05, 0) }, { 0.36, 0.4, 0.34 }, "stem", 10),
        E("body", V(0, 0.5, 0.375), V(0.07, 0.035, 0.03), "eye"),
        E("body", cap, capR, "main"),
        E("body", V(0, 1.04, 0), V(0.64, 0.12, 0.64), "gill"),
    }
    eyes(p, 0.14, 0.72, 0.33, 0.13)
    both(p, "E", "body", V(0.25, 0.56, 0.3), V(0.08, 0.05, 0.04), "cheek")
    both(p, "E", "body", V(0.18, 0.07, 0.08), V(0.13, 0.07, 0.17), "foot")
    both(p, "E", "body", V(0.37, 0.5, 0.05), V(0.07, 0.14, 0.07), "stem", V(0, 0, 30))
    for _, spot in ipairs({ { 0.35, 0.25, 0.13 }, { -0.3, 0.35, 0.11 }, { 0, -0.4, 0.13 }, { -0.42, -0.18, 0.1 }, { 0.08, 0.02, 0.1 }, { 0.42, -0.25, 0.09 } }) do
        table.insert(p, E("glow", onTop(cap, capR, spot[1], spot[2], 0.02), V(spot[3], 0.05, spot[3]), "glow"))
    end
    Meshes.esquilo = { parts = p, hop = 1 }
end

do -- Corujão Sombrio (Incomum): coruja roxa que flutua, olhos amarelos que brilham, joia no peito
    local p = {
        E("body", V(0, 0.95, 0), V(0.55, 0.75, 0.5), "main"),
        E("body", V(0, 0.82, 0.2), V(0.4, 0.55, 0.35), "accent"),
        E("body", V(0, 1.65, 0.02), V(0.55, 0.45, 0.48), "main"),
        L("body", { V(0, 1.55, 0.47), V(0, 1.42, 0.56) }, { V2(0.07, 0.06), 0 }, "beak", 6),
        E("body", V(0, 0.3, -0.42), V(0.25, 0.1, 0.25), "wing", V(30, 0, 0)),
        E("glow", V(0, 1.0, 0.53), V(0.1, 0.12, 0.05), "glow"),
    }
    both(p, "E", "body", V(0.21, 1.66, 0.33), V(0.24, 0.26, 0.13), "second")
    both(p, "E", "eyes", V(0.21, 1.67, 0.42), V(0.14, 0.14, 0.06), "eyeglow")
    both(p, "E", "eyes", V(0.21, 1.67, 0.465), V(0.06, 0.09, 0.03), "eye")
    both(p, "L", "body", { V(0.32, 1.95, 0.05), V(0.45, 2.3, -0.05) }, { V2(0.11, 0.07), 0 }, "second", 6)
    both(p, "E", "body", V(0.16, 0.08, 0.18), V(0.12, 0.07, 0.15), "beak")
    both(p, "E", { "wingL", "wingR" }, V(0.52, 1.0, -0.05), V(0.16, 0.6, 0.4), "wing", V(0, 0, 10))
    Meshes.coruja = { parts = p, hop = 0, float = 0.25, floatRate = 2.4, glowEyes = true,
        pivots = { wingL = V(0.48, 1.45, -0.05), wingR = V(-0.48, 1.45, -0.05) } }
end

do -- Musgão (Incomum): bloco de musgo com olhos, pernas de pedra e flores que brilham
    local top, topR = V(0, 1.72, 0), V(0.82, 0.3, 0.72)
    local p = {
        B("body", V(0, 1.05, 0), V(1.5, 1.3, 1.3), "main"),
        E("body", top, topR, "moss"),
        B("body", V(0, 0.42, 0), V(1.38, 0.3, 1.22), "stone"),
        B("body", V(0, 0.8, 0.655), V(0.42, 0.08, 0.02), "eye"),
        B("body", V(0.5, 1.45, 0.66), V(0.18, 0.32, 0.04), "moss"),
        B("body", V(-0.48, 1.5, 0.66), V(0.14, 0.24, 0.04), "moss"),
        B("body", V(0.76, 1.4, 0.2), V(0.04, 0.4, 0.2), "moss"),
    }
    eyes(p, 0.33, 1.18, 0.62, 0.21)
    both(p, "B", "body", V(0.86, 0.9, 0.1), V(0.28, 0.55, 0.32), "main", V(0, 0, 12))
    for _, flower in ipairs({ { 0.35, 0.2, 0.1 }, { -0.32, -0.25, 0.09 }, { 0.05, -0.1, 0.08 }, { -0.45, 0.3, 0.07 } }) do
        table.insert(p, E("glow", onTop(top, topR, flower[1], flower[2], -0.04), V(flower[3], flower[3], flower[3]), "glow"))
    end
    for index, side in ipairs({ 1, -1 }) do
        local front, back = index == 1 and "legsA" or "legsB", index == 1 and "legsB" or "legsA"
        table.insert(p, B(front, V(0.45 * side, 0.2, 0.35), V(0.42, 0.4, 0.42), "stone"))
        table.insert(p, B(back, V(0.45 * side, 0.2, -0.35), V(0.42, 0.4, 0.42), "stone"))
    end
    Meshes.javali = { parts = p, hop = 0.3, sway = 0.1, stride = 0.16, lift = 0.12 }
end

do -- Javacacto (Raro): javali de casca de cacto, espinhos e flor que brilham
    local p = {
        E("body", V(0, 1.15, -0.1), V(0.7, 0.68, 1.05), "main"),
        E("body", V(0, 1.3, 0.45), V(0.72, 0.75, 0.7), "main"),
        E("body", V(0, 0.92, 0.1), V(0.55, 0.4, 0.8), "accent"),
        L("body", { V(0, 1.35, 0.95), V(0, 1.15, 1.5), V(0, 0.98, 1.9) }, { V2(0.5, 0.52), V2(0.38, 0.4), V2(0.24, 0.24) }, "main"),
        E("body", V(0, 0.97, 1.95), V(0.2, 0.17, 0.08), "snout"),
        L("tail", { V(0, 1.4, -1.1), V(0, 1.2, -1.35), V(0, 1.3, -1.5) }, { 0.06, 0.05, 0.04 }, "main", 5),
        E("tailGlow", V(0, 1.34, -1.54), V(0.09, 0.09, 0.09), "glow2"),
        E("glow", V(0, 2.08, 0.9), V(0.11, 0.08, 0.11), "glow2"),
    }
    eyes(p, 0.24, 1.45, 1.4, 0.15)
    both(p, "E", "body", V(0.07, 0.99, 2.02), V(0.03, 0.04, 0.02), "eye")
    both(p, "L", "body", { V(0.18, 0.95, 1.8), V(0.27, 1.2, 1.95) }, { 0.05, 0 }, "tusk", 5)
    both(p, "L", "body", { V(0.3, 1.75, 1.15), V(0.42, 2.0, 1.05) }, { V2(0.12, 0.05), 0 }, "main", 6)
    -- Espinhos nas costas (fileira do meio e dos lados)
    for _, spine in ipairs({ { 0, 1.98, 0.75 }, { 0, 2.02, 0.4 }, { 0, 1.9, 0.05 }, { 0, 1.8, -0.3 }, { 0, 1.66, -0.62 } }) do
        local base = V(spine[1], spine[2], spine[3])
        table.insert(p, L("glow", { base, base + V(0, 0.38, -0.12) }, { 0.08, 0 }, "glow", 5))
    end
    for _, spine in ipairs({ { 0.42, 1.75, 0.45 }, { 0.45, 1.6, -0.05 }, { 0.4, 1.45, -0.5 } }) do
        both(p, "L", "glow", { V(spine[1], spine[2], spine[3]), V(spine[1] + 0.22, spine[2] + 0.28, spine[3] - 0.1) }, { 0.07, 0 }, "glow", 5)
    end
    for index, side in ipairs({ 1, -1 }) do
        local front, back = index == 1 and "legsA" or "legsB", index == 1 and "legsB" or "legsA"
        table.insert(p, L(front, { V(0.38 * side, 0.9, 0.6), V(0.38 * side, 0.12, 0.65) }, { 0.2, 0.15 }, "main", 7))
        table.insert(p, E(front, V(0.38 * side, 0.08, 0.7), V(0.16, 0.08, 0.18), "hoof"))
        table.insert(p, L(back, { V(0.38 * side, 0.9, -0.65), V(0.38 * side, 0.12, -0.7) }, { 0.22, 0.15 }, "main", 7))
        table.insert(p, E(back, V(0.38 * side, 0.08, -0.65), V(0.16, 0.08, 0.18), "hoof"))
    end
    Meshes.veado = { parts = p, hop = 0.25, stride = 0.22, lift = 0.12, pivots = { tail = V(0, 1.4, -1.1) }, tailAmp = 0.5, tailRate = 1.6 }
end

do -- Raposa-Lume (Rara): raposa azul com cauda cheia de vaga-lumes que brilham
    local p = {
        E("body", V(0, 1.2, -0.05), V(0.38, 0.4, 0.9), "main"),
        E("body", V(0, 1.08, 0.62), V(0.3, 0.38, 0.32), "accent"),
        E("body", V(0, 1.42, 0.72), V(0.34, 0.38, 0.38), "main"),
        E("body", V(0, 1.68, 1.04), V(0.34, 0.3, 0.31), "main"),
        E("body", V(0, 1.56, 1.18), V(0.3, 0.17, 0.22), "accent"),
        L("body", { V(0, 1.64, 1.2), V(0, 1.57, 1.52) }, { V2(0.17, 0.15), V2(0.07, 0.07) }, "main"),
        E("body", V(0, 1.58, 1.56), V(0.06, 0.05, 0.045), "nose"),
        L("tail", { V(0, 1.3, -0.85), V(0, 1.15, -1.3), V(0, 1.08, -1.8), V(0, 1.28, -2.2) }, { 0.12, 0.3, 0.32, 0.15 }, "tailc", 8),
        E("tailGlow", V(0, 1.36, -2.32), V(0.24, 0.24, 0.24), "glow"),
        E("tailGlow", V(0.36, 1.6, -1.95), V(0.11, 0.11, 0.11), "glow"),
        E("tailGlow", V(-0.38, 1.35, -1.75), V(0.1, 0.1, 0.1), "glow"),
        E("tailGlow", V(0.24, 1.7, -1.45), V(0.08, 0.08, 0.08), "glow"),
        E("tailGlow", V(-0.25, 1.75, -2.15), V(0.09, 0.09, 0.09), "glow"),
        E("tailGlow", V(0.05, 1.05, -2.55), V(0.08, 0.08, 0.08), "glow"),
    }
    eyes(p, 0.16, 1.78, 1.24, 0.11)
    both(p, "L", "body", { V(0.17, 1.88, 0.98), V(0.23, 2.2, 0.95), V(0.26, 2.42, 0.93) }, { V2(0.16, 0.07), V2(0.1, 0.05), 0 }, "main", 6)
    both(p, "L", "body", { V(0.18, 1.92, 1.0), V(0.23, 2.2, 0.985) }, { V2(0.09, 0.03), 0 }, "accent", 6)
    for index, side in ipairs({ 1, -1 }) do
        local front, back = index == 1 and "legsA" or "legsB", index == 1 and "legsB" or "legsA"
        table.insert(p, L(front, { V(0.18 * side, 1.0, 0.6), V(0.18 * side, 0.5, 0.64), V(0.18 * side, 0.06, 0.66) }, { 0.11, 0.08, 0.075 }, "second", 6))
        table.insert(p, L(back, { V(0.2 * side, 1.05, -0.62), V(0.2 * side, 0.55, -0.78), V(0.2 * side, 0.06, -0.66) }, { 0.16, 0.09, 0.075 }, "second", 6))
    end
    Meshes.raposa = { parts = p, hop = 0.25, stride = 0.28, lift = 0.14, pivots = { tail = V(0, 1.3, -0.85) }, tailAmp = 0.3 }
end

do -- Lobo Cristal (Épico): lobo azul-ardósia com cristais verdes que brilham nas costas
    local p = {
        E("body", V(0, 1.75, -0.1), V(0.5, 0.56, 1.12), "main"),
        E("body", V(0, 1.5, 0), V(0.36, 0.3, 0.84), "accent"),
        E("body", V(0, 1.95, 0.74), V(0.54, 0.64, 0.56), "main"),
        E("body", V(0, 1.66, 0.96), V(0.3, 0.42, 0.3), "accent"),
        E("body", V(0, 2.36, 1.24), V(0.39, 0.36, 0.38), "main"),
        L("body", { V(0, 2.32, 1.42), V(0, 2.24, 1.86) }, { V2(0.24, 0.21), V2(0.14, 0.12) }, "main"),
        E("body", V(0, 2.14, 1.64), V(0.16, 0.1, 0.24), "accent"),
        E("body", V(0, 2.25, 1.91), V(0.09, 0.07, 0.06), "nose"),
        L("tail", { V(0, 1.95, -1.15), V(0, 1.55, -1.55), V(0, 1.05, -1.72) }, { 0.12, 0.22, 0.12 }, "main", 8),
        L("tailGlow", { V(0, 1.0, -1.74), V(0, 0.7, -1.85) }, { 0.1, 0 }, "glow", 4),
    }
    eyes(p, 0.19, 2.46, 1.47, 0.12)
    both(p, "L", "body", { V(0.2, 2.62, 1.15), V(0.27, 3.05, 1.12) }, { V2(0.16, 0.07), 0 }, "second", 6)
    -- Cristais: fileira nas costas e um em cada ombro
    table.insert(p, L("glow", { V(0, 2.62, 1.32), V(0, 2.98, 1.42) }, { 0.1, 0 }, "glow", 4))
    for _, crystal in ipairs({ { 0, 2.42, 0.6, 0.8, 0.19 }, { 0, 2.26, 0.15, 0.7, 0.17 }, { 0, 2.18, -0.3, 0.6, 0.15 }, { 0, 2.08, -0.7, 0.48, 0.12 } }) do
        local base = V(crystal[1], crystal[2], crystal[3])
        table.insert(p, L("glow", { base, base + V(0, crystal[4], -0.1) }, { crystal[5], 0 }, "glow", 4))
    end
    both(p, "L", "glow", { V(0.38, 2.3, 0.75), V(0.72, 2.75, 0.7) }, { 0.14, 0 }, "glow", 4)
    both(p, "L", "glow", { V(0.32, 2.05, 0.05), V(0.6, 2.45, 0) }, { 0.12, 0 }, "glow", 4)
    for index, side in ipairs({ 1, -1 }) do
        local front, back = index == 1 and "legsA" or "legsB", index == 1 and "legsB" or "legsA"
        table.insert(p, L(front, { V(0.25 * side, 1.45, 0.75), V(0.25 * side, 0.7, 0.8), V(0.25 * side, 0.08, 0.8) }, { 0.16, 0.11, 0.09 }, "main", 6))
        table.insert(p, E(front, V(0.25 * side, 0.07, 0.86), V(0.11, 0.07, 0.14), "accent"))
        table.insert(p, L(back, { V(0.27 * side, 1.6, -0.85), V(0.27 * side, 0.85, -1.15), V(0.27 * side, 0.08, -0.95) }, { 0.23, 0.12, 0.09 }, "main", 6))
        table.insert(p, E(back, V(0.27 * side, 0.07, -0.9), V(0.11, 0.07, 0.14), "accent"))
    end
    Meshes.lobo = { parts = p, hop = 0.2, stride = 0.38, lift = 0.18, pivots = { tail = V(0, 1.95, -1.15) }, tailAmp = 0.22, tailRate = 0.8 }
end

do -- Golem Ancião (Lendário): golem de pedra e raízes, musgo nos ombros, olhos e runas que brilham
    local p = {
        B("body", V(0, 2.5, 0), V(2.2, 1.8, 1.4), "main"),
        B("body", V(0, 3.75, 0.25), V(1.1, 0.85, 0.95), "main"),
        E("body", V(0, 4.2, 0.2), V(0.62, 0.18, 0.55), "moss"),
        B("body", V(0, 3.48, 0.725), V(0.45, 0.07, 0.02), "eye"),
        -- Runas: losango no peito e rachaduras tortas (nada de símbolo de verdade)
        B("glow", V(0, 2.65, 0.71), V(0.36, 0.36, 0.02), "glow", V(0, 0, 45)),
        B("glow", V(-0.5, 2.25, 0.71), V(0.42, 0.07, 0.02), "glow", V(0, 0, 32)),
        B("glow", V(-0.78, 2.0, 0.71), V(0.24, 0.07, 0.02), "glow", V(0, 0, -20)),
        B("glow", V(0.55, 2.2, 0.71), V(0.07, 0.4, 0.02), "glow", V(0, 0, -25)),
        B("glow", V(0.66, 1.92, 0.71), V(0.2, 0.06, 0.02), "glow", V(0, 0, 15)),
    }
    both(p, "E", "eyes", V(0.25, 3.82, 0.73), V(0.14, 0.11, 0.04), "eyeglow")
    both(p, "E", "body", V(1.15, 3.1, 0), V(0.58, 0.5, 0.58), "stone")
    both(p, "E", "body", V(1.15, 3.52, 0), V(0.46, 0.15, 0.46), "moss")
    both(p, "B", "body", V(1.32, 2.2, 0.1), V(0.6, 1.6, 0.65), "main", V(0, 0, 5))
    both(p, "B", "body", V(1.38, 1.22, 0.15), V(0.78, 0.62, 0.78), "stone")
    both(p, "L", "body", { V(0.9, 3.25, 0.72), V(1.0, 2.6, 0.74), V(0.82, 2.0, 0.72), V(0.95, 1.7, 0.6) }, { 0.08, 0.07, 0.06, 0.04 }, "root", 5)
    both(p, "L", "body", { V(1.62, 2.9, 0.2), V(1.66, 2.2, 0.44), V(1.6, 1.6, 0.3) }, { 0.07, 0.06, 0.04 }, "root", 5)
    for index, side in ipairs({ 1, -1 }) do
        local leg = index == 1 and "legsA" or "legsB"
        table.insert(p, B(leg, V(0.55 * side, 0.85, 0), V(0.75, 1.5, 0.8), "stone"))
        table.insert(p, B(leg, V(0.55 * side, 0.16, 0.12), V(0.88, 0.32, 1.02), "main"))
        table.insert(p, L(leg, { V(0.93 * side, 1.45, 0.42), V(0.78 * side, 0.9, 0.42), V(0.93 * side, 0.4, 0.42) }, { 0.07, 0.06, 0.04 }, "root", 5))
    end
    Meshes.urso = { parts = p, hop = 0.12, sway = 0.06, stride = 0.3, lift = 0.25, stepRate = 0.7, glowEyes = true }
end

-- MONSTROS DA FLORESTA (dono, 2026-12-18: o jogo virou "Dirija por Tudo e Capture Monstros").
-- Os ids continuam os dos animais antigos (coelho = Brotinho, esquilo = Cogumelito, coruja = Corujão Sombrio,
-- javali = Musgão, veado = Javacacto, raposa = Raposa-Lume, lobo = Lobo Cristal, urso = Golem Ancião) para não
-- quebrar os saves (álbum salvo por id). "parts" = desenho antigo de reserva (sem EditableMesh).
AnimalsConfig.Animals = {
    coelho = {
        name = "Brotinho", biome = "floresta", rarity = "comum", income = 1, walkSpeed = 5,
        radius = 0.7, height = 1.5, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(120, 210, 90), second = Color3.fromRGB(70, 150, 60), accent = Color3.fromRGB(205, 240, 150), leaf = Color3.fromRGB(90, 195, 75), cheek = Color3.fromRGB(255, 140, 170), glow = Color3.fromRGB(230, 255, 120), nose = Color3.fromRGB(255, 140, 170) },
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
        name = "Cogumelito", biome = "floresta", rarity = "comum", income = 1.2, walkSpeed = 6,
        radius = 0.75, height = 1.65, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(232, 62, 62), second = Color3.fromRGB(190, 40, 40), accent = Color3.fromRGB(250, 225, 200), stem = Color3.fromRGB(246, 232, 204), gill = Color3.fromRGB(250, 214, 186), foot = Color3.fromRGB(200, 150, 110), cheek = Color3.fromRGB(255, 150, 170), glow = Color3.fromRGB(215, 255, 255), nose = Color3.fromRGB(60, 40, 30) },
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
        radius = 0.8, height = 2.4, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(122, 72, 192), second = Color3.fromRGB(62, 36, 104), accent = Color3.fromRGB(196, 166, 245), wing = Color3.fromRGB(92, 52, 152), beak = Color3.fromRGB(255, 172, 44), eyeglow = Color3.fromRGB(255, 232, 60), glow = Color3.fromRGB(110, 255, 225), nose = Color3.fromRGB(255, 172, 44) },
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
        name = "Musgão", biome = "floresta", rarity = "incomum", income = 1.25, walkSpeed = 5,
        radius = 1.0, height = 2.15, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(84, 152, 72), second = Color3.fromRGB(60, 110, 55), moss = Color3.fromRGB(118, 200, 82), stone = Color3.fromRGB(128, 122, 112), glow = Color3.fromRGB(255, 120, 205), accent = Color3.fromRGB(118, 200, 82), nose = Color3.fromRGB(60, 60, 60) },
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
        radius = 1.2, height = 2.4, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(68, 160, 108), second = Color3.fromRGB(48, 120, 80), accent = Color3.fromRGB(150, 212, 140), snout = Color3.fromRGB(242, 140, 130), tusk = Color3.fromRGB(250, 242, 220), hoof = Color3.fromRGB(70, 90, 60), glow = Color3.fromRGB(255, 190, 60), glow2 = Color3.fromRGB(255, 110, 190), nose = Color3.fromRGB(242, 140, 130) },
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
        colors = { main = Color3.fromRGB(62, 84, 196), second = Color3.fromRGB(30, 34, 80), accent = Color3.fromRGB(236, 232, 255), tailc = Color3.fromRGB(112, 82, 205), glow = Color3.fromRGB(222, 255, 90), nose = Color3.fromRGB(28, 24, 40) },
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
        radius = 1.3, height = 3.1, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(82, 98, 126), second = Color3.fromRGB(50, 60, 82), accent = Color3.fromRGB(204, 218, 232), glow = Color3.fromRGB(70, 255, 110), nose = Color3.fromRGB(26, 28, 36) },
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
        name = "Golem Ancião", biome = "floresta", rarity = "lendario", income = 1, walkSpeed = 5,
        radius = 1.6, height = 4.3, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(134, 124, 112), stone = Color3.fromRGB(108, 100, 92), moss = Color3.fromRGB(96, 168, 72), root = Color3.fromRGB(112, 76, 46), eyeglow = Color3.fromRGB(255, 172, 40), glow = Color3.fromRGB(255, 172, 40), accent = Color3.fromRGB(150, 140, 128), nose = Color3.fromRGB(30, 26, 22) },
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
