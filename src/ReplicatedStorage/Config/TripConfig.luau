--[[
    TripConfig.luau (ReplicatedStorage/Config)
    Regras da viagem inspiradas na mecânica do "Subida de Colina" (aprovadas pelo dono em 2026-12-18):
    galões de combustível e bandeiras de recorde. Visual e nomes nossos. (As manobras com combo e as
    rampas foram feitas e rejeitadas pelo dono no mesmo dia: saíram.)

    Onde ficam os galões de cada bioma: BiomesConfig.Biomes[...].fuelCans (posições). Aqui ficam os
    valores (quanto enche, distância de coleta, desenho).

    COMO AJUSTAR:
    - Galão enche mais/menos: Fuel.refill (fração do tanque cheio; o upgrade Tanque aumenta os dois)
    Conta de equilíbrio no docs/GDD.md (entrada "galões e bandeiras de recorde").
]]

local TripConfig = {}

-- ==================== GALÕES ====================
TripConfig.Fuel = {
    refill = 0.3,          -- cada galão enche 30% do tanque cheio (sem passar do máximo)
    pickupRadius = 6.5,    -- studs do centro do chassi ao galão (o servidor confere)
    drawAhead = 420,       -- o cliente desenha só os galões até esta distância à frente
    drawBehind = 40,       -- e um pouquinho atrás (o que passou e não pegou)
    blockAfterWarp = 2.5,  -- s sem galão depois do guincho ou de um "teleporte"
}

-- ==================== BANDEIRAS DE RECORDE ====================
TripConfig.Flags = {
    maxOthers = 6,             -- bandeiras de outros jogadores do servidor
    nameDistance = 160,        -- o nome aparece até esta distância da câmera
    minRecord = 20,            -- recorde menor que isso não ganha bandeira
}

return TripConfig
