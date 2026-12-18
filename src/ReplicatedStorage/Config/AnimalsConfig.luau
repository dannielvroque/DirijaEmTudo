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
-- Forma dos dois lados (x e −x). groups = { lado +x, lado −x } quando cada lado vai para um grupo
local function both(list, kind, groups, a, b, c, d, e)
    for index, side in ipairs({ 1, -1 }) do
        local group = type(groups) == "table" and groups[index] or groups
        if kind == "E" then
            table.insert(list, E(group, V(a.X * side, a.Y, a.Z), b, c, d and V(d.X, d.Y * side, d.Z * side) or nil, e))
        else
            local points = {}
            for i, p in ipairs(a) do points[i] = V(p.X * side, p.Y, p.Z) end
            table.insert(list, L(group, points, b, c, d))
        end
    end
end

local Meshes = {}

do -- Coelho: corpo em gota com as ancas grandes, orelhas compridas, pompom branco
    local p = {
        E("body", V(0, 0.62, -0.12), V(0.5, 0.52, 0.7), "main", V(-8, 0, 0)),
        E("body", V(0, 0.62, 0.32), V(0.4, 0.46, 0.42), "main"),
        E("body", V(0, 0.44, 0.22), V(0.3, 0.3, 0.42), "accent"),
        E("body", V(0, 1.06, 0.62), V(0.3, 0.3, 0.38), "main", V(18, 0, 0)),
        E("body", V(0, 0.95, 0.88), V(0.19, 0.15, 0.15), "accent"),
        E("body", V(0, 1.02, 1.0), V(0.06, 0.05, 0.04), "nose"),
        E("tail", V(0, 0.68, -0.86), V(0.18, 0.18, 0.15), "accent"),
    }
    both(p, "E", "body", V(0.3, 0.48, -0.32), V(0.25, 0.38, 0.44), "main")
    both(p, "E", "body", V(0.3, 0.07, -0.14), V(0.12, 0.07, 0.34), "second")
    both(p, "L", "body", { V(0.17, 0.46, 0.5), V(0.19, 0.05, 0.6) }, { 0.09, 0.075 }, "main", 6)
    both(p, "E", "body", V(0.19, 0.05, 0.67), V(0.09, 0.055, 0.13), "second")
    both(p, "E", "body", V(0.22, 1.13, 0.8), V(0.07, 0.08, 0.07), "eye")
    both(p, "L", "ears", { V(0.1, 1.26, 0.5), V(0.15, 1.72, 0.42), V(0.16, 2.08, 0.36) }, { V2(0.11, 0.06), V2(0.14, 0.06), V2(0.07, 0.04) }, "main")
    both(p, "L", "ears", { V(0.1, 1.32, 0.535), V(0.15, 1.72, 0.465), V(0.16, 1.98, 0.42) }, { V2(0.06, 0.02), V2(0.08, 0.02), V2(0.03, 0.015) }, "inner")
    Meshes.coelho = { parts = p, hop = 1, pivots = { tail = V(0, 0.68, -0.75), ears = V(0, 1.28, 0.5) }, tailAmp = 0.35 }
end

do -- Esquilo: corpo agachado, cauda grande em S, tufo nas orelhas
    local p = {
        E("body", V(0, 0.52, -0.02), V(0.29, 0.33, 0.48), "main", V(-25, 0, 0)),
        E("body", V(0, 0.52, 0.17), V(0.2, 0.28, 0.3), "accent", V(-25, 0, 0)),
        E("body", V(0, 0.93, 0.42), V(0.23, 0.22, 0.27), "main"),
        E("body", V(0, 0.86, 0.65), V(0.13, 0.11, 0.12), "accent"),
        E("body", V(0, 0.9, 0.76), V(0.045, 0.04, 0.035), "nose"),
        L("tail", { V(0, 0.36, -0.42), V(0, 0.68, -0.78), V(0, 1.15, -0.82), V(0, 1.55, -0.62), V(0, 1.72, -0.34) },
            { 0.12, 0.24, 0.29, 0.26, 0.1 }, "second", 8),
    }
    both(p, "E", "body", V(0.19, 0.38, -0.2), V(0.16, 0.25, 0.3), "main")
    both(p, "E", "body", V(0.16, 0.99, 0.55), V(0.06, 0.065, 0.06), "eye")
    both(p, "L", "body", { V(0.12, 1.08, 0.37), V(0.14, 1.32, 0.33) }, { V2(0.08, 0.04), 0 }, "main", 6)
    both(p, "L", "legsA", { V(0.11, 0.42, 0.36), V(0.12, 0.16, 0.42), V(0.12, 0.05, 0.47) }, { 0.06, 0.045, 0.04 }, "main", 6)
    both(p, "E", "legsB", V(0.2, 0.05, -0.1), V(0.08, 0.05, 0.2), "main")
    Meshes.esquilo = { parts = p, hop = 0.8, stride = 0.12, lift = 0.1, pivots = { tail = V(0, 0.36, -0.42) },
        tailAmp = 0.2, tailAxis = "pitch", tailRate = 0.8 }
end

do -- Coruja: corpo em ovo, disco facial claro, olhos grandes, tufos, asas dobradas
    local p = {
        E("body", V(0, 0.85, 0), V(0.5, 0.75, 0.45), "main"),
        E("body", V(0, 0.76, 0.17), V(0.38, 0.55, 0.32), "belly"),
        E("body", V(0, 1.62, 0.02), V(0.5, 0.44, 0.44), "main"),
        E("body", V(0, 0.25, -0.38), V(0.24, 0.1, 0.26), "second", V(30, 0, 0)),
        L("body", { V(0, 1.6, 0.44), V(0, 1.45, 0.53) }, { V2(0.07, 0.06), 0 }, "nose", 6),
    }
    both(p, "E", "body", V(0.2, 1.64, 0.3), V(0.21, 0.24, 0.13), "accent")
    both(p, "E", "body", V(0.19, 1.66, 0.4), V(0.11, 0.11, 0.05), "iris")
    both(p, "E", "body", V(0.19, 1.66, 0.44), V(0.065, 0.065, 0.03), "eye")
    both(p, "L", "body", { V(0.3, 1.94, 0.05), V(0.38, 2.2, 0) }, { V2(0.1, 0.06), 0 }, "second", 6)
    both(p, "E", "body", V(0.15, 0.07, 0.17), V(0.12, 0.07, 0.15), "feet")
    both(p, "E", { "wingL", "wingR" }, V(0.45, 0.92, -0.05), V(0.16, 0.6, 0.38), "second", V(0, 0, 8))
    Meshes.coruja = { parts = p, hop = 0.6, pivots = { wingL = V(0.42, 1.4, -0.05), wingR = V(-0.42, 1.4, -0.05) } }
end

do -- Javali: ombros altos, crina escura, focinho em disco, presas, patas curtas
    local p = {
        E("body", V(0, 1.2, -0.1), V(0.62, 0.68, 1.1), "main"),
        E("body", V(0, 1.32, 0.5), V(0.68, 0.78, 0.7), "main"),
        L("body", { V(0, 1.98, 0.9), V(0, 2.02, 0.3), V(0, 1.8, -0.5) }, { V2(0.16, 0.18), V2(0.15, 0.17), V2(0.06, 0.06) }, "second"),
        L("body", { V(0, 1.45, 0.95), V(0, 1.2, 1.6), V(0, 0.98, 2.08) }, { V2(0.48, 0.52), V2(0.34, 0.4), V2(0.2, 0.22) }, "main"),
        E("body", V(0, 0.96, 2.13), V(0.17, 0.15, 0.08), "nose"),
        L("tail", { V(0, 1.5, -1.12), V(0, 1.25, -1.3), V(0, 0.98, -1.32) }, { 0.05, 0.04, 0.03 }, "second", 5),
        E("tail", V(0, 0.95, -1.33), V(0.06, 0.1, 0.06), "second"),
    }
    both(p, "L", "body", { V(0.17, 0.95, 1.95), V(0.23, 1.15, 2.07) }, { 0.045, 0 }, "accent", 5)
    both(p, "L", "body", { V(0.25, 1.75, 1.25), V(0.36, 2.05, 1.08) }, { V2(0.12, 0.05), 0 }, "second", 6)
    both(p, "E", "body", V(0.28, 1.45, 1.5), V(0.06, 0.06, 0.06), "eye")
    -- Patas: legsA = dianteira +x e traseira −x
    for index, side in ipairs({ 1, -1 }) do
        local front, back = index == 1 and "legsA" or "legsB", index == 1 and "legsB" or "legsA"
        table.insert(p, L(front, { V(0.36 * side, 0.95, 0.6), V(0.36 * side, 0.4, 0.66), V(0.36 * side, 0.08, 0.68) }, { 0.17, 0.11, 0.09 }, "second", 6))
        table.insert(p, L(back, { V(0.36 * side, 0.98, -0.75), V(0.36 * side, 0.45, -0.85), V(0.36 * side, 0.08, -0.8) }, { 0.2, 0.11, 0.09 }, "second", 6))
    end
    Meshes.javali = { parts = p, hop = 0.25, stride = 0.22, lift = 0.12, pivots = { tail = V(0, 1.5, -1.12) }, tailAmp = 0.5, tailRate = 1.6 }
end

do -- Veado: pernas finas com joelho, pescoço comprido, galhada, barriga e traseiro brancos
    local p = {
        E("body", V(0, 2.4, 0), V(0.58, 0.62, 1.28), "main"),
        E("body", V(0, 2.12, 0), V(0.44, 0.38, 0.98), "accent"),
        E("body", V(0, 2.5, -1.08), V(0.5, 0.55, 0.42), "main"),
        E("body", V(0, 2.52, -1.38), V(0.3, 0.36, 0.13), "accent"),
        E("body", V(0, 2.45, 0.92), V(0.5, 0.6, 0.5), "main"),
        L("body", { V(0, 2.6, 1.05), V(0, 3.3, 1.45), V(0, 3.75, 1.6) }, { V2(0.4, 0.45), V2(0.28, 0.32), V2(0.26, 0.29) }, "main"),
        E("body", V(0, 3.05, 1.6), V(0.17, 0.3, 0.12), "accent", V(-35, 0, 0)),
        L("body", { V(0, 3.86, 1.55), V(0, 3.76, 1.95), V(0, 3.6, 2.3) }, { V2(0.3, 0.32), V2(0.22, 0.24), V2(0.13, 0.14) }, "main"),
        E("body", V(0, 3.6, 2.38), V(0.08, 0.07, 0.06), "nose"),
        E("tail", V(0, 2.82, -1.45), V(0.13, 0.22, 0.08), "main", V(-15, 0, 0)),
        E("tail", V(0, 2.76, -1.5), V(0.09, 0.16, 0.05), "accent", V(-15, 0, 0)),
    }
    both(p, "E", "body", V(0.22, 3.9, 1.85), V(0.07, 0.08, 0.08), "eye")
    both(p, "L", "body", { V(0.22, 4.0, 1.5), V(0.48, 4.24, 1.4), V(0.56, 4.3, 1.36) }, { V2(0.14, 0.06), V2(0.15, 0.06), 0 }, "main", 6)
    both(p, "L", "body", { V(0.12, 4.08, 1.6), V(0.3, 4.5, 1.5), V(0.42, 4.85, 1.65), V(0.36, 5.0, 1.95) }, { 0.06, 0.05, 0.04, 0 }, "antler", 5)
    both(p, "L", "body", { V(0.31, 4.55, 1.51), V(0.24, 4.95, 1.42) }, { 0.035, 0 }, "antler", 5)
    both(p, "L", "body", { V(0.41, 4.8, 1.62), V(0.56, 5.08, 1.6) }, { 0.03, 0 }, "antler", 5)
    for index, side in ipairs({ 1, -1 }) do
        local front, back = index == 1 and "legsA" or "legsB", index == 1 and "legsB" or "legsA"
        table.insert(p, L(front, { V(0.3 * side, 2.15, 0.95), V(0.3 * side, 1.1, 1.0), V(0.3 * side, 0.12, 0.95) }, { 0.16, 0.1, 0.075 }, "main", 6))
        table.insert(p, E(front, V(0.3 * side, 0.08, 1.0), V(0.09, 0.08, 0.12), "hoof"))
        table.insert(p, L(back, { V(0.3 * side, 2.25, -1.0), V(0.3 * side, 1.3, -1.28), V(0.3 * side, 0.12, -1.05) }, { 0.2, 0.1, 0.075 }, "main", 6))
        table.insert(p, E(back, V(0.3 * side, 0.08, -1.0), V(0.09, 0.08, 0.12), "hoof"))
    end
    Meshes.veado = { parts = p, hop = 0.2, stride = 0.45, lift = 0.25, pivots = { tail = V(0, 2.95, -1.42) },
        tailAxis = "pitch", tailAmp = 0.5, tailRate = 0.7 }
end

do -- Raposa: focinho fino, orelhas grandes, peito e ponta da cauda brancos, patas escuras
    local p = {
        E("body", V(0, 1.2, -0.05), V(0.37, 0.38, 0.92), "main"),
        E("body", V(0, 1.08, 0.62), V(0.29, 0.37, 0.32), "accent"),
        E("body", V(0, 1.4, 0.72), V(0.33, 0.38, 0.38), "main"),
        E("body", V(0, 1.65, 1.04), V(0.31, 0.27, 0.29), "main"),
        E("body", V(0, 1.55, 1.16), V(0.29, 0.17, 0.22), "accent"),
        L("body", { V(0, 1.63, 1.18), V(0, 1.56, 1.56) }, { V2(0.17, 0.15), V2(0.06, 0.06) }, "main"),
        E("body", V(0, 1.5, 1.37), V(0.1, 0.06, 0.16), "accent"),
        E("body", V(0, 1.57, 1.6), V(0.05, 0.045, 0.04), "nose"),
        L("tail", { V(0, 1.3, -0.85), V(0, 1.05, -1.35), V(0, 0.78, -1.85), V(0, 0.62, -2.12) }, { 0.1, 0.26, 0.27, 0.12 }, "main", 8),
        E("tail", V(0, 0.6, -2.18), V(0.13, 0.12, 0.17), "accent"),
    }
    both(p, "E", "body", V(0.16, 1.74, 1.28), V(0.05, 0.05, 0.04), "eye")
    both(p, "L", "body", { V(0.17, 1.84, 0.98), V(0.22, 2.16, 0.95), V(0.25, 2.36, 0.93) }, { V2(0.15, 0.06), V2(0.09, 0.04), 0 }, "main", 6)
    both(p, "L", "body", { V(0.22, 2.17, 0.92), V(0.25, 2.37, 0.91) }, { V2(0.09, 0.04), 0 }, "second", 6)
    for index, side in ipairs({ 1, -1 }) do
        local front, back = index == 1 and "legsA" or "legsB", index == 1 and "legsB" or "legsA"
        table.insert(p, L(front, { V(0.18 * side, 1.0, 0.6), V(0.18 * side, 0.5, 0.64), V(0.18 * side, 0.06, 0.66) }, { 0.1, 0.07, 0.065 }, "second", 6))
        table.insert(p, L(back, { V(0.2 * side, 1.05, -0.62), V(0.2 * side, 0.55, -0.78), V(0.2 * side, 0.06, -0.66) }, { 0.15, 0.08, 0.065 }, "second", 6))
    end
    Meshes.raposa = { parts = p, hop = 0.25, stride = 0.28, lift = 0.14, pivots = { tail = V(0, 1.3, -0.85) }, tailAmp = 0.3 }
end

do -- Lobo: maior, pernas compridas, juba no peito, sela escura, cauda baixa e cheia
    local p = {
        E("body", V(0, 1.75, -0.1), V(0.47, 0.54, 1.12), "main"),
        E("body", V(0, 2.02, -0.22), V(0.42, 0.32, 0.86), "saddle"),
        E("body", V(0, 1.5, 0), V(0.35, 0.3, 0.84), "accent"),
        E("body", V(0, 1.95, 0.74), V(0.52, 0.62, 0.55), "main"),
        E("body", V(0, 1.66, 0.95), V(0.3, 0.42, 0.3), "accent"),
        E("body", V(0, 2.35, 1.24), V(0.37, 0.34, 0.37), "main"),
        L("body", { V(0, 2.32, 1.42), V(0, 2.24, 1.88) }, { V2(0.24, 0.21), V2(0.14, 0.12) }, "main"),
        E("body", V(0, 2.14, 1.66), V(0.16, 0.1, 0.24), "accent"),
        E("body", V(0, 2.25, 1.93), V(0.09, 0.07, 0.06), "nose"),
        L("tail", { V(0, 1.95, -1.15), V(0, 1.5, -1.55), V(0, 0.95, -1.72) }, { 0.12, 0.22, 0.12 }, "main", 8),
        E("tail", V(0, 0.9, -1.74), V(0.1, 0.12, 0.1), "second"),
    }
    both(p, "E", "body", V(0.19, 2.45, 1.5), V(0.055, 0.05, 0.045), "eye")
    both(p, "L", "body", { V(0.2, 2.6, 1.15), V(0.26, 3.05, 1.12) }, { V2(0.16, 0.07), 0 }, "second", 6)
    for index, side in ipairs({ 1, -1 }) do
        local front, back = index == 1 and "legsA" or "legsB", index == 1 and "legsB" or "legsA"
        table.insert(p, L(front, { V(0.24 * side, 1.45, 0.75), V(0.24 * side, 0.7, 0.8), V(0.24 * side, 0.08, 0.8) }, { 0.15, 0.1, 0.085 }, "main", 6))
        table.insert(p, E(front, V(0.24 * side, 0.07, 0.86), V(0.1, 0.07, 0.13), "accent"))
        table.insert(p, L(back, { V(0.26 * side, 1.6, -0.85), V(0.26 * side, 0.85, -1.15), V(0.26 * side, 0.08, -0.95) }, { 0.22, 0.11, 0.085 }, "main", 6))
        table.insert(p, E(back, V(0.26 * side, 0.07, -0.9), V(0.1, 0.07, 0.13), "accent"))
    end
    Meshes.lobo = { parts = p, hop = 0.2, stride = 0.38, lift = 0.18, pivots = { tail = V(0, 1.95, -1.15) }, tailAmp = 0.22, tailRate = 0.8 }
end

do -- Urso: corpanzil com corcova, focinho curto claro, orelhas redondas, patas grossas
    local p = {
        E("body", V(0, 2.0, -0.2), V(1.08, 1.0, 1.72), "main"),
        E("body", V(0, 1.55, 0), V(0.85, 0.5, 1.3), "belly"),
        E("body", V(0, 2.75, 0.62), V(0.9, 0.75, 0.8), "main"),
        E("body", V(0, 2.2, -1.28), V(0.95, 0.92, 0.8), "main"),
        E("body", V(0, 2.62, 1.52), V(0.68, 0.64, 0.7), "main"),
        E("body", V(0, 2.8, 1.92), V(0.58, 0.54, 0.54), "main"),
        L("body", { V(0, 2.66, 2.22), V(0, 2.52, 2.72) }, { V2(0.35, 0.31), V2(0.23, 0.19) }, "accent"),
        E("body", V(0, 2.57, 2.77), V(0.13, 0.1, 0.08), "nose"),
        E("body", V(0, 2.5, -2.05), V(0.17, 0.17, 0.14), "main"),
    }
    both(p, "E", "body", V(0.29, 3.0, 2.36), V(0.07, 0.07, 0.06), "eye")
    both(p, "E", "body", V(0.42, 3.33, 1.85), V(0.2, 0.2, 0.1), "main")
    both(p, "E", "body", V(0.42, 3.32, 1.91), V(0.12, 0.12, 0.06), "second")
    for index, side in ipairs({ 1, -1 }) do
        local front, back = index == 1 and "legsA" or "legsB", index == 1 and "legsB" or "legsA"
        table.insert(p, E(front, V(0.6 * side, 1.75, 1.0), V(0.42, 0.62, 0.5), "main", nil, 8))
        table.insert(p, L(front, { V(0.62 * side, 1.5, 1.05), V(0.64 * side, 0.75, 1.1), V(0.64 * side, 0.22, 1.12) }, { 0.38, 0.33, 0.3 }, "main", 8))
        table.insert(p, E(front, V(0.64 * side, 0.15, 1.25), V(0.34, 0.15, 0.42), "second"))
        table.insert(p, E(back, V(0.62 * side, 1.85, -1.3), V(0.45, 0.7, 0.6), "main", nil, 8))
        table.insert(p, L(back, { V(0.64 * side, 1.5, -1.35), V(0.64 * side, 0.8, -1.45), V(0.64 * side, 0.22, -1.3) }, { 0.4, 0.33, 0.3 }, "main", 8))
        table.insert(p, E(back, V(0.64 * side, 0.15, -1.2), V(0.34, 0.15, 0.42), "second"))
    end
    Meshes.urso = { parts = p, hop = 0.15, stride = 0.4, lift = 0.2, stepRate = 0.75 }
end

AnimalsConfig.Animals = {
    coelho = {
        name = "Coelho", biome = "floresta", rarity = "comum", income = 1, walkSpeed = 5,
        radius = 0.8, height = 2.1, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(168, 138, 108), second = Color3.fromRGB(132, 104, 80), accent = Color3.fromRGB(240, 234, 222), nose = Color3.fromRGB(215, 120, 140), inner = Color3.fromRGB(235, 170, 170) },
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
        name = "Esquilo", biome = "floresta", rarity = "comum", income = 1.2, walkSpeed = 6,
        radius = 0.7, height = 1.8, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(190, 98, 44), second = Color3.fromRGB(168, 82, 36), accent = Color3.fromRGB(244, 226, 192), nose = Color3.fromRGB(50, 34, 28) },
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
        name = "Coruja", biome = "floresta", rarity = "incomum", income = 1, walkSpeed = 4,
        radius = 0.7, height = 2.2, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(128, 92, 58), second = Color3.fromRGB(96, 66, 40), accent = Color3.fromRGB(236, 220, 188), belly = Color3.fromRGB(206, 174, 128), nose = Color3.fromRGB(70, 62, 52), iris = Color3.fromRGB(255, 170, 30), feet = Color3.fromRGB(214, 176, 96) },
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
        name = "Javali", biome = "floresta", rarity = "incomum", income = 1.25, walkSpeed = 5,
        radius = 1.2, height = 2.2, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(92, 72, 56), second = Color3.fromRGB(54, 42, 34), accent = Color3.fromRGB(245, 238, 215), nose = Color3.fromRGB(150, 112, 100) },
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
        name = "Veado", biome = "floresta", rarity = "raro", income = 1, walkSpeed = 6,
        radius = 1.5, height = 5.0, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(176, 120, 72), second = Color3.fromRGB(128, 84, 50), accent = Color3.fromRGB(244, 236, 220), nose = Color3.fromRGB(30, 26, 24), antler = Color3.fromRGB(220, 200, 165), hoof = Color3.fromRGB(48, 40, 34) },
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
        name = "Raposa", biome = "floresta", rarity = "raro", income = 1.2, walkSpeed = 6,
        radius = 1.0, height = 2.4, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(232, 114, 36), second = Color3.fromRGB(48, 32, 26), accent = Color3.fromRGB(255, 250, 244), nose = Color3.fromRGB(30, 22, 20) },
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
        name = "Lobo", biome = "floresta", rarity = "epico", income = 1, walkSpeed = 7,
        radius = 1.3, height = 3.0, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(132, 134, 140), second = Color3.fromRGB(78, 78, 86), saddle = Color3.fromRGB(104, 104, 112), accent = Color3.fromRGB(220, 214, 204), nose = Color3.fromRGB(28, 28, 32) },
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
        name = "Urso", biome = "floresta", rarity = "lendario", income = 1, walkSpeed = 5,
        radius = 1.8, height = 3.5, -- alvo da bolha (medido na malha)
        colors = { main = Color3.fromRGB(116, 74, 42), second = Color3.fromRGB(80, 50, 28), belly = Color3.fromRGB(100, 63, 36), accent = Color3.fromRGB(184, 140, 96), nose = Color3.fromRGB(28, 22, 18) },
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
