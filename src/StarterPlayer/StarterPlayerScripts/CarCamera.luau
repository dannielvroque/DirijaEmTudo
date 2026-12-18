--[[
    CarCamera.luau (StarterPlayerScripts)
    Câmera da corrida, só no cliente. Pedido do dono (2026-12-18): câmera interna com ângulo
    bem grande, dando para ver os retrovisores (sem efeito neles: é só peça, não reflete nada).

    Modos:
    - "Atras":   a câmera padrão do Roblox atrás do carro (a de sempre; é a do começo)
    - "Interna": na altura dos olhos do motorista, olhando para a frente do jipe, FOV bem aberto

    - A escolha fica guardada nesta sessão (variável do módulo) e vale para a próxima corrida.
    - Frente do jipe = +Z do chassi (o LookVector de uma Part é o −Z): a câmera gira 180° no Y.
    - Segue o chassi num BindToRenderStep simples. A direção (giro no Y) segue quase na hora; a
      inclinação (frente/lado) e o sobe-e-desce da suspensão são suavizados, para não enjoar.
    - Esconde a cabeça, o rosto e os acessórios do próprio boneco só para este jogador.
    - Stop devolve tudo como estava (CameraType Custom, FOV, cabeça visível), para a câmera
      da garagem (GarageView, "GarageCamera") assumir sem briga.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CarCamera = {}

CarCamera.BEHIND = "Atras"
CarCamera.INSIDE = "Interna"

local BIND_NAME = "CarCamera"
local FLIP = CFrame.Angles(0, math.pi, 0) -- o −Z da câmera passa a apontar para o +Z do chassi

-- FOV (vertical, como o Roblox mede). Parte de 95° e abre mais em telas estreitas (tablet 4:3)
-- até a metade do campo horizontal chegar em MIN_HALF_WIDTH: assim os dois retrovisores
-- (o da direita fica a ~57° do centro) e o painel aparecem em 16:9, celular e tablet.
local BASE_FOV = 95
local MAX_FOV = 110
local MIN_HALF_WIDTH = math.rad(62)

-- Olhos: na frente do rosto e um pouco para o centro do carro (a cabeça fica escondida),
-- para caber o retrovisor do lado do passageiro. Medido pela cabeça do boneco sentado, no
-- espaço do chassi; sem cabeça, usa a medida do avatar padrão (cabeça 3,2 acima do SeatSpot).
local EYE_FROM_HEAD = Vector3.new(-0.3, 0, 0.25)    -- centro (−X), para a frente (+Z)
local LOOK_DOWN = math.rad(8) -- olha um pouco para baixo: painel e velocímetro entram na tela
local DEFAULT_HEAD = Vector3.new(0, 3.2, -0.2)      -- cabeça em relação ao SeatSpot
local MIN_EYE_HEIGHT, MAX_EYE_HEIGHT = 2.0, 3.6     -- acima do SeatSpot (não afunda nem sai pelo teto)
local WINDSHIELD_FADE = 0.75 -- por dentro o vidro azul tingia a estrada: fica mais claro só para quem dirige

-- Suavização (por segundo; quanto maior, mais rápido segue)
local YAW_RATE = 40      -- direção: praticamente na hora
local TILT_RATE = 7      -- inclinação frente/lado
local TILT_SCALE = 0.8   -- só 80% da inclinação do chassi chega na câmera
local BOB_RATE = 10      -- sobe-e-desce da suspensão
local BOB_MAX = 0.5      -- a câmera nunca fica mais que isso longe da altura real
local SNAP_ANGLE = math.rad(60) -- giro brusco (capotou, guincho): pula direto, sem suavizar

local localPlayer = Players.LocalPlayer
local mode = CarCamera.BEHIND
local suspended = false  -- a pé (caçando bichos): a câmera interna sai e volta ao sentar
local session = nil      -- { car, chassis, seatSpot, inside, ... }
local listeners = {}

local function notify()
    for _, callback in ipairs(listeners) do
        task.spawn(callback, mode)
    end
end

-- Partes do boneco que tapariam a câmera: cabeça (com rosto) e acessórios (chapéu, cabelo...)
local function headParts(character)
    local parts = {}
    if not character then return parts end
    local head = character:FindFirstChild("Head")
    if head then
        table.insert(parts, head)
        for _, child in ipairs(head:GetDescendants()) do
            if child:IsA("Decal") then table.insert(parts, child) end
        end
    end
    for _, child in ipairs(character:GetChildren()) do
        if child:IsA("Accessory") then
            for _, item in ipairs(child:GetDescendants()) do
                if item:IsA("BasePart") or item:IsA("Decal") then table.insert(parts, item) end
            end
        end
    end
    return parts
end

local function setHidden(parts, hidden)
    local value = hidden and 1 or 0
    for _, part in ipairs(parts) do
        if part.Parent then part.LocalTransparencyModifier = value end
    end
end

local function fieldOfView(camera)
    local viewport = camera.ViewportSize
    local aspect = viewport.Y > 0 and viewport.X / viewport.Y or 16 / 9
    local needed = math.deg(2 * math.atan(math.tan(MIN_HALF_WIDTH) / aspect))
    return math.clamp(math.max(BASE_FOV, needed), BASE_FOV, MAX_FOV)
end

-- Onde ficam os olhos, no espaço do chassi. Usa a altura da cabeça do boneco sentado
-- (avatares têm tamanhos diferentes), limitada para não sair pelo teto nem afundar no banco.
local function eyeOffset(s)
    local seatPos = s.seatSpot.Position
    local headPos = seatPos + DEFAULT_HEAD
    local character = localPlayer.Character
    local head = character and character:FindFirstChild("Head")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if head and humanoid and humanoid.SeatPart and humanoid.SeatPart:IsDescendantOf(s.car) then
        local measured = s.chassis.CFrame:PointToObjectSpace(head.Position)
        -- Só aceita a medida se a cabeça estiver mesmo perto do banco
        if (measured - headPos).Magnitude < 2 then
            headPos = measured
        end
    end
    -- Suspensão alta: a carroceria (painel, capô) sobe mais que o banco; os olhos sobem junto
    local lift = s.seatSpot:GetAttribute("EyeLift") or 0
    local eye = headPos + EYE_FROM_HEAD + Vector3.new(0, lift, 0)
    return Vector3.new(eye.X, math.clamp(eye.Y, seatPos.Y + lift + MIN_EYE_HEIGHT, seatPos.Y + lift + MAX_EYE_HEIGHT), eye.Z)
end

local function angleDelta(target, current)
    return (target - current + math.pi) % (2 * math.pi) - math.pi
end

local function insideStep(s, dt)
    local camera = Workspace.CurrentCamera
    if not camera or not s.chassis.Parent then return end
    camera.CameraType = Enum.CameraType.Scriptable

    -- Mede a cabeça de novo enquanto o boneco ainda está sentando (só no começo)
    if s.measureFor > 0 then
        s.measureFor -= dt
        s.offset = eyeOffset(s)
    end

    local target = s.chassis.CFrame * CFrame.new(s.offset) * FLIP
    local pitch, yaw, roll = target:ToOrientation()
    pitch *= TILT_SCALE
    roll *= TILT_SCALE
    local position = target.Position

    local cam = s.cam
    if not cam or math.abs(angleDelta(yaw, cam.yaw)) > SNAP_ANGLE then
        cam = { yaw = yaw, pitch = pitch, roll = roll, y = position.Y }
        s.cam = cam
    else
        local yawBlend = 1 - math.exp(-YAW_RATE * dt)
        local tiltBlend = 1 - math.exp(-TILT_RATE * dt)
        local bobBlend = 1 - math.exp(-BOB_RATE * dt)
        cam.yaw += angleDelta(yaw, cam.yaw) * yawBlend
        cam.pitch += (pitch - cam.pitch) * tiltBlend
        cam.roll += (roll - cam.roll) * tiltBlend
        cam.y += (position.Y - cam.y) * bobBlend
        cam.y = math.clamp(cam.y, position.Y - BOB_MAX, position.Y + BOB_MAX)
    end

    local cframe = CFrame.new(position.X, cam.y, position.Z) * CFrame.fromOrientation(cam.pitch, cam.yaw, cam.roll)
        * CFrame.Angles(-LOOK_DOWN, 0, 0)
    camera.FieldOfView = fieldOfView(camera)
    camera.CFrame = cframe
    -- Foco à frente: o controle de transparência do Roblox mede a distância câmera→foco e,
    -- com o foco longe, não apaga o corpo do boneco (só a cabeça some, por nossa conta)
    camera.Focus = cframe * CFrame.new(0, 0, -10)

    -- O Roblox pode trocar os acessórios ou repor a transparência: reaplica (são poucas peças)
    setHidden(s.hidden, true)
end

local function enterInside(s)
    if s.inside then return end
    local camera = Workspace.CurrentCamera
    s.inside = true
    s.cam = nil
    s.savedFov = camera and camera.FieldOfView or 70
    s.measureFor = 1.5
    s.offset = eyeOffset(s)
    s.hidden = headParts(localPlayer.Character)
    s.glass = {}
    for _, part in ipairs(s.car:GetChildren()) do
        if part.Name == "Windshield" and part:IsA("BasePart") then
            part.LocalTransparencyModifier = WINDSHIELD_FADE
            table.insert(s.glass, part)
        end
    end
    RunService:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Camera.Value + 1, function(dt)
        insideStep(s, dt)
    end)
end

local function leaveInside(s)
    if not s.inside then return end
    s.inside = false
    RunService:UnbindFromRenderStep(BIND_NAME)
    setHidden(s.hidden or {}, false)
    s.hidden = nil
    for _, part in ipairs(s.glass or {}) do
        part.LocalTransparencyModifier = 0
    end
    s.glass = nil
    local camera = Workspace.CurrentCamera
    if camera then
        camera.CameraType = Enum.CameraType.Custom
        camera.FieldOfView = s.savedFov or 70
    end
end

-- Aplica o modo atual à corrida em andamento (se o carro já apareceu)
local function apply()
    local s = session
    if not s or not s.chassis then return end
    if mode == CarCamera.INSIDE and not suspended then
        enterInside(s)
    else
        leaveInside(s)
    end
end

-- ==================== API ====================

-- Começa a corrida: espera o carro do jogador aparecer em Workspace.Runs e aplica o modo guardado
function CarCamera.Start()
    CarCamera.Stop()
    local s = {}
    session = s
    task.spawn(function()
        local carName = "Car_" .. localPlayer.UserId
        local deadline = os.clock() + 15
        while session == s and os.clock() < deadline do
            local runs = Workspace:FindFirstChild("Runs")
            local car = runs and runs:FindFirstChild(carName)
            local chassis = car and car.PrimaryPart
            local seatSpot = chassis and chassis:FindFirstChild("SeatSpot")
            if seatSpot then
                s.car, s.chassis, s.seatSpot = car, chassis, seatSpot
                apply()
                return
            end
            task.wait(0.2)
        end
    end)
end

-- Fim da corrida (resultado ou garagem): devolve a câmera padrão
function CarCamera.Stop()
    local s = session
    session = nil
    if s then leaveInside(s) end
end

-- Troca Atrás ↔ Interna; vale já (se estiver correndo) e nas próximas corridas
function CarCamera.Toggle()
    mode = (mode == CarCamera.INSIDE) and CarCamera.BEHIND or CarCamera.INSIDE
    apply()
    notify()
    return mode
end

-- A pé: devolve a câmera padrão (segue o boneco) sem trocar o modo escolhido; ao sentar, volta
function CarCamera.SetSuspended(value)
    suspended = value
    apply()
end

function CarCamera.GetMode()
    return mode
end

-- callback(mode) quando o modo muda
function CarCamera.OnChanged(callback)
    table.insert(listeners, callback)
end

return CarCamera
