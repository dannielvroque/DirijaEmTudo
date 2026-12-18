--[[
    RunUI.luau (StarterPlayerScripts)
    Interface da corrida (referências 01 e 04): HUD, moedas da estrada, avisos e resultado.

    - Topo: bioma atual (pílula) e barra até o próximo checkpoint
    - Canto superior direito: distância e dinheiro ganho
    - Canto inferior esquerdo: resistência e combustível
    - Canto inferior direito: velocímetro; ao lado, Turbo e Guincho
    - Embaixo, no centro: Desistir e Câmera (Atrás/Interna, ver CarCamera; tecla V, D-pad ↑ no controle;
      no celular o botão Câmera fica acima do Turbo)
    - Moedas: desenhadas só para este jogador (posições do TrackLayout); o servidor valida a coleta

    Não decide nada: mostra o que o servidor manda (RunProgress, CoinCollected, CheckpointReached, RunResults).
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local TrackLayout = require(Shared:WaitForChild("TrackLayout"))
local Utils = require(Shared:WaitForChild("Utils"))

local UIStyle = require(script.Parent:WaitForChild("UIStyle"))
local DriveEffects = require(script.Parent:WaitForChild("DriveEffects")) -- lama/respingo nas rodas
local CarCamera = require(script.Parent:WaitForChild("CarCamera"))       -- câmera de trás / interna

local RunUI = {}

local C = UIStyle.Colors
local SOUND_COIN = "rbxassetid://113730061669739" -- "Coin Pickup" (Creator Store, gratuito)
local COIN_HEIGHT = 2.4
local COIN_SPIN = math.rad(180)       -- graus por segundo
local COIN_VISIBLE_RANGE = 160        -- só gira moedas perto do carro

local localPlayer = Players.LocalPlayer
local ui = {}
local active = false
local coins = {}                      -- coinId -> Part
local coinFolder = nil
local coinSound = nil
local spinConnection = nil
local callbacks = {}

-- ==================== MOEDAS ====================

local function buildCoins()
    if coinFolder then coinFolder:Destroy() end
    coinFolder = Instance.new("Folder")
    coinFolder.Name = "MyCoins"
    coinFolder.Parent = Workspace
    coins = {}

    local surfaceY = Workspace:GetAttribute("TrackSurfaceY") or 2
    for _, coin in ipairs(TrackLayout.Generate().coins) do
        local position = TrackLayout.ToWorld(coin.distance, coin.x) + Vector3.new(0, surfaceY + COIN_HEIGHT, 0)

        local part = Instance.new("Part")
        part.Name = "Coin"
        part.Shape = Enum.PartType.Cylinder
        part.Size = Vector3.new(0.35, 2.2, 2.2)
        part.Color = Color3.fromRGB(255, 196, 30)
        part.Material = Enum.Material.SmoothPlastic
        part.Anchored = true
        part.CanCollide = false
        part.CanQuery = false
        part.CanTouch = false
        part.CastShadow = false
        part.CFrame = CFrame.new(position) * CFrame.Angles(0, math.rad(90), 0)
        part.Parent = coinFolder

        local face = Instance.new("Part")
        face.Name = "CoinFace"
        face.Shape = Enum.PartType.Cylinder
        face.Size = Vector3.new(0.4, 1.5, 1.5)
        face.Color = Color3.fromRGB(255, 230, 90)
        face.Material = Enum.Material.Neon
        face.Anchored = true
        face.CanCollide = false
        face.CanQuery = false
        face.CanTouch = false
        face.CastShadow = false
        face.CFrame = part.CFrame
        face.Parent = part

        coins[coin.id] = part
    end
end

local function clearCoins()
    if coinFolder then
        coinFolder:Destroy()
        coinFolder = nil
    end
    coins = {}
end

-- Gira as moedas próximas do jogador
local function spinCoins(dt)
    local character = localPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local z = root.Position.Z
    local turn = CFrame.Angles(0, COIN_SPIN * dt, 0)
    for _, part in pairs(coins) do
        if math.abs(part.Position.Z - z) < COIN_VISIBLE_RANGE then
            local cf = CFrame.new(part.Position) * turn * part.CFrame.Rotation
            part.CFrame = cf
            part.CoinFace.CFrame = cf
        end
    end
end

-- Moeda coletada: sobe, cresce e some
local function popCoin(coinId)
    local part = coins[coinId]
    if not part then return end
    coins[coinId] = nil
    if coinSound then coinSound:Play() end
    local info = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    TweenService:Create(part, info, { CFrame = part.CFrame + Vector3.new(0, 3, 0), Transparency = 1, Size = part.Size * 1.6 }):Play()
    TweenService:Create(part.CoinFace, info, { CFrame = part.CFrame + Vector3.new(0, 3, 0), Transparency = 1 }):Play()
    task.delay(0.3, function()
        part:Destroy()
    end)
end

-- ==================== HUD ====================

local function pill(parent, props)
    local frame = Instance.new("Frame")
    frame.BackgroundColor3 = props.color or C.Panel
    frame.BackgroundTransparency = props.transparency or 0.1
    frame.Size = props.dims
    frame.Position = props.pos
    frame.AnchorPoint = props.anchor or Vector2.zero
    frame.Parent = parent
    UIStyle.Corner(frame, props.radius or 14)
    UIStyle.Border(frame, 2, C.PanelEdge)
    return frame
end

local function createHud(screenGui)
    local hud = Instance.new("Frame")
    hud.Name = "Hud"
    hud.BackgroundTransparency = 1
    hud.Size = UDim2.new(1, 0, 1, 0)
    hud.Visible = false
    hud.Parent = screenGui
    ui.hud = hud

    -- Topo: bioma e progresso até o checkpoint
    local biome = pill(hud, { color = Color3.fromRGB(40, 140, 60), dims = UDim2.new(0, 220, 0, 40), pos = UDim2.new(0.5, 0, 0, 12), anchor = Vector2.new(0.5, 0), radius = 20 })
    ui.biome = UIStyle.Label(biome, { text = "FLORESTA", size = 24, dims = UDim2.new(1, 0, 1, 0) })
    local cpLabel = UIStyle.Label(hud, { text = "", size = 14, dims = UDim2.new(0, 300, 0, 18), pos = UDim2.new(0.5, 0, 0, 56), anchor = Vector2.new(0.5, 0) })
    ui.checkpointLabel = cpLabel
    local _, setCheckpoint = UIStyle.ProgressBar(hud, C.Blue, { dims = UDim2.new(0, 260, 0, 10), pos = UDim2.new(0.5, 0, 0, 78), anchor = Vector2.new(0.5, 0) })
    ui.setCheckpoint = setCheckpoint

    -- Canto superior direito: distância e dinheiro
    local distBox = pill(hud, { dims = UDim2.new(0, 190, 0, 78), pos = UDim2.new(1, -14, 0, 12), anchor = Vector2.new(1, 0) })
    UIStyle.Label(distBox, { text = "Distância", size = 15, color = C.Muted, dims = UDim2.new(1, 0, 0, 22), pos = UDim2.new(0, 0, 0, 4) })
    ui.distance = UIStyle.Label(distBox, { text = "0 m", size = 32, dims = UDim2.new(1, 0, 0, 36), pos = UDim2.new(0, 0, 0, 24) })
    local earnBox = pill(hud, { dims = UDim2.new(0, 190, 0, 36), pos = UDim2.new(1, -14, 0, 96), anchor = Vector2.new(1, 0) })
    ui.earned = UIStyle.Label(earnBox, { text = "+0", size = 20, color = C.Gold, dims = UDim2.new(1, 0, 1, 0) })

    -- Canto inferior esquerdo: resistência e combustível
    local gauges = pill(hud, { dims = UDim2.new(0, 260, 0, 92), pos = UDim2.new(0, 14, 1, -14), anchor = Vector2.new(0, 1) })
    ui.gauges = gauges
    UIStyle.Label(gauges, { text = "Resistência", size = 14, color = C.Muted, align = Enum.TextXAlignment.Left, dims = UDim2.new(1, -20, 0, 18), pos = UDim2.new(0, 12, 0, 6) })
    local _, setHp = UIStyle.ProgressBar(gauges, C.Red, { dims = UDim2.new(1, -24, 0, 12), pos = UDim2.new(0, 12, 0, 26) })
    ui.setHp = setHp
    UIStyle.Label(gauges, { text = "Combustível", size = 14, color = C.Muted, align = Enum.TextXAlignment.Left, dims = UDim2.new(1, -20, 0, 18), pos = UDim2.new(0, 12, 0, 46) })
    ui.fuelText = UIStyle.Label(gauges, { text = "100%", size = 14, align = Enum.TextXAlignment.Right, dims = UDim2.new(1, -24, 0, 18), pos = UDim2.new(0, 12, 0, 46) })
    local _, setFuel = UIStyle.ProgressBar(gauges, C.Green, { dims = UDim2.new(1, -24, 0, 14), pos = UDim2.new(0, 12, 0, 66) })
    ui.setFuel = setFuel

    -- Canto inferior direito: velocímetro
    local speedo = Instance.new("Frame")
    speedo.BackgroundColor3 = C.Panel
    speedo.BackgroundTransparency = 0.1
    speedo.Size = UDim2.new(0, 130, 0, 130)
    speedo.Position = UDim2.new(1, -14, 1, -14)
    speedo.AnchorPoint = Vector2.new(1, 1)
    speedo.Parent = hud
    ui.speedo = speedo
    UIStyle.Corner(speedo, 65)
    local ring = UIStyle.Border(speedo, 5, C.Blue)
    ui.speedRing = ring
    ui.speed = UIStyle.Label(speedo, { text = "0", size = 44, dims = UDim2.new(1, 0, 0, 50), pos = UDim2.new(0, 0, 0, 30) })
    UIStyle.Label(speedo, { text = "km/h", size = 16, color = C.Muted, dims = UDim2.new(1, 0, 0, 20), pos = UDim2.new(0, 0, 0, 80) })

    -- Turbo e Guincho
    local turbo, turboLabel = UIStyle.Button(hud, "TURBO", C.Orange, { dims = UDim2.new(0, 110, 0, 54), pos = UDim2.new(1, -156, 1, -84), anchor = Vector2.new(1, 1), textSize = 18 })
    turbo.MouseButton1Click:Connect(function()
        Remotes.UseTurbo:FireServer()
    end)
    ui.turbo, ui.turboLabel = turbo, turboLabel

    local winch, winchLabel = UIStyle.Button(hud, "GUINCHO", C.Red, { dims = UDim2.new(0, 110, 0, 54), pos = UDim2.new(1, -156, 1, -20), anchor = Vector2.new(1, 1), textSize = 16 })
    winch.MouseButton1Click:Connect(function()
        Remotes.UseWinch:FireServer()
    end)
    ui.winch, ui.winchLabel = winch, winchLabel

    -- Desistir e dicas
    local giveUp = UIStyle.Button(hud, "DESISTIR", C.Gray, { dims = UDim2.new(0, 120, 0, 34), pos = UDim2.new(0.5, 0, 1, -14), anchor = Vector2.new(0.5, 1), textSize = 14 })
    giveUp.MouseButton1Click:Connect(function()
        if callbacks.onGiveUp then callbacks.onGiveUp() end
    end)
    -- Câmera: alterna Atrás ↔ Interna (a escolha vale para as próximas corridas)
    local cameraButton, cameraLabel = UIStyle.Button(hud, "", C.Blue, { dims = UDim2.new(0, 170, 0, 34), pos = UDim2.new(0.5, 70, 1, -14), anchor = Vector2.new(0, 1), textSize = 14 })
    cameraButton.MouseButton1Click:Connect(function()
        CarCamera.Toggle()
    end)
    ui.cameraButton, ui.cameraLabel = cameraButton, cameraLabel
    ui.hint = UIStyle.Label(hud, { text = "", size = 13, color = C.Muted, dims = UDim2.new(0, 520, 0, 18), pos = UDim2.new(0.5, 0, 1, -54), anchor = Vector2.new(0.5, 1) })

    -- Aviso no centro (lama) e destaque (checkpoint)
    ui.warning = UIStyle.Label(hud, { text = "", size = 26, color = C.Orange, dims = UDim2.new(0, 600, 0, 34), pos = UDim2.new(0.5, 0, 0.3, 0), anchor = Vector2.new(0.5, 0.5) })
    ui.banner = UIStyle.Label(hud, { text = "", size = 46, color = C.Gold, dims = UDim2.new(0, 700, 0, 60), pos = UDim2.new(0.5, 0, 0.42, 0), anchor = Vector2.new(0.5, 0.5), strokeThickness = 3 })
    ui.banner.Visible = false
end

local HINTS = {
    [Enum.PreferredInput.KeyboardAndMouse] = "W/S acelerar e frear · A/D virar · Shift turbo · G guincho · V câmera",
    [Enum.PreferredInput.Gamepad] = "Gatilhos acelerar e frear · Analógico virar · X turbo · Y guincho · D-pad ↑ câmera",
    [Enum.PreferredInput.Touch] = "Use o controle na tela para dirigir · Turbo, Guincho e Câmera à direita",
}

-- Posições do HUD. No celular o analógico ocupa o canto inferior esquerdo e o botão de pular o
-- inferior direito: resistência/combustível vão para o canto superior esquerdo, o velocímetro
-- para a direita embaixo da distância, e Turbo/Guincho ficam à esquerda do botão de pular.
-- O botão Câmera fica ao lado do Desistir no PC; no celular sobe para cima do Turbo (perto do
-- polegar direito; ao lado do Desistir ele encostava no Guincho em telas como a do iPhone).
local function applyHudLayout(touch)
    local camera = workspace.CurrentCamera
    local height = camera and camera.ViewportSize.Y or 720
    if touch then
        local scale = math.clamp(height / 480, 0.65, 1)
        ui.hudScale.Scale = scale
        -- Abaixo dos botões do Roblox (menu, chat), que ficam no canto superior esquerdo
        ui.gauges.Position = UDim2.new(0, 14, 0, (GuiService.TopbarInset.Max.Y + 6) / scale)
        ui.gauges.AnchorPoint = Vector2.new(0, 0)
        ui.gauges.Size = UDim2.new(0, 240, 0, 92)
        ui.speedo.Size = UDim2.new(0, 110, 0, 110)
        ui.speedo.Position = UDim2.new(1, -14, 0, 142)
        ui.speedo.AnchorPoint = Vector2.new(1, 0)
        ui.turbo.Position = UDim2.new(1, -150, 1, -80)
        ui.winch.Position = UDim2.new(1, -150, 1, -18)
        ui.cameraButton.Size = UDim2.new(0, 110, 0, 44)
        ui.cameraButton.Position = UDim2.new(1, -150, 1, -142)
        ui.cameraButton.AnchorPoint = Vector2.new(1, 1)
        -- A dica encostava no Guincho em telas estreitas; no celular os botões já dizem o que fazem
        ui.hint.Visible = false
    else
        ui.hudScale.Scale = 1
        ui.gauges.Position = UDim2.new(0, 14, 1, -14)
        ui.gauges.AnchorPoint = Vector2.new(0, 1)
        ui.gauges.Size = UDim2.new(0, 260, 0, 92)
        ui.speedo.Size = UDim2.new(0, 130, 0, 130)
        ui.speedo.Position = UDim2.new(1, -14, 1, -14)
        ui.speedo.AnchorPoint = Vector2.new(1, 1)
        ui.turbo.Position = UDim2.new(1, -156, 1, -84)
        ui.winch.Position = UDim2.new(1, -156, 1, -20)
        ui.cameraButton.Size = UDim2.new(0, 170, 0, 34)
        ui.cameraButton.Position = UDim2.new(0.5, 70, 1, -14)
        ui.cameraButton.AnchorPoint = Vector2.new(0, 1)
        ui.hint.Visible = true
    end
end

local function applyPreferredInput()
    local preferred = UserInputService.PreferredInput
    ui.hint.Text = HINTS[preferred] or HINTS[Enum.PreferredInput.KeyboardAndMouse]
    applyHudLayout(preferred == Enum.PreferredInput.Touch)
end

local function refreshCameraButton()
    local inside = CarCamera.GetMode() == CarCamera.INSIDE
    ui.cameraLabel.Text = inside and "CÂMERA: INTERNA" or "CÂMERA: ATRÁS"
end

-- Mensagem grande no centro por alguns segundos
local function showBanner(text, color)
    ui.banner.Text = text
    ui.banner.TextColor3 = color or C.Gold
    ui.banner.Visible = true
    UIStyle.PopIn(ui.banner)
    local token = {}
    ui.bannerToken = token
    task.delay(1.6, function()
        if ui.bannerToken == token then
            ui.banner.Visible = false
        end
    end)
end

-- ==================== RESULTADO ====================

local function createResults(screenGui)
    local card = UIStyle.Panel(screenGui, "VIAGEM ENCERRADA", C.Gold, {
        dims = UDim2.new(0, 400, 0, 380), pos = UDim2.new(0.5, 0, 0.5, 0), anchor = Vector2.new(0.5, 0.5),
    })
    card.Visible = false
    ui.card = card

    ui.resultDistance = UIStyle.Label(card, { text = "0 m", size = 46, color = C.Blue, dims = UDim2.new(1, 0, 0, 52), pos = UDim2.new(0, 0, 0, 44) })
    ui.resultRecord = UIStyle.Label(card, { text = "", size = 18, color = C.Green, dims = UDim2.new(1, 0, 0, 22), pos = UDim2.new(0, 0, 0, 96) })
    ui.resultCoins = UIStyle.Label(card, { text = "+0", size = 32, color = C.Gold, dims = UDim2.new(1, 0, 0, 38), pos = UDim2.new(0, 0, 0, 122) })
    ui.resultBreakdown = UIStyle.Label(card, { text = "", size = 15, color = C.Muted, wrapped = true, dims = UDim2.new(1, -40, 0, 66), pos = UDim2.new(0, 20, 0, 162) })
    ui.resultUnlock = UIStyle.Label(card, { text = "", size = 20, color = C.Gold, dims = UDim2.new(1, -20, 0, 26), pos = UDim2.new(0, 10, 0, 232) })
    ui.resultReason = UIStyle.Label(card, { text = "", size = 15, color = C.Muted, wrapped = true, dims = UDim2.new(1, -40, 0, 40), pos = UDim2.new(0, 20, 0, 260) })

    local back = UIStyle.Button(card, "VOLTAR À GARAGEM", C.Green, { dims = UDim2.new(1, -60, 0, 50), pos = UDim2.new(0.5, 0, 1, -20), anchor = Vector2.new(0.5, 1), textSize = 20 })
    back.MouseButton1Click:Connect(function()
        if callbacks.onBack then callbacks.onBack() end
    end)
end

-- ==================== API ====================

-- Cria a UI. callbacks.onGiveUp e callbacks.onBack são chamados pelos botões
function RunUI.Create(newCallbacks)
    callbacks = newCallbacks

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "RunUI"
    screenGui.ResetOnSpawn = false
    screenGui.IgnoreGuiInset = true
    -- Fora do entalhe (notch) do iPhone deitado; a barra do Roblox é tratada no layout
    screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
    screenGui.Parent = localPlayer:WaitForChild("PlayerGui")
    RunUI._gui = screenGui
    ui.hudScale = Instance.new("UIScale")
    ui.hudScale.Parent = screenGui

    coinSound = Instance.new("Sound")
    coinSound.SoundId = SOUND_COIN
    coinSound.Volume = 0.5
    coinSound.Parent = screenGui

    createHud(screenGui)
    createResults(screenGui)
    applyPreferredInput()
    UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(applyPreferredInput)
    GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(applyPreferredInput)

    refreshCameraButton()
    CarCamera.OnChanged(refreshCameraButton)

    -- Atalhos: turbo, guincho e câmera (teclado e gamepad). Mesmo padrão de entrada do resto do
    -- projeto (UserInputService.InputBegan); o Input Action System ainda não está ligado no jogo.
    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if not active or gameProcessed then return end
        if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonX then
            Remotes.UseTurbo:FireServer()
        elseif input.KeyCode == Enum.KeyCode.G or input.KeyCode == Enum.KeyCode.ButtonY then
            Remotes.UseWinch:FireServer()
        elseif input.KeyCode == Enum.KeyCode.V or input.KeyCode == Enum.KeyCode.DPadUp then
            CarCamera.Toggle()
        end
    end)

    Remotes.RunProgress.OnClientEvent:Connect(RunUI.UpdateProgress)
    Remotes.CoinCollected.OnClientEvent:Connect(popCoin)
    Remotes.CheckpointReached.OnClientEvent:Connect(function(_, bonus)
        showBanner("CHECKPOINT! +" .. bonus, C.Gold)
    end)
end

-- Começa a corrida: HUD visível e moedas na estrada
function RunUI.Start(info)
    active = true
    ui.card.Visible = false
    ui.hud.Visible = true
    ui.biome.Text = string.upper(info.biome or "")
    ui.warning.Text = ""
    buildCoins()
    if spinConnection then spinConnection:Disconnect() end
    spinConnection = RunService.RenderStepped:Connect(spinCoins)
    RunUI.UpdateProgress({
        distance = 0, speed = 0, fuel = info.maxFuel, maxFuel = info.maxFuel, earned = 0,
        nextCheckpoint = info.nextCheckpoint, hp = 1, maxHp = 1, turboReadyIn = 0, winchLeft = 0,
    })
    showBanner("VAI!", C.Green)
    DriveEffects.Start()
    CarCamera.Start()
end

function RunUI.UpdateProgress(p)
    if not active then return end
    ui.distance.Text = Utils.FormatNumber(p.distance) .. " m"
    ui.earned.Text = "+" .. Utils.FormatNumber(p.earned or 0)
    ui.speed.Text = tostring(p.speed or 0)
    ui.speedRing.Color = (p.turboActive and C.Orange) or C.Blue
    if p.biome then ui.biome.Text = string.upper(p.biome) end

    local fuelRatio = p.maxFuel > 0 and p.fuel / p.maxFuel or 0
    ui.setFuel(fuelRatio)
    ui.fuelText.Text = math.floor(fuelRatio * 100) .. "%"
    ui.setHp(p.maxHp > 0 and p.hp / p.maxHp or 0)

    local nextCp = p.nextCheckpoint or 0
    ui.checkpointLabel.Text = "Próximo checkpoint: " .. Utils.FormatNumber(nextCp) .. " m"
    ui.setCheckpoint(nextCp > 0 and p.distance / nextCp or 0)

    if p.turboActive then
        ui.turboLabel.Text = "TURBO!"
    elseif (p.turboReadyIn or 0) > 0 then
        ui.turboLabel.Text = "TURBO " .. math.ceil(p.turboReadyIn) .. "s"
    else
        ui.turboLabel.Text = "TURBO"
    end
    ui.turbo.BackgroundColor3 = ((p.turboReadyIn or 0) > 0 and not p.turboActive) and C.Gray or C.Orange
    ui.winchLabel.Text = "GUINCHO x" .. tostring(p.winchLeft or 0)
    ui.winch.BackgroundColor3 = (p.winchLeft or 0) > 0 and C.Red or C.Gray

    if p.inMud and (p.mudPower or 1) < 0.6 then
        ui.warning.Text = "ATOLANDO! Pneus melhores passam na lama"
    else
        ui.warning.Text = ""
    end
end

function RunUI.ShowResults(results)
    active = false
    DriveEffects.Stop()
    CarCamera.Stop()
    ui.hud.Visible = false
    if spinConnection then
        spinConnection:Disconnect()
        spinConnection = nil
    end
    clearCoins()

    local b = results.breakdown or {}
    ui.resultDistance.Text = Utils.FormatNumber(results.distance) .. " m"
    ui.resultRecord.Text = results.newRecord and "NOVO RECORDE!" or ("Recorde: " .. Utils.FormatNumber(results.record or 0) .. " m")
    ui.resultCoins.Text = "+" .. Utils.FormatNumber(results.coins) .. " moedas"
    ui.resultBreakdown.Text = string.format("Distância +%d   ·   Moedas na estrada +%d (%d)   ·   Checkpoints +%d",
        b.distance or 0, b.pickups or 0, b.pickupCount or 0, b.checkpoints or 0)
    ui.resultUnlock.Text = (results.unlocked and #results.unlocked > 0) and ("BIOMA NOVO: " .. string.upper(table.concat(results.unlocked, ", "))) or ""
    ui.resultReason.Text = results.reason or ""
    ui.card.Visible = true
    UIStyle.PopIn(ui.card)
end

function RunUI.Hide()
    active = false
    DriveEffects.Stop()
    CarCamera.Stop()
    ui.hud.Visible = false
    ui.card.Visible = false
    clearCoins()
end

return RunUI
