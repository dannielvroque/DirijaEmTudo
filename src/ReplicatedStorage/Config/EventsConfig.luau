--[[
    EventsConfig.lua
    Sistema de eventos temporários do "Dirija em Tudo"

    COMO CRIAR UM EVENTO:
    1. Adicione uma entrada na tabela Events
    2. Defina startDate, endDate e os efeitos
    3. O jogo ativa/desativa automaticamente por data

    TIPOS DE EVENTO:
    - bonus_coins: multiplica o dinheiro (o campo interno continua "coins")
    - exclusive_biome: bioma temporário
    - exclusive_part: peça exclusiva do evento
    - discount: desconto na loja
    - challenge: desafio com recompensa
]]

local EventsConfig = {}

EventsConfig.Events = {
    --[[
    -- EXEMPLO: Evento de Natal
    natal_2025 = {
        active = true,
        name = "Natal na Neve",
        description = "Dinheiro 2x + Bioma Polo Norte exclusivo!",
        icon = "rbxassetid://ICON_NATAL",
        bannerColor = Color3.fromRGB(220, 20, 60),

        startDate = { year = 2025, month = 12, day = 20 },
        endDate = { year = 2026, month = 1, day = 5 },

        effects = {
            { type = "bonus_coins", multiplier = 2 },
            { type = "exclusive_biome", biomeId = "polo_norte" },
            { type = "exclusive_part", partId = "gorro_noel", category = "Specials" },
            { type = "discount", percent = 30, appliesTo = "DevProducts" },
        },

        -- Bioma temporário do evento
        tempBiome = {
            id = "polo_norte",
            name = "Polo Norte",
            phase = 1,
            description = "Neve eterna com presentes escondidos!",
            terrain = {
                friction = 0.1,
                gravity = 196.2,
                baseColor = Color3.fromRGB(240, 248, 255),
                material = Enum.Material.Glacier,
            },
            generation = {
                segmentLength = 50,
                width = 35,
                maxSlope = 15,
                obstacleFrequency = 0.2,
                collectibleFrequency = 0.8, -- muitos presentes!
            },
            obstacles = {
                { type = "presente", chance = 0.4, reward = true },
                { type = "boneco_neve", chance = 0.3, bounce = true },
                { type = "trenó", chance = 0.2, speed_boost = true },
            },
            rewards = { coinsPerStud = 0.3 },
        },
    },

    -- EXEMPLO: Evento de Verão
    verao_2026 = {
        active = false,
        name = "Verão Radical",
        description = "Bioma Praia + Peça Prancha de Surf!",
        icon = "rbxassetid://ICON_VERAO",
        bannerColor = Color3.fromRGB(255, 165, 0),

        startDate = { year = 2026, month = 1, day = 15 },
        endDate = { year = 2026, month = 2, day = 28 },

        effects = {
            { type = "exclusive_biome", biomeId = "praia" },
            { type = "exclusive_part", partId = "prancha_surf", category = "Specials" },
            { type = "challenge", goal = "3000_studs_praia", reward = "prancha_dourada" },
        },
    },
    ]]
}

-- Função helper para verificar se um evento está ativo
function EventsConfig.GetActiveEvents()
    local active = {}
    local now = os.time()

    for id, event in pairs(EventsConfig.Events) do
        if event.active then
            local startTime = os.time({
                year = event.startDate.year,
                month = event.startDate.month,
                day = event.startDate.day,
                hour = 0
            })
            local endTime = os.time({
                year = event.endDate.year,
                month = event.endDate.month,
                day = event.endDate.day,
                hour = 23, min = 59
            })

            if now >= startTime and now <= endTime then
                table.insert(active, {id = id, data = event})
            end
        end
    end

    return active
end

return EventsConfig
