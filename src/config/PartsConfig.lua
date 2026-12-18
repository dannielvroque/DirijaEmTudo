--[[
    PartsConfig.lua
    Configuração de todas as peças do jogo "Dirija em Tudo"

    COMO ADICIONAR PEÇA NOVA:
    1. Adicione uma entrada na tabela da categoria
    2. Defina preço, raridade, stats e biomas onde funciona
    3. O jogo carrega automaticamente

    STATS:
    - speed: multiplicador de velocidade (1 = normal)
    - fuel: capacidade de combustível em segundos
    - traction: multiplicador de tração (1 = normal)
    - durability: pontos de vida da peça
    - weight: peso (afeta velocidade e estabilidade)
    - special: efeito especial (string ou nil)
]]

local PartsConfig = {}

PartsConfig.Rarities = {
    common   = { name = "Comum",     color = Color3.fromRGB(180,180,180), dropRate = 0.50 },
    uncommon = { name = "Incomum",   color = Color3.fromRGB(76,175,80),   dropRate = 0.30 },
    rare     = { name = "Raro",      color = Color3.fromRGB(66,165,245),  dropRate = 0.14 },
    epic     = { name = "Épico",     color = Color3.fromRGB(156,39,176),  dropRate = 0.05 },
    legendary= { name = "Lendário",  color = Color3.fromRGB(255,215,0),   dropRate = 0.01 },
}

-- ==================== ESTRUTURA ====================
PartsConfig.Structure = {
    bloco_madeira = {
        name = "Bloco de Madeira",
        rarity = "common",
        price = 0, -- grátis
        weight = 2,
        durability = 50,
        size = Vector3.new(2, 1, 4), -- studs
        color = Color3.fromRGB(139, 90, 43),
        material = Enum.Material.Wood,
    },
    bloco_metal = {
        name = "Bloco de Metal",
        rarity = "uncommon",
        price = 100,
        weight = 5,
        durability = 150,
        size = Vector3.new(2, 1, 4),
        color = Color3.fromRGB(150, 150, 160),
        material = Enum.Material.Metal,
    },
    bloco_titanio = {
        name = "Bloco de Titânio",
        rarity = "rare",
        price = 500,
        weight = 3,
        durability = 300,
        size = Vector3.new(2, 1, 4),
        color = Color3.fromRGB(200, 210, 220),
        material = Enum.Material.DiamondPlate,
    },
    placa_fina = {
        name = "Placa Fina",
        rarity = "common",
        price = 20,
        weight = 1,
        durability = 30,
        size = Vector3.new(4, 0.5, 4),
        color = Color3.fromRGB(100, 100, 110),
        material = Enum.Material.SmoothPlastic,
    },
}

-- ==================== RODAS ====================
PartsConfig.Wheels = {
    roda_basica = {
        name = "Roda Básica",
        rarity = "common",
        price = 0,
        speed = 1.0,
        traction = 1.0,
        weight = 1,
        durability = 40,
        bestBiomes = {"floresta"},
    },
    roda_offroad = {
        name = "Roda Off-Road",
        rarity = "uncommon",
        price = 150,
        speed = 0.9,
        traction = 1.5,
        weight = 2,
        durability = 80,
        bestBiomes = {"floresta", "deserto", "pantano"},
    },
    esteira_neve = {
        name = "Esteira de Neve",
        rarity = "rare",
        price = 400,
        speed = 0.7,
        traction = 2.5,
        weight = 4,
        durability = 120,
        bestBiomes = {"neve"},
        special = "ignore_ice",
    },
    pneu_largo = {
        name = "Pneu Largo",
        rarity = "uncommon",
        price = 200,
        speed = 0.85,
        traction = 1.8,
        weight = 2,
        durability = 60,
        bestBiomes = {"deserto"},
        special = "no_sink_sand",
    },
    roda_magnetica = {
        name = "Roda Magnética",
        rarity = "epic",
        price = 1500,
        speed = 0.8,
        traction = 3.0,
        weight = 3,
        durability = 100,
        bestBiomes = {"lua", "asteroide"},
        special = "grip_any_surface",
    },
    helice_naval = {
        name = "Hélice Naval",
        rarity = "rare",
        price = 600,
        speed = 1.2,
        traction = 1.0,
        weight = 2,
        durability = 70,
        bestBiomes = {"mar", "fundo_mar"},
        special = "water_propulsion",
    },
    propulsor_espacial = {
        name = "Propulsor Espacial",
        rarity = "legendary",
        price = 5000,
        speed = 2.0,
        traction = 0.5,
        weight = 5,
        durability = 200,
        bestBiomes = {"lua", "marte", "asteroide", "buraco_negro"},
        special = "zero_gravity_move",
    },
}

-- ==================== MOTORES ====================
PartsConfig.Engines = {
    motor_basico = {
        name = "Motor Básico",
        rarity = "common",
        price = 0,
        speed = 1.0,
        fuelConsumption = 1.0, -- multiplicador
        weight = 3,
    },
    motor_turbo = {
        name = "Motor Turbo",
        rarity = "uncommon",
        price = 300,
        speed = 1.5,
        fuelConsumption = 1.3,
        weight = 4,
    },
    motor_v4 = {
        name = "Motor V4",
        rarity = "rare",
        price = 800,
        speed = 2.0,
        fuelConsumption = 1.5,
        weight = 6,
    },
    motor_foguete = {
        name = "Motor Foguete",
        rarity = "epic",
        price = 2000,
        speed = 3.0,
        fuelConsumption = 2.5,
        weight = 8,
        special = "boost_burst", -- turbo temporário
    },
    motor_nuclear = {
        name = "Motor Nuclear",
        rarity = "legendary",
        price = 10000,
        speed = 2.5,
        fuelConsumption = 0.3, -- quase infinito
        weight = 10,
        special = "infinite_fuel",
    },
}

-- ==================== COMBUSTÍVEL ====================
PartsConfig.Fuel = {
    tanque_p = {
        name = "Tanque Pequeno",
        rarity = "common",
        price = 0,
        fuelCapacity = 30, -- segundos
        weight = 1,
    },
    tanque_m = {
        name = "Tanque Médio",
        rarity = "uncommon",
        price = 100,
        fuelCapacity = 60,
        weight = 2,
    },
    tanque_g = {
        name = "Tanque Grande",
        rarity = "rare",
        price = 350,
        fuelCapacity = 120,
        weight = 4,
    },
    tanque_solar = {
        name = "Painel Solar",
        rarity = "epic",
        price = 1200,
        fuelCapacity = 45,
        weight = 1,
        special = "slow_recharge", -- recarrega lentamente
    },
}

-- ==================== ESPECIAIS ====================
PartsConfig.Specials = {
    para_choque = {
        name = "Para-choque",
        rarity = "common",
        price = 50,
        weight = 1,
        special = "reduce_damage_30",
    },
    blindagem_termica = {
        name = "Blindagem Térmica",
        rarity = "rare",
        price = 600,
        weight = 3,
        special = "immune_heat",
        bestBiomes = {"vulcao", "dentro_lava"},
    },
    boia = {
        name = "Boia",
        rarity = "uncommon",
        price = 200,
        weight = 1,
        special = "float_water",
        bestBiomes = {"mar", "pantano"},
    },
    casco_submarino = {
        name = "Casco Submarino",
        rarity = "epic",
        price = 1500,
        weight = 6,
        special = "underwater_drive",
        bestBiomes = {"fundo_mar", "fossa"},
    },
    escudo_energia = {
        name = "Escudo de Energia",
        rarity = "legendary",
        price = 8000,
        weight = 2,
        special = "absorb_1_hit",
    },
    farol = {
        name = "Farol",
        rarity = "uncommon",
        price = 150,
        weight = 1,
        special = "light_50_studs",
        bestBiomes = {"fundo_mar", "fossa"},
    },
    limpa_neve = {
        name = "Limpa-neve",
        rarity = "uncommon",
        price = 250,
        weight = 2,
        special = "push_obstacles",
        bestBiomes = {"neve"},
    },
}

return PartsConfig
