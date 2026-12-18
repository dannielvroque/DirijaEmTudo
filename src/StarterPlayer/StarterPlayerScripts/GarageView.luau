--[[
    GarageView.luau (StarterPlayerScripts)
    Cena 3D da garagem no cliente: o veículo do jogador em exibição no elevador,
    girando devagar, com câmera fixa. Só visual (cada jogador vê o próprio carro).
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Config")
local GarageConfig = require(Config:WaitForChild("GarageConfig"))
local CustomizationConfig = require(Config:WaitForChild("CustomizationConfig"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarFactory = require(Shared:WaitForChild("CarFactory"))

local GarageView = {}

local CAMERA_BIND = "GarageCamera"
local TURN_SPEED = math.rad(12) -- graus por segundo do elevador girando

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

-- Controles do personagem (analógico e botão de pular no celular) desligados na garagem:
-- o personagem fica parado e eles cobriam o menu. Voltam ao sair (o carro usa os mesmos controles).
local controlsWanted = true
local function setControlsEnabled(enabled)
    controlsWanted = enabled
    task.spawn(function()
        -- No começo do jogo o PlayerModule pode ainda não ter chegado
        local playerScripts = localPlayer:WaitForChild("PlayerScripts", 10)
        local playerModule = playerScripts and playerScripts:WaitForChild("PlayerModule", 10)
        if not playerModule or controlsWanted ~= enabled then return end
        local ok, controls = pcall(function()
            return require(playerModule):GetControls()
        end)
        if ok and controls then
            if enabled then controls:Enable() else controls:Disable() end
        end
    end)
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

-- Rodas apoiadas no elevador: o pivô do carro é o centro do chassi, não o chão
local function placeCar()
    if displayCar then
        displayCar:PivotTo(CFrame.new(GarageConfig.displayPosition) * CFrame.Angles(0, angle, 0) * CFrame.new(0, displayGroundOffset, 0))
    end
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

    local target = GarageConfig.displayPosition + Vector3.new(0, 2.6, 0)
    local eye = GarageConfig.displayPosition + GarageConfig.cameraOffset
    RunService:BindToRenderStep(CAMERA_BIND, Enum.RenderPriority.Camera.Value + 1, function(dt)
        local camera = workspace.CurrentCamera
        camera.CameraType = Enum.CameraType.Scriptable
        camera.CFrame = CFrame.lookAt(eye, target)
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
    freezeCharacter(false)
    setControlsEnabled(true)
    hideCharacter(false)
    if displayCar then
        displayCar.Parent = nil
    end
end

localPlayer.CharacterAdded:Connect(function()
    if visible then
        task.wait(0.5)
        freezeCharacter(true)
        setControlsEnabled(false)
    end
end)

return GarageView
