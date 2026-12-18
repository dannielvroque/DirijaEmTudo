--[[
    CarFactory.luau (ReplicatedStorage/Shared)
    Desenha o veículo só com peças do Roblox (blocos, cunhas, cilindros, esferas,
    Neon, vidro, Fire). Estilo blocado, low-poly.

    Os upgrades aparecem no carro: pneus maiores e com cravos, escapamentos e
    entrada de ar no motor, mais galões no bagageiro, carroceria mais alta.

    Usado em dois lugares:
    - Garagem (cliente): carro em exibição, ancorado
    - Corrida (servidor): o RunManager solta as peças e liga motor/direção nas rodas

    Eixos do carro: frente = +Z, cima = +Y. Origem = chão, no centro do carro.
    Todo o visual é Massless, sem colisão e soldado ao chassi (ou ao pneu).
    Só o chassi (invisível) e os pneus colidem.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local VehicleStats = require(Shared:WaitForChild("VehicleStats"))
local JeepLookConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("JeepLookConfig"))

local CarFactory = {}

local LENGTH = 9
local WIDTH = 5
local AXLE_Z = 3

local C = {
    Dark = Color3.fromRGB(38, 38, 46),
    Tire = Color3.fromRGB(28, 28, 32),
    Chrome = Color3.fromRGB(215, 220, 232),
    Metal = Color3.fromRGB(120, 124, 136),
    Glass = Color3.fromRGB(165, 220, 255),
    Headlight = Color3.fromRGB(255, 246, 205),
    Taillight = Color3.fromRGB(255, 45, 45),
    Amber = Color3.fromRGB(255, 160, 20),
    Seat = Color3.fromRGB(70, 44, 32),
    White = Color3.fromRGB(245, 245, 250),
    Yellow = Color3.fromRGB(255, 205, 30),
    WoodDark = Color3.fromRGB(110, 70, 38),
}

local FLIP = CFrame.Angles(0, math.pi, 0)                 -- cunha descendo para a frente (+Z)
local VERTICAL = CFrame.Angles(0, 0, math.rad(90))       -- cilindro em pé (eixo Y)
local ALONG_Z = CFrame.Angles(0, math.rad(90), 0)        -- cilindro deitado no sentido do carro

-- ==================== PRIMITIVAS ====================

local function weld(base, part)
    local w = Instance.new("WeldConstraint")
    w.Part0 = base
    w.Part1 = part
    w.Parent = part
end

-- Peça visual: ancorada (a corrida solta depois), sem colisão, sem massa, soldada em ctx.weldTo
local function newPart(ctx, className, name, size, cframe, color, material)
    local part = Instance.new(className)
    part.Name = name
    part.Size = size
    part.CFrame = cframe
    part.Color = color
    part.Material = material or Enum.Material.SmoothPlastic
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.Anchored = true
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = false
    part.Massless = true
    part.Parent = ctx.model
    if ctx.weldTo then
        weld(ctx.weldTo, part)
    end
    return part
end

local function box(ctx, name, size, cframe, color, material)
    return newPart(ctx, "Part", name, size, cframe, color, material)
end

local function wedge(ctx, name, size, cframe, color, material)
    return newPart(ctx, "WedgePart", name, size, cframe, color, material)
end

-- Cilindro com eixo no X do cframe
local function cylinder(ctx, name, length, diameter, cframe, color, material)
    local part = newPart(ctx, "Part", name, Vector3.new(length, diameter, diameter), cframe, color, material)
    part.Shape = Enum.PartType.Cylinder
    return part
end

local function ball(ctx, name, diameter, cframe, color, material)
    local part = newPart(ctx, "Part", name, Vector3.new(diameter, diameter, diameter), cframe, color, material)
    part.Shape = Enum.PartType.Ball
    return part
end

local function light(ctx, name, size, cframe, color)
    return box(ctx, name, size, cframe, color, Enum.Material.Neon)
end

-- ==================== CARROCERIAS ====================
-- Cada carroceria desenha o corpo e devolve os pontos de montagem das outras peças:
-- engine, tank (lado traseiro), top (superfície plana), roof (ponto alto), front (frente), seat.

local function fenders(ctx, dims, paint)
    for _, x in ipairs({ -dims.wheelX, dims.wheelX }) do
        for _, z in ipairs({ -AXLE_Z, AXLE_Z }) do
            box(ctx, "Fender", Vector3.new(dims.wheelWidth + 0.3, 0.35, dims.radius * 2 + 0.5),
                CFrame.new(x, dims.radius * 2 + 0.25, z), paint)
        end
    end
end

local function lights(ctx, frontZ, rearZ, y, spread)
    for _, x in ipairs({ -spread, spread }) do
        light(ctx, "Headlight", Vector3.new(0.8, 0.45, 0.15), CFrame.new(x, y, frontZ + 0.06), C.Headlight)
        light(ctx, "Taillight", Vector3.new(0.8, 0.35, 0.15), CFrame.new(x, y, rearZ - 0.06), C.Taillight)
    end
end

local function seatPair(ctx, y, z, color)
    for _, x in ipairs({ -1.1, 1.1 }) do
        box(ctx, "SeatCushion", Vector3.new(1.4, 0.4, 1.4), CFrame.new(x, y + 0.2, z), color)
        box(ctx, "SeatBack", Vector3.new(1.4, 1.3, 0.35), CFrame.new(x, y + 0.85, z - 0.85), color)
    end
end

local BODIES = {}

-- Conversível: carro clássico sem capota, motor saindo do capô (hot rod)
function BODIES.conversivel(ctx, dims, config)
    local paint, mat = config.color, config.material
    local base = dims.radius + 0.5 + dims.lift
    local deck = base + 1.4

    box(ctx, "Body", Vector3.new(WIDTH, 1.4, LENGTH), CFrame.new(0, base + 0.7, 0), paint, mat)
    wedge(ctx, "Hood", Vector3.new(WIDTH, 0.5, 2.6), CFrame.new(0, deck + 0.25, LENGTH / 2 - 1.3) * FLIP, paint, mat)
    box(ctx, "Trunk", Vector3.new(WIDTH, 0.35, 2.4), CFrame.new(0, deck + 0.17, -LENGTH / 2 + 1.2), paint, mat)
    box(ctx, "Grille", Vector3.new(WIDTH - 1.6, 0.6, 0.15), CFrame.new(0, base + 0.75, LENGTH / 2 + 0.05), C.Dark)
    for _, z in ipairs({ LENGTH / 2 + 0.15, -LENGTH / 2 - 0.15 }) do
        box(ctx, "Bumper", Vector3.new(WIDTH + 0.2, 0.4, 0.35), CFrame.new(0, base + 0.2, z), C.Chrome, Enum.Material.Metal)
    end
    for _, x in ipairs({ -(WIDTH / 2 + 0.03), WIDTH / 2 + 0.03 }) do
        box(ctx, "Stripe", Vector3.new(0.08, 0.25, LENGTH - 1.5), CFrame.new(x, base + 1.0, 0), C.White)
    end
    lights(ctx, LENGTH / 2, -LENGTH / 2, base + 1.0, WIDTH / 2 - 0.7)
    fenders(ctx, dims, paint)

    -- Para-brisa inclinado para trás, com moldura
    local shield = CFrame.new(0, deck + 0.6, 0.7) * CFrame.Angles(math.rad(-25), 0, 0)
    local glass = box(ctx, "Windshield", Vector3.new(WIDTH - 0.8, 1.2, 0.12), shield, C.Glass, Enum.Material.Glass)
    glass.Transparency = 0.35
    box(ctx, "WindshieldFrame", Vector3.new(WIDTH - 0.6, 0.15, 0.2), shield * CFrame.new(0, 0.65, 0), C.Dark)

    seatPair(ctx, deck, -0.6, C.Seat)
    cylinder(ctx, "SteeringWheel", 0.15, 0.9, CFrame.new(1.1, deck + 0.9, 0.15) * ALONG_Z * CFrame.Angles(0, 0, math.rad(20)), C.Dark)

    return {
        engine = CFrame.new(0, deck + 0.1, LENGTH / 2 - 1.5),
        tank = CFrame.new(1.4, deck + 0.35, -LENGTH / 2 + 1.2),
        top = CFrame.new(0, deck + 0.35, -LENGTH / 2 + 1.2),
        roof = shield * CFrame.new(0, 0.75, 0),
        front = CFrame.new(0, base + 0.3, LENGTH / 2 + 0.3),
        rear = CFrame.new(0, deck + 0.35, -LENGTH / 2 + 1.2),
        seat = CFrame.new(1.1, deck + 0.5, -0.6),
        sideY = base + 0.7,
    }
end

-- Esportivo: baixo, bico em cunha, aerofólio e faixas de corrida
function BODIES.esportivo(ctx, dims, config)
    local paint, mat = config.color, config.material
    local base = dims.radius + 0.4 + dims.lift
    local top = base + 1.0

    box(ctx, "Body", Vector3.new(WIDTH, 1.0, LENGTH), CFrame.new(0, base + 0.5, 0), paint, mat)
    wedge(ctx, "Nose", Vector3.new(WIDTH, 0.7, 3), CFrame.new(0, top + 0.35, LENGTH / 2 - 1.5) * FLIP, paint, mat)
    box(ctx, "RearDeck", Vector3.new(WIDTH, 0.7, 3), CFrame.new(0, top + 0.35, -LENGTH / 2 + 1.5), paint, mat)

    for _, x in ipairs({ -0.45, 0.45 }) do
        box(ctx, "RacingStripe", Vector3.new(0.5, 0.05, 3), CFrame.new(x, top + 0.73, -LENGTH / 2 + 1.5), C.White)
    end
    for _, x in ipairs({ -(WIDTH / 2 + 0.03), WIDTH / 2 + 0.03 }) do
        box(ctx, "SideIntake", Vector3.new(0.08, 0.45, 1.6), CFrame.new(x, base + 0.55, -0.8), C.Dark)
    end
    box(ctx, "Splitter", Vector3.new(WIDTH + 0.3, 0.15, 0.6), CFrame.new(0, base + 0.08, LENGTH / 2 + 0.1), C.Dark)
    light(ctx, "TailBar", Vector3.new(WIDTH - 1, 0.25, 0.12), CFrame.new(0, top + 0.3, -LENGTH / 2 - 0.06), C.Taillight)
    for _, x in ipairs({ -(WIDTH / 2 - 0.8), WIDTH / 2 - 0.8 }) do
        light(ctx, "Headlight", Vector3.new(1.0, 0.25, 0.12), CFrame.new(x, base + 0.7, LENGTH / 2 + 0.06), C.Headlight)
    end
    fenders(ctx, dims, paint)

    -- Aerofólio
    for _, x in ipairs({ -1.5, 1.5 }) do
        box(ctx, "SpoilerPost", Vector3.new(0.3, 0.9, 0.3), CFrame.new(x, top + 1.15, -LENGTH / 2 + 0.6), C.Dark)
    end
    local wing = CFrame.new(0, top + 1.65, -LENGTH / 2 + 0.6)
    box(ctx, "Spoiler", Vector3.new(WIDTH + 0.4, 0.2, 1.1), wing, paint, mat)

    local shield = CFrame.new(0, top + 0.6, 0.8) * CFrame.Angles(math.rad(-40), 0, 0)
    local glass = box(ctx, "Windshield", Vector3.new(WIDTH - 1.0, 1.2, 0.12), shield, C.Glass, Enum.Material.Glass)
    glass.Transparency = 0.35

    box(ctx, "SeatCushion", Vector3.new(1.6, 0.4, 1.4), CFrame.new(0, top + 0.2, -0.4), C.Dark)
    box(ctx, "SeatBack", Vector3.new(1.6, 1.4, 0.35), CFrame.new(0, top + 0.9, -1.25), C.Dark)

    return {
        engine = CFrame.new(0, top + 0.7, -LENGTH / 2 + 2.2),
        tank = CFrame.new(1.5, top + 0.7, -LENGTH / 2 + 2.2),
        top = wing * CFrame.new(0, 0.1, 0),
        roof = shield * CFrame.new(0, 0.7, 0),
        front = CFrame.new(0, base + 0.3, LENGTH / 2 + 0.3),
        rear = CFrame.new(0, top + 0.7, -LENGTH / 2 + 2.2),
        seat = CFrame.new(0, top + 0.5, -0.4),
        sideY = base + 0.5,
    }
end

-- Jipe off-road: evolui com os upgrades (referência 10: Básico → Máximo).
-- O que cada nível mostra está em JeepLookConfig (motor, tanque, blindagem, turbo, guincho,
-- iluminação, molas da suspensão e aros dos pneus). opts: { levels, stage, hasRack }
local LOOK_COLORS = JeepLookConfig.Colors

local function lookColor(name, fallback)
    return name and LOOK_COLORS[name] or fallback
end

-- Material das peças douradas/cromadas
local function shiny(gold)
    return gold and Enum.Material.Metal or nil
end

-- ===== Cabine do jipe: retrovisores e painel (vistos pela câmera interna) =====
-- Só peças simples: o espelho é uma placa clara, SEM reflexo de verdade (nada de ViewportFrame,
-- câmera extra ou script atualizando). Todas sem sombra, sem colisão e sem massa (newPart).
-- Medidas conferidas para não atravessar volante, para-brisa, colunas, snorkel e para-lamas.
local MIRROR_GLASS = Color3.fromRGB(196, 214, 230) -- prata azulado claro
local DRIVER_X, DRIVER_Z = 1.1, -0.6                -- banco do motorista (os espelhos viram para ele)
local GAUGE_FACE = Color3.fromRGB(240, 240, 232)

local function noShadow(part)
    part.CastShadow = false
    return part
end

local function buildJeepCabinDetails(ctx, beltLine, roofY, radius, hoodPlates)
    -- Retrovisores laterais: poste em pé no canto do capô e braço reto até a moldura, espelho
    -- virado para o motorista. O poste fica para dentro do para-lama e o braço passa por cima dele
    -- (uma haste inclinada atravessava pneu e para-lama com os pneus gigantes e a suspensão baixa).
    -- Ficam bem à frente da coluna e do snorkel (senão a coluna ou o snorkel tapam o da esquerda
    -- na câmera interna) e acima do para-lama mesmo com os pneus gigantes.
    local mirrorZ = 2.6
    local mirrorY = math.max(beltLine + 0.8, radius * 2 + 0.9)
    for _, side in ipairs({ -1, 1 }) do
        -- Com as chapas de aço no capô (Blindagem 7+), o poste fica em cima da chapa
        local postX, hoodTop = side * 2.25, beltLine + (hoodPlates and 0.4 or 0.3)
        local housingPos = Vector3.new(side * 3.1, mirrorY, mirrorZ)
        noShadow(box(ctx, "MirrorPost", Vector3.new(0.12, mirrorY - hoodTop, 0.12),
            CFrame.new(postX, (hoodTop + mirrorY) / 2, mirrorZ), C.Dark))
        noShadow(box(ctx, "MirrorArm", Vector3.new(math.abs(housingPos.X - postX), 0.12, 0.12),
            CFrame.new((postX + housingPos.X) / 2, mirrorY, mirrorZ), C.Dark))
        -- O -Z da moldura aponta para o banco do motorista
        local housing = CFrame.lookAt(housingPos, Vector3.new(DRIVER_X, mirrorY, DRIVER_Z))
        noShadow(box(ctx, "MirrorHousing", Vector3.new(0.8, 0.52, 0.25), housing, C.Dark))
        noShadow(box(ctx, "MirrorGlass", Vector3.new(0.66, 0.4, 0.04), housing * CFrame.new(0, 0, -0.135),
            MIRROR_GLASS, Enum.Material.Glass))
    end

    -- Retrovisor interno pendurado no teto, atrás do topo do para-brisa (pequeno e alto, para
    -- não tapar a estrada na câmera interna)
    local stemTop = roofY - 0.15
    -- (virado só um pouco para o motorista: girado demais, a ponta encostava no para-brisa)
    noShadow(box(ctx, "InnerMirrorStem", Vector3.new(0.1, 0.2, 0.1), CFrame.new(0, stemTop - 0.1, 0.6), C.Dark))
    local innerMirror = CFrame.lookAt(Vector3.new(0, stemTop - 0.32, 0.6), Vector3.new(DRIVER_X * 0.4, stemTop - 0.32, -3))
    noShadow(box(ctx, "InnerMirror", Vector3.new(0.62, 0.24, 0.1), innerMirror, C.Dark))
    noShadow(box(ctx, "InnerMirrorGlass", Vector3.new(0.52, 0.16, 0.04), innerMirror * CFrame.new(0, 0, -0.055),
        MIRROR_GLASS, Enum.Material.Glass))

    -- Painel: faixa escura entre o volante e o para-brisa, com o velocímetro em cima, atrás do
    -- volante e um pouco inclinado para o motorista (ponteiro fixo, sem nada atualizando)
    noShadow(box(ctx, "Dashboard", Vector3.new(WIDTH - 0.8, 0.45, 0.3), CFrame.new(0, beltLine + 0.225, 0.84), C.Dark))
    local gauge = CFrame.new(DRIVER_X, beltLine + 0.88, 0.85) * CFrame.Angles(math.rad(15), 0, 0)
    noShadow(cylinder(ctx, "SpeedoHousing", 0.15, 0.6, gauge * ALONG_Z, C.Dark))
    noShadow(cylinder(ctx, "SpeedoFace", 0.04, 0.48, gauge * CFrame.new(0, 0, -0.08) * ALONG_Z, GAUGE_FACE))
    noShadow(box(ctx, "SpeedoNeedle", Vector3.new(0.04, 0.2, 0.02),
        gauge * CFrame.new(0, 0, -0.105) * CFrame.Angles(0, 0, math.rad(-40)) * CFrame.new(0, 0.08, 0), C.Taillight))
end

function BODIES.jipe(ctx, dims, config, opts)
    local paint, mat = config.color, config.material
    local levels, stage = opts.levels, opts.stage
    local function look(id)
        return JeepLookConfig.Get(id, VehicleStats.GetLevel(levels, id)) or {}
    end
    local armor, winch, lights = look("blindagem"), look("guincho"), look("iluminacao")
    local turbo, springs = look("turbo"), look("suspensao")

    local radius = dims.radius
    -- base = fundo da carroceria. A carroceria sobe com a suspensão (dims.lift, visual);
    -- o chassi que colide sobe menos (dims.physLift) e o vão entre os dois mostra
    -- longarinas, eixos e molas.
    local base = radius + 0.5 + dims.lift
    local physBase = radius + 0.5 + dims.physLift
    local beltLine = base + 1.6
    local cabinFront, cabinBack = 1.0, -3.4
    local cabinLength = cabinFront - cabinBack
    local cabinMid = (cabinFront + cabinBack) / 2
    -- Altura da cabine: cabeça e cabelo do motorista sentado cabem sob o teto
    local cabinHeight = 3.7
    local roofY = beltLine + cabinHeight
    local rackY = roofY + 0.55
    local front = LENGTH / 2
    local hoodMid = (front + cabinFront) / 2

    -- Cor das peças de proteção (escuro → aço claro → dourado)
    local armorColor = armor.finish == "Gold" and LOOK_COLORS.Gold
        or armor.finish == "Steel" and LOOK_COLORS.Silver
        or C.Dark
    local armorMaterial = (armor.finish == "Gold" or armor.finish == "Steel") and Enum.Material.Metal or nil

    box(ctx, "Body", Vector3.new(WIDTH, 1.6, LENGTH), CFrame.new(0, base + 0.8, 0), paint, mat)
    box(ctx, "Hood", Vector3.new(WIDTH - 0.2, 0.3, front - cabinFront), CFrame.new(0, beltLine + 0.15, hoodMid), paint, mat)
    box(ctx, "HoodBulge", Vector3.new(WIDTH - 2, 0.2, 2.2), CFrame.new(0, beltLine + 0.4, hoodMid), paint, mat)

    -- Cabine: colunas, teto e vidros (janelas laterais abertas para ver o motorista)
    for _, x in ipairs({ -(WIDTH / 2 - 0.15), WIDTH / 2 - 0.15 }) do
        for _, z in ipairs({ cabinFront, -1.2, cabinBack }) do
            box(ctx, "Pillar", Vector3.new(0.3, cabinHeight, 0.3), CFrame.new(x, beltLine + cabinHeight / 2, z), paint, mat)
        end
    end
    buildJeepCabinDetails(ctx, beltLine, roofY, radius, armor.hoodPlates)
    box(ctx, "Roof", Vector3.new(WIDTH, 0.3, cabinLength + 0.3), CFrame.new(0, roofY, cabinMid), paint, mat)
    local windshield = box(ctx, "Windshield", Vector3.new(WIDTH - 0.6, cabinHeight - 0.3, 0.12),
        CFrame.new(0, beltLine + cabinHeight / 2 - 0.05, cabinFront + 0.05) * CFrame.Angles(math.rad(-8), 0, 0), C.Glass, Enum.Material.Glass)
    windshield.Transparency = 0.4
    local rearGlass = box(ctx, "RearWindow", Vector3.new(WIDTH - 0.6, cabinHeight - 0.6, 0.12), CFrame.new(0, beltLine + cabinHeight / 2, cabinBack - 0.05), C.Glass, Enum.Material.Glass)
    rearGlass.Transparency = 0.4

    -- Portas: frisos e maçanetas
    for _, x in ipairs({ -(WIDTH / 2 + 0.02), WIDTH / 2 + 0.02 }) do
        for _, z in ipairs({ 0.2, -1.6 }) do
            box(ctx, "DoorLine", Vector3.new(0.05, 1.4, 0.08), CFrame.new(x, base + 0.85, z), C.Dark)
        end
        for _, z in ipairs({ -0.3, -2.1 }) do
            box(ctx, "DoorHandle", Vector3.new(0.08, 0.15, 0.45), CFrame.new(x, base + 1.3, z), C.Chrome, Enum.Material.Metal)
        end
    end

    -- Para-lamas pretos em arco, acompanhando a roda (a roda continua à mostra)
    for _, x in ipairs({ -dims.wheelX, dims.wheelX }) do
        for _, z in ipairs({ -AXLE_Z, AXLE_Z }) do
            local hub = CFrame.new(x, radius, z)
            for _, angle in ipairs({ -55, -20, 20, 55 }) do
                box(ctx, "FenderFlare", Vector3.new(dims.wheelWidth + 0.35, 0.3, radius * 0.75),
                    hub * CFrame.Angles(math.rad(angle), 0, 0) * CFrame.new(0, radius + 0.3, 0), C.Dark)
            end
        end
    end

    -- ===== Suspensão: eixos, amortecedores com molas e longarinas no vão =====
    local springColor = lookColor(springs.spring, C.Dark)
    local springMaterial = shiny(springs.gold) or Enum.Material.SmoothPlastic
    local shockX = WIDTH / 2 - 0.35
    for _, z in ipairs({ -AXLE_Z, AXLE_Z }) do
        cylinder(ctx, "Axle", dims.wheelX * 2 - dims.wheelWidth, 0.3, CFrame.new(0, radius, z), C.Dark)
        for _, x in ipairs({ -shockX, shockX }) do
            local shockLength = base - radius
            local shockCF = CFrame.new(x, radius + shockLength / 2, z)
            cylinder(ctx, "Shock", shockLength, 0.22, shockCF * VERTICAL, C.Chrome, Enum.Material.Metal)
            local coils = math.max(3, math.floor(shockLength / 0.3))
            for i = 1, coils do
                local y = radius + 0.15 + (i - 0.5) * (shockLength - 0.3) / coils
                cylinder(ctx, "Spring", 0.09, 0.6, CFrame.new(x, y, z) * VERTICAL, springColor, springMaterial)
            end
        end
    end
    local gap = base - physBase
    if gap > 0.05 then
        for _, x in ipairs({ -1.5, 1.5 }) do
            box(ctx, "FrameRail", Vector3.new(0.35, gap + 0.1, LENGTH - 2), CFrame.new(x, physBase - 0.1 + (gap + 0.1) / 2, 0), C.Dark)
        end
    end

    -- ===== Frente: grade, faróis redondos e para-choque =====
    box(ctx, "Grille", Vector3.new(WIDTH - 2.2, 0.9, 0.12), CFrame.new(0, base + 1.0, front + 0.05), C.Dark)
    for x = -1.0, 1.0, 0.4 do
        box(ctx, "GrilleSlot", Vector3.new(0.12, 0.8, 0.14), CFrame.new(x, base + 1.0, front + 0.07), C.Chrome, Enum.Material.Metal)
    end
    for _, x in ipairs({ -(WIDTH / 2 - 0.75), WIDTH / 2 - 0.75 }) do
        cylinder(ctx, "HeadlightRim", 0.18, 1.0, CFrame.new(x, base + 1.05, front + 0.07) * ALONG_Z, C.Chrome, Enum.Material.Metal)
        cylinder(ctx, "Headlight", 0.2, 0.75, CFrame.new(x, base + 1.05, front + 0.09) * ALONG_Z, C.Headlight, Enum.Material.Neon)
    end

    -- Para-choque: de expedição no estágio 4+ (maior, com luzes âmbar); de aço com Blindagem 4+
    local expedition = stage >= 4
    local bumperColor = armor.steelBumper and (armor.finish == "Gold" and LOOK_COLORS.Gold or LOOK_COLORS.Steel) or C.Dark
    local bumperMaterial = armor.steelBumper and (armor.finish == "Gold" and Enum.Material.Metal or Enum.Material.DiamondPlate) or nil
    local bumperFront, bumperTop
    if expedition then
        box(ctx, "ExpeditionBumper", Vector3.new(WIDTH + 1.1, 0.8, 0.9), CFrame.new(0, base + 0.15, front + 0.45), bumperColor, bumperMaterial)
        for _, x in ipairs({ -(WIDTH / 2 + 0.3), WIDTH / 2 + 0.3 }) do
            light(ctx, "ExpeditionLight", Vector3.new(0.4, 0.3, 0.1), CFrame.new(x, base + 0.3, front + 0.93), C.Amber)
        end
        bumperFront, bumperTop = front + 0.9, base + 0.55
    else
        box(ctx, "Bumper", Vector3.new(WIDTH + 0.7, 0.7, 0.6), CFrame.new(0, base + 0.2, front + 0.35), bumperColor, bumperMaterial)
        bumperFront, bumperTop = front + 0.65, base + 0.55
    end

    -- Guincho: caixa amarela (2), rolo de cabo (3), gancho grande e suporte (4), dourado (5)
    if winch.box then
        local winchColor = lookColor(winch.box, C.Yellow)
        local winchMaterial = shiny(winch.gold)
        if winch.bigHook then
            box(ctx, "WinchPlate", Vector3.new(1.7, 0.6, 0.1), CFrame.new(0, base + 0.25, bumperFront + 0.06), winch.gold and LOOK_COLORS.Gold or C.Taillight, winchMaterial)
        end
        box(ctx, "Winch", Vector3.new(1.3, 0.5, 0.4), CFrame.new(0, base + 0.25, bumperFront + 0.22), winchColor, winchMaterial)
        local hookZ = bumperFront + 0.52
        if winch.drum then
            cylinder(ctx, "WinchDrum", 1.0, 0.4, CFrame.new(0, base + 0.25, bumperFront + 0.62), C.Chrome, Enum.Material.Metal)
            hookZ = bumperFront + 0.9
        end
        local hookSize = winch.bigHook and Vector3.new(0.4, 0.55, 0.35) or Vector3.new(0.25, 0.35, 0.25)
        box(ctx, "WinchHook", hookSize, CFrame.new(0, base + 0.1, hookZ), winch.gold and LOOK_COLORS.Gold or C.Taillight, winchMaterial)
        for _, x in ipairs({ -1.9, 1.9 }) do
            box(ctx, "Shackle", Vector3.new(0.18, 0.45, 0.3), CFrame.new(x, bumperTop - 0.75, bumperFront + 0.05), C.Taillight)
        end
    end

    -- Iluminação 3+: faroletes quadrados apoiados no para-choque
    if lights.pods then
        for _, x in ipairs({ -1.4, 1.4 }) do
            box(ctx, "PodHousing", Vector3.new(0.75, 0.75, 0.25), CFrame.new(x, bumperTop + 0.3, bumperFront - 0.2), C.Dark)
            light(ctx, "LightPod", Vector3.new(0.55, 0.55, 0.1), CFrame.new(x, bumperTop + 0.3, bumperFront - 0.06), C.White)
        end
    end

    -- ===== Blindagem =====
    if armor.sliders then
        -- Protetores entre as rodas: o comprimento evita pneu e para-lama (mais longos com a carroceria alta)
        local size = armor.bigSliders and 0.5 or 0.35
        local bottom = base + 0.05 - size / 2
        local clearance = radius + 0.5
        local dy = bottom - radius
        local reach = dy < clearance and math.sqrt(clearance * clearance - dy * dy) or 0
        local half = math.max(0.3, AXLE_Z - reach - 0.05)
        local sliderColor = armor.finish == "Dark" and (armor.bigSliders and LOOK_COLORS.Steel or C.Dark) or armorColor
        local sliderMaterial = armor.bigSliders and Enum.Material.DiamondPlate or Enum.Material.Metal
        for _, x in ipairs({ -(WIDTH / 2 + 0.2), WIDTH / 2 + 0.2 }) do
            box(ctx, "RockSlider", Vector3.new(size, size, half * 2), CFrame.new(x, base + 0.05, 0), sliderColor, sliderMaterial)
        end
    end
    if armor.bullbar then
        -- Postes nas pontas do para-choque, fora dos faroletes e dos faróis redondos
        local postX = WIDTH / 2 - 0.1
        local barTop = base + 1.75
        local barZ = bumperFront - 0.05 -- em cima do para-choque
        local postLength = barTop - bumperTop
        for _, x in ipairs({ -postX, postX }) do
            cylinder(ctx, "BullBarPost", postLength, 0.25, CFrame.new(x, bumperTop + postLength / 2, barZ) * VERTICAL, armorColor, armorMaterial)
        end
        cylinder(ctx, "BullBarTop", postX * 2 + 0.25, 0.25, CFrame.new(0, barTop, barZ), armorColor, armorMaterial)
        if armor.bullbarGrille then
            for _, x in ipairs({ -0.6, 0, 0.6 }) do
                cylinder(ctx, "BullBarGrille", postLength, 0.16, CFrame.new(x, bumperTop + postLength / 2, barZ) * VERTICAL, armorColor, armorMaterial)
            end
        end
    end
    if armor.hoodPlates then
        for _, x in ipairs({ -2.15, 2.15 }) do
            box(ctx, "HoodPlate", Vector3.new(0.4, 0.1, front - cabinFront - 0.4), CFrame.new(x, beltLine + 0.35, hoodMid),
                armor.finish == "Dark" and LOOK_COLORS.Steel or armorColor, Enum.Material.DiamondPlate)
        end
    end
    if armor.windowBars then
        -- Grades nas janelas laterais (no lugar das antigas chapas, que entravam no pneu traseiro)
        for _, x in ipairs({ -(WIDTH / 2 - 0.05), WIDTH / 2 - 0.05 }) do
            for _, y in ipairs({ 1.1, 1.85, 2.6 }) do
                cylinder(ctx, "WindowBar", cabinLength, 0.12, CFrame.new(x, beltLine + y, cabinMid) * ALONG_Z, armorColor, armorMaterial)
            end
        end
    end

    -- ===== Turbo: turbina no capô =====
    if turbo.size then
        local size = turbo.size
        local turbine = CFrame.new(1.3, beltLine + 0.3 + size / 2, hoodMid) * ALONG_Z
        cylinder(ctx, "Turbine", 0.9, size, turbine, turbo.gold and LOOK_COLORS.Gold or C.Chrome, Enum.Material.Metal)
        cylinder(ctx, "TurbineIntake", 0.2, size * 0.7, turbine * CFrame.new(-0.4, 0, 0), C.Dark)
        if turbo.ring then
            -- Faces longe das tampas da turbina e da boca (senão piscam)
            cylinder(ctx, "TurbineRing", 0.14, size + 0.3, turbine * CFrame.new(-0.36, 0, 0), lookColor(turbo.ring, C.Taillight),
                turbo.glow and Enum.Material.Neon or nil)
        end
        if turbo.pipe then
            -- Tubo da turbina até o motor, apoiado na tampa do motor
            local engineTop = beltLine - 0.45 + (look("motor").block == "big" and 1.2 or 1.0) + 0.2
            cylinder(ctx, "TurbinePipe", 0.95, 0.25, CFrame.new(0.825, engineTop + 0.125, hoodMid), C.Chrome, Enum.Material.Metal)
        end
        if turbo.fan then
            for i = 0, 2 do
                box(ctx, "TurbineFan", Vector3.new(size * 0.62, 0.12, 0.05),
                    CFrame.new(1.3, beltLine + 0.3 + size / 2, hoodMid + 0.52) * CFrame.Angles(0, 0, i * math.pi / 3),
                    turbo.gold and LOOK_COLORS.Gold or C.Chrome, Enum.Material.Metal)
            end
        end
    end

    -- ===== Estágios =====
    -- Off-Road (3+): snorkel subindo pela coluna até o teto (cromado no estágio Expedição)
    if stage >= 3 then
        local x = WIDTH / 2 + 0.25
        local pipeHeight = cabinHeight
        local snorkelColor = expedition and C.Chrome or C.Dark
        local snorkelMaterial = expedition and Enum.Material.Metal or nil
        box(ctx, "SnorkelPipe", Vector3.new(0.35, pipeHeight, 0.35), CFrame.new(x, beltLine - 0.6 + pipeHeight / 2, cabinFront - 0.1), snorkelColor, snorkelMaterial)
        box(ctx, "SnorkelHead", Vector3.new(0.45, 0.5, 0.7), CFrame.new(x, beltLine - 0.45 + pipeHeight, cabinFront + 0.1), snorkelColor, snorkelMaterial)
    end

    -- Traseira: para-choque, lanternas quadradas e estepe na porta
    box(ctx, "RearBumper", Vector3.new(WIDTH + 0.4, 0.6, 0.5), CFrame.new(0, base + 0.2, -front - 0.25), C.Dark)
    for _, x in ipairs({ -(WIDTH / 2 - 0.45), WIDTH / 2 - 0.45 }) do
        box(ctx, "TaillightFrame", Vector3.new(0.75, 0.75, 0.12), CFrame.new(x, base + 1.05, -front - 0.05), C.Dark)
        light(ctx, "Taillight", Vector3.new(0.55, 0.55, 0.12), CFrame.new(x, base + 1.05, -front - 0.08), C.Taillight)
    end
    -- Estepe apoiado logo acima do para-choque (limitado para não passar do teto com pneus gigantes)
    local spareRadius = math.min(radius, 2.2)
    local spare = CFrame.new(0, base + 0.55 + spareRadius, -front - 0.55) * ALONG_Z
    cylinder(ctx, "SpareTire", 0.8, spareRadius * 2, spare, C.Tire)
    cylinder(ctx, "SpareRim", 0.85, spareRadius * 1.2, spare, C.Dark)
    cylinder(ctx, "SpareHub", 0.9, spareRadius * 0.45, spare, C.Chrome, Enum.Material.Metal)

    -- Bagageiro no teto: mala (sem estágio) ou carga coberta com lona (estágio Exploração+)
    if opts.hasRack then
        for _, x in ipairs({ -(WIDTH / 2 - 0.35), WIDTH / 2 - 0.35 }) do
            cylinder(ctx, "RackRail", cabinLength + 0.4, 0.22, CFrame.new(x, rackY, cabinMid) * ALONG_Z, C.Dark)
            for _, z in ipairs({ cabinFront - 0.2, cabinBack + 0.2 }) do
                box(ctx, "RackPost", Vector3.new(0.2, 0.5, 0.2), CFrame.new(x, roofY + 0.35, z), C.Dark)
            end
        end
        for z = cabinBack + 0.3, cabinFront - 0.2, 1.1 do
            cylinder(ctx, "RackBar", WIDTH - 0.5, 0.18, CFrame.new(0, rackY, z), C.Dark)
        end
        if stage >= 2 then
            local tarp = CFrame.new(-1.0, rackY + 0.1 + 0.4, cabinMid + 0.6)
            box(ctx, "Tarp", Vector3.new(1.9, 0.8, 2.0), tarp, Color3.fromRGB(176, 150, 100), Enum.Material.Fabric)
            for _, dz in ipairs({ -0.55, 0.55 }) do
                box(ctx, "TarpStrap", Vector3.new(1.95, 0.85, 0.15), tarp * CFrame.new(0, 0, dz), C.WoodDark)
            end
        else
            box(ctx, "Luggage", Vector3.new(1.5, 0.9, 1.3), CFrame.new(-1.2, rackY + 0.55, cabinMid + 0.6), Color3.fromRGB(240, 175, 40))
            box(ctx, "LuggageStrap", Vector3.new(1.55, 0.95, 0.2), CFrame.new(-1.2, rackY + 0.55, cabinMid + 0.6), C.WoodDark)
        end
    end

    -- Máximo: detalhes dourados e luz embaixo do carro
    if stage >= 5 then
        for _, x in ipairs({ -(WIDTH / 2 + 0.04), WIDTH / 2 + 0.04 }) do
            -- Acima das maçanetas; o topo não coincide com o dos frisos das portas (piscava)
            box(ctx, "GoldStripe", Vector3.new(0.06, 0.16, LENGTH - 1), CFrame.new(x, base + 1.5, 0), C.Yellow, Enum.Material.Neon)
        end
        local glow = box(ctx, "Underglow", Vector3.new(WIDTH - 0.6, 0.1, LENGTH - 1.5), CFrame.new(0, base - 0.08, 0), C.Yellow, Enum.Material.Neon) -- abaixo do topo das longarinas (piscava)
        glow.Transparency = 0.3
    end

    -- Banco do motorista e volante (baixos, para a cabeça caber sob o teto)
    box(ctx, "SeatCushion", Vector3.new(1.4, 0.4, 1.4), CFrame.new(1.1, base + 1.1, -0.6), C.Dark)
    box(ctx, "SeatBack", Vector3.new(1.4, 1.5, 0.35), CFrame.new(1.1, base + 1.9, -1.4), C.Dark)
    cylinder(ctx, "SteeringWheel", 0.15, 0.9, CFrame.new(1.1, beltLine + 0.4, 0.4) * ALONG_Z * CFrame.Angles(0, 0, math.rad(20)), C.Dark)

    local topY = opts.hasRack and rackY + 0.1 or roofY + 0.15
    return {
        engine = CFrame.new(0, beltLine - 0.45, hoodMid),
        -- Escapamento alto de jipe (para atravessar água): sobe pela coluna direita do para-brisa,
        -- espelhando o snorkel da esquerda. A direita do motorista é o -X (a frente é o +Z).
        exhaust = CFrame.new(-(WIDTH / 2 + 0.25), beltLine - 0.4, cabinFront - 0.1),
        exhaustLength = cabinHeight - 0.2,
        rear = CFrame.new(0, topY, cabinBack + 1.3),
        -- Galão/barris no teto, atrás (no bagageiro quando houver). Na traseira o galão
        -- atravessava o estepe e cobria a lanterna.
        tank = CFrame.new(1.3, topY, cabinBack + 0.9),
        cargo = CFrame.new(0, topY, cabinBack + 0.8),
        top = CFrame.new(0, topY, cabinMid),
        roof = CFrame.new(0, topY, cabinFront - 0.2),
        front = CFrame.new(0, base + 0.3, front + 0.75),
        -- O assento acompanha o chassi (física), não a carroceria visual: com a suspensão alta o
        -- motorista fica um pouco mais baixo na cabine, mas o equilíbrio do carro na corrida não muda.
        -- O personagem sentado mede ~4,1 studs do assento ao topo do cabelo e cabe sob o teto.
        seat = CFrame.new(1.1, physBase + 0.6, -0.6),
        sideY = base + 0.8,
    }
end

-- Carroça: caixa de madeira com tábuas, banco e lampião
function BODIES.carroca(ctx, dims, config)
    local wood, mat = config.color, config.material
    local base = dims.radius + 0.5 + dims.lift
    local bedLength = LENGTH - 1

    box(ctx, "Bed", Vector3.new(WIDTH, 0.4, bedLength), CFrame.new(0, base + 0.2, 0), wood, mat)
    for _, x in ipairs({ -(WIDTH / 2 - 0.15), WIDTH / 2 - 0.15 }) do
        box(ctx, "SideBoard", Vector3.new(0.3, 1.0, bedLength), CFrame.new(x, base + 0.9, 0), wood, mat)
        box(ctx, "SideTrim", Vector3.new(0.34, 0.15, bedLength), CFrame.new(x, base + 1.45, 0), C.WoodDark, mat)
    end
    for _, z in ipairs({ bedLength / 2 - 0.15, -(bedLength / 2 - 0.15) }) do
        box(ctx, "EndBoard", Vector3.new(WIDTH, 1.0, 0.3), CFrame.new(0, base + 0.9, z), wood, mat)
    end
    for z = -bedLength / 2 + 1, bedLength / 2 - 1, 1.4 do
        box(ctx, "Plank", Vector3.new(WIDTH - 0.7, 0.05, 0.1), CFrame.new(0, base + 0.42, z), C.WoodDark)
    end

    box(ctx, "Bench", Vector3.new(WIDTH - 1, 0.4, 1.2), CFrame.new(0, base + 0.95, 1.4), C.WoodDark, mat)
    box(ctx, "BenchBack", Vector3.new(WIDTH - 1, 1.0, 0.25), CFrame.new(0, base + 1.6, 0.75), C.WoodDark, mat)

    box(ctx, "LanternPost", Vector3.new(0.2, 1.4, 0.2), CFrame.new(WIDTH / 2 - 0.4, base + 2.1, bedLength / 2 - 0.3), C.Dark)
    light(ctx, "Lantern", Vector3.new(0.5, 0.5, 0.5), CFrame.new(WIDTH / 2 - 0.4, base + 2.9, bedLength / 2 - 0.3), C.Amber)
    light(ctx, "Reflector", Vector3.new(0.6, 0.3, 0.12), CFrame.new(-(WIDTH / 2 - 0.6), base + 0.9, -bedLength / 2 - 0.06), C.Taillight)

    return {
        engine = CFrame.new(0, base + 0.4, -LENGTH / 2 + 2),
        tank = CFrame.new(1.5, base + 0.4, -LENGTH / 2 + 2),
        top = CFrame.new(0, base + 1.55, -LENGTH / 2 + 2.2),
        roof = CFrame.new(0, base + 2.15, 0.75),
        front = CFrame.new(0, base + 0.3, bedLength / 2 + 0.3),
        rear = CFrame.new(0, base + 0.4, -LENGTH / 2 + 2),
        seat = CFrame.new(0, base + 1.15, 1.4),
        sideY = base + 0.9,
    }
end

-- Buggy: piso de chapa, bico em cunha e santantônio de tubos
function BODIES.buggy(ctx, dims, config)
    local paint, mat = config.color, config.material
    local base = dims.radius + 0.5 + dims.lift

    box(ctx, "Floor", Vector3.new(WIDTH - 0.6, 0.3, LENGTH - 1.5), CFrame.new(0, base + 0.15, -0.2), C.Dark, Enum.Material.DiamondPlate)
    wedge(ctx, "Nose", Vector3.new(WIDTH - 1, 0.9, 2.2), CFrame.new(0, base + 0.75, LENGTH / 2 - 1.3) * FLIP, paint, mat)
    box(ctx, "NoseBase", Vector3.new(WIDTH - 1, 0.3, 2.2), CFrame.new(0, base + 0.15, LENGTH / 2 - 1.3), paint, mat)
    for _, x in ipairs({ -1.2, 1.2 }) do
        light(ctx, "Headlight", Vector3.new(0.5, 0.5, 0.5), CFrame.new(x, base + 0.6, LENGTH / 2 - 0.15), C.Headlight)
    end
    light(ctx, "Taillight", Vector3.new(WIDTH - 1.5, 0.2, 0.12), CFrame.new(0, base + 0.5, -LENGTH / 2 + 0.5), C.Taillight)

    -- Santantônio: postes e barras
    local barY = base + 2.7
    local postX, postZ = WIDTH / 2 - 0.7, 1.3
    for _, x in ipairs({ -postX, postX }) do
        for _, z in ipairs({ -postZ, postZ }) do
            cylinder(ctx, "CagePost", 2.5, 0.3, CFrame.new(x, base + 1.45, z) * VERTICAL, paint, mat)
        end
        cylinder(ctx, "CageSide", postZ * 2 + 0.3, 0.3, CFrame.new(x, barY, 0) * ALONG_Z, paint, mat)
    end
    for _, z in ipairs({ -postZ, postZ }) do
        cylinder(ctx, "CageTop", postX * 2 + 0.3, 0.3, CFrame.new(0, barY, z), paint, mat)
    end

    box(ctx, "SeatCushion", Vector3.new(1.6, 0.4, 1.4), CFrame.new(0, base + 0.5, -0.3), C.Dark)
    box(ctx, "SeatBack", Vector3.new(1.6, 1.4, 0.35), CFrame.new(0, base + 1.2, -1.15), C.Dark)

    return {
        engine = CFrame.new(0, base + 0.3, -LENGTH / 2 + 1.6),
        tank = CFrame.new(1.5, base + 0.3, -LENGTH / 2 + 1.6),
        top = CFrame.new(0, barY + 0.2, 0),
        roof = CFrame.new(0, barY + 0.2, postZ),
        front = CFrame.new(0, base + 0.3, LENGTH / 2 + 0.2),
        rear = CFrame.new(0, base + 0.3, -LENGTH / 2 + 1.6),
        seat = CFrame.new(0, base + 0.7, -0.3),
        sideY = base + 0.6,
    }
end

-- ==================== RODAS ====================

-- Pneu (colide) com aro, calota e o detalhe do estilo; retorna o pneu
local function buildWheel(ctx, cframe, config, name)
    local radius, width = config.radius or 1.2, config.width or 1.0
    local tire = newPart(ctx, "Part", name, Vector3.new(width, radius * 2, radius * 2), cframe, C.Tire)
    tire.Shape = Enum.PartType.Cylinder

    -- Aro, calota e detalhes soldados no pneu: giram junto com ele
    local wheelCtx = { model = ctx.model, weldTo = tire }
    local rimMaterial = config.wheelStyle == "glow" and Enum.Material.Neon
        or (config.rimMetal and Enum.Material.Metal or Enum.Material.SmoothPlastic)
    cylinder(wheelCtx, "Rim", width + 0.04, radius * 1.25, cframe, config.rimColor or C.Chrome, rimMaterial)
    cylinder(wheelCtx, "Hubcap", width + 0.1, radius * 0.5, cframe, config.hubColor or C.Chrome, Enum.Material.Metal)

    if config.wheelStyle == "offroad" then
        for i = 0, 9 do
            box(wheelCtx, "Tread", Vector3.new(width + 0.08, 0.3, 0.45),
                cframe * CFrame.Angles(i * math.pi / 5, 0, 0) * CFrame.new(0, radius - 0.08, 0), C.Tire)
        end
    elseif config.wheelStyle == "wide" then
        cylinder(wheelCtx, "Whitewall", width + 0.02, radius * 1.55, cframe, C.White)
        cylinder(wheelCtx, "Rim", width + 0.06, radius * 1.15, cframe, config.rimColor or C.Chrome)
    elseif config.wheelStyle == "propeller" then
        for i = 0, 2 do
            box(wheelCtx, "Blade", Vector3.new(width + 0.12, 0.25, radius * 1.7),
                cframe * CFrame.Angles(i * math.pi * 2 / 3, 0, 0), config.rimColor or C.Chrome)
        end
    elseif config.wheelStyle == "glow" then
        cylinder(wheelCtx, "GlowRing", width + 0.12, radius * 0.8, cframe, C.White, Enum.Material.Neon)
    end
    return tire
end

-- ==================== MOTORES ====================

local function buildEngine(ctx, mount, config)
    local style = config.engineStyle or "basic"

    if style == "rocket" then
        -- Bocal apontando para trás, com fogo
        local nozzleCF = mount * CFrame.new(0, 0.8, -0.6) * ALONG_Z
        cylinder(ctx, "RocketBody", 2.2, 1.5, nozzleCF, C.Metal, Enum.Material.Metal)
        cylinder(ctx, "RocketBand", 0.3, 1.6, nozzleCF * CFrame.new(0.5, 0, 0), C.Taillight)
        local exhaust = cylinder(ctx, "RocketExhaust", 0.2, 1.1, nozzleCF * CFrame.new(-1.15, 0, 0), C.Amber, Enum.Material.Neon)
        local fire = Instance.new("Fire")
        fire.Size = 3
        fire.Heat = 6
        fire.Color = C.Amber
        fire.SecondaryColor = Color3.fromRGB(255, 60, 20)
        fire.Parent = exhaust
        return
    end

    local size = style == "v4" and Vector3.new(2.2, 1.2, 2.0) or Vector3.new(1.8, 1.0, 1.6)
    local blockColor = style == "nuclear" and C.Dark or C.Metal
    local block = mount * CFrame.new(0, size.Y / 2, 0)
    box(ctx, "EngineBlock", size, block, blockColor, Enum.Material.Metal)
    box(ctx, "EngineCover", Vector3.new(size.X - 0.3, 0.2, size.Z - 0.3), block * CFrame.new(0, size.Y / 2 + 0.1, 0), C.Taillight)

    if style == "nuclear" then
        local core = block * CFrame.new(0, size.Y / 2 + 0.8, 0) * VERTICAL
        local glass = cylinder(ctx, "CoreGlass", 1.2, 1.0, core, C.Glass, Enum.Material.Glass)
        glass.Transparency = 0.5
        cylinder(ctx, "Core", 1.0, 0.55, core, Color3.fromRGB(80, 255, 90), Enum.Material.Neon)
        box(ctx, "Hazard", Vector3.new(size.X + 0.05, 0.25, size.Z + 0.05), block, C.Yellow)
        return
    end

    if style == "turbo" or style == "v4" then
        wedge(ctx, "Scoop", Vector3.new(1.0, 0.5, 0.9), block * CFrame.new(0, size.Y / 2 + 0.45, 0.2) * FLIP, C.Dark)
    end

    local stacks = style == "v4" and 4 or (style == "turbo" and 2 or 1)
    for i = 1, stacks do
        local x = (i - (stacks + 1) / 2) * 0.5
        local stack = block * CFrame.new(x, size.Y / 2 + 0.55, -size.Z / 2 + 0.25) * VERTICAL
        cylinder(ctx, "Exhaust", 0.9, 0.32, stack, C.Chrome, Enum.Material.Metal)
        if style == "v4" then
            cylinder(ctx, "ExhaustTip", 0.1, 0.34, stack * CFrame.new(0.46, 0, 0), C.Amber, Enum.Material.Neon)
        end
    end
end

-- ==================== TANQUES ====================

local function jerryCan(ctx, cframe)
    box(ctx, "Can", Vector3.new(0.9, 1.2, 1.3), cframe * CFrame.new(0, 0.6, 0), C.Taillight)
    box(ctx, "CanHandle", Vector3.new(0.25, 0.25, 0.8), cframe * CFrame.new(0, 1.3, -0.1), C.Dark)
    cylinder(ctx, "CanCap", 0.2, 0.3, cframe * CFrame.new(0, 1.3, 0.45) * VERTICAL, C.Yellow)
end

local function buildFuel(ctx, mounts, config)
    local style = config.fuelStyle or "can"
    if style == "can" then
        jerryCan(ctx, mounts.tank)
    elseif style == "cans" then
        jerryCan(ctx, mounts.tank)
        jerryCan(ctx, mounts.tank * CFrame.new(-3.0, 0, 0))
    elseif style == "barrel" then
        local barrel = mounts.tank * CFrame.new(0, 0.6, 0) * ALONG_Z
        cylinder(ctx, "Barrel", 2.0, 1.2, barrel, C.Taillight)
        for _, x in ipairs({ -0.7, 0.7 }) do
            cylinder(ctx, "BarrelRing", 0.15, 1.26, barrel * CFrame.new(x, 0, 0), C.Dark)
        end
    elseif style == "solar" then
        local panel = mounts.top * CFrame.new(0, 0.5, 0) * CFrame.Angles(math.rad(-10), 0, 0)
        for _, x in ipairs({ -1.2, 1.2 }) do
            box(ctx, "PanelPost", Vector3.new(0.2, 0.5, 0.2), mounts.top * CFrame.new(x, 0.25, 0), C.Dark)
        end
        box(ctx, "SolarFrame", Vector3.new(3.6, 0.12, 2.2), panel, C.Chrome)
        local cells = box(ctx, "SolarCells", Vector3.new(3.4, 0.14, 2.0), panel, Color3.fromRGB(30, 60, 160), Enum.Material.Glass)
        cells.Reflectance = 0.2
        for x = -1.2, 1.2, 0.8 do
            box(ctx, "CellLine", Vector3.new(0.05, 0.16, 2.0), panel * CFrame.new(x, 0, 0), C.Chrome)
        end
    end
end

-- ==================== ESPECIAIS ====================

local function buildSpecial(ctx, mounts, dims, config)
    local style = config.specialStyle
    if style == "bumper" then
        box(ctx, "BigBumper", Vector3.new(WIDTH + 0.6, 0.8, 0.6), mounts.front * CFrame.new(0, 0.2, 0.3), C.Dark)
        for _, x in ipairs({ -1.2, 0, 1.2 }) do
            box(ctx, "BumperBar", Vector3.new(0.25, 1.2, 0.25), mounts.front * CFrame.new(x, 0.5, 0.7), C.Chrome, Enum.Material.Metal)
        end
    elseif style == "lightbar" then
        box(ctx, "LightBar", Vector3.new(3.2, 0.35, 0.5), mounts.roof * CFrame.new(0, 0.2, 0), C.Dark)
        for i, x in ipairs({ -1.1, 0, 1.1 }) do
            light(ctx, "RoofLight", Vector3.new(0.8, 0.3, 0.2), mounts.roof * CFrame.new(x, 0.2, 0.2), i == 2 and C.Amber or C.Headlight)
        end
    elseif style == "floats" then
        local length = AXLE_Z * 2 - dims.radius * 2 - 0.3
        for _, x in ipairs({ -(WIDTH / 2 + 0.5), WIDTH / 2 + 0.5 }) do
            local float = CFrame.new(x, mounts.sideY, 0) * ALONG_Z
            cylinder(ctx, "Float", length, 1.0, float, C.Yellow)
            cylinder(ctx, "FloatBand", 0.3, 1.05, float, C.Taillight)
        end
    elseif style == "plow" then
        local blade = mounts.front * CFrame.new(0, 0.5, 0.8) * CFrame.Angles(math.rad(15), 0, 0)
        box(ctx, "PlowBlade", Vector3.new(WIDTH + 1.4, 1.4, 0.3), blade, C.Amber)
        box(ctx, "PlowEdge", Vector3.new(WIDTH + 1.4, 0.2, 0.35), blade * CFrame.new(0, -0.7, 0), C.Dark)
        for _, x in ipairs({ -1.2, 1.2 }) do
            box(ctx, "PlowArm", Vector3.new(0.25, 0.25, 0.9), mounts.front * CFrame.new(x, 0.4, 0.35), C.Dark)
        end
    elseif style == "armor" then
        for _, x in ipairs({ -(WIDTH / 2 + 0.15), WIDTH / 2 + 0.15 }) do
            box(ctx, "ArmorPlate", Vector3.new(0.25, 1.1, LENGTH - 3.4), CFrame.new(x, mounts.sideY, 0), Color3.fromRGB(230, 90, 30), Enum.Material.DiamondPlate)
            for z = -2, 2, 1 do
                box(ctx, "Rivet", Vector3.new(0.3, 0.15, 0.15), CFrame.new(x, mounts.sideY + 0.4, z), C.Dark)
            end
        end
    elseif style == "dome" then
        local dome = ball(ctx, "Dome", WIDTH - 0.4, mounts.seat * CFrame.new(0, 0.3, 0), C.Glass, Enum.Material.Glass)
        dome.Transparency = 0.6
    elseif style == "shield" then
        local shield = ball(ctx, "Shield", LENGTH + 1.5, CFrame.new(0, mounts.sideY, 0), Color3.fromRGB(90, 220, 255), Enum.Material.ForceField)
        shield.Transparency = 0.3
    end
end

-- ==================== VISUAL DOS UPGRADES ====================

-- Faixa de nível dos outros veículos: 1 (níveis 1-3), 2 (4-6), 3 (7-9), 4 (nível 10)
local function tier(level)
    if level >= 10 then return 4 end
    return math.ceil(level / 3)
end

local RIM_BY_TIER = { Color3.fromRGB(125, 130, 142), C.Chrome, Color3.fromRGB(255, 160, 30), Color3.fromRGB(255, 200, 40) }
local ENGINE_BY_TIER = { "basic", "turbo", "v4", "v4" }
local FUEL_BY_TIER = { "can", "cans", "barrel", "barrel" }

-- Suspensão: o chassi (que colide) sobe pouco, como sempre (física da corrida igual);
-- a carroceria do jipe (só visual) sobe bem mais, para dar para ver cada nível. O vão
-- mostra longarinas, eixos e molas.
local PHYS_LIFT_PER_SUSPENSION_LEVEL = 0.06
local VISUAL_LIFT_PER_SUSPENSION_LEVEL = 0.18
-- Pneus mais largos a cada nível (o raio vem do stat wheelRadius do VehicleStats). Com a
-- física de rodas esféricas e molas do RunManager, raio +0,10 e largura +0,10 por nível não
-- fizeram o jipe capotar (0 de 10 largadas no máximo, 0 de 8 no nível 1).
local WIDTH_PER_TIRE_LEVEL = 0.1

local LOOK_GOLD = JeepLookConfig.Colors.Gold

-- Motor do jipe pelo JeepLookConfig.motor
local function buildJeepEngine(ctx, mount, look, exhaustMount, exhaustLength)
    local size = look.block == "big" and Vector3.new(2.2, 1.2, 2.0) or Vector3.new(1.8, 1.0, 1.6)
    local gold = look.gold
    local block = mount * CFrame.new(0, size.Y / 2, 0)
    box(ctx, "EngineBlock", size, block, gold and LOOK_GOLD or C.Metal, Enum.Material.Metal)
    local coverColor = gold and LOOK_GOLD or (look.cover == "chrome" and C.Chrome or C.Taillight)
    local coverMaterial = (gold or look.cover == "chrome") and Enum.Material.Metal or nil
    box(ctx, "EngineCover", Vector3.new(size.X - 0.3, 0.2, size.Z - 0.3), block * CFrame.new(0, size.Y / 2 + 0.1, 0), coverColor, coverMaterial)
    if look.scoop then
        wedge(ctx, "Scoop", Vector3.new(1.0, 0.5, 0.9), block * CFrame.new(0, size.Y / 2 + 0.45, 0.2) * FLIP, gold and LOOK_GOLD or C.Dark, coverMaterial)
    end
    local stacks = look.stacks or 1
    local height = look.stackHeight or 0.9
    local tipColor = look.tip == "blue" and JeepLookConfig.Colors.Blue or JeepLookConfig.Colors.Amber
    -- Escapamentos em fila, subindo pela coluna do para-brisa (não tapam a estrada na câmera
    -- interna). O nível do motor deixa os canos mais altos acima do teto e com mais bocas.
    -- Sem ponto na coluna (outro estilo de carroceria): canos curtos atrás do motor, como antes
    local base = exhaustMount or block * CFrame.new(0, size.Y / 2 + 0.1, -size.Z / 2 + 0.25)
    for i = 1, stacks do
        local pipeLength = exhaustMount and (exhaustLength + height * 0.5) or height
        local offset = exhaustMount and CFrame.new(0, pipeLength / 2, -(i - 1) * 0.42)
            or CFrame.new((i - (stacks + 1) / 2) * 0.5, pipeLength / 2, 0)
        local stack = base * offset
        cylinder(ctx, "Exhaust", pipeLength, 0.32, stack * VERTICAL, gold and LOOK_GOLD or C.Chrome, Enum.Material.Metal)
        if look.tip then
            cylinder(ctx, "ExhaustTip", 0.12, 0.36, stack * CFrame.new(0, pipeLength / 2 + 0.05, 0) * VERTICAL, tipColor, Enum.Material.Neon)
        end
    end
end

-- Galão vermelho (ou dourado) com alça e tampa
local function jeepCan(ctx, cframe, gold)
    local material = gold and Enum.Material.Metal or nil
    box(ctx, "Can", Vector3.new(0.9, 1.2, 1.3), cframe * CFrame.new(0, 0.6, 0), gold and LOOK_GOLD or C.Taillight, material)
    box(ctx, "CanHandle", Vector3.new(0.25, 0.25, 0.8), cframe * CFrame.new(0, 1.3, -0.1), C.Dark)
    cylinder(ctx, "CanCap", 0.2, 0.3, cframe * CFrame.new(0, 1.3, 0.45) * VERTICAL, C.Yellow)
end

-- Galões e barris do tanque (JeepLookConfig.tanque), no teto ou no bagageiro
local CAN_SLOTS_X = { 1.45, 0.4, -0.65, -1.7 }
local BARREL_SLOTS_X = { 1.3, 0.0, -1.3 }
local function buildJeepCargo(ctx, mounts, look, hasRack)
    local cans, barrels = look.cans or 0, look.barrels or 0
    if not hasRack then
        -- Sem bagageiro (estágio Básico com tanque 1): um galão no teto
        if cans > 0 then
            jeepCan(ctx, mounts.tank, look.gold)
        end
        return
    end
    local cargo = mounts.cargo
    local gold = look.gold
    local ringColor = JeepLookConfig.Colors[look.rings or "Dark"] or C.Dark
    for i = 1, barrels do
        local barrel = cargo * CFrame.new(BARREL_SLOTS_X[i], 0.6, 0) * ALONG_Z
        cylinder(ctx, "Barrel", 2.0, 1.2, barrel, gold and LOOK_GOLD or C.Taillight, gold and Enum.Material.Metal or nil)
        for _, x in ipairs({ -0.7, 0.7 }) do
            cylinder(ctx, "BarrelRing", 0.15, 1.26, barrel * CFrame.new(x, 0, 0), ringColor, look.rings == "Chrome" and Enum.Material.Metal or nil)
        end
        if look.caps then
            cylinder(ctx, "BarrelCap", 0.12, 0.35, cargo * CFrame.new(BARREL_SLOTS_X[i], 1.22, 0.5) * VERTICAL, C.Yellow, Enum.Material.Neon)
        end
    end
    -- Galões nas vagas que sobram ao lado dos barris
    local firstCanSlot = barrels == 0 and 1 or (barrels == 1 and 3 or 4)
    for i = 0, cans - 1 do
        local x = CAN_SLOTS_X[firstCanSlot + i]
        if x then
            jeepCan(ctx, cargo * CFrame.new(x, 0, 0), gold)
        end
    end
end

-- Barra de luzes no teto, giroflex e acabamento cromado (JeepLookConfig.iluminacao)
local function buildJeepLights(ctx, mounts, look)
    local count = look.barLights or 0
    if count <= 0 then return end
    local width = count * 1.0 + 0.4
    box(ctx, "LightBar", Vector3.new(width, 0.4, 0.5), mounts.roof * CFrame.new(0, 0.2, 0),
        look.gold and C.Chrome or C.Dark, look.gold and Enum.Material.Metal or nil)
    for i = 1, count do
        local x = (i - (count + 1) / 2) * 1.0
        light(ctx, "RoofLight", Vector3.new(0.75, 0.32, 0.2), mounts.roof * CFrame.new(x, 0.2, 0.2), C.White)
    end
    if look.beacons then
        -- Encostados nas pontas da barra
        for _, x in ipairs({ -(width / 2 + 0.2), width / 2 + 0.2 }) do
            light(ctx, "Beacon", Vector3.new(0.4, 0.4, 0.4), mounts.roof * CFrame.new(x, 0.25, 0), C.Amber)
        end
    end
end

-- ==================== API ====================

-- Monta o veículo com o visual dos upgrades. options.color = cor da pintura (Color3).
-- Retorna o Model (PrimaryPart = Chassis, pivô no centro do chassi) e
-- { chassis, tires = { {part, front} }, stats, stage, groundOffset } (groundOffset = altura do pivô acima do chão).
-- O assento do motorista é o Attachment "SeatSpot" no chassi.
function CarFactory.Build(vehicleId, levels, options)
    options = options or {}
    local vehicle = VehicleStats.GetVehicle(vehicleId) or VehicleStats.GetVehicle("jipe")
    local stats = VehicleStats.Calculate(vehicleId, levels)
    local stage = VehicleStats.GetStage(levels)
    if options.color then
        vehicle = table.clone(vehicle)
        vehicle.color = options.color
    end
    local isJeep = (vehicle.bodyStyle or "jipe") == "jipe"

    local tireLevel = VehicleStats.GetLevel(levels, "pneus")
    local tireTier = tier(tireLevel)
    local tireLook = isJeep and JeepLookConfig.Get("pneus", tireLevel) or nil
    local wheelSpec = {
        radius = stats.wheelRadius,
        width = 1.0 + WIDTH_PER_TIRE_LEVEL * (tireLevel - 1),
        rimColor = tireLook and JeepLookConfig.Colors[tireLook.rim] or RIM_BY_TIER[tireTier],
        rimMetal = tireLook and tireLook.metal or false,
        hubColor = tireLook and tireLook.goldHub and LOOK_GOLD or nil,
        wheelStyle = (vehicle.offroadTires or tireTier >= 2) and "offroad" or "basic",
    }

    local model = Instance.new("Model")
    model.Name = "Car"

    local radius = wheelSpec.radius
    local suspensionLevel = VehicleStats.GetLevel(levels, "suspensao")
    local physLift = PHYS_LIFT_PER_SUSPENSION_LEVEL * (suspensionLevel - 1)
    local dims = {
        radius = radius,
        wheelWidth = wheelSpec.width,
        wheelX = WIDTH / 2 + wheelSpec.width / 2 + 0.05,
        physLift = physLift,
        lift = isJeep and VISUAL_LIFT_PER_SUSPENSION_LEVEL * (suspensionLevel - 1) or physLift,
    }

    -- Chassi: a única peça da carroceria que tem massa e colisão (invisível)
    local chassis = Instance.new("Part")
    chassis.Name = "Chassis"
    chassis.Size = Vector3.new(WIDTH - 0.4, 0.8, LENGTH - 1)
    chassis.CFrame = CFrame.new(0, radius + 0.1 + physLift, 0)
    chassis.Transparency = 1
    chassis.Anchored = true
    chassis.CanCollide = true
    chassis.Parent = model
    model.PrimaryPart = chassis

    local ctx = { model = model, weldTo = chassis }
    local lightsLevel = VehicleStats.GetLevel(levels, "iluminacao")
    local bodyOptions = {
        levels = levels,
        stage = stage,
        -- Bagageiro: a partir do estágio Exploração, ou quando o tanque/iluminação pedem espaço no teto
        hasRack = stage >= 2 or VehicleStats.GetLevel(levels, "tanque") >= 2 or lightsLevel >= 2,
    }
    local mounts = BODIES[vehicle.bodyStyle or "jipe"](ctx, dims, vehicle, bodyOptions)

    local seatSpot = Instance.new("Attachment")
    seatSpot.Name = "SeatSpot"
    seatSpot.CFrame = chassis.CFrame:ToObjectSpace(mounts.seat)
    -- A carroceria sobe mais que o chassi com a suspensão (lift x physLift) e o banco segue o chassi:
    -- a câmera interna soma essa diferença para os olhos não ficarem abaixo do painel (CarCamera)
    seatSpot:SetAttribute("EyeLift", dims.lift - dims.physLift)
    seatSpot.Parent = chassis

    if isJeep then
        buildJeepEngine(ctx, mounts.engine, JeepLookConfig.Get("motor", VehicleStats.GetLevel(levels, "motor")), mounts.exhaust, mounts.exhaustLength)
        buildJeepCargo(ctx, mounts, JeepLookConfig.Get("tanque", VehicleStats.GetLevel(levels, "tanque")), bodyOptions.hasRack)
        buildJeepLights(ctx, mounts, JeepLookConfig.Get("iluminacao", lightsLevel))
    else
        buildEngine(ctx, mounts.engine, { engineStyle = ENGINE_BY_TIER[tier(VehicleStats.GetLevel(levels, "motor"))] })
        buildFuel(ctx, mounts, { fuelStyle = FUEL_BY_TIER[tier(VehicleStats.GetLevel(levels, "tanque"))] })
    end

    -- Pneus: colidem, e a aderência vem do upgrade de Pneus
    local friction = math.clamp(0.9 + 0.3 * stats.grip, 0.9, 2)
    local tires = {}
    for _, spot in ipairs({
        { "Tire_FL", dims.wheelX, AXLE_Z, true }, { "Tire_FR", -dims.wheelX, AXLE_Z, true },
        { "Tire_RL", dims.wheelX, -AXLE_Z, false }, { "Tire_RR", -dims.wheelX, -AXLE_Z, false },
    }) do
        local tire = buildWheel({ model = model, weldTo = nil }, CFrame.new(spot[2], radius, spot[3]), wheelSpec, spot[1])
        tire.CanCollide = true
        tire.Massless = false
        tire.CustomPhysicalProperties = PhysicalProperties.new(0.7, friction, 0.1, 2, 1)
        tire:SetAttribute("Front", spot[4])
        table.insert(tires, { part = tire, front = spot[4] })
    end

    -- Pivô do Model = centro do chassi (com PrimaryPart, Model.WorldPivot é ignorado).
    -- O RunManager solta o carro a partir desse pivô; quem quer o carro apoiado no chão
    -- (a garagem) soma groundOffset: altura do centro do chassi acima do chão.
    local groundOffset = chassis.Position.Y
    return model, { chassis = chassis, tires = tires, radius = radius, stats = stats, stage = stage, groundOffset = groundOffset }
end

return CarFactory
