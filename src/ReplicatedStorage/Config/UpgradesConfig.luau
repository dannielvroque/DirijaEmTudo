--[[
    UpgradesConfig.luau
    Melhorias do veículo na garagem (referência: docs/referencias-visuais/10-...png).
    Cada uma tem níveis com custo crescente, muda um stat e aparece no jipe (CarFactory).

    COMO AJUSTAR:
    - Preço: baseCost (nível 2) e costGrowth (multiplica a cada nível). Equilíbrio de 2026-12-18:
      o mais barato (~$100) sai em 2–3 min com o primeiro bicho Comum ($1/s); conta no GDD
    - Reequilíbrio (dono, 2026-12-18: "comprei tudo e sobrou muito dinheiro"): costGrowth 1,45 → 2,3
      (10 níveis) e 1,75 → 3,2 (5 níveis). Jipe inteiro no máximo: ~$61 mil → ~$1,3 milhão. O começo
      não muda (baseCost igual); o meio e o fim viram horas de caça, não minutos
    - Força: perLevel (quanto o stat cresce por nível, em relação ao base)
    - Upgrade novo: entrada nova aqui + o efeito no RunManager e o visual no CarFactory
]]

local UpgradesConfig = {}

-- Ordem na garagem
UpgradesConfig.Order = { "motor", "pneus", "suspensao", "tanque", "blindagem", "turbo", "guincho", "iluminacao" }

UpgradesConfig.Upgrades = {
    motor = {
        name = "Motor",
        description = "Aumenta a velocidade máxima e a aceleração.",
        stat = "speed",
        perLevel = 0.12,
        maxLevel = 10,
        baseCost = 120,
        costGrowth = 2.3,
        color = Color3.fromRGB(235, 64, 64),
    },
    pneus = {
        name = "Pneus",
        description = "Mais tração: passa pela lama sem atolar. Pneus maiores e com cravos.",
        stat = "grip",
        perLevel = 0.15,
        maxLevel = 10,
        baseCost = 120,
        costGrowth = 2.3,
        color = Color3.fromRGB(45, 150, 245),
    },
    suspensao = {
        name = "Suspensão",
        description = "Mais altura e estabilidade: passa por pedras sem capotar.",
        stat = "suspension",
        perLevel = 0.15,
        maxLevel = 10,
        baseCost = 150,
        costGrowth = 2.3,
        color = Color3.fromRGB(150, 80, 230),
    },
    tanque = {
        name = "Tanque",
        description = "Mais combustível para ir mais longe.",
        stat = "fuel",
        -- 0,25 → 0,15 com os galões (2026-12-18): o galão enche 30% do tanque, então o Tanque
        -- conta duas vezes; no nível 10 o tanque tem 106 s (antes 146 s). Conta no GDD
        perLevel = 0.15,
        maxLevel = 10,
        baseCost = 100,
        costGrowth = 2.3,
        color = Color3.fromRGB(60, 200, 80),
    },
    blindagem = {
        name = "Blindagem",
        description = "Mais resistência a batidas em pedras e troncos.",
        stat = "armor",
        perLevel = 0.2,
        maxLevel = 10,
        baseCost = 180,
        costGrowth = 2.3,
        color = Color3.fromRGB(80, 160, 255),
    },
    turbo = {
        name = "Turbo",
        description = "Arrancada temporária (Shift ou botão). Cada nível dura mais e empurra mais.",
        stat = "turbo",
        perLevel = 0.12,
        maxLevel = 10,
        baseCost = 250,
        costGrowth = 2.3,
        color = Color3.fromRGB(255, 140, 30),
    },
    guincho = {
        name = "Guincho",
        description = "Desatola e desvira o carro (G ou botão). Um uso por nível em cada viagem.",
        stat = "winch",
        perLevel = 1,
        maxLevel = 5,
        baseCost = 300,
        costGrowth = 3.2,
        color = Color3.fromRGB(230, 50, 50),
    },
    iluminacao = {
        name = "Iluminação",
        description = "Barra de luzes e faróis extras: melhor visibilidade à noite e em cavernas.",
        stat = "lights",
        perLevel = 1,
        maxLevel = 5,
        baseCost = 200,
        costGrowth = 3.2,
        color = Color3.fromRGB(255, 210, 40),
    },
}

-- Evolução do jipe pelo progresso total dos upgrades (0 a 1)
UpgradesConfig.Stages = {
    { name = "Básico", minProgress = 0 },
    { name = "Exploração", minProgress = 0.08 },
    { name = "Off-Road", minProgress = 0.25 },
    { name = "Expedição", minProgress = 0.5 },
    { name = "Máximo", minProgress = 0.85 },
}

-- Turbo: arrancada
UpgradesConfig.Turbo = {
    boost = 1.5,           -- multiplica o motor no nível 1 (cresce com perLevel)
    duration = 1.5,        -- segundos no nível 1
    durationPerLevel = 0.25,
    cooldown = 8,
}

return UpgradesConfig
