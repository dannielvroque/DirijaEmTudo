--[[
    GarageUI.client.luau (StarterPlayerScripts)
    LocalScript que liga o cliente: interface da garagem, cena 3D (GarageView) e corrida (RunUI).
    Referências: docs/referencias-visuais/01 (identidade) e 10 (upgrades, evolução, personalização).

    Dois layouts (escolhidos pelo tamanho da tela, refeitos quando ela muda):
    - PC/tablet ("wide"): logo e menu à esquerda, painel de Upgrades/Personalização ao lado,
      cartão do veículo à direita, faixa de evolução embaixo.
    - Celular ("compact"): menu com botões grandes à esquerda, painel com linhas altas e lista
      que rola, cartão só na aba Garagem, sem logo nem faixa de evolução (o estágio está no cartão).
    Nos dois, a câmera da garagem desliza para o carro aparecer no espaço livre da tela,
    sem ficar atrás do painel aberto.

    Não decide nada: pede ao servidor e mostra o estado que ele manda.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")

local Config = ReplicatedStorage:WaitForChild("Config")
local UpgradesConfig = require(Config:WaitForChild("UpgradesConfig"))
local VehiclesConfig = require(Config:WaitForChild("VehiclesConfig"))
local CustomizationConfig = require(Config:WaitForChild("CustomizationConfig"))
local JeepLookConfig = require(Config:WaitForChild("JeepLookConfig"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local VehicleStats = require(Shared:WaitForChild("VehicleStats"))
local Utils = require(Shared:WaitForChild("Utils"))

local UIStyle = require(script.Parent:WaitForChild("UIStyle"))
local GarageView = require(script.Parent:WaitForChild("GarageView"))
local RunUI = require(script.Parent:WaitForChild("RunUI"))

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local C = UIStyle.Colors
local SOUND_CLICK = "rbxassetid://88442833509532"

-- Layout: telas com menos que isto de altura útil (pontos) usam o layout de celular
local COMPACT_MAX_HEIGHT = 560
-- Tamanho de referência de cada layout (a escala encolhe a tela até caber)
local WIDE_REFERENCE = Vector2.new(1040, 700)
local COMPACT_REFERENCE_HEIGHT = 400

local state = {
    coins = 0,           -- dinheiro (o campo salvo continua "coins"; na tela é "$")
    income = 0,          -- dinheiro por segundo dos bichos (o servidor calcula e paga)
    record = 0,
    vehicle = nil,       -- estado do servidor (vehicleId, levels, stats, stage, colorId, ownedColors)
    tab = "garage",      -- "garage", "upgrades", "paint"
    selectedUpgrade = "motor",
    dailyReady = false,
    compact = false,
}

local ui = {}
local screenGui = nil
local clickSound = nil
local uiScale = nil

-- ==================== HELPERS ====================

local function click()
    if clickSound then clickSound:Play() end
end

local function button(parent, text, color, props)
    local btn, label = UIStyle.Button(parent, text, color, props)
    btn.MouseButton1Click:Connect(click)
    return btn, label
end

-- Mensagem curta no topo
local function toast(text, color)
    ui.toast.Text = text
    ui.toast.TextColor3 = color or C.Text
    ui.toast.Visible = true
    local token = {}
    ui.toastToken = token
    task.delay(2.6, function()
        if ui.toastToken == token then
            ui.toast.Visible = false
        end
    end)
end

-- Nota verde de dinheiro (UIStyle.MoneyIcon); size = altura
local function moneyIcon(parent, size, pos)
    return UIStyle.MoneyIcon(parent, size, pos)
end

-- Texto curto do visual de um nível (JeepLookConfig), ou nil
local function lookLabel(upgradeId, level)
    local look = JeepLookConfig.Get(upgradeId, level)
    return look and look.label or nil
end

-- ==================== TOPO E LOGO ====================

local function createTop()
    local logo = Instance.new("Frame")
    logo.BackgroundTransparency = 1
    logo.Size = UDim2.new(0, 300, 0, 80)
    logo.Position = UDim2.new(0, 18, 0, 12)
    logo.Parent = screenGui
    ui.logo = logo
    UIStyle.Label(logo, { text = "DIRIJA POR TUDO", size = 22, align = Enum.TextXAlignment.Left, dims = UDim2.new(1, 0, 0, 26) })
    UIStyle.Label(logo, { text = "E PEGUE ANIMAIS", size = 30, color = C.Gold, align = Enum.TextXAlignment.Left, dims = UDim2.new(1, 0, 0, 36), pos = UDim2.new(0, 0, 0, 26), strokeThickness = 3 })

    local coins = Instance.new("Frame")
    coins.BackgroundColor3 = C.Panel
    coins.BackgroundTransparency = 0.1
    coins.Size = UDim2.new(0, 260, 0, 46)
    coins.Position = UDim2.new(0.5, 0, 0, 12)
    coins.AnchorPoint = Vector2.new(0.5, 0)
    coins.Parent = screenGui
    UIStyle.Corner(coins, 23)
    UIStyle.Border(coins, 2, C.PanelEdge)
    moneyIcon(coins, 24, UDim2.new(0, 12, 0.5, -12))
    ui.coinsFrame = coins
    ui.coins = UIStyle.Label(coins, { text = "$0", size = 26, color = C.Money, align = Enum.TextXAlignment.Left, dims = UDim2.new(1, -150, 1, 0), pos = UDim2.new(0, 56, 0, 0) })
    -- Renda dos bichos por segundo, à direita na mesma pílula
    ui.income = UIStyle.Label(coins, { text = "+$0/s", size = 18, color = C.Money, align = Enum.TextXAlignment.Right, dims = UDim2.new(0, 92, 1, 0), pos = UDim2.new(1, -14, 0, 0), anchor = Vector2.new(1, 0) })

    ui.toast = UIStyle.Label(screenGui, { text = "", size = 20, dims = UDim2.new(0, 700, 0, 28), pos = UDim2.new(0.5, 0, 0, 66), anchor = Vector2.new(0.5, 0) })
    ui.toast.Visible = false
end

-- ==================== MENU (ESQUERDA) ====================

local MENU = {
    { id = "play", text = "JOGAR", color = C.Green },
    { id = "garage", text = "GARAGEM" },
    { id = "upgrades", text = "UPGRADES" },
    { id = "paint", text = "PERSONALIZAR" },
    { id = "daily", text = "DIÁRIA" },
}

local refreshAll -- declarada abaixo
local applyLayout -- declarada abaixo

local function selectTab(tab)
    state.tab = tab
    refreshAll()
    applyLayout()
end

local function createMenu()
    local menu = Instance.new("Frame")
    menu.BackgroundTransparency = 1
    menu.Parent = screenGui
    ui.menuFrame = menu

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 10)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = menu
    ui.menuLayout = layout

    ui.menu = {}
    for index, item in ipairs(MENU) do
        local btn, label = button(menu, item.text, item.color or C.Panel, { dims = UDim2.new(1, 0, 0, 50) })
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Position = UDim2.new(0, 16, 0, 0)
        btn.MouseButton1Click:Connect(function()
            if item.id == "play" then
                Remotes.StartRun:FireServer()
            elseif item.id == "daily" then
                Remotes.ClaimDailyReward:FireServer()
            else
                selectTab(item.id)
            end
        end)
        btn.LayoutOrder = index -- ordem fixa na lista (sem isso o UIListLayout pode embaralhar)
        ui.menu[item.id] = { button = btn, label = label, isPlay = item.id == "play" }
    end
end

-- ==================== CARTÃO DO VEÍCULO (DIREITA) ====================

local STAT_ROWS = {
    { key = "speed", name = "Velocidade" },
    { key = "grip", name = "Tração" },
    { key = "suspension", name = "Estabilidade" },
    { key = "fuel", name = "Tanque", unit = " s" },
    { key = "durability", name = "Resistência" },
}

-- Valor máximo de cada stat do veículo com tudo no máximo: as barras enchem no máximo
local maxStatsCache = {}
local function maxStats(vehicleId)
    if not maxStatsCache[vehicleId] then
        local levels = {}
        for _, upgradeId in ipairs(UpgradesConfig.Order) do
            levels[upgradeId] = UpgradesConfig.Upgrades[upgradeId].maxLevel
        end
        maxStatsCache[vehicleId] = VehicleStats.Calculate(vehicleId, levels)
    end
    return maxStatsCache[vehicleId]
end

local function createVehicleCard()
    local card = UIStyle.Panel(screenGui, "Jipe Off-Road", nil, {
        dims = UDim2.new(0, 300, 0, 372), pos = UDim2.new(1, -18, 0.5, 0), anchor = Vector2.new(1, 0.5),
    })
    ui.card = card
    ui.cardScale = Instance.new("UIScale")
    ui.cardScale.Parent = card

    local tag = Instance.new("Frame")
    tag.BackgroundColor3 = C.Purple
    tag.Size = UDim2.new(0, 120, 0, 24)
    tag.Position = UDim2.new(0, 14, 0, 42)
    tag.Parent = card
    UIStyle.Corner(tag, 8)
    ui.stageTag = tag
    ui.stageLabel = UIStyle.Label(tag, { text = "Básico", size = 16, dims = UDim2.new(1, 0, 1, 0) })

    ui.statRows = {}
    for i, row in ipairs(STAT_ROWS) do
        local y = 76 + (i - 1) * 44
        UIStyle.Label(card, { text = row.name, size = 17, align = Enum.TextXAlignment.Left, dims = UDim2.new(0.6, 0, 0, 20), pos = UDim2.new(0, 16, 0, y) })
        local value = UIStyle.Label(card, { text = "", size = 16, color = C.Muted, align = Enum.TextXAlignment.Right, dims = UDim2.new(0.4, -16, 0, 20), pos = UDim2.new(0.6, 0, 0, y) })
        local _, setBar = UIStyle.ProgressBar(card, C.Green, { dims = UDim2.new(1, -32, 0, 10), pos = UDim2.new(0, 16, 0, y + 22) })
        ui.statRows[row.key] = { value = value, set = setBar, row = row }
    end

    ui.record = UIStyle.Label(card, { text = "Recorde: 0 m", size = 18, color = C.Gold, dims = UDim2.new(1, 0, 0, 22), pos = UDim2.new(0, 0, 1, -80) })
    local equipped = button(card, "EQUIPADO", C.Gold, { dims = UDim2.new(1, -40, 0, 42), pos = UDim2.new(0.5, 0, 1, -14), anchor = Vector2.new(0.5, 1), textSize = 20 })
    equipped.AutoButtonColor = false
end

local STAGE_COLORS = { C.Gray, C.Blue, C.Green, C.Orange, C.Gold }

local function refreshCard()
    local vehicle = state.vehicle
    if not vehicle then return end
    local config = VehiclesConfig.Vehicles[vehicle.vehicleId]
    ui.card:FindFirstChildOfClass("TextLabel").Text = config and (config.name .. " Off-Road") or "Veículo"
    ui.stageLabel.Text = vehicle.stageName or "Básico"
    ui.stageTag.BackgroundColor3 = STAGE_COLORS[vehicle.stage or 1]

    local maxima = maxStats(vehicle.vehicleId)
    for key, entry in pairs(ui.statRows) do
        local amount = vehicle.stats[key] or 0
        local maximum = maxima[key] or amount
        entry.set(maximum > 0 and amount / maximum or 0)
        if entry.row.unit then
            entry.value.Text = math.floor(amount) .. entry.row.unit
        else
            entry.value.Text = string.format("%.1f", amount)
        end
    end
    ui.record.Text = "Recorde: " .. Utils.FormatNumber(state.record) .. " m"
end

-- ==================== UPGRADES ====================

local function createUpgradesPanel()
    local panel = UIStyle.Panel(screenGui, "Upgrades do Veículo", C.Gold, {
        dims = UDim2.new(0, 440, 0, 520), pos = UDim2.new(0, 256, 0.5, 0), anchor = Vector2.new(0, 0.5),
    })
    ui.upgradesPanel = panel
    for _, child in ipairs(panel:GetChildren()) do
        if child:IsA("TextLabel") then ui.upgradesHeader = child end
        if child.Name == "Accent" then ui.upgradesAccent = child end
    end

    -- Detalhe do upgrade selecionado
    ui.upgradeTitle = UIStyle.Label(panel, { text = "", size = 22, color = C.Gold, align = Enum.TextXAlignment.Left, dims = UDim2.new(1, -28, 0, 26), pos = UDim2.new(0, 14, 0, 44) })
    ui.upgradeDescription = UIStyle.Label(panel, { text = "", size = 15, color = C.Muted, wrapped = true, align = Enum.TextXAlignment.Left, dims = UDim2.new(1, -28, 0, 38), pos = UDim2.new(0, 14, 0, 70) })
    ui.upgradeNext = UIStyle.Label(panel, { text = "", size = 16, color = C.Green, truncate = true, align = Enum.TextXAlignment.Left, dims = UDim2.new(1, -28, 0, 20), pos = UDim2.new(0, 14, 0, 108) })

    -- Lista que rola (no PC as 8 linhas cabem; no celular as linhas são altas e a lista rola)
    local list = Instance.new("ScrollingFrame")
    list.BackgroundTransparency = 1
    list.BorderSizePixel = 0
    list.ScrollBarThickness = 6
    list.ScrollBarImageColor3 = C.PanelEdge
    list.ScrollingDirection = Enum.ScrollingDirection.Y
    list.AutomaticCanvasSize = Enum.AutomaticSize.Y
    list.CanvasSize = UDim2.new()
    list.Parent = panel
    ui.upgradeList = list

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = list

    ui.upgradeRows = {}
    for index, upgradeId in ipairs(UpgradesConfig.Order) do
        local upgrade = UpgradesConfig.Upgrades[upgradeId]

        local row = Instance.new("TextButton")
        row.AutoButtonColor = false
        row.Text = ""
        row.BackgroundColor3 = C.PanelLight
        row.LayoutOrder = index
        row.Parent = list
        UIStyle.Corner(row, 10)
        UIStyle.Border(row, 2)

        local icon = Instance.new("Frame")
        icon.BackgroundColor3 = upgrade.color
        icon.Parent = row
        UIStyle.Corner(icon, 8)
        local iconLabel = UIStyle.Label(icon, { text = string.sub(upgrade.name, 1, 1), size = 22, dims = UDim2.new(1, 0, 1, 0) })

        local nameLabel = UIStyle.Label(row, { text = upgrade.name, size = 18, align = Enum.TextXAlignment.Left })
        local levelText = UIStyle.Label(row, { text = "", size = 13, color = C.Muted, align = Enum.TextXAlignment.Left })
        local levelBar, setLevel = UIStyle.LevelBar(row, upgrade.maxLevel, {})

        local buy, buyLabel = button(row, "", C.Green, { anchor = Vector2.new(1, 0.5), textSize = 17 })
        local buyIcon = moneyIcon(buy, 14, UDim2.new(0, 6, 0.5, -7))

        row.MouseButton1Click:Connect(function()
            click()
            state.selectedUpgrade = upgradeId
            refreshAll()
        end)
        buy.MouseButton1Click:Connect(function()
            state.selectedUpgrade = upgradeId
            Remotes.UpgradeVehicle:FireServer(upgradeId)
        end)

        ui.upgradeRows[upgradeId] = {
            row = row, icon = icon, iconLabel = iconLabel, nameLabel = nameLabel, levelText = levelText,
            levelBar = levelBar, setLevel = setLevel, buy = buy, buyLabel = buyLabel, buyIcon = buyIcon,
        }
    end
end

local function refreshUpgrades()
    local vehicle = state.vehicle
    ui.upgradesPanel.Visible = state.tab == "upgrades"
    if not vehicle or not ui.upgradesPanel.Visible then return end

    for upgradeId, entry in pairs(ui.upgradeRows) do
        local upgrade = UpgradesConfig.Upgrades[upgradeId]
        local level = VehicleStats.GetLevel(vehicle.levels, upgradeId)
        local cost = VehicleStats.UpgradeCost(upgradeId, level)
        entry.levelText.Text = "Nível " .. level .. "/" .. upgrade.maxLevel
        entry.setLevel(level)
        if cost then
            entry.buyLabel.Text = Utils.FormatNumber(cost)
            entry.buyIcon.Visible = true
            entry.buy.BackgroundColor3 = state.coins >= cost and C.Green or C.Gray
        else
            entry.buyLabel.Text = "MÁX"
            entry.buyIcon.Visible = false
            entry.buy.BackgroundColor3 = C.Gold
        end
        UIStyle.SetSelected(entry.row, upgradeId == state.selectedUpgrade)
    end

    local selected = UpgradesConfig.Upgrades[state.selectedUpgrade]
    local level = VehicleStats.GetLevel(vehicle.levels, state.selectedUpgrade)
    local isMax = level >= selected.maxLevel
    ui.upgradeTitle.Text = selected.name .. (isMax and "  ·  Nível máximo" or ("  ·  Nível " .. level .. " → " .. (level + 1)))
    ui.upgradeDescription.Text = selected.description
    local nextLabel = not isMax and lookLabel(state.selectedUpgrade, level + 1)
    ui.upgradeNext.Text = isMax and "Tudo comprado neste upgrade!" or (nextLabel and ("No jipe: " .. nextLabel) or "")
    ui.upgradeNext.TextColor3 = isMax and C.Gold or C.Green
end

-- ==================== PERSONALIZAÇÃO ====================

local function createPaintPanel()
    local panel = UIStyle.Panel(screenGui, "Personalização", C.Purple, {
        dims = UDim2.new(0, 440, 0, 300), pos = UDim2.new(0, 256, 0.5, 0), anchor = Vector2.new(0, 0.5),
    })
    ui.paintPanel = panel

    local grid = Instance.new("Frame")
    grid.BackgroundTransparency = 1
    grid.Size = UDim2.new(1, -24, 1, -60)
    grid.Position = UDim2.new(0, 12, 0, 48)
    grid.Parent = panel

    local layout = Instance.new("UIGridLayout")
    layout.CellSize = UDim2.new(0, 128, 0, 108)
    layout.CellPadding = UDim2.new(0, 10, 0, 10)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = grid
    ui.paintGrid = layout

    ui.swatches = {}
    for index, entry in ipairs(CustomizationConfig.Colors) do
        local swatch = Instance.new("TextButton")
        swatch.AutoButtonColor = false
        swatch.Text = ""
        swatch.BackgroundColor3 = C.PanelLight
        swatch.LayoutOrder = index
        swatch.Parent = grid
        UIStyle.Corner(swatch, 12)
        UIStyle.Border(swatch, 2)

        local color = Instance.new("Frame")
        color.BackgroundColor3 = entry.color
        color.Size = UDim2.new(1, -16, 0, 56)
        color.Position = UDim2.new(0, 8, 0, 8)
        color.Parent = swatch
        UIStyle.Corner(color, 10)
        UIStyle.Shine(color)

        UIStyle.Label(swatch, { text = entry.name, size = 16, dims = UDim2.new(1, 0, 0, 18), pos = UDim2.new(0, 0, 0, 66) })
        local price = UIStyle.Label(swatch, { text = "", size = 14, color = C.Gold, dims = UDim2.new(1, 0, 0, 16), pos = UDim2.new(0, 0, 0, 86) })

        swatch.MouseButton1Click:Connect(function()
            click()
            Remotes.SetVehicleColor:FireServer(entry.id)
        end)
        ui.swatches[entry.id] = { swatch = swatch, price = price, entry = entry, color = color }
    end
end

local function refreshPaint()
    local vehicle = state.vehicle
    ui.paintPanel.Visible = state.tab == "paint"
    if not vehicle or not ui.paintPanel.Visible then return end

    for colorId, item in pairs(ui.swatches) do
        local owned = table.find(vehicle.ownedColors or {}, colorId) ~= nil
        if colorId == vehicle.colorId then
            item.price.Text = "EM USO"
            item.price.TextColor3 = C.Green
        elseif owned then
            item.price.Text = "Já é sua"
            item.price.TextColor3 = C.Muted
        else
            item.price.Text = Utils.FormatMoney(item.entry.price)
            item.price.TextColor3 = state.coins >= item.entry.price and C.Money or C.Muted
        end
        UIStyle.SetSelected(item.swatch, colorId == vehicle.colorId)
    end
end

-- ==================== EVOLUÇÃO (EMBAIXO) ====================

local function createEvolution()
    local strip = Instance.new("Frame")
    strip.BackgroundColor3 = C.Panel
    strip.BackgroundTransparency = 0.1
    strip.Size = UDim2.new(0, 640, 0, 64)
    strip.Position = UDim2.new(0.5, 0, 1, -16)
    strip.AnchorPoint = Vector2.new(0.5, 1)
    strip.Parent = screenGui
    UIStyle.Corner(strip, 14)
    UIStyle.Border(strip, 2, C.PanelEdge)
    ui.evolution = strip

    UIStyle.Label(strip, { text = "EVOLUÇÃO DO JIPE", size = 14, color = C.Gold, dims = UDim2.new(1, 0, 0, 16), pos = UDim2.new(0, 0, 0, 4) })

    local row = Instance.new("Frame")
    row.BackgroundTransparency = 1
    row.Size = UDim2.new(1, -20, 0, 34)
    row.Position = UDim2.new(0, 10, 0, 24)
    row.Parent = strip
    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 8)
    layout.Parent = row

    ui.stages = {}
    for i, stage in ipairs(UpgradesConfig.Stages) do
        local pillFrame = Instance.new("Frame")
        pillFrame.BackgroundColor3 = C.PanelLight
        pillFrame.Size = UDim2.new(0, 112, 1, 0)
        pillFrame.LayoutOrder = i
        pillFrame.Parent = row
        UIStyle.Corner(pillFrame, 10)
        UIStyle.Border(pillFrame, 2)
        UIStyle.Label(pillFrame, { text = stage.name, size = 15, dims = UDim2.new(1, 0, 1, 0) })
        ui.stages[i] = pillFrame
    end
end

local function refreshEvolution()
    local current = state.vehicle and state.vehicle.stage or 1
    for i, pillFrame in ipairs(ui.stages) do
        pillFrame.BackgroundColor3 = i <= current and STAGE_COLORS[i] or C.PanelLight
        UIStyle.SetSelected(pillFrame, i == current)
    end
end

-- ==================== LAYOUT (PC x CELULAR) ====================

-- Linhas da lista de upgrades nos dois tamanhos
local ROW_WIDE = { height = 42, icon = 32, name = 18, level = 13, barWidth = 200, barHeight = 9, buy = Vector2.new(110, 32), buyText = 17 }
local ROW_COMPACT = { height = 64, icon = 46, name = 22, level = 16, barWidth = 110, barHeight = 12, buy = Vector2.new(124, 52), buyText = 22 }

local function layoutRows(spec)
    for _, entry in pairs(ui.upgradeRows) do
        entry.row.Size = UDim2.new(1, -10, 0, spec.height)
        entry.icon.Size = UDim2.new(0, spec.icon, 0, spec.icon)
        entry.icon.Position = UDim2.new(0, 6, 0.5, -spec.icon / 2)
        entry.iconLabel.TextSize = spec.icon * 0.65
        local textX = spec.icon + 14
        entry.nameLabel.TextSize = spec.name
        entry.nameLabel.Size = UDim2.new(0, 150, 0, spec.name + 2)
        entry.nameLabel.Position = UDim2.new(0, textX, 0, spec.height * 0.08)
        entry.levelText.TextSize = spec.level
        entry.levelText.Size = UDim2.new(0, 110, 0, spec.level + 2)
        if state.compact then
            -- No celular o nível fica embaixo do nome, ao lado da barra
            entry.levelText.Position = UDim2.new(0, textX + spec.barWidth + 8, 1, -(spec.barHeight + spec.level + 8))
        else
            entry.levelText.Position = UDim2.new(0, 168, 0, 5)
        end
        entry.levelBar.Size = UDim2.new(0, spec.barWidth, 0, spec.barHeight)
        entry.levelBar.Position = UDim2.new(0, textX, 1, -(spec.barHeight + 8))
        entry.buy.Size = UDim2.fromOffset(spec.buy.X, spec.buy.Y)
        entry.buy.Position = UDim2.new(1, -6, 0.5, 0)
        entry.buyLabel.TextSize = spec.buyText
        entry.buyLabel.Position = UDim2.new(0, 26, 0, 0)
        entry.buyLabel.Size = UDim2.new(1, -30, 1, 0)
    end
end

-- Onde o carro aparece: no meio do espaço livre entre o que está aberto à esquerda e à direita
local function updateFocus()
    local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
    if not viewport or viewport.X <= 1 or not screenGui.Enabled then return end
    local left = ui.menuFrame.AbsolutePosition.X + ui.menuFrame.AbsoluteSize.X
    for _, panel in ipairs({ ui.upgradesPanel, ui.paintPanel }) do
        if panel.Visible then
            left = math.max(left, panel.AbsolutePosition.X + panel.AbsoluteSize.X)
        end
    end
    local right = viewport.X
    if ui.card.Visible then
        right = ui.card.AbsolutePosition.X
    end
    local free = math.max(right - left, 1)
    local center = (left + right) / 2 / viewport.X
    -- O carro ocupa ~60% da largura da tela; se o espaço livre é menor, o campo de visão abre
    local zoom = math.clamp(0.6 / (free / viewport.X), 1, 1.5)
    GarageView.SetFocus(center, zoom)
end

function applyLayout()
    local camera = workspace.CurrentCamera
    if not camera or not screenGui then return end
    local viewport = camera.ViewportSize
    if viewport.X <= 1 or viewport.Y <= 1 then return end
    local height = viewport.Y - GuiService:GetGuiInset().Y
    local compact = height < COMPACT_MAX_HEIGHT
    state.compact = compact

    local panelOpen = state.tab == "upgrades" or state.tab == "paint"
    if compact then
        uiScale.Scale = math.clamp(height / COMPACT_REFERENCE_HEIGHT, 0.6, 1)
        ui.logo.Visible = false
        ui.evolution.Visible = false
        ui.coinsFrame.Size = UDim2.new(0, 240, 0, 42)
        ui.coinsFrame.Position = UDim2.new(0.5, 0, 0, 6)
        ui.toast.Position = UDim2.new(0.5, 0, 0, 52)

        ui.menuFrame.Size = UDim2.new(0, 180, 0, 62 + 4 * 54 + 4 * 6)
        ui.menuFrame.Position = UDim2.new(0, 10, 0.5, 24)
        ui.menuFrame.AnchorPoint = Vector2.new(0, 0.5)
        ui.menuLayout.Padding = UDim.new(0, 6)
        for _, item in pairs(ui.menu) do
            item.button.Size = UDim2.new(1, 0, 0, item.isPlay and 62 or 54)
            item.label.TextSize = item.isPlay and 28 or 22
        end

        -- Painel ocupa a faixa do meio, do topo ao rodapé; o carro fica à direita
        ui.upgradesPanel.Size = UDim2.new(0, 420, 1, -60)
        ui.upgradesPanel.Position = UDim2.new(0, 200, 0, 52)
        ui.upgradesPanel.AnchorPoint = Vector2.new(0, 0)
        ui.upgradesHeader.Visible = false
        if ui.upgradesAccent then ui.upgradesAccent.Visible = false end
        ui.upgradeTitle.Position = UDim2.new(0, 14, 0, 8)
        ui.upgradeDescription.Visible = false
        ui.upgradeNext.Position = UDim2.new(0, 14, 0, 36)
        ui.upgradeList.Position = UDim2.new(0, 10, 0, 62)
        ui.upgradeList.Size = UDim2.new(1, -16, 1, -70)
        layoutRows(ROW_COMPACT)

        ui.paintPanel.Size = UDim2.new(0, 420, 0, 272)
        ui.paintPanel.Position = UDim2.new(0, 200, 0, 52)
        ui.paintPanel.AnchorPoint = Vector2.new(0, 0)
        ui.paintGrid.CellSize = UDim2.new(0, 124, 0, 102)

        -- Cartão só na aba Garagem (com painel aberto ele tiraria o espaço do carro)
        ui.card.Visible = not panelOpen
        ui.card.Position = UDim2.new(1, -10, 0, 52)
        ui.card.AnchorPoint = Vector2.new(1, 0)
        ui.cardScale.Scale = 0.92
    else
        uiScale.Scale = math.clamp(math.min(viewport.X / WIDE_REFERENCE.X, height / WIDE_REFERENCE.Y), 0.6, 1)
        ui.logo.Visible = true
        ui.evolution.Visible = true
        ui.coinsFrame.Size = UDim2.new(0, 260, 0, 46)
        ui.coinsFrame.Position = UDim2.new(0.5, 0, 0, 12)
        ui.toast.Position = UDim2.new(0.5, 0, 0, 66)

        ui.menuFrame.Size = UDim2.new(0, 220, 0, 62 + 4 * 50 + 4 * 10)
        ui.menuFrame.Position = UDim2.new(0, 18, 0.5, 0)
        ui.menuFrame.AnchorPoint = Vector2.new(0, 0.5)
        ui.menuLayout.Padding = UDim.new(0, 10)
        for _, item in pairs(ui.menu) do
            item.button.Size = UDim2.new(1, 0, 0, item.isPlay and 62 or 50)
            item.label.TextSize = item.isPlay and 28 or 20
        end

        ui.upgradesPanel.Size = UDim2.new(0, 440, 0, 520)
        ui.upgradesPanel.Position = UDim2.new(0, 256, 0.5, 0)
        ui.upgradesPanel.AnchorPoint = Vector2.new(0, 0.5)
        ui.upgradesHeader.Visible = true
        if ui.upgradesAccent then ui.upgradesAccent.Visible = true end
        ui.upgradeTitle.Position = UDim2.new(0, 14, 0, 44)
        ui.upgradeDescription.Visible = true
        ui.upgradeNext.Position = UDim2.new(0, 14, 0, 108)
        ui.upgradeList.Position = UDim2.new(0, 12, 0, 132)
        ui.upgradeList.Size = UDim2.new(1, -18, 1, -140)
        layoutRows(ROW_WIDE)

        ui.paintPanel.Size = UDim2.new(0, 440, 0, 300)
        ui.paintPanel.Position = UDim2.new(0, 256, 0.5, 0)
        ui.paintPanel.AnchorPoint = Vector2.new(0, 0.5)
        ui.paintGrid.CellSize = UDim2.new(0, 128, 0, 108)

        ui.card.Visible = true
        ui.card.Position = UDim2.new(1, -18, 0.5, 0)
        ui.card.AnchorPoint = Vector2.new(1, 0.5)
        ui.cardScale.Scale = 1
    end
    -- Posições absolutas só ficam certas no próximo quadro
    task.defer(updateFocus)
end

-- ==================== ATUALIZAÇÃO GERAL ====================

function refreshAll()
    ui.coins.Text = Utils.FormatMoney(state.coins)
    ui.income.Text = Utils.FormatIncome(state.income)
    for id, item in pairs(ui.menu) do
        if id ~= "play" then
            UIStyle.SetSelected(item.button, id == state.tab)
        end
    end
    ui.menu.daily.label.Text = state.dailyReady and "DIÁRIA (PRONTA!)" or "DIÁRIA"
    refreshCard()
    refreshUpgrades()
    refreshPaint()
    refreshEvolution()
end

local function showGarage(visible)
    screenGui.Enabled = visible
    if visible then
        GarageView.Show()
        applyLayout()
    else
        GarageView.Hide()
    end
end

-- Algum upgrade subiu de nível em relação ao estado anterior? Devolve o id (ou nil)
local function upgradedId(old, new)
    if not old or not new or old.vehicleId ~= new.vehicleId then return nil end
    for _, upgradeId in ipairs(UpgradesConfig.Order) do
        if VehicleStats.GetLevel(new.levels, upgradeId) > VehicleStats.GetLevel(old.levels, upgradeId) then
            return upgradeId
        end
    end
    return nil
end

-- ==================== EVENTOS DO SERVIDOR ====================

local function connectServerEvents()
    Remotes.VehicleUpdated.OnClientEvent:Connect(function(vehicle)
        local bought = upgradedId(state.vehicle, vehicle)
        local oldStage = state.vehicle and state.vehicle.stage or nil
        state.vehicle = vehicle
        GarageView.SetVehicle(vehicle)
        refreshAll()
        if bought then
            -- Comemoração: o jipe novo pula no elevador, brilha e toca o som; a mensagem diz o que mudou
            GarageView.Celebrate()
            local level = VehicleStats.GetLevel(vehicle.levels, bought)
            local label = lookLabel(bought, level)
            local name = UpgradesConfig.Upgrades[bought].name
            if oldStage and vehicle.stage and vehicle.stage > oldStage then
                toast("Novo estágio: " .. tostring(vehicle.stageName) .. "! " .. (JeepLookConfig.StageLabels[vehicle.stage] or ""), C.Gold)
            else
                toast(name .. " nível " .. level .. (label and (": " .. label) or "") .. "!", C.Gold)
            end
        end
    end)

    Remotes.DataUpdated.OnClientEvent:Connect(function(key, value)
        if key == "coins" then
            state.coins = value
            refreshAll()
        elseif key == "income" then
            state.income = value
            refreshAll()
        elseif key == "record" then
            state.record = value
            refreshAll()
        end
    end)

    Remotes.NotifyError.OnClientEvent:Connect(function(_, message)
        toast(message, C.Red)
    end)

    Remotes.DailyRewardClaimed.OnClientEvent:Connect(function(reward, streak)
        state.dailyReady = false
        toast("Diária dia " .. streak .. ": +" .. Utils.FormatMoney(reward.amount or 0), C.Money)
        refreshAll()
    end)

    Remotes.RunStarted.OnClientEvent:Connect(function(info)
        showGarage(false)
        RunUI.Start(info)
    end)

    Remotes.RunResults.OnClientEvent:Connect(RunUI.ShowResults)
end

-- ==================== INICIALIZAÇÃO ====================

screenGui = Instance.new("ScreenGui")
screenGui.Name = "GarageUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui
uiScale = Instance.new("UIScale")
uiScale.Name = "LayoutScale"
uiScale.Parent = screenGui

clickSound = Instance.new("Sound")
clickSound.SoundId = SOUND_CLICK
clickSound.Volume = 0.5
clickSound.Parent = screenGui

createTop()
createMenu()
createVehicleCard()
createUpgradesPanel()
createPaintPanel()
createEvolution()

RunUI.Create({
    onGiveUp = function()
        Remotes.EndRun:FireServer()
    end,
    onBack = function()
        RunUI.Hide()
        showGarage(true)
    end,
})

-- Refaz o layout quando a tela muda de tamanho (girar o celular, redimensionar a janela)
local cameraConnection = nil
local function watchCamera()
    if cameraConnection then cameraConnection:Disconnect() end
    local camera = workspace.CurrentCamera
    if camera then
        cameraConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyLayout)
    end
    applyLayout()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)

connectServerEvents()
refreshAll()
showGarage(true)
watchCamera()

-- O enquadramento usa as posições reais dos painéis, que o Roblox só calcula depois de
-- desenhar; reconfere algumas vezes por segundo enquanto a garagem está aberta
task.spawn(function()
    while true do
        task.wait(0.2)
        if screenGui.Enabled then
            updateFocus()
        end
    end
end)

-- Espera o servidor carregar os dados do jogador
task.spawn(function()
    local data = nil
    while not data do
        data = Remotes.GetPlayerData:InvokeServer()
        if not data then
            task.wait(1)
        end
    end
    state.coins = data.coins
    state.income = data.income or 0
    state.record = data.record or 0
    state.dailyReady = data.dailyReady
    state.vehicle = data.vehicle
    GarageView.SetVehicle(data.vehicle)
    refreshAll()
end)
