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

        -- Terreno da pista: estrada no meio, laterais com grama
        terrain = {
            friction = 0.6,
            gravity = 196.2, -- padrão Roblox
            baseColor = Color3.fromRGB(34, 139, 34),
            material = Enum.Material.LeafyGrass,
            roadMaterial = Enum.Material.Ground,
            sideMaterial = Enum.Material.Grass,
            ambientColor = Color3.fromRGB(100, 150, 80),

            -- Paleta do chão: cada entrada vira um slot de material de terreno (material base + cor).
            -- O material base é o que o raycast enxerga (efeitos de pista); a cor é só visual.
            -- Enquanto o Expanded Terrain não estiver ativo, o Roblox desenha cada slot como o material
            -- base com uma cor única por material: por isso cada papel visual usa um material base
            -- diferente (a primeira entrada de cada material, na ordem do WorldBuilder, define a cor).
            palette = {
                road = { material = Enum.Material.Ground, color = Color3.fromRGB(150, 98, 58) },      -- terra marrom
                roadDark = { material = Enum.Material.Mud, color = Color3.fromRGB(66, 44, 28) },      -- trechos de terra escura
                ruts = { material = Enum.Material.Mud, color = Color3.fromRGB(58, 38, 24) },          -- marcas de pneu
                pebbles = { material = Enum.Material.Cobblestone, color = Color3.fromRGB(140, 120, 98) }, -- pedrinhas
                edge = { material = Enum.Material.Ground, color = Color3.fromRGB(124, 108, 62) },     -- transição grama→terra
                grass = { material = Enum.Material.Grass, color = Color3.fromRGB(90, 148, 54) },
                grassDark = { material = Enum.Material.LeafyGrass, color = Color3.fromRGB(70, 128, 46) },
                cliff = { material = Enum.Material.Sandstone, color = Color3.fromRGB(124, 102, 78) }, -- barrancos
                rock = { material = Enum.Material.Limestone, color = Color3.fromRGB(128, 116, 100) }, -- paredões e topos (Rock refletia o céu e saía lilás)
                mud = { material = Enum.Material.Mud, color = Color3.fromRGB(86, 56, 32) },           -- lama (obstáculo)
            },

            -- Colinas e montanhas fora da pista, até o horizonte (alturas em studs)
            hills = {
                height = 16,          -- colinas perto da pista
                mountainHeight = 120, -- montanhas ao fundo
            },

            -- Mapa aberto: corredor andável em volta da estrada, limitado por paredões que o jipe não sobe
            corridor = {
                half = 100,          -- meia largura média (largura total ~170 a 230 studs)
                halfVariation = 15,  -- quanto a largura varia ao longo da pista
                wallWidth = 16,      -- em quantos studs o paredão sobe (mais curto = mais íngreme)
                wallHeight = 34,     -- altura do paredão
                roll = 2.5,          -- ondulação do campo fora da estrada (subidas leves)
            },

            -- Efeito das rodas por material do chão (nome do Enum.Material → efeito em BiomesConfig.DriveEffects)
            driveEffects = {
                Mud = "mud",          -- lama, trechos escuros e marcas de pneu
                Ground = "dirt",      -- terra seca: pouquinho de poeira
                Water = "splash",     -- água de terreno (rio e vau)
                Grass = "grass",      -- campo fora da estrada: pedacinhos de grama
                LeafyGrass = "grass",
            },
        },

        -- Geração da pista (TrackLayout): distâncias em studs
        generation = {
            obstacleEvery = 40,   -- um obstáculo a cada ~40 studs
            obstacleStart = 60,   -- trecho livre depois da largada
            coinEvery = 30,       -- (moedas saíram em 2026-12-18; o sorteio fica para não mudar obstáculos e bichos)
            checkpointEvery = 250,
            decorEvery = 12,      -- cenário dos lados da pista
        },

        -- Obstáculos (weight = chance relativa). Tipos em TrackLayout/WorldBuilder
        obstacles = {
            { type = "mud", weight = 3 },    -- atola sem pneus bons
            { type = "rock", weight = 3 },   -- desvie ou passe com suspensão boa
            { type = "log", weight = 2 },    -- tronco atravessado: desvie
            { type = "puddle", weight = 2 }, -- poça: só respinga
            { type = "ramp", weight = 1 },   -- rampa: pulo
        },

        -- Cenário dos lados (weight = chance relativa)
        decor = {
            { type = "tree", weight = 5 },
            { type = "bush", weight = 2 },
            { type = "fern", weight = 3 },
            { type = "flower", weight = 2 },
            { type = "mushroom", weight = 2 },
            { type = "boulder", weight = 2 },
        },

        -- Cenário em faixas com regra (substitui "decor" quando existe). x = distância do meio da estrada
        -- (a cerca fica em 14,8). every = studs entre grupos, group = itens por grupo, spread = espalhamento
        -- do grupo. Perto da estrada só coisas baixas: o jogador precisa enxergar os obstáculos.
        decorZones = {
            { -- perto: miudezas na beira da estrada (sem colisão; o jipe passa por cima)
                from = 17, to = 25, every = 34, group = { 2, 3 }, spread = 3, scale = { 1.2, 1.6 },
                types = {
                    { type = "bush", weight = 3 }, { type = "fern", weight = 3 },
                    { type = "flower", weight = 2 }, { type = "mushroom", weight = 1 }, { type = "rock_small", weight = 1 },
                },
            },
            { -- campo: grupos de árvores no corredor aberto (o tronco colide: desvie)
                from = 30, to = 80, every = 48, group = { 1, 3 }, spread = 8, scale = { 0.9, 1.25 }, solidTrunks = true,
                types = {
                    { type = "tree_oak", weight = 3 }, { type = "tree_wide", weight = 2 },
                    { type = "tree_young", weight = 2 }, { type = "boulder", weight = 1 },
                },
            },
            { -- fundo: árvores grandes no alto dos paredões e nas colinas (profundidade)
                from = 120, to = 175, every = 62, group = { 2, 3 }, spread = 12, scale = { 1.1, 1.6 },
                types = {
                    { type = "tree_giant", weight = 3 }, { type = "tree_pine", weight = 3 }, { type = "tree_oak", weight = 1 },
                },
            },
        },

        -- Fora da estrada (mapa aberto). x = lateral em studs (a estrada vai até 14)
        offroad = {
            -- Grupos de moedas (desligados em 2026-12-18: não são desenhados nem pagos; o sorteio continua
            -- para os obstáculos e os lugares dos bichos não mudarem de posição)
            coinGroups = { start = 70, every = 90, from = 28, to = 72, size = { 5, 7 }, spacing = 4, radius = 5 },
            -- Pedras, troncos e lama espalhados pelo campo
            obstacles = {
                start = 50, every = 55, from = 26, to = 76,
                types = { { type = "rock", weight = 3 }, { type = "log", weight = 2 }, { type = "mud", weight = 3 } },
            },
            -- Lugares dos bichos (AnimalsConfig/AnimalManager): perto e longe da estrada
            animalSpots = {
                { zone = "perto", count = 10, from = 20, to = 40 },
                { zone = "longe", count = 10, from = 50, to = 78 },
            },
        },

        -- Galões de combustível na estrada (2026-12-18, referência "Subida de Colina"). O intervalo
        -- cresce do começo ao fim do bioma: "dá ou não dá para chegar no próximo?". Quanto enche:
        -- TripConfig.Fuel. lateral = desvio máximo do meio da estrada (foge de pedra e tronco)
        fuelCans = { start = 150, everyStart = 180, everyEnd = 300, lateral = 7 },

        -- Rampas e lombadas para manobras (TripConfig.Stunts paga). Distância a partir do início do
        -- bioma; x = lateral (estrada vai até 14). kicker = rampa de pulo (peça); bumps = fileira de
        -- lombadas baixas e redondas. Perto delas não nasce obstáculo da estrada nem do campo.
        stunts = {
            -- ~18°, larga: as 2 rodas de trás saem juntas da beirada (rampa estreita e de 24° fazia a
            -- última roda dar um tranco de lado e o jipe nível 1 capotava, testado no Studio)
            kicker = { width = 12, length = 12, height = 3.8 },
            bump = { width = 12, diameter = 14, height = 1.6, gap = 11 },   -- ritmo (quica, quase nunca paga)
            items = {
                -- Estrada: duas rampas perto uma da outra dão combo para quem já tem motor bom
                { type = "bumps", distance = 105, x = 0, count = 3 },
                { type = "kicker", distance = 205, x = -6 },
                { type = "kicker", distance = 300, x = 5 },
                { type = "kicker", distance = 585, x = 5 },
                { type = "bumps", distance = 830, x = 0, count = 4 },
                { type = "kicker", distance = 960, x = -5 },
                { type = "kicker", distance = 1050, x = 4 },
                { type = "bumps", distance = 1290, x = 2, count = 3 },
                { type = "kicker", distance = 1405, x = 4 },
                -- Campo (perto dos bichos)
                { type = "kicker", distance = 400, x = 46, offroad = true },
                { type = "kicker", distance = 520, x = -48, offroad = true },
                { type = "kicker", distance = 1110, x = 50, offroad = true },
                { type = "kicker", distance = 1220, x = -55, offroad = true },
            },
        },

        -- Cercas de enfeite (trechos curtos, dos dois lados): largada e ponte. Não são barreira.
        -- (Antes da largada fica o funil das bases, com cerca própria: BasesConfig/WorldBuilder.)
        fenceSegments = { { 0, 40 }, { 664, 698 }, { 734, 768 } },

        -- Estruturas fixas (distância a partir do início do bioma)
        features = {
            -- Ponte de madeira sobre o rio. river: meia largura do canal, barranco, até onde o rio vai
            -- para os lados (x) e de que lado fica a cachoeira (onde o rio nasce)
            { type = "bridge", distance = 700, length = 32,
                river = { halfWidth = 9, bank = 6, extent = 124, waterfallSide = -1,
                    ford = { x = 55, half = 10 } } }, -- vau raso: atalho fora da estrada, sem afundar
        },

        -- Marcos fora da estrada (não afetam obstáculos nem moedas). x = lado e distância do meio da estrada
        landmarks = {
            { type = "watchtower", distance = 262, x = 26 },
            { type = "tent", distance = 248, x = 34, rotation = -20 },
            { type = "banner", distance = 274, x = 19 },
            { type = "sign", distance = 640, x = -19, text = "PONTE" },
            { type = "sign", distance = 12, x = -19, text = "FLORESTA" },
            { type = "waterfall_cliff", distance = 1100, x = 178, height = 46 },
            { type = "waterfall_cliff", distance = 380, x = -186, height = 38 },
        },

        -- Dificuldade progressiva (a cada X studs, aumenta)
        scaling = {
            interval = 500, -- a cada 500 studs
            obstacleMultiplier = 1.15, -- 15% mais obstáculos
            speedMultiplier = 1.05, -- terreno fica 5% mais rápido
        },

        -- Recompensas
        rewards = {
            coinsPerStud = 0.02,     -- prêmio pequeno no fim da viagem (o dinheiro vem dos bichos)
            coinValue = 0,          -- moedas da estrada desligadas (2026-12-18)
            checkpointCoins = 8,    -- cada arco neon alcançado (prêmio pequeno)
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
            driveEffects = { Sand = "dust", Sandstone = "dust", Water = "splash" },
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
            driveEffects = { Snow = "snow", Glacier = "snow", Water = "splash" },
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
        bonusMultiplier = 2,    -- dobro de dinheiro
        exclusivePart = "gorro_noel",
        description = "Natal na Neve! Dinheiro 2x!",
    },
    ]]
}

-- ==================== ROTA (curvas, subidas e descidas) ====================
-- Linha central da estrada: um ponto a cada `step` studs de avanço (s), a partir de `startS`.
-- x = desvio lateral (studs), y = altura em relação à largada. Interpolada com spline suave
-- (Catmull-Rom). Limites usados no desenho: raio mínimo ~140 studs (o jipe faz a curva só
-- segurando A/D) e inclinação máxima ~8° na estrada (máximo aceito: 12–15°).
-- A ponte (feature "bridge", distância 700) precisa cair num trecho reto e plano.
-- Bioma novo na pista = mais pontos no fim da lista.
BiomesConfig.Route = {
    step = 125,
    startS = -250,
    points = {
        { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 },          -- -250 a 125: estrada de trás e largada retas
        { 16, 8 }, { 42, 22 }, { 16, 10 },               -- 250 a 500: curva à direita subindo o morro
        { 0, 0 }, { 0, 0 }, { 0, 0 },                    -- 625 a 875: reta plana da ponte
        { -30, 12 }, { -48, 26 }, { -30, 14 },           -- 1000 a 1250: curva à esquerda, morro mais alto
        { 2, 5 }, { 18, 0 },                             -- 1375 a 1500: descida até o fim
        { 18, 0 }, { 18, 0 }, { 18, 0 }, { 18, 0 },      -- além do fim (terreno e barreira)
    },
}

-- ==================== PISTA ====================
-- Uma pista reta que atravessa os biomas em ordem: quanto mais longe você dirige,
-- mais biomas alcança. length = comprimento do trecho em studs.
-- Bioma novo na pista = nova linha aqui.
-- Etapa 1 (validar a diversão): só a Floresta. Deserto e Neve entram na etapa 2.
BiomesConfig.Track = {
    { biome = "floresta", length = 1500 },
}

-- ==================== EFEITOS DE PISTA ====================
-- Partículas das rodas traseiras do carro do próprio jogador (só no cliente, StarterPlayerScripts/DriveEffects).
-- Cada bioma diz qual efeito sai de cada material (terrain.driveEffects); uma peça pode forçar um efeito
-- com o atributo DriveEffect (ex.: poças). Efeito novo = entrada nova aqui, sem mudar código.
--   ratePerSpeed: partículas/s por stud/s de velocidade, por roda (limitado a maxRate)
--   minSpeed: abaixo disso não emite; burst: rajada ao entrar no material
--   Texturas do próprio Roblox (rbxasset://textures/particles/...)
local SQUARE = "rbxasset://textures/particles/SquareParticle.png"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

BiomesConfig.DriveEffects = {
    -- Torrões de lama blocados voando para trás e caindo
    mud = {
        texture = SQUARE,
        colors = { Color3.fromRGB(92, 60, 36), Color3.fromRGB(60, 40, 24) },
        size = { 1.1, 0.5 },
        lifetime = { 0.35, 0.6 },
        speed = { 10, 18 },
        spread = 28,
        tilt = 35,                               -- graus para trás a partir da vertical
        acceleration = Vector3.new(0, -60, 0),
        drag = 1,
        rotSpeed = { -260, 260 },
        ratePerSpeed = 1.8,
        maxRate = 36,
        minSpeed = 4,
        burst = 14,
    },
    -- Terra seca: só um sopro baixo e transparente, para não tapar a visão
    dirt = {
        texture = SMOKE,
        colors = { Color3.fromRGB(176, 136, 96), Color3.fromRGB(150, 116, 82) },
        size = { 0.8, 2.4 },
        transparency = { 0.55, 1 },
        lifetime = { 0.35, 0.55 },
        speed = { 2, 4 },
        spread = 30,
        tilt = 60,
        acceleration = Vector3.new(0, 1, 0),
        drag = 3,
        ratePerSpeed = 0.25,
        maxRate = 7,
        minSpeed = 8,
    },
    -- Respingo de água: gotas claras subindo e caindo, com rajada ao entrar na poça
    splash = {
        texture = SQUARE,
        colors = { Color3.fromRGB(220, 240, 255), Color3.fromRGB(140, 195, 240) },
        size = { 0.9, 0.35 },
        transparency = { 0.15, 0.6 },
        lifetime = { 0.3, 0.5 },
        speed = { 11, 18 },
        spread = 45,
        tilt = 20,
        acceleration = Vector3.new(0, -70, 0),
        drag = 1,
        lightEmission = 0.3,
        ratePerSpeed = 2,
        maxRate = 40,
        minSpeed = 3,
        burst = 20,
    },
    -- Campo fora da estrada: pedacinhos de grama, pouco e curto
    grass = {
        texture = SQUARE,
        colors = { Color3.fromRGB(110, 190, 70), Color3.fromRGB(70, 140, 45) },
        size = { 0.45, 0.2 },
        transparency = { 0, 0.5 },
        lifetime = { 0.25, 0.45 },
        speed = { 6, 10 },
        spread = 30,
        tilt = 40,
        acceleration = Vector3.new(0, -50, 0),
        drag = 1,
        ratePerSpeed = 0.5,
        maxRate = 12,
        minSpeed = 6,
    },
    -- Deserto: poeira de areia (etapa 2)
    dust = {
        texture = SMOKE,
        colors = { Color3.fromRGB(240, 214, 160), Color3.fromRGB(220, 190, 135) },
        size = { 1, 3.2 },
        transparency = { 0.45, 1 },
        lifetime = { 0.4, 0.7 },
        speed = { 3, 6 },
        spread = 35,
        tilt = 55,
        acceleration = Vector3.new(0, 1.5, 0),
        drag = 3,
        ratePerSpeed = 0.5,
        maxRate = 14,
        minSpeed = 6,
    },
    -- Neve: spray branco blocado (etapa 2)
    snow = {
        texture = SQUARE,
        colors = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(215, 230, 245) },
        size = { 0.9, 0.4 },
        transparency = { 0.05, 0.5 },
        lifetime = { 0.35, 0.6 },
        speed = { 8, 13 },
        spread = 30,
        tilt = 35,
        acceleration = Vector3.new(0, -40, 0),
        drag = 1.5,
        ratePerSpeed = 1,
        maxRate = 30,
        minSpeed = 4,
        burst = 8,
    },
}

-- Próximo bioma anunciado no fim da pista ("em breve")
BiomesConfig.ComingSoon = "deserto"

-- Trechos com distância de início e fim já calculadas
function BiomesConfig.GetTrackSegments()
    local segments = {}
    local distance = 0
    for index, entry in ipairs(BiomesConfig.Track) do
        local biome = BiomesConfig.Biomes[entry.biome]
        table.insert(segments, {
            index = index,
            id = entry.biome,
            name = biome.name,
            phase = biome.phase,
            config = biome,
            startDistance = distance,
            endDistance = distance + entry.length,
            length = entry.length,
        })
        distance += entry.length
    end
    return segments
end

-- Trecho onde está uma distância (o último se passar do fim)
function BiomesConfig.GetSegmentAt(distance)
    local segments = BiomesConfig.GetTrackSegments()
    for _, segment in ipairs(segments) do
        if distance < segment.endDistance then
            return segment, segments[segment.index + 1]
        end
    end
    return segments[#segments], nil
end

return BiomesConfig
