--[[
    RunUI.luau (StarterPlayerScripts)
    Interface da corrida (referências 01 e 04): HUD, moedas da estrada, avisos e resultado.

    - Topo: bioma atual (pílula) e barra até o próximo checkpoint
    - Canto superior direito: distância, prêmio da viagem e renda dos bichos (+$X/s)
    - Canto inferior esquerdo: resistência e combustível
    - Canto inferior direito: velocímetro; ao lado, Turbo e Guincho
    - Embaixo, no centro: Desistir e Câmera (Atrás/Interna, ver CarCamera; tecla V, D-pad ↑ no controle;
      no celular o botão Câmera fica acima do Turbo)
    - Bichos e Lançador de Bolhas: HuntUI (a pé some Turbo/Guincho/Câmera e entram ATIRAR e VOLTAR)
    - As moedas da estrada saíram em 2026-12-18: o dinheiro vem dos bichos (renda por segundo)

    Não decide nada: mostra o que o servidor manda (RunProgress, CheckpointReached, RunResults, DataUpdated).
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
local Utils = require(Shared:WaitForChild("Utils"))

local UIStyle = require(script.Parent:WaitForChild("UIStyle"))
local DriveEffects = require(script.Parent:WaitForChild("DriveEffects")) -- lama/respingo nas rodas
local CarCamera = require(script.Parent:WaitForChild("CarCamera"))       -- câmera de trás / interna
local HuntUI = require(script.Parent:WaitForChild("HuntUI"))             -- bichos a pé (bolhas)
local FuelCans = require(script.Parent:WaitForChild("FuelCans"))         -- galões na estrada (desenho)
local AirControl = require(script.Parent:WaitForChild("AirControl"))     -- jipe no ar (flutua e gira)
local RecordFlags = require(script.Parent:WaitForChild("RecordFlags"))   -- bandeiras de recorde

-- Sons do Creator Store já usados no jogo (conferidos): clique da UI e "UI - Level Up"
local SOUND_PICKUP = "rbxassetid://88442833509532"
local SOUND_STUNT = "rbxassetid://112485797063762"

local RunUI = {}

local C = UIStyle.Colors

local localPlayer = Players.LocalPlayer
local ui = {}
local active = false
local callbacks = {}
local income = 0                      -- dinheiro por segundo dos bichos (o servidor manda)
local earned = 0                      -- prêmio da viagem até agora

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
    local cpBar, setCheckpoint = UIStyle.ProgressBar(hud, C.Blue, { dims = UDim2.new(0, 260, 0, 10), pos = UDim2.new(0.5, 0, 0, 78), anchor = Vector2.new(0.5, 0) })
    ui.setCheckpoint = setCheckpoint

    -- Canto superior direito: distância e dinheiro
    local distBox = pill(hud, { dims = UDim2.new(0, 190, 0, 78), pos = UDim2.new(1, -14, 0, 12), anchor = Vector2.new(1, 0) })
    UIStyle.Label(distBox, { text = "Distância", size = 15, color = C.Muted, dims = UDim2.new(1, 0, 0, 22), pos = UDim2.new(0, 0, 0, 4) })
    ui.distance = UIStyle.Label(distBox, { text = "0 m", size = 32, dims = UDim2.new(1, 0, 0, 36), pos = UDim2.new(0, 0, 0, 24) })
    -- Prêmio da viagem (esquerda, com a nota verde) e renda dos bichos por segundo (direita)
    local earnBox = pill(hud, { dims = UDim2.new(0, 190, 0, 36), pos = UDim2.new(1, -14, 0, 96), anchor = Vector2.new(1, 0) })
    UIStyle.MoneyIcon(earnBox, 16, UDim2.new(0, 10, 0.5, -8))
    ui.earned = UIStyle.Label(earnBox, { text = "+$0", size = 18, color = C.Money, align = Enum.TextXAlignment.Left, dims = UDim2.new(0.5, -10, 1, 0), pos = UDim2.new(0, 40, 0, 0) })
    ui.income = UIStyle.Label(earnBox, { text = "+$0/s", size = 18, color = C.Money, align = Enum.TextXAlignment.Right, dims = UDim2.new(0.5, -10, 1, 0), pos = UDim2.new(1, -10, 0, 0), anchor = Vector2.new(1, 0) })

    -- Canto inferior esquerdo: resistência e combustível
    local gauges = pill(hud, { dims = UDim2.new(0, 260, 0, 116), pos = UDim2.new(0, 14, 1, -14), anchor = Vector2.new(0, 1) })
    ui.gauges = gauges
    UIStyle.Label(gauges, { text = "Resistência", size = 14, color = C.Muted, align = Enum.TextXAlignment.Left, dims = UDim2.new(1, -20, 0, 18), pos = UDim2.new(0, 12, 0, 6) })
    local _, setHp = UIStyle.ProgressBar(gauges, C.Red, { dims = UDim2.new(1, -24, 0, 12), pos = UDim2.new(0, 12, 0, 26) })
    ui.setHp = setHp
    UIStyle.Label(gauges, { text = "Combustível", size = 14, color = C.Muted, align = Enum.TextXAlignment.Left, dims = UDim2.new(1, -20, 0, 18), pos = UDim2.new(0, 12, 0, 46) })
    ui.fuelText = UIStyle.Label(gauges, { text = "100%", size = 14, align = Enum.TextXAlignment.Right, dims = UDim2.new(1, -24, 0, 18), pos = UDim2.new(0, 12, 0, 46) })
    local _, setFuel = UIStyle.ProgressBar(gauges, C.Green, { dims = UDim2.new(1, -24, 0, 14), pos = UDim2.new(0, 12, 0, 66) })
    ui.setFuel = setFuel
    -- Galões: quanto falta até o próximo ("dá ou não dá?")
    local canIcon = Instance.new("Frame")
    canIcon.BackgroundColor3 = Color3.fromRGB(225, 40, 35)
    canIcon.Size = UDim2.new(0, 12, 0, 15)
    canIcon.Position = UDim2.new(0, 12, 0, 90)
    canIcon.Parent = gauges
    UIStyle.Corner(canIcon, 3)
    UIStyle.Label(gauges, { text = "Próximo galão", size = 14, color = C.Muted, align = Enum.TextXAlignment.Left, dims = UDim2.new(1, -40, 0, 18), pos = UDim2.new(0, 30, 0, 88) })
    ui.nextCan = UIStyle.Label(gauges, { text = "", size = 16, color = C.Gold, align = Enum.TextXAlignment.Right, dims = UDim2.new(1, -24, 0, 20), pos = UDim2.new(0, 12, 0, 87) })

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
    giveUp.Name = "GiveUpButton"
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
    -- Abaixo da pílula "BICHO PERTO" (HuntUI, y 96–126) para não ficar um texto em cima do outro
    ui.warning = UIStyle.Label(hud, { text = "", size = 26, color = C.Orange, dims = UDim2.new(0, 600, 0, 34), pos = UDim2.new(0.5, 0, 0, 150), anchor = Vector2.new(0.5, 0) })
    -- O que some com a luneta aberta (a retícula precisa da tela limpa)
    ui.raceWidgets = { biome, cpLabel, cpBar, distBox, earnBox, gauges, speedo, ui.hint, ui.warning }
    ui.banner = UIStyle.Label(hud, { text = "", size = 46, color = C.Gold, dims = UDim2.new(0, 700, 0, 60), pos = UDim2.new(0.5, 0, 0.42, 0), anchor = Vector2.new(0.5, 0.5), strokeThickness = 3 })
    ui.banner.Visible = false

    -- Manobras: nome grande, dinheiro e combo com a barra do tempo que falta (some sozinho)
    local stunt = Instance.new("Frame")
    stunt.Name = "Stunt"
    stunt.BackgroundTransparency = 1
    stunt.Size = UDim2.new(0, 640, 0, 120)
    stunt.Position = UDim2.new(0.5, 0, 0.3, 0)
    stunt.AnchorPoint = Vector2.new(0.5, 0.5)
    stunt.Visible = false
    stunt.Parent = hud
    ui.stunt = stunt
    ui.stuntText = UIStyle.Label(stunt, { text = "", size = 40, color = C.Gold, dims = UDim2.new(1, 0, 0, 46), pos = UDim2.new(0, 0, 0, 0), strokeThickness = 3 })
    -- Texto encolhe para caber (vários truques no mesmo pulo, tela de celular)
    ui.stuntText.TextScaled = true
    local maxSize = Instance.new("UITextSizeConstraint")
    maxSize.MaxTextSize = 40
    maxSize.Parent = ui.stuntText
    ui.stuntMoney = UIStyle.Label(stunt, { text = "", size = 28, color = C.Money, dims = UDim2.new(1, 0, 0, 32), pos = UDim2.new(0, 0, 0, 46), strokeThickness = 3 })
    local comboPill = pill(stunt, { color = C.Purple, dims = UDim2.new(0, 170, 0, 34), pos = UDim2.new(0.5, 0, 0, 82), anchor = Vector2.new(0.5, 0), radius = 17 })
    ui.comboPill = comboPill
    ui.comboText = UIStyle.Label(comboPill, { text = "", size = 20, dims = UDim2.new(1, 0, 1, -6) })
    local comboBar = Instance.new("Frame")
    comboBar.BackgroundColor3 = C.Gold
    comboBar.BorderSizePixel = 0
    comboBar.Size = UDim2.new(1, -20, 0, 4)
    comboBar.Position = UDim2.new(0, 10, 1, -7)
    comboBar.Parent = comboPill
    ui.comboBar = comboBar

    -- Aviso curto (galão, bandeira de recorde): abaixo do centro, fora do caminho dos botões
    ui.toast = UIStyle.Label(hud, { text = "", size = 30, color = C.Green, dims = UDim2.new(0, 640, 0, 40), pos = UDim2.new(0.5, 0, 0.6, 0), anchor = Vector2.new(0.5, 0.5), strokeThickness = 3 })
    ui.toast.Visible = false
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
        ui.gauges.Size = UDim2.new(0, 240, 0, 116)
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
        -- Manobra no meio da tela (no alto ficava em cima de "MONSTRO PERTO" e do combustível)
        ui.stunt.Size = UDim2.new(0, 440, 0, 120)
        ui.stunt.Position = UDim2.new(0.5, 0, 0.5, 0)
        ui.toast.Size = UDim2.new(0, 440, 0, 36)
        ui.toast.Position = UDim2.new(0.5, 0, 0.33, 0) -- longe dos botões de baixo e da direita
        HuntUI.ApplyLayout(true)
    else
        -- O layout de PC cabe em 1100×600; janela menor (ou celular com teclado) encolhe tudo junto
        -- em vez de sobrepor Câmera, Guincho e a dica
        local width = camera and camera.ViewportSize.X or 1280
        ui.hudScale.Scale = math.clamp(math.min(width / 1100, height / 600), 0.65, 1)
        ui.gauges.Position = UDim2.new(0, 14, 1, -14)
        ui.gauges.AnchorPoint = Vector2.new(0, 1)
        ui.gauges.Size = UDim2.new(0, 260, 0, 116)
        ui.speedo.Size = UDim2.new(0, 130, 0, 130)
        ui.speedo.Position = UDim2.new(1, -14, 1, -14)
        ui.speedo.AnchorPoint = Vector2.new(1, 1)
        ui.turbo.Position = UDim2.new(1, -156, 1, -84)
        ui.winch.Position = UDim2.new(1, -156, 1, -20)
        ui.cameraButton.Size = UDim2.new(0, 170, 0, 34)
        ui.cameraButton.Position = UDim2.new(0.5, 70, 1, -14)
        ui.cameraButton.AnchorPoint = Vector2.new(0, 1)
        ui.hint.Visible = true
        ui.stunt.Size = UDim2.new(0, 640, 0, 120)
        ui.stunt.Position = UDim2.new(0.5, 0, 0.3, 0)
        ui.toast.Size = UDim2.new(0, 640, 0, 40)
        ui.toast.Position = UDim2.new(0.5, 0, 0.6, 0)
        HuntUI.ApplyLayout(false)
    end
end

-- A pé (caçando bichos)
local FOOT_HINTS = {
    [Enum.PreferredInput.KeyboardAndMouse] = "Clique: bolha · F: bolha no monstro à frente · Q: mira com zoom · R: voltar ao jipe",
    [Enum.PreferredInput.Gamepad] = "RT: bolha · LT: mira com zoom · Y: voltar ao jipe",
    [Enum.PreferredInput.Touch] = "ATIRAR mira sozinho no monstro mais perto · MIRA dá zoom",
}

local function applyPreferredInput()
    local preferred = UserInputService.PreferredInput
    local hints = HuntUI.IsOnFoot() and FOOT_HINTS or HINTS
    ui.hint.Text = hints[preferred] or hints[Enum.PreferredInput.KeyboardAndMouse]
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

-- Som curto (só assets do Roblox já conferidos no jogo)
local function playSound(id, volume)
    local sound = Instance.new("Sound")
    sound.SoundId = id
    sound.Volume = volume or 0.5
    sound.Parent = ui.hud
    sound:Play()
    sound.Ended:Once(function() sound:Destroy() end)
    task.delay(4, function() if sound.Parent then sound:Destroy() end end)
end

-- Aviso curto abaixo do centro
local function showToast(text, color)
    ui.toast.Text = text
    ui.toast.TextColor3 = color or C.Green
    ui.toast.Visible = true
    UIStyle.PopIn(ui.toast)
    local token = {}
    ui.toastToken = token
    task.delay(2, function()
        if ui.toastToken == token then ui.toast.Visible = false end
    end)
end

-- ==================== MANOBRAS ====================

local comboEndsAt, comboWindow = 0, 1

local function decimal(value)
    if value % 1 == 0 then return tostring(value) end
    return (string.format("%.1f", value):gsub("%.", ","))
end

local function onStunt(info)
    if not active then return end
    if info.comboEnded then
        comboEndsAt = 0
        return
    end
    local names = {}
    for _, trick in ipairs(info.tricks or {}) do
        table.insert(names, trick.text)
    end
    ui.stuntText.Text = table.concat(names, "  ")
    ui.stuntText.TextColor3 = (#names > 1) and C.Orange or C.Gold
    ui.stuntMoney.Text = "+" .. Utils.FormatMoney(info.total or 0)
    ui.comboPill.Visible = (info.combo or 1) > 1
    ui.comboText.Text = "COMBO x" .. decimal(info.multiplier or 1)
    comboWindow = info.window or 4
    comboEndsAt = os.clock() + comboWindow
    ui.stunt.Visible = true
    UIStyle.PopIn(ui.stuntText)
    playSound(SOUND_STUNT, 0.35)
    local token = {}
    ui.stuntToken = token
    task.delay(2.2, function()
        if ui.stuntToken == token then
            ui.stuntText.Text = ""
            ui.stuntMoney.Text = ""
        end
    end)
end

-- Barra do combo diminuindo; acabou o tempo, some tudo
RunService.RenderStepped:Connect(function()
    if not ui.stunt or not ui.stunt.Visible then return end
    local left = comboEndsAt - os.clock()
    ui.comboBar.Size = UDim2.new(math.clamp(left / comboWindow, 0, 1), -20, 0, 4)
    if left <= 0 then
        ui.comboPill.Visible = false
        if ui.stuntText.Text == "" then ui.stunt.Visible = false end
    end
end)

-- ==================== RESULTADO ====================

local function createResults(screenGui)
    local card = UIStyle.Panel(screenGui, "VIAGEM ENCERRADA", C.Gold, {
        dims = UDim2.new(0, 400, 0, 380), pos = UDim2.new(0.5, 0, 0.5, 0), anchor = Vector2.new(0.5, 0.5),
    })
    card.Visible = false
    ui.card = card

    ui.resultDistance = UIStyle.Label(card, { text = "0 m", size = 46, color = C.Blue, dims = UDim2.new(1, 0, 0, 52), pos = UDim2.new(0, 0, 0, 44) })
    ui.resultRecord = UIStyle.Label(card, { text = "", size = 18, color = C.Green, dims = UDim2.new(1, 0, 0, 22), pos = UDim2.new(0, 0, 0, 96) })
    ui.resultCoins = UIStyle.Label(card, { text = "+$0", size = 32, color = C.Money, dims = UDim2.new(1, 0, 0, 38), pos = UDim2.new(0, 0, 0, 122) })
    ui.resultBreakdown = UIStyle.Label(card, { text = "", size = 15, color = C.Muted, wrapped = true, dims = UDim2.new(1, -40, 0, 66), pos = UDim2.new(0, 20, 0, 162) })
    ui.resultUnlock = UIStyle.Label(card, { text = "", size = 20, color = C.Gold, dims = UDim2.new(1, -20, 0, 26), pos = UDim2.new(0, 10, 0, 232) })
    ui.resultReason = UIStyle.Label(card, { text = "", size = 15, color = C.Muted, wrapped = true, dims = UDim2.new(1, -40, 0, 40), pos = UDim2.new(0, 20, 0, 260) })

    local back = UIStyle.Button(card, "VOLTAR À BASE", C.Green, { dims = UDim2.new(1, -60, 0, 50), pos = UDim2.new(0.5, 0, 1, -20), anchor = Vector2.new(0.5, 1), textSize = 20 })
    back.Name = "BackButton"
    card.Name = "ResultsCard"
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

    createHud(screenGui)
    createResults(screenGui)
    HuntUI.Create(ui.hud, {
        onFootChanged = RunUI.SetOnFoot,
        scopeChanged = function(scoped)
            for _, widget in ipairs(ui.raceWidgets) do
                widget.Visible = not scoped
            end
            if not scoped then applyPreferredInput() end -- a dica some de novo no celular
        end,
        notify = function(text)
            ui.warning.Text = text
            task.delay(1.5, function()
                if ui.warning.Text == text then ui.warning.Text = "" end
            end)
        end,
    })
    applyPreferredInput()
    UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(applyPreferredInput)
    GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(applyPreferredInput)

    refreshCameraButton()
    CarCamera.OnChanged(refreshCameraButton)

    -- Atalhos: turbo, guincho e câmera (teclado e gamepad). Mesmo padrão de entrada do resto do
    -- projeto (UserInputService.InputBegan); o Input Action System ainda não está ligado no jogo.
    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if not active or gameProcessed or HuntUI.IsOnFoot() then return end
        if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonX then
            Remotes.UseTurbo:FireServer()
        elseif input.KeyCode == Enum.KeyCode.G or input.KeyCode == Enum.KeyCode.ButtonY then
            Remotes.UseWinch:FireServer()
        elseif input.KeyCode == Enum.KeyCode.V or input.KeyCode == Enum.KeyCode.DPadUp then
            CarCamera.Toggle()
        end
    end)

    Remotes.RunProgress.OnClientEvent:Connect(RunUI.UpdateProgress)
    Remotes.DataUpdated.OnClientEvent:Connect(function(key, value)
        if key == "income" then
            income = value
            ui.income.Text = Utils.FormatIncome(income)
        end
    end)
    Remotes.StuntEvent.OnClientEvent:Connect(onStunt)
    Remotes.FuelCanCollected.OnClientEvent:Connect(function(canId, added, fuel, maxFuel)
        if not active then return end
        FuelCans.Collected(canId)
        local percent = maxFuel > 0 and math.floor(added / maxFuel * 100 + 0.5) or 0
        showToast(percent > 0 and ("GALÃO! +" .. percent .. "% COMBUSTÍVEL") or "GALÃO! TANQUE CHEIO", C.Green)
        ui.setFuel(maxFuel > 0 and fuel / maxFuel or 0)
        playSound(SOUND_PICKUP, 0.6)
    end)
    RecordFlags.Init(function(mine, name)
        if not active then return end
        if mine then
            showToast("PASSOU O SEU RECORDE!", C.Gold)
        else
            showToast("PASSOU " .. string.upper(name) .. "!", C.Blue)
        end
        playSound(SOUND_STUNT, 0.3)
    end)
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
    income = info.income or income
    ui.income.Text = Utils.FormatIncome(income)
    RunUI.UpdateProgress({
        distance = 0, speed = 0, fuel = info.maxFuel, maxFuel = info.maxFuel, earned = 0,
        nextCheckpoint = info.nextCheckpoint, hp = 1, maxHp = 1, turboReadyIn = 0, winchLeft = 0,
    })
    showBanner("VAI!", C.Green)
    ui.stunt.Visible = false
    ui.toast.Visible = false
    comboEndsAt = 0
    FuelCans.Start()
    AirControl.Start()
    RecordFlags.StartRun()
    DriveEffects.Start()
    CarCamera.Start()
    HuntUI.Start()
end

function RunUI.UpdateProgress(p)
    if not active then return end
    ui.distance.Text = Utils.FormatNumber(p.distance) .. " m"
    earned = p.earned or 0
    ui.earned.Text = "+" .. Utils.FormatMoney(earned)
    ui.speed.Text = tostring(p.speed or 0)
    ui.speedRing.Color = (p.turboActive and C.Orange) or C.Blue
    if p.biome then ui.biome.Text = string.upper(p.biome) end

    local fuelRatio = p.maxFuel > 0 and p.fuel / p.maxFuel or 0
    ui.setFuel(fuelRatio)
    ui.fuelText.Text = math.floor(fuelRatio * 100) .. "%"
    ui.setHp(p.maxHp > 0 and p.hp / p.maxHp or 0)

    -- Galões e bandeiras
    FuelCans.SetProgress(p.distance or 0)
    RecordFlags.SetProgress(p.distance or 0)
    if p.nextFuelCan then
        ui.nextCan.Text = Utils.FormatNumber(p.nextFuelCan) .. " m"
        ui.nextCan.TextColor3 = fuelRatio < 0.25 and C.Red or C.Gold
    else
        ui.nextCan.Text = "—"
    end

    local nextCp = p.nextCheckpoint or 0
    local flagName, flagLeft, flagMine = RecordFlags.NextAhead(p.distance or 0)
    if flagName and flagLeft <= 120 then
        -- "falta pouco para passar o fulano"
        ui.checkpointLabel.Text = string.format("Faltam %d m para %s", math.ceil(flagLeft), flagMine and "o seu recorde" or ("passar " .. flagName))
    else
        ui.checkpointLabel.Text = "Próximo checkpoint: " .. Utils.FormatNumber(nextCp) .. " m"
    end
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

    if p.inMud and (p.mudPower or 1) < 0.6 and not HuntUI.IsOnFoot() then
        ui.warning.Text = "ATOLANDO! Pneus melhores passam na lama"
    else
        ui.warning.Text = ""
    end
end

local function stopTripExtras()
    FuelCans.Stop()
    AirControl.Stop()
    RecordFlags.StopRun()
    if ui.stunt then ui.stunt.Visible = false end
end

function RunUI.ShowResults(results)
    active = false
    stopTripExtras()
    HuntUI.Stop()
    DriveEffects.Stop()
    CarCamera.Stop()
    ui.hud.Visible = false

    local b = results.breakdown or {}
    ui.resultDistance.Text = Utils.FormatNumber(results.distance) .. " m"
    ui.resultRecord.Text = results.newRecord and "NOVO RECORDE!" or ("Recorde: " .. Utils.FormatNumber(results.record or 0) .. " m")
    ui.resultCoins.Text = "+" .. Utils.FormatMoney(results.coins)
    local animals = results.animals or {}
    local animalText = #animals > 0 and ("Monstros: " .. #animals .. " (" .. table.concat(animals, ", ") .. ")") or "Nenhum monstro desta vez: desça do jipe e use as bolhas!"
    local stuntText = (b.stuntCount or 0) > 0 and string.format("   ·   Manobras (%d) +%s", b.stuntCount, Utils.FormatMoney(b.stunts or 0)) or ""
    ui.resultBreakdown.Text = string.format("Distância +%s   ·   Checkpoints +%s%s\nGalões: %d   ·   %s   ·   Renda %s",
        Utils.FormatMoney(b.distance or 0), Utils.FormatMoney(b.checkpoints or 0), stuntText, b.fuelCans or 0, animalText, Utils.FormatIncome(results.income or income))
    ui.resultUnlock.Text = (results.unlocked and #results.unlocked > 0) and ("BIOMA NOVO: " .. string.upper(table.concat(results.unlocked, ", "))) or ""
    ui.resultReason.Text = results.reason or ""
    ui.card.Visible = true
    UIStyle.PopIn(ui.card)
end

function RunUI.Hide()
    active = false
    stopTripExtras()
    HuntUI.Stop()
    DriveEffects.Stop()
    CarCamera.Stop()
    ui.hud.Visible = false
    ui.card.Visible = false
end

-- A pé (HuntUI): some Turbo, Guincho e Câmera; a câmera interna dá lugar à padrão até sentar
function RunUI.SetOnFoot(onFoot)
    ui.turbo.Visible = not onFoot
    ui.winch.Visible = not onFoot
    ui.cameraButton.Visible = not onFoot
    CarCamera.SetSuspended(onFoot)
    applyPreferredInput()
end

return RunUI
