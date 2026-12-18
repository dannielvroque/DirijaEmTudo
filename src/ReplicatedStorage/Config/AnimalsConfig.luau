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

    Peças do modelo (no máximo 12 por bicho, sem colisão; quem desenha é o cliente, AnimalView):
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
        reflectance = 0.25, sparkle = true },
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

AnimalsConfig.Animals = {
    coelho = {
        name = "Coelho", biome = "floresta", rarity = "comum", income = 1, walkSpeed = 5,
        radius = 0.8, height = 2.0,
        colors = { main = Color3.fromRGB(236, 230, 220), second = Color3.fromRGB(200, 188, 176), accent = Color3.fromRGB(255, 255, 255), nose = Color3.fromRGB(255, 140, 170) },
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
        radius = 0.7, height = 1.8,
        colors = { main = Color3.fromRGB(196, 108, 50), second = Color3.fromRGB(160, 84, 38), accent = Color3.fromRGB(246, 226, 190), nose = Color3.fromRGB(60, 40, 30) },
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
        radius = 0.8, height = 2.2,
        colors = { main = Color3.fromRGB(140, 100, 60), second = Color3.fromRGB(105, 72, 44), accent = Color3.fromRGB(242, 232, 204), nose = Color3.fromRGB(255, 160, 40) },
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
        radius = 1.1, height = 2.2,
        colors = { main = Color3.fromRGB(96, 70, 50), second = Color3.fromRGB(62, 46, 34), accent = Color3.fromRGB(245, 238, 215), nose = Color3.fromRGB(190, 122, 110) },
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
        radius = 1.4, height = 4.8,
        colors = { main = Color3.fromRGB(178, 122, 72), second = Color3.fromRGB(128, 84, 50), accent = Color3.fromRGB(242, 232, 212), nose = Color3.fromRGB(226, 206, 170) },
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
        radius = 1.0, height = 2.4,
        colors = { main = Color3.fromRGB(238, 120, 40), second = Color3.fromRGB(64, 42, 32), accent = Color3.fromRGB(255, 250, 244), nose = Color3.fromRGB(40, 30, 24) },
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
        radius = 1.2, height = 3.2,
        colors = { main = Color3.fromRGB(130, 136, 148), second = Color3.fromRGB(88, 94, 106), accent = Color3.fromRGB(214, 216, 222), nose = Color3.fromRGB(30, 30, 34) },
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
        radius = 1.7, height = 4.0,
        colors = { main = Color3.fromRGB(122, 76, 42), second = Color3.fromRGB(86, 52, 28), accent = Color3.fromRGB(204, 164, 112), nose = Color3.fromRGB(30, 22, 18) },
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
