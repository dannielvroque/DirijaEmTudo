--[[
    ShopCamera.luau (StarterPlayerScripts)
    Câmera da Loja (substitui a câmera da garagem, que saiu em 2026-12-18): ao abrir a Loja, a câmera
    vai para o JIPE REAL estacionado na base do jogador (o servidor refaz o jipe a cada compra, então
    o upgrade aparece nele na hora). Só visual, só neste cliente.

    - Enquadra o jipe pelo tamanho dele (o jipe no máximo é bem maior), de frente e um pouco de lado,
      com o cercadinho e a placa ao fundo.
    - SetFocus: a BaseUI diz onde o jipe deve aparecer na tela (no espaço livre ao lado do painel) e a
      câmera gira de leve para lá.
    - Personagem parado e escondido só para este jogador enquanto a Loja está aberta (ele fica na
      frente do jipe), e o analógico/pular do celular somem (cobririam o painel).
    - Celebrate: comemoração da compra (pulinho, brilho, faíscas e som) no jipe novo.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local ShopCamera = {}

local CAMERA_BIND = "ShopCamera"
local CAMERA_OFFSET = Vector3.new(-10.5, 5.2, 13.5) -- em relação ao jipe (frente = +Z), para o jipe nível 1
local REFERENCE_HEIGHT = 8.5
local REFERENCE_SPAN = 11
local FOCUS_SPEED = 6
local BASE_FOV = 70
local MAX_FOV = 95

local SOUND_UPGRADE = "rbxassetid://112485797063762" -- "UI - Level Up" (Creator Store, gratuito)
local HOP_TIME = 0.45
local HOP_HEIGHT = 1.4
local SPARKLE_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local GOLD = Color3.fromRGB(255, 205, 60)

local localPlayer = Players.LocalPlayer
local visible = false
local getJeep = nil -- função que devolve o jipe do jogador na base (ou nil)
local savedWalkSpeed, savedJumpPower = nil, nil
local focusTarget, zoomTarget = 0.5, 1
local focusNow, zoomNow = 0.5, 1
local lastJeep, jeepSize, jeepPivot = nil, Vector3.new(REFERENCE_SPAN, REFERENCE_HEIGHT, REFERENCE_SPAN), nil
local hop = nil -- { model, start, pivot }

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

local function hideCharacter(hidden)
    local character = localPlayer.Character
    if not character then return end
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") or part:IsA("Decal") then
            part.LocalTransparencyModifier = hidden and 1 or 0
        end
    end
end

-- Câmera: afasta conforme o tamanho do jipe e gira de leve para ele aparecer em focusNow
local function cameraCFrame(camera, pivot)
    local span = math.max(jeepSize.X, jeepSize.Z)
    local fit = math.max(1, jeepSize.Y / REFERENCE_HEIGHT, span / REFERENCE_SPAN)
    -- O pivô do jipe é o centro do chassi (um pouco acima do chão)
    local target = pivot.Position + Vector3.new(0, jeepSize.Y * 0.18, 0)
    local eye = (pivot * CFrame.new(CAMERA_OFFSET * fit)).Position
    camera.FieldOfView = math.clamp(BASE_FOV * zoomNow, BASE_FOV, MAX_FOV)
    local viewport = camera.ViewportSize
    local aspect = viewport.Y > 0 and viewport.X / viewport.Y or 16 / 9
    local tanHalfWidth = math.tan(math.rad(camera.FieldOfView) / 2) * aspect
    local yaw = math.atan((focusNow - 0.5) * 2 * tanHalfWidth)
    return CFrame.lookAt(eye, target) * CFrame.Angles(0, yaw, 0)
end

local function updateHop()
    if not hop then return end
    local t = (os.clock() - hop.start) / HOP_TIME
    if t >= 1 or not hop.model.Parent then
        if hop.model.Parent then hop.model:PivotTo(hop.pivot) end
        hop = nil
        return
    end
    hop.model:PivotTo(hop.pivot + Vector3.new(0, HOP_HEIGHT * math.sin(math.pi * t), 0))
end

-- getter() devolve o Model do jipe do jogador na base
function ShopCamera.SetJeepGetter(getter)
    getJeep = getter
end

function ShopCamera.IsOpen()
    return visible
end

function ShopCamera.Show()
    if visible then return end
    visible = true
    freezeCharacter(true)
    GuiService.TouchControlsEnabled = false
    RunService:BindToRenderStep(CAMERA_BIND, Enum.RenderPriority.Camera.Value + 1, function(dt)
        local jeep = getJeep and getJeep()
        local camera = workspace.CurrentCamera
        if not jeep or not jeep.PrimaryPart then return end
        if jeep ~= lastJeep then
            lastJeep = jeep
            jeepSize = jeep:GetExtentsSize()
            jeepPivot = jeep:GetPivot()
        end
        camera.CameraType = Enum.CameraType.Scriptable
        local blend = math.min(1, dt * FOCUS_SPEED)
        focusNow += (focusTarget - focusNow) * blend
        zoomNow += (zoomTarget - zoomNow) * blend
        camera.CFrame = cameraCFrame(camera, jeepPivot)
        camera.Focus = CFrame.new(jeepPivot.Position) -- o terreno refina perto do foco
        updateHop()
        hideCharacter(true)
    end)
end

function ShopCamera.Hide()
    if not visible then return end
    visible = false
    RunService:UnbindFromRenderStep(CAMERA_BIND)
    local camera = workspace.CurrentCamera
    camera.CameraType = Enum.CameraType.Custom
    camera.FieldOfView = BASE_FOV
    freezeCharacter(false)
    GuiService.TouchControlsEnabled = true
    hideCharacter(false)
    if hop and hop.model.Parent then hop.model:PivotTo(hop.pivot) end
    hop = nil
end

-- Onde o jipe deve aparecer na tela: screenX de 0 (esquerda) a 1 (direita); zoom >= 1 afasta
function ShopCamera.SetFocus(screenX, zoom)
    focusTarget = math.clamp(screenX or 0.5, 0.2, 0.8)
    zoomTarget = math.max(1, zoom or 1)
end

-- Comemoração da compra no jipe (o novo, já refeito pelo servidor): pulinho, brilho, faíscas e som
function ShopCamera.Celebrate(jeep)
    if not jeep or not jeep.Parent then return end
    local pivot = jeep:GetPivot()
    hop = { model = jeep, start = os.clock(), pivot = pivot }
    local size = jeep:GetExtentsSize()

    local highlight = Instance.new("Highlight")
    highlight.FillColor = GOLD
    highlight.OutlineColor = GOLD
    highlight.FillTransparency = 0.35
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.Occluded
    highlight.Parent = jeep
    local fade = TweenService:Create(highlight, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        { FillTransparency = 1, OutlineTransparency = 1 })
    fade:Play()
    fade.Completed:Once(function()
        highlight:Destroy()
    end)

    -- Faíscas saindo do jipe (peça invisível solta no mundo, só neste cliente; some sozinha)
    local holder = Instance.new("Part")
    holder.Name = "UpgradeSparkles"
    holder.Anchored = true
    holder.CanCollide = false
    holder.CanQuery = false
    holder.CanTouch = false
    holder.Transparency = 1
    holder.Size = Vector3.new(size.X * 0.6, 1, size.Z * 0.6)
    holder.CFrame = CFrame.new(pivot.Position + Vector3.new(0, size.Y * 0.3, 0))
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
    end
end)

return ShopCamera
