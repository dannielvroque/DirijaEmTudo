--[[
    CaptureScreen.luau (StarterPlayerScripts)
    Tela de captura (dono, 2026-12-18; referência de mecânica em docs/referencias-visuais/caca-referencia,
    visual próprio). Depois que a bolha estoura:

    1. Sorteio rápido (AnimalsConfig.CaptureScreen.rollTime, ~1,5 s) com a sorte da viagem à vista
       ("Sorte x1,3"): a raridade gira e para na que o SERVIDOR já sorteou (é só suspense visual).
    2. O bicho girando no centro (ViewportFrame com o mesmo modelo de peças), raios de fundo na cor
       da raridade, NOME, RARIDADE, VARIANTE, TAMANHO, chance "1 em N" e renda "+$X/s" em verde.
    3. "TOQUE PARA CONTINUAR" (toque/clique em qualquer lugar, Espaço/Enter, botão A).

    Só UI e um modelo de até 12 peças; a câmera do jogo não sai do lugar. Capturas seguidas entram
    numa fila. (Ideia anotada para depois: botão "Vender?" aqui.)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AnimalsConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("AnimalsConfig"))
local Utils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utils"))
local UIStyle = require(script.Parent:WaitForChild("UIStyle"))
local AnimalView = require(script.Parent:WaitForChild("AnimalView"))

local CaptureScreen = {}

local C = UIStyle.Colors
local SETTINGS = AnimalsConfig.CaptureScreen
local RAY_COUNT = 10

local localPlayer = Players.LocalPlayer
local ui = {}
local queue = {}
local showing = false
local spinConnection = nil
local closeSignal = nil
local inputContext = nil

local function luckText(luck)
    local text = string.format("%.1f", luck or 1)
    text = string.gsub(text, "%.0$", "")
    return "Sorte x" .. string.gsub(text, "%.", ",")
end

-- ==================== MONTAGEM ====================

local function build()
    local gui = Instance.new("ScreenGui")
    gui.Name = "CaptureScreen"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 20
    gui.Enabled = false
    gui.Parent = localPlayer:WaitForChild("PlayerGui")
    ui.gui = gui
    local scale = Instance.new("UIScale")
    scale.Parent = gui
    ui.scale = scale

    -- Toque em qualquer lugar fecha (botão transparente na tela toda)
    local back = Instance.new("TextButton")
    back.Text = ""
    back.AutoButtonColor = false
    back.BackgroundColor3 = Color3.fromRGB(8, 10, 24)
    back.BackgroundTransparency = 0.15
    back.Size = UDim2.fromScale(1, 1)
    back.Parent = gui
    ui.back = back
    back.Activated:Connect(function()
        if closeSignal then closeSignal() end
    end)

    -- Raios de fundo (Frames finos girando; o pai gira e leva os filhos)
    local rays = Instance.new("Frame")
    rays.BackgroundTransparency = 1
    rays.AnchorPoint = Vector2.new(0.5, 0.5)
    rays.Position = UDim2.fromScale(0.5, 0.5)
    rays.Size = UDim2.fromOffset(10, 10)
    rays.Parent = gui
    ui.rays = rays
    ui.rayFrames = {}
    for i = 1, RAY_COUNT do
        local ray = Instance.new("Frame")
        ray.BorderSizePixel = 0
        ray.AnchorPoint = Vector2.new(0.5, 0.5)
        ray.Position = UDim2.fromScale(0.5, 0.5)
        ray.Size = UDim2.fromOffset(1400, 46)
        ray.Rotation = (i - 1) * 180 / RAY_COUNT
        ray.BackgroundTransparency = 0.8
        local gradient = Instance.new("UIGradient")
        gradient.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1),
        })
        gradient.Parent = ray
        ray.Parent = rays
        table.insert(ui.rayFrames, ray)
    end

    -- Bicho girando (ViewportFrame com câmera própria)
    local viewport = Instance.new("ViewportFrame")
    viewport.BackgroundTransparency = 1
    viewport.AnchorPoint = Vector2.new(0.5, 0.5)
    viewport.Position = UDim2.fromScale(0.5, 0.52)
    viewport.Size = UDim2.fromOffset(240, 240)
    viewport.Ambient = Color3.fromRGB(190, 190, 200)
    viewport.LightColor = Color3.fromRGB(255, 250, 235)
    viewport.LightDirection = Vector3.new(-1, -2, -1)
    viewport.Parent = gui
    ui.viewport = viewport
    local camera = Instance.new("Camera")
    camera.FieldOfView = 40
    camera.Parent = viewport
    viewport.CurrentCamera = camera
    ui.camera = camera

    -- Textos
    ui.title = UIStyle.Label(gui, { text = "", size = 44, dims = UDim2.new(1, 0, 0, 50), pos = UDim2.new(0.5, 0, 0, 40), anchor = Vector2.new(0.5, 0), strokeThickness = 4 })
    ui.rarity = UIStyle.Label(gui, { text = "", size = 28, dims = UDim2.new(1, 0, 0, 32), pos = UDim2.new(0.5, 0, 0, 92), anchor = Vector2.new(0.5, 0), strokeThickness = 3 })
    ui.traits = UIStyle.Label(gui, { text = "", size = 22, dims = UDim2.new(1, 0, 0, 26), pos = UDim2.new(0.5, 0, 0, 126), anchor = Vector2.new(0.5, 0), strokeThickness = 2 })
    ui.income = UIStyle.Label(gui, { text = "", size = 36, color = C.Money, dims = UDim2.new(1, 0, 0, 40), pos = UDim2.new(0.5, 0, 1, -112), anchor = Vector2.new(0.5, 0), strokeThickness = 3 })
    ui.chance = UIStyle.Label(gui, { text = "", size = 18, color = C.Muted, dims = UDim2.new(1, 0, 0, 22), pos = UDim2.new(0.5, 0, 1, -72), anchor = Vector2.new(0.5, 0) })
    ui.continue = UIStyle.Label(gui, { text = "TOQUE PARA CONTINUAR", size = 20, color = Color3.fromRGB(210, 215, 230), dims = UDim2.new(1, 0, 0, 24), pos = UDim2.new(0.5, 0, 1, -40), anchor = Vector2.new(0.5, 0) })
    ui.luck = UIStyle.Label(gui, { text = "", size = 40, color = Color3.fromRGB(120, 235, 110), dims = UDim2.new(1, 0, 0, 46), pos = UDim2.new(0.5, 0, 0.3, 0), anchor = Vector2.new(0.5, 0.5), strokeThickness = 4 })
    ui.rolling = UIStyle.Label(gui, { text = "", size = 46, dims = UDim2.new(1, 0, 0, 54), pos = UDim2.new(0.5, 0, 0.52, 0), anchor = Vector2.new(0.5, 0.5), strokeThickness = 4 })

    -- Espaço/Enter/A também continuam; o contexto afunda essas teclas (o Espaço não pula)
    local context = Instance.new("InputContext")
    context.Name = "TelaDeCaptura"
    context.Priority = 3000
    context.Sink = true
    context.Enabled = false
    local action = Instance.new("InputAction")
    action.Name = "Continuar"
    action.Type = Enum.InputActionType.Bool
    for name, key in pairs({ Espaco = Enum.KeyCode.Space, Enter = Enum.KeyCode.Return, Controle = Enum.KeyCode.ButtonA }) do
        local binding = Instance.new("InputBinding")
        binding.Name = name
        binding.KeyCode = key
        binding.Parent = action
    end
    action.Parent = context
    context.Parent = localPlayer:WaitForChild("PlayerScripts")
    inputContext = context
    action.Pressed:Connect(function()
        if closeSignal then closeSignal() end
    end)
end

local function applyScale()
    local camera = workspace.CurrentCamera
    local height = camera and camera.ViewportSize.Y or 720
    ui.scale.Scale = math.clamp(height / 560, 0.62, 1)
end

-- ==================== SEQUÊNCIA ====================

local function setPhase(roll)
    ui.luck.Visible = roll
    ui.rolling.Visible = roll
    for _, key in ipairs({ "title", "rarity", "traits", "income", "chance", "continue", "viewport", "rays" }) do
        ui[key].Visible = not roll
    end
end

local function showOne(data)
    local animal = AnimalsConfig.Animals[data.animalId]
    if not animal then return end
    local rarity = AnimalsConfig.GetRarity(animal.rarity)
    local variant = AnimalsConfig.GetVariant(data.variantId) or AnimalsConfig.Variants[1]
    local size = AnimalsConfig.GetSize(data.sizeId)

    ui.gui.Enabled = true
    inputContext.Enabled = true
    applyScale()

    -- 1) Sorteio rápido com a sorte à vista
    setPhase(true)
    ui.luck.Text = "🍀 " .. luckText(data.luck) .. " 🍀"
    UIStyle.PopIn(ui.luck)
    local started = os.clock()
    local index = 1
    while os.clock() - started < SETTINGS.rollTime do
        local fake = AnimalsConfig.Rarities[index]
        ui.rolling.Text = string.upper(fake.name)
        ui.rolling.TextColor3 = fake.color
        index = index % #AnimalsConfig.Rarities + 1
        -- Desacelera perto do fim (suspense)
        local progress = (os.clock() - started) / SETTINGS.rollTime
        task.wait(0.06 + progress * 0.14)
    end
    ui.rolling.Text = string.upper(rarity.name)
    ui.rolling.TextColor3 = rarity.color
    UIStyle.PopIn(ui.rolling)
    task.wait(0.35)

    -- 2) O bicho girando com raios, nome, raridade, variante, tamanho, chance e renda
    setPhase(false)
    ui.title.Text = string.upper(animal.name)
    ui.title.TextColor3 = variant.id == "dourado" and C.Gold or Color3.new(1, 1, 1)
    ui.rarity.Text = rarity.name
    ui.rarity.TextColor3 = rarity.color
    ui.traits.Text = (variant.id ~= "normal" and (string.upper(variant.name) .. "  ·  ") or "") .. string.upper(size.name)
    ui.traits.TextColor3 = variant.id ~= "normal" and (variant.rainbow and Color3.fromRGB(255, 150, 235) or C.Gold) or size.color
    ui.income.Text = Utils.FormatIncome(data.income or 0)
    ui.chance.Text = "Chance: 1 em " .. Utils.FormatNumber(data.oneIn or 1) .. ((data.total or 1) == 1 and "  ·  MONSTRO NOVO!" or ("  ·  Você tem " .. tostring(data.total)))
    for _, ray in ipairs(ui.rayFrames) do
        ray.BackgroundColor3 = rarity.color
    end
    UIStyle.PopIn(ui.title)

    -- Modelo no ViewportFrame, enquadrado pelo tamanho
    for _, child in ipairs(ui.viewport:GetChildren()) do
        if child:IsA("Model") then child:Destroy() end
    end
    local model = AnimalView.BuildShowcase(data.animalId, data.variantId, data.sizeId)
    model.Parent = ui.viewport
    local _, extents = model:GetBoundingBox()
    local radius = math.max(extents.X, extents.Y, extents.Z) * 0.5
    local center = Vector3.new(0, extents.Y * 0.5, 0)
    ui.camera.CFrame = CFrame.lookAt(center + Vector3.new(0, radius * 0.6, radius * 3.4), center)
    local angle = 0
    if spinConnection then spinConnection:Disconnect() end
    spinConnection = RunService.RenderStepped:Connect(function(dt)
        angle += dt * 1.4
        model:PivotTo(CFrame.Angles(0, angle, 0))
        ui.rays.Rotation = (ui.rays.Rotation + dt * 12) % 360
        ui.continue.TextTransparency = 0.25 + 0.25 * math.sin(os.clock() * 4)
    end)

    -- 3) Espera o toque (ou fecha sozinha depois de um tempo)
    local closed = false
    closeSignal = function() closed = true end
    local shownAt = os.clock()
    while not closed and os.clock() - shownAt < SETTINGS.autoClose do
        task.wait(0.05)
    end
    closeSignal = nil
    if spinConnection then
        spinConnection:Disconnect()
        spinConnection = nil
    end
    model:Destroy()
end

local function runQueue()
    if showing then return end
    showing = true
    while #queue > 0 do
        local data = table.remove(queue, 1)
        local ok, err = pcall(showOne, data)
        if not ok then warn("[CaptureScreen] " .. tostring(err)) end
    end
    ui.gui.Enabled = false
    inputContext.Enabled = false
    showing = false
end

-- ==================== API ====================

-- Mostra a captura (dados do servidor: animalId, variantId, sizeId, luck, oneIn, income, total)
function CaptureScreen.Show(data)
    if not ui.gui then build() end
    table.insert(queue, data)
    task.spawn(runQueue)
end

function CaptureScreen.IsOpen()
    return showing
end

-- Fecha tudo (fim da viagem)
function CaptureScreen.Clear()
    table.clear(queue)
    if closeSignal then closeSignal() end
end

return CaptureScreen
