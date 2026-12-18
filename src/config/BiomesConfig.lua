--[[
    BiomesConfig.lua
    Configuração de todos os biomas do jogo "Dirija em Tudo"

    COMO USAR:
    - Para adicionar um bioma novo: copie um bloco e altere os valores
    - Para ajustar dificuldade: mude friction, gravity, obstacleFrequency
    - Para eventos temporários: adicione event = true e eventEnd = "2025-01-15"

    IMPORTANTE: Toda mudança aqui reflete no jogo sem mexer em código!
]]

local BiomesConfig = {}

BiomesConfig.Phases = {
    { name = "Terra", color = Color3.fromRGB(76, 175, 80), order = 1 },
    { name = "Extremo", color = Color3.fromRGB(255, 112, 67), order = 2 },
    { name = "Profundo", color = Color3.fromRGB(66, 165, 245), order = 3 },
    { name = "Espaco", color = Color3.fromRGB(179, 157, 219), order = 4 },
}

BiomesConfig.Biomes = {
    -- ==================== FASE 1: TERRA ====================
    floresta = {
        id = "floresta",
        name = "Floresta",
        phase = 1,
        icon = "rbxassetid://ICON_FLORESTA", -- substituir pelo asset ID real
        description = "Lama, raízes e rios estreitos",

        -- Desbloqueio
        unlockRequirement = nil, -- disponível desde o início

        -- Física do terreno
        terrain = {
            friction = 0.6,
            gravity = 196.2, -- padrão Roblox
            baseColor = Color3.fromRGB(34, 139, 34),
            material = Enum.Material.LeafyGrass,
            ambientColor = Color3.fromRGB(100, 150, 80),
        },

        -- Geração procedural
        generation = {
            segmentLength = 50, -- studs por segmento
            width = 30,
            maxSlope = 15, -- graus
            obstacleFrequency = 0.3, -- 0 a 1
            collectibleFrequency = 0.5,
        },

        -- Obstáculos possíveis
        obstacles = {
            { type = "rock", chance = 0.3, damage = 10 },
            { type = "tree_fallen", chance = 0.25, damage = 15 },
            { type = "mud_pit", chance = 0.2, slowdown = 0.5 },
            { type = "river", chance = 0.15, requiresPart = "boia" },
            { type = "root_bump", chance = 0.1, bounce = true },
        },

        -- Dificuldade progressiva (a cada X studs, aumenta)
        scaling = {
            interval = 500, -- a cada 500 studs
            obstacleMultiplier = 1.15, -- 15% mais obstáculos
            speedMultiplier = 1.05, -- terreno fica 5% mais rápido
        },

        -- Recompensas
        rewards = {
            coinsPerStud = 0.1,
            bonusMilestones = {
                { distance = 500, coins = 50 },
                { distance = 1000, coins = 150 },
                { distance = 2000, coins = 400 },
                { distance = 3000, coins = 800, unlockPart = "motor_turbo" },
            },
        },

        -- Visual
        skybox = "rbxassetid://SKY_FLORESTA",
        music = "rbxassetid://MUSIC_FLORESTA",
        fogStart = 200,
        fogEnd = 500,
    },

    deserto = {
        id = "deserto",
        name = "Deserto",
        phase = 1,
        icon = "rbxassetid://ICON_DESERTO",
        description = "Areia fofa, calor e dunas",

        unlockRequirement = { biome = "floresta", distance = 1500 },

        terrain = {
            friction = 0.3, -- areia = menos tração
            gravity = 196.2,
            baseColor = Color3.fromRGB(237, 201, 126),
            material = Enum.Material.Sand,
            ambientColor = Color3.fromRGB(255, 200, 100),
        },

        generation = {
            segmentLength = 60,
            width = 40,
            maxSlope = 25, -- dunas mais íngremes
            obstacleFrequency = 0.25,
            collectibleFrequency = 0.4,
        },

        obstacles = {
            { type = "dune_steep", chance = 0.3, slowdown = 0.4 },
            { type = "cactus", chance = 0.25, damage = 10 },
            { type = "quicksand", chance = 0.15, trap = true },
            { type = "sandstorm", chance = 0.1, visibility = 0.3 },
            { type = "rock_arch", chance = 0.2, damage = 20 },
        },

        scaling = {
            interval = 500,
            obstacleMultiplier = 1.2,
            speedMultiplier = 1.08,
        },

        rewards = {
            coinsPerStud = 0.12,
            bonusMilestones = {
                { distance = 500, coins = 60 },
                { distance = 1000, coins = 180 },
                { distance = 2000, coins = 500 },
                { distance = 3000, coins = 1000, unlockPart = "pneu_largo" },
            },
        },

        skybox = "rbxassetid://SKY_DESERTO",
        music = "rbxassetid://MUSIC_DESERTO",
        fogStart = 300,
        fogEnd = 600,
    },

    neve = {
        id = "neve",
        name = "Neve e Gelo",
        phase = 1,
        icon = "rbxassetid://ICON_NEVE",
        description = "Derrapagem, avalanches e lagos congelados",

        unlockRequirement = { biome = "deserto", distance = 1500 },

        terrain = {
            friction = 0.15, -- gelo = quase sem tração
            gravity = 196.2,
            baseColor = Color3.fromRGB(220, 230, 240),
            material = Enum.Material.Glacier,
            ambientColor = Color3.fromRGB(180, 200, 230),
        },

        generation = {
            segmentLength = 45,
            width = 28,
            maxSlope = 20,
            obstacleFrequency = 0.35,
            collectibleFrequency = 0.45,
        },

        obstacles = {
            { type = "ice_patch", chance = 0.3, friction = 0.05 },
            { type = "snowdrift", chance = 0.25, slowdown = 0.6 },
            { type = "avalanche", chance = 0.1, instant_kill = true },
            { type = "frozen_lake", chance = 0.15, breakable = true },
            { type = "pine_tree", chance = 0.2, damage = 10 },
        },

        scaling = {
            interval = 400,
            obstacleMultiplier = 1.2,
            speedMultiplier = 1.1,
        },

        rewards = {
            coinsPerStud = 0.15,
            bonusMilestones = {
                { distance = 500, coins = 75 },
                { distance = 1000, coins = 200 },
                { distance = 2000, coins = 600 },
                { distance = 3000, coins = 1200, unlockPart = "esteira_neve" },
            },
        },

        skybox = "rbxassetid://SKY_NEVE",
        music = "rbxassetid://MUSIC_NEVE",
        fogStart = 100,
        fogEnd = 350,
    },

    -- ==================== FASE 2: EXTREMO ====================
    vulcao = {
        id = "vulcao",
        name = "Vulcão",
        phase = 2,
        icon = "rbxassetid://ICON_VULCAO",
        description = "Lava, rochas caindo e calor extremo",
        unlockRequirement = { biome = "neve", distance = 2000 },
        terrain = {
            friction = 0.5,
            gravity = 196.2,
            baseColor = Color3.fromRGB(50, 30, 20),
            material = Enum.Material.CrackedLava,
            ambientColor = Color3.fromRGB(255, 100, 50),
        },
        generation = {
            segmentLength = 40,
            width = 24,
            maxSlope = 30,
            obstacleFrequency = 0.4,
            collectibleFrequency = 0.3,
        },
        obstacles = {
            { type = "lava_pool", chance = 0.25, instant_kill = true },
            { type = "falling_rock", chance = 0.3, damage = 25 },
            { type = "heat_zone", chance = 0.2, dotDamage = 5 },
            { type = "eruption", chance = 0.1, aoe = true },
            { type = "crack", chance = 0.15, trap = true },
        },
        scaling = {
            interval = 350,
            obstacleMultiplier = 1.25,
            speedMultiplier = 1.1,
        },
        rewards = {
            coinsPerStud = 0.2,
            bonusMilestones = {
                { distance = 500, coins = 100 },
                { distance = 1000, coins = 300 },
                { distance = 2000, coins = 800 },
                { distance = 3000, coins = 1500, unlockPart = "blindagem_termica" },
            },
        },
        skybox = "rbxassetid://SKY_VULCAO",
        music = "rbxassetid://MUSIC_VULCAO",
        fogStart = 80,
        fogEnd = 250,
    },

    mar = {
        id = "mar",
        name = "Mar",
        phase = 2,
        icon = "rbxassetid://ICON_MAR",
        description = "Ondas, correnteza e ilhas",
        unlockRequirement = { phase = 1, totalDistance = 6000 },
        terrain = {
            friction = 0.2,
            gravity = 196.2,
            baseColor = Color3.fromRGB(30, 100, 180),
            material = Enum.Material.Water,
            ambientColor = Color3.fromRGB(100, 180, 220),
        },
        generation = {
            segmentLength = 70,
            width = 50,
            maxSlope = 10,
            obstacleFrequency = 0.3,
            collectibleFrequency = 0.5,
        },
        obstacles = {
            { type = "wave", chance = 0.3, pushForce = 20 },
            { type = "whirlpool", chance = 0.15, trap = true },
            { type = "rock_island", chance = 0.25, damage = 20 },
            { type = "storm", chance = 0.1, visibility = 0.2 },
            { type = "current", chance = 0.2, drift = true },
        },
        scaling = {
            interval = 400,
            obstacleMultiplier = 1.2,
            speedMultiplier = 1.08,
        },
        rewards = {
            coinsPerStud = 0.18,
            bonusMilestones = {
                { distance = 500, coins = 90 },
                { distance = 1500, coins = 350 },
                { distance = 3000, coins = 1000, unlockPart = "helice_naval" },
            },
        },
        skybox = "rbxassetid://SKY_MAR",
        music = "rbxassetid://MUSIC_MAR",
        fogStart = 150,
        fogEnd = 400,
    },

    -- Mais biomas seguem o mesmo padrão...
    -- pantano, fundo_mar, dentro_lava, fossa, lua, marte, asteroide, buraco_negro
}

-- ==================== EVENTOS TEMPORÁRIOS ====================
BiomesConfig.Events = {
    --[[
    natal_2025 = {
        active = true,
        startDate = "2025-12-20",
        endDate = "2026-01-05",
        biomeOverride = "neve", -- neve ganha decoração de natal
        bonusMultiplier = 2,    -- dobro de moedas
        exclusivePart = "gorro_noel",
        description = "Natal na Neve! Moedas 2x!",
    },
    ]]
}

return BiomesConfig
