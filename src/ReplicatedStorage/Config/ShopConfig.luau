--[[
    ShopConfig.lua
    Configuração da loja e monetização do "Dirija em Tudo"

    COMO GERENCIAR:
    - Mudar preço de Game Pass: altere "robuxPrice" aqui
    - Ativar promoção: adicione "discount = 0.5" (50% off)
    - O Roblox cobra 30% — precifique considerando isso

    NOTA: Game Pass IDs devem ser criados no Roblox Studio
    e os IDs reais substituídos nos campos "gamePassId"
]]

local ShopConfig = {}

-- ==================== GAME PASSES (compra única) ====================
ShopConfig.GamePasses = {
    speed_2x = {
        gamePassId = 0, -- SUBSTITUIR pelo ID real do Roblox
        name = "2x Velocidade",
        description = "Seu veículo anda 2x mais rápido em todos os biomas!",
        icon = "rbxassetid://ICON_SPEED",
        robuxPrice = 99,
        effect = {
            type = "speed_multiplier",
            value = 2,
        },
    },
    fuel_2x = {
        gamePassId = 0,
        name = "2x Combustível",
        description = "Seu tanque dura o dobro! Vá muito mais longe!",
        icon = "rbxassetid://ICON_FUEL",
        robuxPrice = 99,
        effect = {
            type = "fuel_multiplier",
            value = 2,
        },
    },
    coins_2x = {
        gamePassId = 0,
        name = "2x Dinheiro",
        description = "O dobro de dinheiro: renda dos monstros e prêmio da viagem! (não muda a sorte)",
        icon = "rbxassetid://ICON_COINS",
        robuxPrice = 149,
        effect = {
            type = "coins_multiplier",
            value = 2,
        },
    },
    vip = {
        gamePassId = 0,
        name = "VIP",
        description = "Peças VIP exclusivas + Badge VIP + Namecolor dourado!",
        icon = "rbxassetid://ICON_VIP",
        robuxPrice = 249,
        effect = {
            type = "vip_access",
            value = true,
        },
    },
    modo_noturno = {
        gamePassId = 0,
        name = "Modo Noturno",
        description = "Jogue todos os biomas com visual noturno!",
        icon = "rbxassetid://ICON_NIGHT",
        robuxPrice = 49,
        effect = {
            type = "night_mode",
            value = true,
        },
    },
    auto_collect = {
        gamePassId = 0,
        -- DESATIVADO (2026-12-18): as moedas da estrada saíram, o item perdeu o sentido. Não vender
        -- sorte no lugar dele; ideia futura: cercado maior (só espaço, sem mudar chances)
        disabled = true,
        name = "Auto-coletar Moedas",
        description = "Moedas no caminho são coletadas automaticamente!",
        icon = "rbxassetid://ICON_MAGNET",
        robuxPrice = 79,
        effect = {
            type = "auto_collect",
            value = true,
        },
    },
}

-- ==================== DEVELOPER PRODUCTS (compra repetível) ====================
ShopConfig.DevProducts = {
    coins_500 = {
        productId = 0, -- SUBSTITUIR pelo ID real
        name = "+$500",
        description = "$500 na hora!",
        robuxPrice = 49,
        reward = { type = "coins", amount = 500 },
    },
    coins_2000 = {
        productId = 0,
        name = "+$2.000",
        description = "$2.000 + $200 de bônus!",
        robuxPrice = 149,
        reward = { type = "coins", amount = 2200 },
    },
    coins_5000 = {
        productId = 0,
        name = "+$5.000",
        description = "$5.000 + $1.000 de bônus!",
        robuxPrice = 299,
        reward = { type = "coins", amount = 6000 },
    },
    revive = {
        productId = 0,
        name = "Reviver",
        description = "Continue de onde parou nesta corrida!",
        robuxPrice = 29,
        reward = { type = "revive", amount = 1 },
    },
    caixa_rara = {
        productId = 0,
        name = "Caixa Rara",
        description = "1 peça aleatória de raridade Raro ou melhor!",
        robuxPrice = 99,
        reward = { type = "random_part", minRarity = "rare" },
    },
}

-- ==================== DAILY REWARDS ====================
ShopConfig.DailyRewards = {
    { day = 1, reward = { type = "coins", amount = 50 } },
    { day = 2, reward = { type = "coins", amount = 75 } },
    { day = 3, reward = { type = "coins", amount = 100 } },
    { day = 4, reward = { type = "coins", amount = 120 } },
    { day = 5, reward = { type = "coins", amount = 150 } },
    { day = 6, reward = { type = "coins", amount = 200 } },
    { day = 7, reward = { type = "coins", amount = 300 } },
    -- após dia 7, reinicia com bônus +50%
}

-- ==================== MISSÕES DIÁRIAS ====================
ShopConfig.DailyMissions = {
    templates = {
        { text = "Ande %d studs no %s", type = "distance", biome = true, amounts = {500, 1000, 2000} },
        { text = "Capture %d monstros com o Lançador de Bolhas", type = "animals", amounts = {2, 5, 10} },
        { text = "Monte um veículo com %d peças", type = "build", amounts = {5, 8, 12} },
        { text = "Atinja %d km/h", type = "speed", amounts = {50, 80, 120} },
        { text = "Sobreviva %d segundos no %s", type = "survive", biome = true, amounts = {30, 60, 120} },
    },
    dailyCount = 3, -- 3 missões por dia
    rewards = {
        easy = { type = "coins", amount = 100 },
        medium = { type = "coins", amount = 250 },
        hard = { type = "coins", amount = 500 },
    },
}

return ShopConfig
