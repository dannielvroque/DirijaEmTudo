--[[
    MobileDrive.client.luau (StarterPlayerScripts)
    Controles de dirigir no celular. O analógico padrão do Roblox mistura acelerar e virar no mesmo
    dedo: ao puxar para o lado o "para a frente" caía e o jipe parava de acelerar. Aqui é como nos
    jogos de carro de celular:
    - Polegar esquerdo: arrastar para os lados vira (analógico, a partir de onde o dedo encostou)
    - Polegar direito: pedais ACELERAR e RÉ (segurar)
    - DESCER sai do jipe para pegar bichos a pé (o botão de pular some enquanto dirige). Fica verde
      com o jipe quase parado; o HuntUI confere a velocidade e põe o boneco ao lado da porta

    Só aparece sentado no jipe da corrida e com toque como entrada preferida. Os valores vão para o
    servidor pelo DriveInput (RunManager.SetDriveInput); teclado e controle continuam pelo assento.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local UIStyle = require(script.Parent:WaitForChild("UIStyle"))

local C = UIStyle.Colors
local localPlayer = Players.LocalPlayer

local SEND_INTERVAL = 1 / 20   -- no máximo 20 envios por segundo, e só quando algo muda
local STEER_STEP = 0.05        -- direção arredondada: o dedo tremendo não vira uma enxurrada de envios
local STEER_RANGE = 70         -- px arrastados para virar tudo
local STEER_DEADZONE = 6       -- px: tremida do dedo não vira

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MobileDrive"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
screenGui.DisplayOrder = 5
screenGui.Enabled = false
screenGui.Parent = localPlayer:WaitForChild("PlayerGui")

local uiScale = Instance.new("UIScale")
uiScale.Parent = screenGui

-- Área da direção: lado esquerdo da tela, abaixo do quadro de resistência/combustível
local steerZone = Instance.new("TextButton")
steerZone.Text = ""
steerZone.AutoButtonColor = false
steerZone.BackgroundTransparency = 1
steerZone.Size = UDim2.new(0.35, 0, 0.62, 0)
steerZone.Position = UDim2.new(0, 0, 1, 0)
steerZone.AnchorPoint = Vector2.new(0, 1)
steerZone.Parent = screenGui

-- Trilho com a bolinha: mostra onde o dedo encostou e quanto está virando
local track = Instance.new("Frame")
track.BackgroundColor3 = C.Panel
track.BackgroundTransparency = 0.35
track.Size = UDim2.new(0, 2 * STEER_RANGE + 50, 0, 18)
track.AnchorPoint = Vector2.new(0.5, 0.5)
track.Position = UDim2.new(0, 130, 1, -70)
track.Parent = steerZone
UIStyle.Corner(track, 9)
local knob = Instance.new("Frame")
knob.BackgroundColor3 = C.Blue
knob.Size = UDim2.new(0, 46, 0, 46)
knob.AnchorPoint = Vector2.new(0.5, 0.5)
knob.Position = UDim2.new(0.5, 0, 0.5, 0)
knob.Parent = track
UIStyle.Corner(knob, 23)
UIStyle.Border(knob, 3)
UIStyle.Label(track, { text = "◀  VIRAR  ▶", size = 13, color = C.Muted, dims = UDim2.new(1, 0, 0, 16), pos = UDim2.new(0, 0, 0, -30) })

local gas = UIStyle.Button(screenGui, "ACELERAR", C.Green, { dims = UDim2.new(0, 112, 0, 112), pos = UDim2.new(1, -14, 1, -14), anchor = Vector2.new(1, 1), textSize = 17, radius = 20 })
local brake = UIStyle.Button(screenGui, "RÉ", C.Gray, { dims = UDim2.new(0, 112, 0, 54), pos = UDim2.new(1, -14, 1, -138), anchor = Vector2.new(1, 1), textSize = 18 })
local exit = UIStyle.Button(screenGui, "DESCER", C.Gray, { dims = UDim2.new(0, 110, 0, 34), pos = UDim2.new(0.5, -70, 1, -14), anchor = Vector2.new(1, 1), textSize = 14 })

-- Cada dedo é um InputObject próprio: dá para acelerar e virar ao mesmo tempo
local gasTouch, brakeTouch, steerTouch, steerStart = nil, nil, nil, nil
local throttle, steer = 0, 0

local function refreshThrottle()
    throttle = (gasTouch and 1 or 0) - (brakeTouch and 1 or 0)
end

local function holdButton(button, onPress)
    button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch then
            onPress(input)
            refreshThrottle()
        end
    end)
end
holdButton(gas, function(input) gasTouch = input end)
holdButton(brake, function(input) brakeTouch = input end)

steerZone.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch and not steerTouch then
        steerTouch, steerStart = input, input.Position
        -- O toque vem sem a barra do Roblox; esta tela ignora a barra (IgnoreGuiInset)
        local inset = GuiService:GetGuiInset()
        local origin = Vector2.new(input.Position.X, input.Position.Y + inset.Y) - steerZone.AbsolutePosition
        track.Position = UDim2.fromOffset(origin.X / uiScale.Scale, origin.Y / uiScale.Scale)
    end
end)

UserInputService.TouchMoved:Connect(function(input)
    if input ~= steerTouch then return end
    local dx = input.Position.X - steerStart.X
    if math.abs(dx) < STEER_DEADZONE then
        steer = 0
    else
        steer = math.clamp((dx - math.sign(dx) * STEER_DEADZONE) / (STEER_RANGE * uiScale.Scale), -1, 1)
    end
    knob.Position = UDim2.new(0.5, steer * STEER_RANGE, 0.5, 0)
end)

local function releaseAll()
    gasTouch, brakeTouch, steerTouch = nil, nil, nil
    steer = 0
    knob.Position = UDim2.new(0.5, 0, 0.5, 0)
    refreshThrottle()
end

UserInputService.TouchEnded:Connect(function(input)
    if input == gasTouch then gasTouch = nil end
    if input == brakeTouch then brakeTouch = nil end
    if input == steerTouch then
        steerTouch, steer = nil, 0
        knob.Position = UDim2.new(0.5, 0, 0.5, 0)
    end
    refreshThrottle()
end)

local EXIT_MAX_SPEED = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("AnimalsConfig")).Hunt.exitMaxSpeed
local exitLabel = exit:FindFirstChildWhichIsA("TextLabel")

exit.MouseButton1Click:Connect(function()
    local humanoid = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.SeatPart then
        -- Mesmo caminho do PC (HuntUI): confere a velocidade, solta do banco e leva para a porta
        require(script.Parent:WaitForChild("HuntUI")).TryExit()
    end
end)

-- ==================== LIGA E DESLIGA ====================

local driverSeat = nil

local function refresh()
    local active = driverSeat ~= nil and UserInputService.PreferredInput == Enum.PreferredInput.Touch
    if active == screenGui.Enabled then return end
    screenGui.Enabled = active
    -- Sem o analógico e o pular do Roblox enquanto dirige (voltam ao descer, para andar a pé)
    GuiService.TouchControlsEnabled = not active
    releaseAll()
    if not active then
        Remotes.DriveInput:FireServer()
    end
end

local function applyScale()
    local camera = workspace.CurrentCamera
    uiScale.Scale = math.clamp((camera and camera.ViewportSize.Y or 720) / 480, 0.65, 1)
end

local function watchCharacter(character)
    local humanoid = character:WaitForChild("Humanoid")
    humanoid.Seated:Connect(function(active, seat)
        driverSeat = (active and seat and seat.Name == "DriverSeat") and seat or nil
        refresh()
    end)
    humanoid.Died:Connect(function()
        driverSeat = nil
        refresh()
    end)
end

if localPlayer.Character then watchCharacter(localPlayer.Character) end
localPlayer.CharacterAdded:Connect(watchCharacter)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(applyScale)
applyScale()

local elapsed, sentThrottle, sentSteer = 0, nil, nil
RunService.Heartbeat:Connect(function(dt)
    if not screenGui.Enabled then
        sentThrottle = nil
        localPlayer:SetAttribute("TouchThrottle", nil)
        localPlayer:SetAttribute("TouchSteer", nil)
        return
    end
    -- Atributo local (não replica): o AirControl usa para girar o jipe no ar com os pedais da tela
    localPlayer:SetAttribute("TouchThrottle", throttle)
    localPlayer:SetAttribute("TouchSteer", steer)
    elapsed += dt
    -- DESCER verde só com o jipe quase parado
    if driverSeat then
        local velocity = driverSeat.AssemblyLinearVelocity
        local slow = Vector3.new(velocity.X, 0, velocity.Z).Magnitude <= EXIT_MAX_SPEED
        exit.BackgroundColor3 = slow and C.Green or C.Gray
        if exitLabel then exitLabel.Text = slow and "DESCER" or "PARE P/ DESCER" end
    end
    local roundedSteer = math.round(steer / STEER_STEP) * STEER_STEP
    if elapsed >= SEND_INTERVAL and (throttle ~= sentThrottle or roundedSteer ~= sentSteer) then
        elapsed = 0
        sentThrottle, sentSteer = throttle, roundedSteer
        Remotes.DriveInput:FireServer(throttle, roundedSteer)
    end
end)
