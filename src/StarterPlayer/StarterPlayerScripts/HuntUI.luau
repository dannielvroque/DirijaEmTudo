--[[
    HuntUI.luau (StarterPlayerScripts)
    Captura de bichos a pé na corrida (dono, 2026-12-18), lado do cliente:

    - DESCER: com o jipe quase parado (PC: tecla E ou botão; controle: B). No celular o botão é o
      DESCER do MobileDrive, na mesma posição de sempre.
    - A pé: ATIRAR lança uma bolha do Lançador de Bolhas (clique ou F no PC, RT no controle, botão
      no celular); VOLTAR AO JIPE (R, Y, botão; ou o prompt "Entrar" perto do jipe).
    - MIRA (luneta): Q, LT ou o botão MIRA. Primeira pessoa com zoom (FOV menor), retícula, a
      raridade do bicho que está no centro e o aviso "Alcance máximo". No celular o ATIRAR vira um
      círculo grande à direita. Com a luneta, a bolha vai no bicho mais perto do centro dentro de
      AnimalsConfig.Blaster.scopeAssistAngle (mira assistida).
    - Sem luneta: no celular, no controle e na tecla F a bolha vai no bicho mais perto à frente
      (cone de aimAssistAngle), já antecipando para onde ele vai; no clique do mouse, onde o mouse aponta.
    - Coleira: a mais de leashWarn do jipe avisa; passou de leash, puxa de volta com suavidade.
    - Pílula "bicho perto" e a tela de captura (CaptureScreen) quando o servidor confirma.
    - Lançador de brinquedo grande e colorido (7 peças, sem colisão) segurado com as duas mãos
      (IKControl nos braços), só a pé; no jipe ele some.

    Entradas pelo Input Action System (InputContext/InputAction/InputBinding), criadas aqui. Quem
    decide acerto, captura e prêmio é o servidor (AnimalManager); aqui é só mira e visual.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local AnimalsConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("AnimalsConfig"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local UIStyle = require(script.Parent:WaitForChild("UIStyle"))
local AnimalView = require(script.Parent:WaitForChild("AnimalView"))
local CaptureScreen = require(script.Parent:WaitForChild("CaptureScreen"))

local HuntUI = {}

local C = UIStyle.Colors
local HUNT = AnimalsConfig.Hunt
local BLASTER = AnimalsConfig.Blaster
local LEASH_PULL = 6          -- por segundo: quão rápido a coleira traz de volta
local MOUSE_ASSIST = 4        -- studs: clique que passa perto de um bicho vai nele
local SCOPE_TWEEN = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local localPlayer = Players.LocalPlayer
local ui = {}
local active = false          -- corrida em andamento
local onFoot = false
local scoped = false          -- luneta aberta
local touchLayout = false
local callbacks = {}
local shotCounter = 0
local lastShot = 0
local blaster = nil           -- Model do lançador preso no boneco
local stepConnection = nil
local contexts = {}
local savedCamera = nil       -- { mode, minZoom, fov } antes de abrir a luneta

-- ==================== AJUDANTES ====================

local function getCharacter()
    local character = localPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    return character, humanoid, root
end

local function getCar()
    local runs = Workspace:FindFirstChild("Runs")
    local car = runs and runs:FindFirstChild("Car_" .. localPlayer.UserId)
    return car, car and car.PrimaryPart, car and car:FindFirstChild("DriverSeat")
end

local function flat(v)
    return Vector3.new(v.X, 0, v.Z)
end

local function carSpeed()
    local _, chassis = getCar()
    return chassis and flat(chassis.AssemblyLinearVelocity).Magnitude or math.huge
end

-- ==================== LANÇADOR (visual) ====================
-- Brinquedo grande e colorido (referências 06/07 só na ideia: arma de fantasia segurada com as
-- duas mãos). Cano azul comprido com faixas amarelas, boca de soprar bolha rosa, tanque de sabão
-- transparente em cima, cabo roxo e uma bolha pronta na ponta: 7 peças, sem colisão, sem massa.
-- Fica na altura do ombro, apontando para onde o boneco olha. As mãos vão até ele por IKControl
-- (direita no cabo, esquerda embaixo do cano), sem asset de animação. R15; no R6 o lançador
-- aparece igual e os braços ficam como estão.
-- Fica fora do personagem (Workspace) para continuar visível na luneta (a primeira pessoa
-- esconde as peças do personagem).

-- Medidas do R15 padrão (a partir do HumanoidRootPart): ombros a ~(±1, 1, 0) e braço com ~1,9 de
-- alcance. Antes o lançador ficava na altura da cabeça e o apoio a 2,3 do ombro esquerdo: o braço
-- esticava inteiro ("braço de zumbi") e a arma parecia solta. Agora fica no peito, um pouco à
-- direita, com o cabo e o apoio dentro do alcance de cada mão (cotovelos dobrados).
local BLASTER_OFFSET = CFrame.new(0.1, 0.5, -1.15)  -- no peito, à frente (quase no centro: a mão esquerda alcança)
local MUZZLE = CFrame.new(0, 0, -2.55)               -- ponta da boca, no espaço do cano
local GRIP = CFrame.new(0, -0.55, 0.75)              -- cabo (mão direita): ~1,3 do ombro direito
local SUPPORT = CFrame.new(0, -0.45, 0.05)           -- apoio embaixo do cano (mão esquerda): ~1,8 do ombro esquerdo
local ELBOW_POLE = Vector3.new(1.6, -1.2, 0.4)       -- cotovelos para fora e para baixo (X vira o lado)

local SCOPE_VIEW = CFrame.new(1.25, -1.15, -3.6)     -- na luneta: preso à câmera, só a ponta no canto de baixo

local ikControls = {}
local ikPoles = {}
local rootWeld = nil

local function blasterPart(model, size, offset, color, shape, material, transparency)
    local part = Instance.new("Part")
    if shape then part.Shape = shape end
    part.Size = size
    part.Color = color
    part.Material = material or Enum.Material.SmoothPlastic
    part.Transparency = transparency or 0
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.CastShadow = false
    part.Massless = true
    part:SetAttribute("Offset", offset)
    part.Parent = model
    return part
end

-- Mão que vai até um attachment do lançador (IKControl de posição, braço inteiro)
local function reach(humanoid, character, side, target)
    local upper = character:FindFirstChild(side .. "UpperArm")
    local hand = character:FindFirstChild(side .. "Hand")
    if not upper or not hand then return end -- R6: sem IK, só o lançador
    local ik = Instance.new("IKControl")
    ik.Name = "Lancador_" .. side
    ik.Type = Enum.IKControlType.Position
    ik.ChainRoot = upper
    ik.EndEffector = hand
    ik.Target = target
    ik.SmoothTime = 0.05
    -- Sem polo o cotovelo pode dobrar para cima ou para dentro do peito
    local root = character:FindFirstChild("HumanoidRootPart")
    if root then
        local pole = Instance.new("Attachment")
        pole.Name = "Cotovelo_" .. side
        pole.Position = Vector3.new(side == "Right" and ELBOW_POLE.X or -ELBOW_POLE.X, ELBOW_POLE.Y, ELBOW_POLE.Z)
        pole.Parent = root
        ik.Pole = pole
        table.insert(ikPoles, pole)
    end
    ik.Parent = humanoid
    table.insert(ikControls, ik)
end

local function attachBlaster()
    local character, humanoid, root = getCharacter()
    if blaster or not root or not humanoid then return end
    blaster = Instance.new("Model")
    blaster.Name = "LancadorDeBolhas"
    local along = CFrame.Angles(0, math.rad(90), 0) -- cilindro com o eixo para a frente
    local body = blasterPart(blaster, Vector3.new(3.4, 0.8, 0.8), CFrame.new(0, 0, -0.5) * along, Color3.fromRGB(50, 160, 255), Enum.PartType.Cylinder)
    blasterPart(blaster, Vector3.new(0.3, 0.95, 0.95), CFrame.new(0, 0, -0.9) * along, Color3.fromRGB(255, 215, 40), Enum.PartType.Cylinder)
    blasterPart(blaster, Vector3.new(0.3, 0.95, 0.95), CFrame.new(0, 0, -1.5) * along, Color3.fromRGB(255, 215, 40), Enum.PartType.Cylinder)
    blasterPart(blaster, Vector3.new(0.5, 1.5, 1.5), CFrame.new(0, 0, -2.3) * along, Color3.fromRGB(255, 105, 190), Enum.PartType.Cylinder)
    -- Tanque de sabão baixo e pequeno: mais alto ele ficava na frente do rosto
    blasterPart(blaster, Vector3.new(0.9, 0.9, 0.9), CFrame.new(0, 0.6, -0.2), Color3.fromRGB(150, 235, 255), Enum.PartType.Ball, Enum.Material.Glass, 0.3)
    local handle = blasterPart(blaster, Vector3.new(0.4, 1.0, 0.55), CFrame.new(0, -0.55, 0.75) * CFrame.Angles(math.rad(-15), 0, 0), Color3.fromRGB(150, 80, 230))
    blasterPart(blaster, Vector3.new(1, 1, 1), CFrame.new(0, 0, -2.75), Color3.fromRGB(170, 230, 255), Enum.PartType.Ball, Enum.Material.ForceField)
    local base = root.CFrame * BLASTER_OFFSET
    for _, part in ipairs(blaster:GetChildren()) do
        part.CFrame = base * part:GetAttribute("Offset")
        if part ~= body then
            local weld = Instance.new("WeldConstraint")
            weld.Part0 = body
            weld.Part1 = part
            weld.Parent = part
        end
    end
    local weld = Instance.new("WeldConstraint")
    weld.Part0 = root
    weld.Part1 = body
    weld.Parent = body
    rootWeld = weld
    blaster.PrimaryPart = body
    blaster.Parent = Workspace

    -- Pontos onde as mãos seguram. O Parent vem ANTES do WorldCFrame: sem peça, o WorldCFrame vira
    -- posição local e o alvo ia parar a centenas de studs (os braços apontavam para o nada)
    local grip = Instance.new("Attachment")
    grip.Name = "Cabo"
    grip.Parent = handle
    grip.WorldCFrame = base * GRIP
    local support = Instance.new("Attachment")
    support.Name = "Apoio"
    support.Parent = body
    support.WorldCFrame = base * SUPPORT
    reach(humanoid, character, "Right", grip)
    reach(humanoid, character, "Left", support)
end

-- Na luneta o lançador sai do ombro e fica preso à câmera (senão tapa a mira em primeira pessoa);
-- as mãos param de seguir (na primeira pessoa os braços nem aparecem)
local followCamera
local function setBlasterScoped(value)
    if not blaster or not rootWeld then return end
    local body = blaster.PrimaryPart
    for _, ik in ipairs(ikControls) do
        ik.Enabled = not value
    end
    if value then
        rootWeld.Enabled = false
        body.Anchored = true
        -- Depois da câmera, no mesmo quadro (sem tremer)
        RunService:BindToRenderStep("LancadorNaLuneta", Enum.RenderPriority.Camera.Value + 1, followCamera)
    else
        RunService:UnbindFromRenderStep("LancadorNaLuneta")
        local _, _, root = getCharacter()
        body.Anchored = false
        if root then
            body.CFrame = root.CFrame * BLASTER_OFFSET * body:GetAttribute("Offset")
        end
        rootWeld.Enabled = true
    end
end

followCamera = function()
    if not blaster or not blaster.PrimaryPart then return end
    local body = blaster.PrimaryPart
    body.CFrame = Workspace.CurrentCamera.CFrame * SCOPE_VIEW * body:GetAttribute("Offset")
end

local function detachBlaster()
    RunService:UnbindFromRenderStep("LancadorNaLuneta")
    rootWeld = nil
    for _, ik in ipairs(ikControls) do
        ik:Destroy()
    end
    table.clear(ikControls)
    for _, pole in ipairs(ikPoles) do
        pole:Destroy()
    end
    table.clear(ikPoles)
    if blaster then
        blaster:Destroy()
        blaster = nil
    end
end

-- Ponta da boca (de onde sai a bolha)
local function muzzle()
    local _, _, root = getCharacter()
    if not root then return nil end
    return (root.CFrame * BLASTER_OFFSET * MUZZLE).Position
end

-- ==================== MIRA ====================

-- Para onde mirar no bicho: o centro previsto na hora em que a bolha chega
local function leadAim(origin, target)
    local now = AnimalView.ServerNow()
    local center = target.center
    for _ = 1, 2 do
        local arrive = now + (center - origin).Magnitude / BLASTER.bubbleSpeed
        center = AnimalView.PredictCenter(target.id, arrive) or center
    end
    return center
end

-- Mira assistida sem luneta: bicho mais perto dentro do cone à frente da câmera
local function assistTarget(origin)
    local camera = Workspace.CurrentCamera
    local forward = flat(camera.CFrame.LookVector)
    forward = forward.Magnitude > 0.01 and forward.Unit or Vector3.zAxis
    local cosLimit = math.cos(math.rad(BLASTER.aimAssistAngle))
    local best, bestDistance = nil, math.huge
    for _, animal in ipairs(AnimalView.GetAnimals()) do
        local offset = animal.center - origin
        local distance = offset.Magnitude
        local planar = flat(offset)
        if distance <= BLASTER.range + animal.radius and planar.Magnitude > 0.1
            and planar.Unit:Dot(forward) >= cosLimit and distance < bestDistance then
            best, bestDistance = animal, distance
        end
    end
    return best, forward
end

-- Luneta: bicho mais perto do centro da tela (ângulo a partir da câmera), dentro da tolerância.
-- Devolve o bicho (qualquer distância) e se ele está ao alcance
local function scopeTarget(origin)
    local camera = Workspace.CurrentCamera
    local look = camera.CFrame.LookVector
    local best, bestAngle = nil, math.rad(BLASTER.scopeAssistAngle)
    for _, animal in ipairs(AnimalView.GetAnimals()) do
        local offset = animal.center - camera.CFrame.Position
        local distance = offset.Magnitude
        if distance > 0.5 then
            -- Bicho grande perto ocupa mais da tela: soma o tamanho dele na tolerância
            local angle = math.acos(math.clamp(offset.Unit:Dot(look), -1, 1)) - math.atan(animal.radius / distance)
            if angle < bestAngle then
                best, bestAngle = animal, angle
            end
        end
    end
    local inRange = best and (best.center - origin).Magnitude <= BLASTER.range + best.radius
    return best, inRange
end

-- Ponto para onde a câmera (ou o mouse) aponta no mundo
local function pointFromRay(ray)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { localPlayer.Character, Workspace:FindFirstChild("MyAnimals"), Workspace:FindFirstChild("Runs") }
    local hit = Workspace:Raycast(ray.Origin, ray.Direction * 400, params)
    return hit and hit.Position or (ray.Origin + ray.Direction * 400), hit ~= nil
end

-- Mouse: ponto que o mouse aponta; se passar perto de um bicho, vai nele
local function mouseTarget(origin)
    local camera = Workspace.CurrentCamera
    local mouse = UserInputService:GetMouseLocation()
    local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
    local best, bestDistance = nil, MOUSE_ASSIST
    for _, animal in ipairs(AnimalView.GetAnimals()) do
        local offset = animal.center - ray.Origin
        local along = offset:Dot(ray.Direction)
        local perpendicular = (offset - ray.Direction * along).Magnitude
        if along > 0 and perpendicular < bestDistance + animal.radius
            and (animal.center - origin).Magnitude <= BLASTER.range + animal.radius then
            best, bestDistance = animal, perpendicular
        end
    end
    if best then return best, nil end
    return nil, (pointFromRay(ray))
end

-- Lança uma bolha. mode = "mouse" (clique sem luneta), "assist" (celular, controle, tecla F)
-- ou qualquer um com a luneta aberta (aí manda o centro da tela)
local function shoot(mode)
    if not active or not onFoot or CaptureScreen.IsOpen() then return end
    local now = os.clock()
    if now - lastShot < BLASTER.cooldown then return end
    local _, humanoid, root = getCharacter()
    local origin = muzzle()
    if not humanoid or humanoid.Health <= 0 or not origin then return end
    lastShot = now

    local target, aimPoint, direction
    if scoped then
        local inRange
        target, inRange = scopeTarget(origin)
        if not inRange then target = nil end
        if not target then
            local camera = Workspace.CurrentCamera
            aimPoint = pointFromRay(Ray.new(camera.CFrame.Position, camera.CFrame.LookVector))
        end
    elseif mode == "mouse" then
        target, aimPoint = mouseTarget(origin)
    else
        local forward
        target, forward = assistTarget(origin)
        if not target then
            direction = forward -- sem bicho à frente: reto, na altura do bocal
        end
    end
    if target then
        direction = (leadAim(origin, target) - origin).Unit
    elseif aimPoint then
        direction = (aimPoint - origin).Unit
    end

    -- Vira o boneco para onde lançou (na luneta o boneco já olha para lá)
    local facing = flat(direction)
    if facing.Magnitude > 0.1 and not scoped then
        root.CFrame = CFrame.lookAt(root.Position, root.Position + facing)
    end

    shotCounter += 1
    local fromTip = muzzle() or origin
    AnimalView.LaunchBubble(shotCounter, fromTip, direction)
    Remotes.ShootBubble:FireServer(direction, target and target.id or nil, shotCounter)

    -- Botão "afunda" um pouquinho (retorno no celular)
    if ui.shootScale then
        ui.shootScale.Scale = 0.9
        TweenService:Create(ui.shootScale, TweenInfo.new(0.15), { Scale = 1 }):Play()
    end
end

-- ==================== LUNETA ====================

local function layoutShootButton()
    if not ui.shoot then return end
    if scoped then
        -- Círculo grande à direita, perto do polegar
        ui.shoot.Size = UDim2.fromOffset(150, 150)
        ui.shoot.Position = UDim2.new(1, -28, 0.62, 0)
        ui.shoot.AnchorPoint = Vector2.new(1, 0.5)
        ui.shootCorner.CornerRadius = UDim.new(0.5, 0)
        ui.shootLabel.TextSize = 28
    else
        ui.shoot.Size = UDim2.fromOffset(120, 100)
        ui.shoot.Position = UDim2.new(1, -150, 1, -24)
        ui.shoot.AnchorPoint = Vector2.new(1, 1)
        ui.shootCorner.CornerRadius = UDim.new(0, 20)
        ui.shootLabel.TextSize = 22
    end
    ui.shoot.Visible = active and onFoot and touchLayout
end

local function setScoped(value)
    if value == scoped then return end
    local camera = Workspace.CurrentCamera
    if value then
        if not (active and onFoot) or CaptureScreen.IsOpen() then return end
        scoped = true
        savedCamera = { mode = localPlayer.CameraMode, minZoom = localPlayer.CameraMinZoomDistance, fov = camera.FieldOfView }
        localPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
        -- A câmera de trás olha para baixo, para o boneco: a luneta abre na horizontal, para a frente
        local _, _, root = getCharacter()
        if root then
            local look = flat(camera.CFrame.LookVector)
            if look.Magnitude < 0.1 then look = flat(root.CFrame.LookVector) end
            task.defer(function()
                local head = camera.CFrame.Position
                camera.CFrame = CFrame.lookAt(head, head + look)
            end)
        end
        TweenService:Create(camera, SCOPE_TWEEN, { FieldOfView = BLASTER.scopeFov }):Play()
        ui.scope.Visible = true
        ui.aimLabel.Text = "SAIR DA MIRA"
        setBlasterScoped(true)
        if callbacks.scopeChanged then callbacks.scopeChanged(true) end
    else
        scoped = false
        local saved = savedCamera or { mode = Enum.CameraMode.Classic, minZoom = 0.5, fov = 70 }
        savedCamera = nil
        localPlayer.CameraMode = saved.mode
        -- Sair da primeira pessoa: empurra o zoom mínimo um instante e devolve
        localPlayer.CameraMinZoomDistance = 12
        task.delay(0.1, function()
            localPlayer.CameraMinZoomDistance = saved.minZoom
        end)
        TweenService:Create(camera, SCOPE_TWEEN, { FieldOfView = saved.fov }):Play()
        ui.scope.Visible = false
        ui.aimLabel.Text = "MIRA"
        setBlasterScoped(false)
        if callbacks.scopeChanged then callbacks.scopeChanged(false) end
    end
    layoutShootButton()
end

-- Retícula: raridade do bicho no centro e aviso de alcance
local function updateScope()
    local origin = muzzle()
    if not origin then return end
    local target, inRange = scopeTarget(origin)
    if target then
        local rarity = AnimalsConfig.GetRarity(target.config.rarity)
        ui.scopeRarity.Text = string.upper(rarity.name)
        ui.scopeRarity.TextColor3 = rarity.color
        ui.scopeRange.Visible = not inRange
        ui.scopeDot.BackgroundColor3 = inRange and C.Green or C.Red
    else
        ui.scopeRarity.Text = ""
        -- Mirando longe demais (nada ao alcance no centro)
        local camera = Workspace.CurrentCamera
        local point, hit = pointFromRay(Ray.new(camera.CFrame.Position, camera.CFrame.LookVector))
        ui.scopeRange.Visible = not hit or (point - origin).Magnitude > BLASTER.range
        ui.scopeDot.BackgroundColor3 = C.Red
    end
end

-- ==================== DESCER / VOLTAR ====================

-- Ao lado da porta do motorista, no chão, olhando para a frente do jipe
local function doorCFrame(car, chassis)
    local seatSpot = chassis:FindFirstChild("SeatSpot")
    local seatLocal = seatSpot and seatSpot.Position or Vector3.zero
    local side = seatLocal.X >= 0 and 1 or -1
    local point = chassis.CFrame:PointToWorldSpace(Vector3.new(side * (car:GetExtentsSize().X / 2 + 2.5), 0, seatLocal.Z))
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { car, localPlayer.Character }
    local hit = Workspace:Raycast(point + Vector3.new(0, 20, 0), Vector3.new(0, -60, 0), params)
    local stand = (hit and hit.Position or point) + Vector3.new(0, 3, 0)
    local forward = flat(chassis.CFrame:VectorToWorldSpace(Vector3.zAxis)).Unit
    return CFrame.lookAt(stand, stand + forward)
end

-- Descer: no cliente (o boneco é dele). Primeiro solta do banco e espera soltar de verdade; só
-- então leva o boneco para a porta. Mover o boneco ainda soldado puxava o jipe (tranco/inclinação).
local exiting = false
local function tryExit()
    if not active or onFoot or exiting then return end
    if carSpeed() > HUNT.exitMaxSpeed then
        callbacks.notify("Pare o jipe para descer")
        return
    end
    local character, humanoid = getCharacter()
    local car, chassis = getCar()
    if not humanoid or not humanoid.SeatPart or not chassis then return end
    exiting = true
    humanoid.Sit = false
    humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    task.spawn(function()
        local started = os.clock()
        while humanoid.SeatPart and os.clock() - started < 1.5 do
            task.wait()
        end
        task.wait(0.05)
        if not humanoid.SeatPart and character.Parent and chassis.Parent then
            character:PivotTo(doorCFrame(car, chassis))
        end
        exiting = false
    end)
end

-- O DESCER do celular (MobileDrive) usa o mesmo caminho
function HuntUI.TryExit()
    tryExit()
end

local function tryReturn()
    if not active or not onFoot then return end
    setScoped(false)
    Remotes.ReturnToVehicle:FireServer()
end

-- ==================== ENTRADAS (Input Action System) ====================

local function makeAction(context, name, bindings)
    local action = Instance.new("InputAction")
    action.Name = name
    action.Type = Enum.InputActionType.Bool
    for bindingName, value in pairs(bindings) do
        local binding = Instance.new("InputBinding")
        binding.Name = bindingName
        if typeof(value) == "EnumItem" then
            binding.KeyCode = value
        else
            binding.UIButton = value
        end
        binding.Parent = action
    end
    action.Parent = context
    return action
end

local function makeContext(name)
    local context = Instance.new("InputContext")
    context.Name = name
    context.Enabled = false
    return context
end

local function createInputs()
    local folder = Instance.new("Folder")
    folder.Name = "HuntInputs"

    -- A pé: bolha, luneta e voltar
    local foot = makeContext("Caca")
    local shootMouse = makeAction(foot, "BolhaMouse", { Mouse = Enum.KeyCode.MouseLeftButton })
    local shootAssist = makeAction(foot, "Bolha", { Teclado = Enum.KeyCode.F, Controle = Enum.KeyCode.ButtonR2, Toque = ui.shoot })
    local aim = makeAction(foot, "Mirar", { Teclado = Enum.KeyCode.Q, Controle = Enum.KeyCode.ButtonL2, Botao = ui.aim })
    local back = makeAction(foot, "VoltarAoJipe", { Teclado = Enum.KeyCode.R, Controle = Enum.KeyCode.ButtonY, Botao = ui.back })
    foot.Parent = folder

    -- No jipe: descer (no celular o botão é o do MobileDrive)
    local seat = makeContext("Jipe")
    local exit = makeAction(seat, "Descer", { Teclado = Enum.KeyCode.E, Controle = Enum.KeyCode.ButtonB, Botao = ui.exit })
    seat.Parent = folder

    folder.Parent = localPlayer:WaitForChild("PlayerScripts")
    contexts.foot, contexts.seat = foot, seat

    shootMouse.Pressed:Connect(function()
        -- Clique em botão da tela não é tiro (com a luneta o mouse fica preso no centro)
        if not scoped then
            local mouse = UserInputService:GetMouseLocation()
            local inset = GuiService:GetGuiInset()
            for _, gui in ipairs(localPlayer.PlayerGui:GetGuiObjectsAtPosition(mouse.X - inset.X, mouse.Y - inset.Y)) do
                if gui:IsA("GuiButton") and gui.Visible then return end
            end
        end
        shoot("mouse")
    end)
    shootAssist.Pressed:Connect(function() shoot("assist") end)
    aim.Pressed:Connect(function() setScoped(not scoped) end)
    back.Pressed:Connect(tryReturn)
    exit.Pressed:Connect(tryExit)
end

-- ==================== HUD ====================

local function createScope(parent)
    -- Tela da luneta: círculo limpo no meio e o resto escuro (borda grossa do próprio círculo)
    local scope = Instance.new("Frame")
    scope.Name = "Luneta"
    scope.BackgroundTransparency = 1
    scope.Size = UDim2.fromScale(1, 1)
    scope.Visible = false
    scope.ZIndex = 0
    scope.Parent = parent
    ui.scope = scope

    local lens = Instance.new("Frame")
    lens.BackgroundTransparency = 1
    lens.AnchorPoint = Vector2.new(0.5, 0.5)
    lens.Position = UDim2.fromScale(0.5, 0.5)
    lens.Size = UDim2.fromScale(0.86, 0.86)
    lens.Parent = scope
    local aspect = Instance.new("UIAspectRatioConstraint")
    aspect.AspectRatio = 1
    aspect.DominantAxis = Enum.DominantAxis.Height
    aspect.Parent = lens
    local round = Instance.new("UICorner")
    round.CornerRadius = UDim.new(0.5, 0)
    round.Parent = lens
    local dark = Instance.new("UIStroke")
    dark.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    dark.Color = Color3.fromRGB(6, 8, 16)
    dark.Thickness = 1600
    dark.Parent = lens
    local rim = Instance.new("Frame") -- aro colorido por dentro (cara de brinquedo)
    rim.BackgroundTransparency = 1
    rim.Size = UDim2.fromScale(1, 1)
    rim.Parent = lens
    local rimCorner = Instance.new("UICorner")
    rimCorner.CornerRadius = UDim.new(0.5, 0)
    rimCorner.Parent = rim
    local rimStroke = Instance.new("UIStroke")
    rimStroke.Color = Color3.fromRGB(60, 170, 255)
    rimStroke.Thickness = 6
    rimStroke.Parent = rim

    -- Retícula: duas linhas com um vão no meio e o ponto
    local function line(size, pos)
        local bar = Instance.new("Frame")
        bar.BorderSizePixel = 0
        bar.BackgroundColor3 = Color3.fromRGB(10, 12, 20)
        bar.BackgroundTransparency = 0.15
        bar.AnchorPoint = Vector2.new(0.5, 0.5)
        bar.Size = size
        bar.Position = pos
        bar.Parent = lens
    end
    line(UDim2.new(0.42, 0, 0, 3), UDim2.fromScale(0.25, 0.5))
    line(UDim2.new(0.42, 0, 0, 3), UDim2.fromScale(0.75, 0.5))
    line(UDim2.new(0, 3, 0.42, 0), UDim2.fromScale(0.5, 0.25))
    line(UDim2.new(0, 3, 0.42, 0), UDim2.fromScale(0.5, 0.75))
    local dot = Instance.new("Frame")
    dot.AnchorPoint = Vector2.new(0.5, 0.5)
    dot.Position = UDim2.fromScale(0.5, 0.5)
    dot.Size = UDim2.fromOffset(10, 10)
    dot.BackgroundColor3 = C.Red
    dot.Parent = lens
    UIStyle.Corner(dot, 5)
    ui.scopeDot = dot

    ui.scopeRarity = UIStyle.Label(lens, { text = "", size = 30, align = Enum.TextXAlignment.Left, dims = UDim2.new(0.45, 0, 0, 34), pos = UDim2.new(0.5, 14, 0.5, -40), strokeThickness = 3 })
    ui.scopeRange = UIStyle.Label(lens, { text = "ALCANCE MÁXIMO: " .. BLASTER.range .. " m", size = 20, color = C.Red, dims = UDim2.new(1, 0, 0, 24), pos = UDim2.new(0.5, 0, 0.5, 60), anchor = Vector2.new(0.5, 0) })
    ui.scopeRange.Visible = false
    UIStyle.Label(scope, { text = "Lance uma bolha num monstro!", size = 26, dims = UDim2.new(1, 0, 0, 30), pos = UDim2.new(0.5, 0, 0, 14), anchor = Vector2.new(0.5, 0) })
end

local function createHud(parent)
    createScope(parent)

    -- Botões (posições em applyLayout)
    local shootButton, shootLabel = UIStyle.Button(parent, "ATIRAR", Color3.fromRGB(60, 170, 255), { dims = UDim2.new(0, 120, 0, 100), anchor = Vector2.new(1, 1), textSize = 22, radius = 20 })
    shootButton.Visible = false
    ui.shoot, ui.shootLabel = shootButton, shootLabel
    ui.shootScale = shootButton:FindFirstChildOfClass("UIScale")
    ui.shootCorner = shootButton:FindFirstChildOfClass("UICorner")

    local aim, aimLabel = UIStyle.Button(parent, "MIRA", C.Purple, { dims = UDim2.new(0, 110, 0, 54), anchor = Vector2.new(1, 1), textSize = 18 })
    aim.Visible = false
    ui.aim, ui.aimLabel = aim, aimLabel

    local back = UIStyle.Button(parent, "VOLTAR AO JIPE", C.Green, { dims = UDim2.new(0, 170, 0, 34), anchor = Vector2.new(0, 1), textSize = 14 })
    back.Visible = false
    ui.back = back

    local exit = UIStyle.Button(parent, "DESCER", C.Green, { dims = UDim2.new(0, 110, 0, 34), pos = UDim2.new(0.5, -70, 1, -14), anchor = Vector2.new(1, 1), textSize = 14 })
    exit.Visible = false
    ui.exit = exit

    -- Pílula do bicho perto (abaixo da barra de checkpoint)
    local pill = Instance.new("Frame")
    pill.BackgroundColor3 = C.Panel
    pill.BackgroundTransparency = 0.1
    pill.Size = UDim2.new(0, 280, 0, 30)
    pill.Position = UDim2.new(0.5, 0, 0, 96)
    pill.AnchorPoint = Vector2.new(0.5, 0)
    pill.Visible = false
    pill.Parent = parent
    UIStyle.Corner(pill, 15)
    ui.pillStroke = UIStyle.Border(pill, 2, C.PanelEdge)
    ui.pill = pill
    ui.pillText = UIStyle.Label(pill, { text = "", size = 16, dims = UDim2.new(1, -12, 1, 0), pos = UDim2.new(0, 6, 0, 0) })

    -- Aviso da coleira
    ui.leash = UIStyle.Label(parent, { text = "", size = 22, color = C.Orange, dims = UDim2.new(0, 600, 0, 30), pos = UDim2.new(0.5, 0, 0.24, 0), anchor = Vector2.new(0.5, 0.5) })
end

-- Ícone do bicho mais perto + coleira + botão DESCER + luneta (a cada quadro, contas leves)
local pillTimer = 0
local function step(dt)
    if not active then return end
    local _, humanoid, root = getCharacter()
    local _, chassis, seat = getCar()
    if not root or not chassis then return end

    -- A pé ou no jipe?
    local seated = humanoid and humanoid.SeatPart ~= nil and humanoid.SeatPart == seat
    if seated == onFoot then
        HuntUI.SetOnFoot(not seated)
    end

    if not onFoot then
        -- DESCER só com o jipe quase parado (fora do celular: lá é o botão do MobileDrive)
        local slow = flat(chassis.AssemblyLinearVelocity).Magnitude <= HUNT.exitMaxSpeed
        ui.exit.Visible = slow and UserInputService.PreferredInput ~= Enum.PreferredInput.Touch
        ui.leash.Text = ""
    else
        -- Coleira: avisa e, passando do limite, traz de volta com suavidade
        local offset = flat(root.Position - chassis.Position)
        local distance = offset.Magnitude
        if distance > HUNT.leash - 1.5 then
            ui.leash.Text = "Longe demais do jipe! Volte para perto"
        elseif distance > HUNT.leashWarn then
            ui.leash.Text = "Não se afaste do jipe (" .. math.floor(HUNT.leash - distance) .. " m)"
        else
            ui.leash.Text = ""
        end
        if distance > HUNT.leash then
            local target = chassis.Position + offset.Unit * (HUNT.leash - 1)
            local pull = flat(target - root.Position) * math.min(1, dt * LEASH_PULL)
            root.CFrame += pull
        end
        if scoped then updateScope() end
    end

    -- Bicho perto (5x por segundo basta)
    pillTimer += dt
    if pillTimer >= 0.2 then
        pillTimer = 0
        local best, bestDistance = nil, HUNT.iconRange
        for _, animal in ipairs(AnimalView.GetAnimals()) do
            local distance = flat(animal.center - root.Position).Magnitude
            if distance < bestDistance then
                best, bestDistance = animal, distance
            end
        end
        if best and not scoped then
            local rarity = AnimalsConfig.GetRarity(best.config.rarity)
            local variant = AnimalsConfig.GetVariant(best.entry.variantId)
            local name = best.config.name .. ((variant and variant.id ~= "normal") and (" " .. variant.name) or "")
            ui.pillText.Text = "MONSTRO PERTO: " .. name .. " · " .. rarity.name .. " · " .. math.floor(bestDistance) .. " m"
            ui.pillText.TextColor3 = rarity.color
            ui.pillStroke.Color = rarity.color
            ui.pill.Visible = true
        else
            ui.pill.Visible = false
        end
    end
end

-- ==================== API ====================

-- Liga/desliga o modo a pé (botões, entradas, lançador, câmera)
function HuntUI.SetOnFoot(value)
    onFoot = value
    if not value then setScoped(false) end
    contexts.foot.Enabled = active and value
    contexts.seat.Enabled = active and not value
    ui.back.Visible = active and value
    ui.aim.Visible = active and value
    layoutShootButton()
    if value then
        ui.exit.Visible = false
        attachBlaster()
    else
        detachBlaster()
        ui.leash.Text = ""
    end
    if callbacks.onFootChanged then callbacks.onFootChanged(active and value) end
end

function HuntUI.IsOnFoot()
    return active and onFoot
end

-- Posições: no celular ATIRAR fica à esquerda do botão de pular do Roblox, MIRA à esquerda dele e
-- VOLTAR acima; no PC VOLTAR fica no lugar do botão Câmera (que some a pé), MIRA ao lado, e o
-- tiro é clique/F
function HuntUI.ApplyLayout(touch)
    touchLayout = touch
    if touch then
        ui.back.Size = UDim2.new(0, 120, 0, 44)
        ui.back.Position = UDim2.new(1, -150, 1, -136)
        ui.back.AnchorPoint = Vector2.new(1, 1)
        ui.aim.Size = UDim2.new(0, 100, 0, 64)
        ui.aim.Position = UDim2.new(1, -282, 1, -30)
    else
        ui.back.Size = UDim2.new(0, 170, 0, 34)
        ui.back.Position = UDim2.new(0.5, 70, 1, -14)
        ui.back.AnchorPoint = Vector2.new(0, 1)
        ui.aim.Size = UDim2.new(0, 130, 0, 34)
        ui.aim.Position = UDim2.new(0.5, -70, 1, -14) -- no lugar do DESCER (que some a pé)
    end
    layoutShootButton()
end

function HuntUI.Create(parent, newCallbacks)
    callbacks = newCallbacks or {}
    createHud(parent)
    createInputs()
    Remotes.AnimalUpdate.OnClientEvent:Connect(function(kind, data)
        AnimalView.Handle(kind, data)
        if kind == "capture" and active then
            setScoped(false)
            CaptureScreen.Show(data)
        end
    end)
end

function HuntUI.Start()
    active = true
    onFoot = false
    lastShot = 0
    AnimalView.Start()
    HuntUI.SetOnFoot(false)
    if stepConnection then stepConnection:Disconnect() end
    stepConnection = RunService.RenderStepped:Connect(step)
end

function HuntUI.Stop()
    setScoped(false)
    active = false
    if stepConnection then
        stepConnection:Disconnect()
        stepConnection = nil
    end
    HuntUI.SetOnFoot(false)
    ui.exit.Visible = false
    ui.pill.Visible = false
    AnimalView.Stop()
end

-- Medição (testes): bichos e peças de bicho agora
function HuntUI.Stats()
    return AnimalView.Stats()
end

return HuntUI
