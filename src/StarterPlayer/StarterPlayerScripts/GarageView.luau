--[[
    GarageView.luau (StarterPlayerScripts)
    Cena 3D da garagem no cliente: o veículo do jogador em exibição no elevador,
    girando devagar, com câmera fixa. Só visual (cada jogador vê o próprio carro).

    - A câmera enquadra o carro pelo tamanho dele (o jipe no máximo é bem maior).
    - SetFocus: a GarageUI diz onde o carro deve aparecer na tela (para não ficar atrás
      do painel aberto) e a câmera desliza de lado.
    - Celebrate: comemoração da compra (pulinho no elevador, brilho, faíscas e som).
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Config")
local GarageConfig = require(Config:WaitForChild("GarageConfig"))
local CustomizationConfig = require(Config:WaitForChild("CustomizationConfig"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarFactory = require(Shared:WaitForChild("CarFactory"))

local GarageView = {}

local CAMERA_BIND = "GarageCamera"
local TURN_SPEED = math.rad(12) -- graus por segundo do elevador girando

-- Enquadramento: medidas do jipe nível 1 (a câmera da GarageConfig foi feita para ele)
local REFERENCE_HEIGHT = 8.5
local REFERENCE_SPAN = 11
local FOCUS_SPEED = 6 -- quão rápido a câmera desliza para o novo enquadramento
local BASE_FOV = 70
local MAX_FOV = 85

-- Comemoração da compra
local SOUND_UPGRADE = "rbxassetid://112485797063762" -- "UI - Level Up" (Creator Store, gratuito)
local HOP_TIME = 0.45
local HOP_HEIGHT = 1.4
local SPARKLE_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local GOLD = Color3.fromRGB(255, 205, 60)

local localPlayer = Players.LocalPlayer
local displayCar = nil
local angle = math.rad(-30)
local visible = false
local savedWalkSpeed, savedJumpPower = nil, nil

local function freezeCharacter(frozen)
    local character = localPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid then return end
    if frozen then
        savedWalkSpeed = savedWalkSpeed or humanoid.WalkSpeed
        savedJumpPower = savedJumpPower or humanoid.JumpPower
        humanoid.WalkSpeed = 0
        humanoid.JumpPower = 0
    elseif savedWalkSpeed then
        humanoid.WalkSpeed = savedWalkSpeed
        humanoid.JumpPower = savedJumpPower
        savedWalkSpeed, savedJumpPower = nil, nil
    end
end

-- Analógico e botão de pular do celular escondidos na garagem: o personagem fica parado
-- e eles cobriam o menu. Só esconde a interface de toque; os controles continuam ligados,
-- porque o servidor senta o personagem no carro antes de o cliente sair da garagem e,
-- com o ControlModule desligado nesse momento, o carro não recebia o acelerador.
local function setControlsEnabled(enabled)
    GuiService.TouchControlsEnabled = enabled
end

-- Esconde o personagem só para este jogador enquanto está na garagem (ele fica atrás do carro)
local function hideCharacter(hidden)
    local character = localPlayer.Character
    if not character then return end
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") or part:IsA("Decal") then
            part.LocalTransparencyModifier = hidden and 1 or 0
        end
    end
end

local displayGroundOffset = 0 -- altura do pivô (centro do chassi) acima do chão
local displaySize = Vector3.new(REFERENCE_SPAN, REFERENCE_HEIGHT, REFERENCE_SPAN)
local hopStart = nil -- os.clock() do começo do pulinho

-- Onde o carro deve aparecer na tela (0..1 na horizontal) e afastamento extra pedido pela UI
local focusTarget, zoomTarget = 0.5, 1
local focusNow, zoomNow = 0.5, 1

local function hopOffset()
    if not hopStart then return 0 end
    local t = (os.clock() - hopStart) / HOP_TIME
    if t >= 1 then
        hopStart = nil
        return 0
    end
    return HOP_HEIGHT * math.sin(math.pi * t)
end

-- Rodas apoiadas no elevador: o pivô do carro é o centro do chassi, não o chão
local function placeCar()
    if displayCar then
        displayCar:PivotTo(CFrame.new(GarageConfig.displayPosition) * CFrame.Angles(0, angle, 0)
            * CFrame.new(0, displayGroundOffset + hopOffset(), 0))
    end
end

-- Câmera: afasta conforme o tamanho do carro e gira de leve (sem sair do lugar, para não
-- atravessar a parede da garagem) para o carro aparecer em focusNow. O "zoom" pedido pela UI
-- abre o campo de visão.
local function cameraCFrame(camera)
    local span = math.max(displaySize.X, displaySize.Z)
    local fit = math.max(1, displaySize.Y / REFERENCE_HEIGHT, span / REFERENCE_SPAN)
    local target = GarageConfig.displayPosition + Vector3.new(0, displaySize.Y * 0.42, 0)
    local eye = target + (GarageConfig.cameraOffset - Vector3.new(0, 2.6, 0)) * fit
    camera.FieldOfView = math.clamp(BASE_FOV * zoomNow, BASE_FOV, MAX_FOV)
    local viewport = camera.ViewportSize
    local aspect = viewport.Y > 0 and viewport.X / viewport.Y or 16 / 9
    local tanHalfWidth = math.tan(math.rad(camera.FieldOfView) / 2) * aspect
    local yaw = math.atan((focusNow - 0.5) * 2 * tanHalfWidth)
    return CFrame.lookAt(eye, target) * CFrame.Angles(0, yaw, 0)
end

-- Redesenha o carro em exibição com o estado vindo do servidor
function GarageView.SetVehicle(state)
    if displayCar then
        displayCar:Destroy()
        displayCar = nil
    end
    if not state then return end

    local paint = CustomizationConfig.GetColor(state.colorId)
    local info
    displayCar, info = CarFactory.Build(state.vehicleId, state.levels, { color = paint and paint.color })
    displayGroundOffset = info.groundOffset
    displaySize = displayCar:GetExtentsSize()
    displayCar.Name = "DisplayCar"
    placeCar()
    displayCar.Parent = visible and workspace or nil
end

function GarageView.Show()
    if visible then return end
    visible = true
    if displayCar then
        displayCar.Parent = workspace
    end
    freezeCharacter(true)
    setControlsEnabled(false)

    RunService:BindToRenderStep(CAMERA_BIND, Enum.RenderPriority.Camera.Value + 1, function(dt)
        local camera = workspace.CurrentCamera
        camera.CameraType = Enum.CameraType.Scriptable
        local blend = math.min(1, dt * FOCUS_SPEED)
        focusNow += (focusTarget - focusNow) * blend
        zoomNow += (zoomTarget - zoomNow) * blend
        camera.CFrame = cameraCFrame(camera)
        angle += TURN_SPEED * dt
        placeCar()
        hideCharacter(true)
    end)
end

function GarageView.Hide()
    if not visible then return end
    visible = false
    RunService:UnbindFromRenderStep(CAMERA_BIND)
    workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
    workspace.CurrentCamera.FieldOfView = BASE_FOV
    freezeCharacter(false)
    setControlsEnabled(true)
    hideCharacter(false)
    if displayCar then
        displayCar.Parent = nil
    end
end

-- Onde o carro deve aparecer na tela: screenX de 0 (esquerda) a 1 (direita); zoom >= 1 afasta
function GarageView.SetFocus(screenX, zoom)
    focusTarget = math.clamp(screenX or 0.5, 0.2, 0.8)
    zoomTarget = math.max(1, zoom or 1)
end

-- Comemoração da compra: pulinho no elevador, brilho dourado, faíscas e som (curto, sem travar)
function GarageView.Celebrate()
    if not displayCar or not visible then return end
    hopStart = os.clock()

    local highlight = Instance.new("Highlight")
    highlight.FillColor = GOLD
    highlight.OutlineColor = GOLD
    highlight.FillTransparency = 0.35
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.Occluded
    highlight.Parent = displayCar
    local fade = TweenService:Create(highlight, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        { FillTransparency = 1, OutlineTransparency = 1 })
    fade:Play()
    fade.Completed:Once(function()
        highlight:Destroy()
    end)

    -- Faíscas saindo do carro (peça invisível solta no mundo, some sozinha)
    local holder = Instance.new("Part")
    holder.Name = "UpgradeSparkles"
    holder.Anchored = true
    holder.CanCollide = false
    holder.CanQuery = false
    holder.CanTouch = false
    holder.Transparency = 1
    holder.Size = Vector3.new(displaySize.X * 0.6, 1, displaySize.Z * 0.6)
    holder.CFrame = CFrame.new(GarageConfig.displayPosition + Vector3.new(0, displaySize.Y * 0.5, 0))
    holder.Parent = workspace
    local sparkles = Instance.new("ParticleEmitter")
    sparkles.Texture = SPARKLE_TEXTURE
    sparkles.Color = ColorSequence.new(GOLD, Color3.new(1, 1, 1))
    sparkles.LightEmission = 1
    sparkles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
    sparkles.Lifetime = NumberRange.new(0.6, 1.0)
    sparkles.Speed = NumberRange.new(8, 14)
    sparkles.SpreadAngle = Vector2.new(70, 70)
    sparkles.Acceleration = Vector3.new(0, -12, 0)
    sparkles.Rate = 0
    sparkles.Parent = holder
    sparkles:Emit(45)
    task.delay(1.5, function()
        holder:Destroy()
    end)

    local sound = Instance.new("Sound")
    sound.SoundId = SOUND_UPGRADE
    sound.Volume = 0.6
    sound.Parent = SoundService
    SoundService:PlayLocalSound(sound)
    task.delay(3, function()
        sound:Destroy()
    end)
end

localPlayer.CharacterAdded:Connect(function()
    if visible then
        task.wait(0.5)
        freezeCharacter(true)
        setControlsEnabled(false)
    end
end)

return GarageView
