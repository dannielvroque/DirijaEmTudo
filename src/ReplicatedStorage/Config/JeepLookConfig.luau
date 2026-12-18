--[[
    JeepLookConfig.luau
    O que cada nível de cada upgrade mostra no jipe (desenhado pelo CarFactory).

    Regra do dono (2026-12-18): todo nível muda algo que dá para notar no celular.
    Peça nova a cada 2 ou 3 níveis; nos níveis entre elas, a peça existente melhora
    (cor, tamanho, brilho, detalhe). O nível máximo é a versão dourada/cromada.

    Cada entrada é o visual COMPLETO daquele nível (sem herança), e `label` é o texto
    curto que a garagem mostra como "o que o próximo nível traz".

    COMO AJUSTAR: mude os números/flags do nível. Para um nível novo de um upgrade,
    acrescente a linha aqui e suba o maxLevel no UpgradesConfig.
]]

local JeepLookConfig = {}

JeepLookConfig.Colors = {
    Gold = Color3.fromRGB(255, 196, 40),
    Chrome = Color3.fromRGB(215, 220, 232),
    Steel = Color3.fromRGB(150, 156, 170),
    Dark = Color3.fromRGB(38, 38, 46),
    Red = Color3.fromRGB(230, 45, 45),
    Amber = Color3.fromRGB(255, 160, 20),
    Blue = Color3.fromRGB(70, 170, 255),
    Yellow = Color3.fromRGB(255, 205, 30),
    Orange = Color3.fromRGB(255, 120, 20),
    Gray = Color3.fromRGB(125, 130, 142),
    Silver = Color3.fromRGB(185, 190, 200),
    White = Color3.fromRGB(245, 245, 250),
}

-- Motor (no capô). block: "small"/"big"; stacks: quantos escapamentos; stackHeight: altura;
-- tip: ponta acesa ("amber"/"blue"); cover: "red"/"chrome"; gold: versão dourada
JeepLookConfig.motor = {
    { label = "Motor básico, 1 escapamento", block = "small", stacks = 1, stackHeight = 0.9, cover = "red" },
    { label = "2 escapamentos", block = "small", stacks = 2, stackHeight = 0.9, cover = "red" },
    { label = "Escapamentos mais altos", block = "small", stacks = 2, stackHeight = 1.4, cover = "red" },
    { label = "Motor maior com entrada de ar", block = "big", stacks = 2, stackHeight = 1.4, cover = "red", scoop = true },
    { label = "Pontas dos escapamentos acesas", block = "big", stacks = 2, stackHeight = 1.4, cover = "red", scoop = true, tip = "amber" },
    { label = "3 escapamentos", block = "big", stacks = 3, stackHeight = 1.4, cover = "red", scoop = true, tip = "amber" },
    { label = "Motor V4: 4 escapamentos", block = "big", stacks = 4, stackHeight = 1.6, cover = "red", scoop = true, tip = "amber" },
    { label = "Chama azul e escapamentos mais altos", block = "big", stacks = 4, stackHeight = 2.0, cover = "red", scoop = true, tip = "blue" },
    { label = "Tampa do motor cromada", block = "big", stacks = 4, stackHeight = 2.0, cover = "chrome", scoop = true, tip = "blue" },
    { label = "Motor dourado", block = "big", stacks = 4, stackHeight = 2.0, cover = "chrome", scoop = true, tip = "blue", gold = true },
}

-- Pneus: a largura cresce 10% por nível (CarFactory) e o raio vem do stat wheelRadius;
-- aqui a cor do aro e da calota
JeepLookConfig.pneus = {
    { label = "Pneus de trilha", rim = "Gray" },
    { label = "Pneus mais largos", rim = "Gray" },
    { label = "Pneus mais largos e aro prata", rim = "Silver" },
    { label = "Pneus mais largos e aro cromado", rim = "Chrome", metal = true },
    { label = "Pneus mais largos", rim = "Chrome", metal = true },
    { label = "Pneus mais largos e aro vermelho", rim = "Red" },
    { label = "Pneus mais largos e aro laranja", rim = "Orange" },
    { label = "Pneus mais largos", rim = "Orange" },
    { label = "Pneus bem largos e aro amarelo", rim = "Yellow" },
    { label = "Pneus enormes com aro dourado", rim = "Gold", metal = true, goldHub = true },
}

-- Suspensão: a carroceria sobe (visual, ver CarFactory) e as molas aparecem com cor por nível
JeepLookConfig.suspensao = {
    { label = "Suspensão de fábrica", spring = "Dark" },
    { label = "Carroceria mais alta", spring = "Dark" },
    { label = "Carroceria mais alta e molas prata", spring = "Silver" },
    { label = "Carroceria mais alta", spring = "Silver" },
    { label = "Carroceria mais alta e molas vermelhas", spring = "Red" },
    { label = "Carroceria mais alta", spring = "Red" },
    { label = "Carroceria mais alta e molas amarelas", spring = "Yellow" },
    { label = "Carroceria mais alta", spring = "Yellow" },
    { label = "Carroceria bem alta e molas azuis", spring = "Blue" },
    { label = "Suspensão máxima com molas douradas", spring = "Gold", gold = true },
}

-- Tanque: galões e barris no teto/bagageiro. rings: cor dos anéis dos barris; caps: tampa acesa
JeepLookConfig.tanque = {
    { label = "1 galão", cans = 1, barrels = 0 },
    { label = "2 galões", cans = 2, barrels = 0 },
    { label = "3 galões", cans = 3, barrels = 0 },
    { label = "4 galões", cans = 4, barrels = 0 },
    { label = "Barril de combustível", cans = 2, barrels = 1, rings = "Dark" },
    { label = "2 barris", cans = 1, barrels = 2, rings = "Dark" },
    { label = "3 barris", cans = 0, barrels = 3, rings = "Dark" },
    { label = "Anéis cromados nos barris", cans = 0, barrels = 3, rings = "Chrome" },
    { label = "Tampas acesas nos barris", cans = 0, barrels = 3, rings = "Chrome", caps = true },
    { label = "Barris dourados", cans = 0, barrels = 3, rings = "Chrome", caps = true, gold = true },
}

-- Blindagem (acumula). finish: cor das peças de proteção ("Dark"/"Steel"/"Gold")
JeepLookConfig.blindagem = {
    { label = "Sem blindagem" },
    { label = "Protetores laterais", sliders = true, finish = "Dark" },
    { label = "Protetores laterais de aço", sliders = true, bigSliders = true, finish = "Dark" },
    { label = "Para-choque de aço", sliders = true, bigSliders = true, steelBumper = true, finish = "Dark" },
    { label = "Quebra-mato", sliders = true, bigSliders = true, steelBumper = true, bullbar = true, finish = "Dark" },
    { label = "Grade no quebra-mato", sliders = true, bigSliders = true, steelBumper = true, bullbar = true, bullbarGrille = true, finish = "Dark" },
    { label = "Chapas de aço no capô", sliders = true, bigSliders = true, steelBumper = true, bullbar = true, bullbarGrille = true, hoodPlates = true, finish = "Dark" },
    { label = "Grades nas janelas", sliders = true, bigSliders = true, steelBumper = true, bullbar = true, bullbarGrille = true, hoodPlates = true, windowBars = true, finish = "Dark" },
    { label = "Blindagem de aço claro", sliders = true, bigSliders = true, steelBumper = true, bullbar = true, bullbarGrille = true, hoodPlates = true, windowBars = true, finish = "Steel" },
    { label = "Blindagem dourada", sliders = true, bigSliders = true, steelBumper = true, bullbar = true, bullbarGrille = true, hoodPlates = true, windowBars = true, finish = "Gold" },
}

-- Turbo: turbina no capô. size: diâmetro; ring: anel na boca; pipe: tubo até o motor; fan: hélice
JeepLookConfig.turbo = {
    { label = "Sem turbo" },
    { label = "Turbina no capô", size = 0.7 },
    { label = "Turbina maior", size = 0.85 },
    { label = "Anel vermelho na turbina", size = 0.85, ring = "Red" },
    { label = "Turbina grande", size = 1.0, ring = "Red" },
    { label = "Anel aceso na turbina", size = 1.0, ring = "Amber", glow = true },
    { label = "Tubo cromado até o motor", size = 1.0, ring = "Amber", glow = true, pipe = true },
    { label = "Turbina enorme com anel azul", size = 1.15, ring = "Blue", glow = true, pipe = true },
    { label = "Hélice à mostra", size = 1.15, ring = "Blue", glow = true, pipe = true, fan = true },
    { label = "Turbo dourado", size = 1.15, ring = "Blue", glow = true, pipe = true, fan = true, gold = true },
}

-- Guincho: na frente, no para-choque
JeepLookConfig.guincho = {
    { label = "Sem guincho" },
    { label = "Guincho amarelo com gancho", box = "Yellow" },
    { label = "Rolo de cabo cromado", box = "Yellow", drum = true },
    { label = "Gancho grande e suporte vermelho", box = "Yellow", drum = true, bigHook = true },
    { label = "Guincho dourado", box = "Gold", drum = true, bigHook = true, gold = true },
}

-- Iluminação: barra no teto, faroletes no para-choque e giroflex
JeepLookConfig.iluminacao = {
    { label = "Faróis de fábrica", barLights = 0 },
    { label = "Barra de luzes no teto", barLights = 3 },
    { label = "Faroletes no para-choque", barLights = 3, pods = true },
    { label = "Barra com 4 luzes", barLights = 4, pods = true },
    { label = "Giroflex e barra cromada", barLights = 4, pods = true, beacons = true, gold = true },
}

-- Peças de cada estágio do jipe (mostradas pelo CarFactory)
JeepLookConfig.StageLabels = {
    "Jipe de fábrica",
    "Bagageiro com lona",
    "Snorkel",
    "Para-choque de expedição",
    "Faixas douradas e luz embaixo",
}

-- Visual do nível (1..máximo) de um upgrade; nil se o upgrade não tem visual aqui
function JeepLookConfig.Get(upgradeId, level)
    local list = JeepLookConfig[upgradeId]
    if type(list) ~= "table" or #list == 0 then return nil end
    return list[math.clamp(level, 1, #list)]
end

return JeepLookConfig
