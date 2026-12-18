--[[
    TripConfig.luau (ReplicatedStorage/Config)
    Regras da viagem inspiradas na mecânica do "Subida de Colina" (aprovadas pelo dono em 2026-12-18):
    galões de combustível, manobras com combo e bandeiras de recorde. Visual e nomes nossos.

    Onde ficam os galões e as rampas de cada bioma: BiomesConfig.Biomes[...].fuelCans / .stunts
    (posições). Aqui ficam os valores (quanto enche, quanto paga, limites).

    COMO AJUSTAR:
    - Galão enche mais/menos: Fuel.refill (fração do tanque cheio; o upgrade Tanque aumenta os dois)
    - Manobra paga mais/menos: Stunts.pay (base em $ + segundos da renda dos bichos)
    - Combo: Stunts.combo (janela em segundos, passo e teto do multiplicador)
    - Ar mais "flutuante": Stunts.air.liftFraction (0 = gravidade normal; 0,7 = 30% da gravidade no ar)
    Conta de equilíbrio no docs/GDD.md (entrada "galões, manobras e bandeiras").
]]

local TripConfig = {}

-- ==================== GALÕES ====================
TripConfig.Fuel = {
    refill = 0.3,          -- cada galão enche 30% do tanque cheio (sem passar do máximo)
    pickupRadius = 6.5,    -- studs do centro do chassi ao galão (o servidor confere)
    drawAhead = 420,       -- o cliente desenha só os galões até esta distância à frente
    drawBehind = 40,       -- e um pouquinho atrás (o que passou e não pegou)
}

-- ==================== MANOBRAS ====================
TripConfig.Stunts = {
    air = {
        minSeconds = 0.35,     -- menos que isso não conta (lombadas comuns e quiques)
        maxSeconds = 4,        -- teto do tempo pago (cair de um paredão não vira fortuna)
        voidSeconds = 7,       -- no ar mais do que isso = suspeito (voo): nada é pago
        maxRise = 22,          -- subir mais que isto acima do ponto de saída = suspeito: nada é pago
        liftFraction = 0.9,    -- no ar, força para cima = 90% do peso: com a gravidade do Roblox (196) um pulo
                               -- de rampa a 17 studs/s duraria ~0,1 s; assim dura ~0,5 s (nível 1) a ~1,2 s (máximo)
        liftDelay = 0.08,      -- s com as 4 rodas fora do chão antes de flutuar (quique não flutua)
        launchSpeed = 3,       -- studs/s subindo com 2+ rodas no ar = saindo de rampa: já flutua
        spinRate = 8.5,        -- rad/s do giro no ar segurando ré (mortal para trás) ou virar (pião de lado)
        spinHold = 0.25,       -- s segurando no ar antes de começar a girar (corrigir a direção não capota)
        spinTorque = 400000,   -- força máxima do giro e do nivelamento no ar (o jipe com rodas pesa ~100)
        levelGain = 5,         -- no ar, sem tocar em nada, o jipe se nivela (rad/s por rad de inclinação)
        levelRate = 4,         -- rad/s máximos desse nivelamento
        groundProbe = 0.7,     -- studs abaixo da roda que ainda contam como "no chão"
    },
    flip = {
        tolerance = math.rad(60), -- giro completo = 360° menos isto (300°)
        maxCount = 3,             -- no máximo 3 giros pagos por pulo
    },
    landing = {
        minUp = 0.85,          -- "pouso perfeito": teto do jipe apontando para cima (cos ~32°)
        minAir = 0.6,          -- só depois de um pulo de verdade
    },
    -- Pagamento: base em $ + segundos da renda $/s dos bichos (fica pequeno no começo e no fim)
    pay = {
        airPerSecond = { base = 4, incomeSeconds = 0.5 },  -- por segundo no ar
        flip = { base = 10, incomeSeconds = 3 },           -- por giro completo
        landing = { base = 2, incomeSeconds = 1 },         -- pouso perfeito
    },
    combo = {
        window = 5,            -- s sem manobra e o combo acaba (dá para emendar rampa da estrada e do campo)
        step = 0.5,            -- cada manobra seguida soma 0,5 no multiplicador (x1, x1,5, x2...)
        maxMultiplier = 3,
    },
    minInterval = 0.8,         -- s entre pousos pagos (limite por segundo)
    blockAfterWarp = 2.5,      -- s sem manobra depois de guincho ou "teleporte"
}

-- ==================== BANDEIRAS DE RECORDE ====================
TripConfig.Flags = {
    maxOthers = 6,             -- bandeiras de outros jogadores do servidor
    nameDistance = 160,        -- o nome aparece até esta distância da câmera
    minRecord = 20,            -- recorde menor que isso não ganha bandeira
}

return TripConfig
