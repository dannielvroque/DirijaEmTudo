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

-- Jipe off-road: evolui com os upgrades (referência 10: Básico → Máximo)
-- opts: { levels, stage, hasRack }
function BODIES.jipe(ctx, dims, config, opts)
    local paint, mat = config.color, config.material
    local levels, stage = opts.levels, opts.stage
    local function level(id)
        return VehicleStats.GetLevel(levels, id)
    end

    local base = dims.radius + 0.5 + dims.lift
    local beltLine = base + 1.6
    local cabinFront, cabinBack = 1.0, -3.4
    local cabinLength = cabinFront - cabinBack
    local cabinMid = (cabinFront + cabinBack) / 2
    -- Altura da cabine: cabeça e cabelo do motorista sentado cabem sob o teto
    local cabinHeight = 3.7
    local roofY = beltLine + cabinHeight
    local rackY = roofY + 0.55
    local front = LENGTH / 2

    box(ctx, "Body", Vector3.new(WIDTH, 1.6, LENGTH), CFrame.new(0, base + 0.8, 0), paint, mat)
    box(ctx, "Hood", Vector3.new(WIDTH - 0.2, 0.3, front - cabinFront), CFrame.new(0, beltLine + 0.15, (front + cabinFront) / 2), paint, mat)
    box(ctx, "HoodBulge", Vector3.new(WIDTH - 2, 0.2, 2.2), CFrame.new(0, beltLine + 0.4, (front + cabinFront) / 2), paint, mat)

    -- Cabine: colunas, teto e vidros (janelas laterais abertas para ver o motorista)
    for _, x in ipairs({ -(WIDTH / 2 - 0.15), WIDTH / 2 - 0.15 }) do
        for _, z in ipairs({ cabinFront, -1.2, cabinBack }) do
            box(ctx, "Pillar", Vector3.new(0.3, cabinHeight, 0.3), CFrame.new(x, beltLine + cabinHeight / 2, z), paint, mat)
        end
        box(ctx, "Mirror", Vector3.new(0.5, 0.4, 0.25), CFrame.new(x * 1.12, beltLine + 0.5, cabinFront + 0.2), C.Dark)
    end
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
            local hub = CFrame.new(x, dims.radius, z)
            for _, angle in ipairs({ -55, -20, 20, 55 }) do
                box(ctx, "FenderFlare", Vector3.new(dims.wheelWidth + 0.35, 0.3, dims.radius * 0.75),
                    hub * CFrame.Angles(math.rad(angle), 0, 0) * CFrame.new(0, dims.radius + 0.3, 0), C.Dark)
            end
        end
    end

    -- Frente: grade, faróis redondos e para-choque
    box(ctx, "Grille", Vector3.new(WIDTH - 2.2, 0.9, 0.12), CFrame.new(0, base + 1.0, front + 0.05), C.Dark)
    for x = -1.0, 1.0, 0.4 do
        box(ctx, "GrilleSlot", Vector3.new(0.12, 0.8, 0.14), CFrame.new(x, base + 1.0, front + 0.07), C.Chrome, Enum.Material.Metal)
    end
    for _, x in ipairs({ -(WIDTH / 2 - 0.75), WIDTH / 2 - 0.75 }) do
        cylinder(ctx, "HeadlightRim", 0.18, 1.0, CFrame.new(x, base + 1.05, front + 0.07) * ALONG_Z, C.Chrome, Enum.Material.Metal)
        cylinder(ctx, "Headlight", 0.2, 0.75, CFrame.new(x, base + 1.05, front + 0.09) * ALONG_Z, C.Headlight, Enum.Material.Neon)
    end
    box(ctx, "Bumper", Vector3.new(WIDTH + 0.7, 0.7, 0.6), CFrame.new(0, base + 0.2, front + 0.35), C.Dark)

    -- Guincho (nível 2+): guincho no para-choque e ganchos vermelhos
    if level("guincho") >= 2 then
        box(ctx, "Winch", Vector3.new(1.3, 0.5, 0.4), CFrame.new(0, base + 0.25, front + 0.8), C.Metal, Enum.Material.Metal)
        box(ctx, "WinchHook", Vector3.new(0.25, 0.35, 0.25), CFrame.new(0, base + 0.05, front + 1.05), C.Taillight)
        for _, x in ipairs({ -1.9, 1.9 }) do
            box(ctx, "Shackle", Vector3.new(0.18, 0.45, 0.3), CFrame.new(x, base - 0.05, front + 0.7), C.Taillight)
        end
    end

    -- Iluminação 3+: faroletes quadrados no para-choque
    if level("iluminacao") >= 3 then
        for _, x in ipairs({ -1.4, 1.4 }) do
            box(ctx, "PodHousing", Vector3.new(0.75, 0.75, 0.25), CFrame.new(x, base + 0.75, front + 0.6), C.Dark)
            light(ctx, "LightPod", Vector3.new(0.55, 0.55, 0.1), CFrame.new(x, base + 0.75, front + 0.74), C.White)
        end
    end

    -- Blindagem: protetores laterais (2+), quebra-mato (5+), chapas laterais (8+)
    if level("blindagem") >= 2 then
        for _, x in ipairs({ -(WIDTH / 2 + 0.2), WIDTH / 2 + 0.2 }) do
            box(ctx, "RockSlider", Vector3.new(0.35, 0.35, AXLE_Z * 2 - dims.radius * 2 - 0.4), CFrame.new(x, base + 0.05, 0), C.Dark, Enum.Material.Metal)
        end
    end
    if level("blindagem") >= 5 then
        -- Postes por fora dos faroletes da Iluminação 3+ e dos faróis redondos
        -- (em x = ±1,6 eles atravessavam os faroletes)
        local postX = WIDTH / 2 - 0.1
        for _, x in ipairs({ -postX, postX }) do
            cylinder(ctx, "BullBarPost", 1.4, 0.25, CFrame.new(x, base + 0.95, front + 0.75) * VERTICAL, C.Dark)
        end
        cylinder(ctx, "BullBarTop", postX * 2 + 0.25, 0.25, CFrame.new(0, base + 1.65, front + 0.75), C.Dark)
    end
    if level("blindagem") >= 8 then
        for _, x in ipairs({ -(WIDTH / 2 + 0.06), WIDTH / 2 + 0.06 }) do
            box(ctx, "ArmorPlate", Vector3.new(0.12, 0.9, 3.4), CFrame.new(x, base + 0.6, -0.7), C.Metal, Enum.Material.DiamondPlate)
        end
    end

    -- Turbo: turbina no capô (2+), com anel neon (6+)
    if level("turbo") >= 2 then
        local turbine = CFrame.new(1.3, beltLine + 0.55, (front + cabinFront) / 2) * ALONG_Z
        cylinder(ctx, "Turbine", 0.9, 0.9, turbine, C.Chrome, Enum.Material.Metal)
        cylinder(ctx, "TurbineIntake", 0.2, 0.6, turbine * CFrame.new(-0.5, 0, 0), C.Dark)
        if level("turbo") >= 6 then
            cylinder(ctx, "TurbineGlow", 0.15, 0.95, turbine * CFrame.new(0.2, 0, 0), C.Amber, Enum.Material.Neon)
        end
    end

    -- Snorkel (estágio Off-Road+): tubo subindo pela coluna até o teto
    if stage >= 3 then
        local x = WIDTH / 2 + 0.25
        local pipeHeight = cabinHeight
        box(ctx, "SnorkelPipe", Vector3.new(0.35, pipeHeight, 0.35), CFrame.new(x, beltLine - 0.6 + pipeHeight / 2, cabinFront - 0.1), C.Dark)
        box(ctx, "SnorkelHead", Vector3.new(0.45, 0.5, 0.7), CFrame.new(x, beltLine - 0.45 + pipeHeight, cabinFront + 0.1), C.Dark)
    end

    -- Traseira: para-choque, lanternas quadradas e estepe na porta
    box(ctx, "RearBumper", Vector3.new(WIDTH + 0.4, 0.6, 0.5), CFrame.new(0, base + 0.2, -front - 0.25), C.Dark)
    for _, x in ipairs({ -(WIDTH / 2 - 0.45), WIDTH / 2 - 0.45 }) do
        box(ctx, "TaillightFrame", Vector3.new(0.75, 0.75, 0.12), CFrame.new(x, base + 1.05, -front - 0.05), C.Dark)
        light(ctx, "Taillight", Vector3.new(0.55, 0.55, 0.12), CFrame.new(x, base + 1.05, -front - 0.08), C.Taillight)
    end
    -- Estepe apoiado logo acima do para-choque: não entra nele e, como o círculo afina
    -- embaixo, as lanternas continuam à mostra mesmo com os pneus no máximo
    local spare = CFrame.new(0, base + 0.55 + dims.radius, -front - 0.55) * ALONG_Z
    cylinder(ctx, "SpareTire", 0.8, dims.radius * 2, spare, C.Tire)
    cylinder(ctx, "SpareRim", 0.85, dims.radius * 1.2, spare, C.Dark)
    cylinder(ctx, "SpareHub", 0.9, dims.radius * 0.45, spare, C.Chrome, Enum.Material.Metal)

    -- Bagageiro no teto (com mala)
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
        box(ctx, "Luggage", Vector3.new(1.5, 0.9, 1.3), CFrame.new(-1.2, rackY + 0.55, cabinMid + 0.6), Color3.fromRGB(240, 175, 40))
        box(ctx, "LuggageStrap", Vector3.new(1.55, 0.95, 0.2), CFrame.new(-1.2, rackY + 0.55, cabinMid + 0.6), C.WoodDark)
    end

    -- Máximo: detalhes dourados e luz embaixo do carro
    if stage >= 5 then
        for _, x in ipairs({ -(WIDTH / 2 + 0.04), WIDTH / 2 + 0.04 }) do
            -- Acima das maçanetas; o topo não coincide com o dos frisos das portas (piscava)
            box(ctx, "GoldStripe", Vector3.new(0.06, 0.16, LENGTH - 1), CFrame.new(x, base + 1.5, 0), C.Yellow, Enum.Material.Neon)
        end
        local glow = box(ctx, "Underglow", Vector3.new(WIDTH - 0.6, 0.1, LENGTH - 1.5), CFrame.new(0, base - 0.05, 0), C.Yellow, Enum.Material.Neon)
        glow.Transparency = 0.3
    end

    -- Banco do motorista e volante (baixos, para a cabeça caber sob o teto)
    box(ctx, "SeatCushion", Vector3.new(1.4, 0.4, 1.4), CFrame.new(1.1, base + 1.1, -0.6), C.Dark)
    box(ctx, "SeatBack", Vector3.new(1.4, 1.5, 0.35), CFrame.new(1.1, base + 1.9, -1.4), C.Dark)
    cylinder(ctx, "SteeringWheel", 0.15, 0.9, CFrame.new(1.1, beltLine + 0.4, 0.4) * ALONG_Z * CFrame.Angles(0, 0, math.rad(20)), C.Dark)

    local topY = opts.hasRack and rackY + 0.1 or roofY + 0.15
    return {
        engine = CFrame.new(0, beltLine - 0.45, (front + cabinFront) / 2),
        rear = CFrame.new(0, topY, cabinBack + 1.3),
        -- Galão no teto, atrás (no bagageiro quando houver). Na traseira ele atravessava o
        -- estepe e cobria a lanterna: não há espaço livre ao lado do estepe.
        tank = CFrame.new(1.3, topY, cabinBack + 0.9),
        top = CFrame.new(0, topY, cabinMid),
        roof = CFrame.new(0, topY, cabinFront - 0.2),
        front = CFrame.new(0, base + 0.3, front + 0.75),
        -- Assento baixo: o personagem sentado mede ~3,7 studs do assento ao topo do cabelo
        -- e precisa caber sob o teto (folga de ~0,2 stud com cabelo comum). O assento fica onde
        -- sempre esteve para não mexer no equilíbrio do carro na corrida.
        seat = CFrame.new(1.1, base + 0.6, -0.6),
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
    local rimMaterial = config.wheelStyle == "glow" and Enum.Material.Neon or Enum.Material.SmoothPlastic
    cylinder(wheelCtx, "Rim", width + 0.04, radius * 1.25, cframe, config.rimColor or C.Chrome, rimMaterial)
    cylinder(wheelCtx, "Hubcap", width + 0.1, radius * 0.5, cframe, C.Chrome, Enum.Material.Metal)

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

-- Faixa de nível: 1 (níveis 1-3), 2 (4-6), 3 (7-9), 4 (nível 10)
local function tier(level)
    if level >= 10 then return 4 end
    return math.ceil(level / 3)
end

local RIM_BY_TIER = { Color3.fromRGB(125, 130, 142), C.Chrome, Color3.fromRGB(255, 160, 30), Color3.fromRGB(255, 200, 40) }
local ENGINE_BY_TIER = { "basic", "turbo", "v4", "v4" }
local FUEL_BY_TIER = { "can", "cans", "barrel", "barrel" }

local LIFT_PER_SUSPENSION_LEVEL = 0.06
local WIDTH_PER_TIRE_LEVEL = 0.06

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

    local tireLevel = VehicleStats.GetLevel(levels, "pneus")
    local tireTier = tier(tireLevel)
    local wheelSpec = {
        radius = stats.wheelRadius,
        width = 1.0 + WIDTH_PER_TIRE_LEVEL * (tireLevel - 1),
        rimColor = RIM_BY_TIER[tireTier],
        wheelStyle = (vehicle.offroadTires or tireTier >= 2) and "offroad" or "basic",
    }

    local model = Instance.new("Model")
    model.Name = "Car"

    local radius = wheelSpec.radius
    local dims = {
        radius = radius,
        wheelWidth = wheelSpec.width,
        wheelX = WIDTH / 2 + wheelSpec.width / 2 + 0.05,
        lift = LIFT_PER_SUSPENSION_LEVEL * (VehicleStats.GetLevel(levels, "suspensao") - 1),
    }

    -- Chassi: a única peça da carroceria que tem massa e colisão (invisível)
    local chassis = Instance.new("Part")
    chassis.Name = "Chassis"
    chassis.Size = Vector3.new(WIDTH - 0.4, 0.8, LENGTH - 1)
    chassis.CFrame = CFrame.new(0, radius + 0.1 + dims.lift, 0)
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
    seatSpot.Parent = chassis

    buildEngine(ctx, mounts.engine, { engineStyle = ENGINE_BY_TIER[tier(VehicleStats.GetLevel(levels, "motor"))] })
    buildFuel(ctx, mounts, { fuelStyle = FUEL_BY_TIER[tier(VehicleStats.GetLevel(levels, "tanque"))] })
    -- Iluminação: barra de luzes no teto (2+), barra maior (4+), giroflex âmbar (5)
    if lightsLevel >= 2 then
        local count = lightsLevel >= 4 and 4 or 3
        local width = count * 1.0 + 0.4
        box(ctx, "LightBar", Vector3.new(width, 0.4, 0.5), mounts.roof * CFrame.new(0, 0.2, 0), C.Dark)
        for i = 1, count do
            local x = (i - (count + 1) / 2) * 1.0
            light(ctx, "RoofLight", Vector3.new(0.75, 0.32, 0.2), mounts.roof * CFrame.new(x, 0.2, 0.2), C.White)
        end
        if lightsLevel >= 5 then
            -- Encostados nas pontas da barra (antes ficavam soltos no ar, 0,1 stud afastados)
            for _, x in ipairs({ -(width / 2 + 0.2), width / 2 + 0.2 }) do
                light(ctx, "Beacon", Vector3.new(0.4, 0.4, 0.4), mounts.roof * CFrame.new(x, 0.25, 0), C.Amber)
            end
        end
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
