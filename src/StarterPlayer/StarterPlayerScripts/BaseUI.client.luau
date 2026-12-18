--[[
    BaseUI.client.luau (StarterPlayerScripts)
    LocalScript que liga o cliente: interface da base, Loja do jipe, bases (BaseView) e corrida (RunUI).
    Substitui a interface da garagem (a garagem saiu em 2026-12-18, pedido do dono).
    Referências: docs/referencias-visuais/01 (identidade), 10 (upgrades e evolução) e
    caca-referencia/05 (botão Loja na tela, base com os bichos e a renda).

    Na base (a pé):
    - Topo: dinheiro e renda dos bichos (+$X/s)
    - Esquerda: botões LOJA e DIÁRIA
    - Direita, embaixo: DIRIGIR (no celular, acima do botão de pular); também dá para andar até o
      jipe e usar o prompt "Dirigir"
    - Canto superior direito: ranking do servidor por renda $/s (as 5 bases)
    - Ao voltar depois de um tempo fora: "Enquanto você estava fora: +$X" com COLETAR

    Loja: painel com os upgrades do jipe (UpgradesConfig) e as cores (CustomizationConfig). A câmera
    vai para o jipe REAL estacionado (ShopCamera) e cada compra aparece nele na hora (o servidor refaz
    o jipe). Dois layouts: PC/tablet ("wide") e celular ("compact"), refeitos quando a tela muda.

    Não decide nada: pede ao servidor e mostra o estado que ele manda.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local UpgradesConfig = require(Config:WaitForChild("UpgradesConfig"))
local CustomizationConfig = require(Config:WaitForChild("CustomizationConfig"))
local JeepLookConfig = require(Config:WaitForChild("JeepLookConfig"))
local BasesConfig = require(Config:WaitForChild("BasesConfig"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local VehicleStats = require(Shared:WaitForChild("VehicleStats"))
local Utils = require(Shared:WaitForChild("Utils"))

local UIStyle = require(script.Parent:WaitForChild("UIStyle"))
local ShopCamera = require(script.Parent:WaitForChild("ShopCamera"))
local BaseView = require(script.Parent:WaitForChild("BaseView"))
local RunUI = require(script.Parent:WaitForChild("RunUI"))

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local C = UIStyle.Colors
local SOUND_CLICK = "rbxassetid://88442833509532"

-- Layout: telas com menos que isto de altura útil (pontos) usam o layout de celular
local COMPACT_MAX_HEIGHT = 560
local WIDE_REFERENCE = Vector2.new(1040, 700)
local COMPACT_REFERENCE_HEIGHT = 400

local state = {
    coins = 0,           -- dinheiro (o campo salvo continua "coins"; na tela é "$")
    income = 0,          -- dinheiro por segundo dos bichos (o servidor calcula e paga)
    record = 0,
    vehicle = nil,       -- estado do servidor (vehicleId, levels, stats, stage, colorId, ownedColors)
    shopOpen = false,
    tab = "upgrades",    -- aba da Loja: "upgrades" ou "paint"
    selectedUpgrade = "motor",
    dailyReady = false,
    compact = false,
    touch = false,
    running = false,     -- na estrada (a interface da base some)
    offline = nil,       -- { amount, seconds } da renda do tempo fora (tela aberta)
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

-- Texto curto do visual de um nível (JeepLookConfig), ou nil
local function lookLabel(upgradeId, level)
    local look = JeepLookConfig.Get(upgradeId, level)
    return look and look.label or nil
end

local function startTrip()
    if state.running then return end
    Remotes.StartRun:FireServer()
end

local refreshAll -- declaradas abaixo
local applyLayout

-- ==================== TOPO ====================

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
    UIStyle.MoneyIcon(coins, 24, UDim2.new(0, 12, 0.5, -12))
    ui.coinsFrame = coins
    ui.coins = UIStyle.Label(coins, { text = "$0", size = 26, color = C.Money, align = Enum.TextXAlignment.Left, dims = UDim2.new(1, -150, 1, 0), pos = UDim2.new(0, 56, 0, 0) })
    ui.income = UIStyle.Label(coins, { text = "+$0/s", size = 18, color = C.Money, align = Enum.TextXAlignment.Right, dims = UDim2.new(0, 92, 1, 0), pos = UDim2.new(1, -14, 0, 0), anchor = Vector2.new(1, 0) })

    ui.toast = UIStyle.Label(screenGui, { text = "", size = 20, dims = UDim2.new(0, 700, 0, 28), pos = UDim2.new(0.5, 0, 0, 66), anchor = Vector2.new(0.5, 0) })
    ui.toast.Visible = false
end

-- ==================== BOTÕES DA BASE ====================

local function selectTab(tab)
    state.tab = tab
    refreshAll()
    applyLayout()
end

local function openShop(open)
    if state.running then open = false end
    state.shopOpen = open
    if open then
        ShopCamera.Show()
    else
        ShopCamera.Hide()
    end
    BaseView.SetPromptEnabled(not open)
    refreshAll()
    applyLayout()
end

local function createBaseButtons()
    -- LOJA: botão grande e quadrado (como o das referências), com um "carrinho" de blocos
    local shop, shopLabel = button(screenGui, "", C.Red, { dims = UDim2.new(0, 96, 0, 96), radius = 18 })
    ui.shopButton = shop
    shop.Name = "ShopButton"
    local icon = Instance.new("Frame")
    icon.BackgroundColor3 = C.Gold
    icon.Size = UDim2.new(0.5, 0, 0.3, 0)
    icon.Position = UDim2.new(0.25, 0, 0.16, 0)
    icon.Parent = shop
    UIStyle.Corner(icon, 6)
    UIStyle.Border(icon, 2)
    local handle = Instance.new("Frame")
    handle.BackgroundTransparency = 1
    handle.Size = UDim2.new(0.3, 0, 0.14, 0)
    handle.Position = UDim2.new(0.35, 0, 0.06, 0)
    handle.Parent = shop
    UIStyle.Corner(handle, 6)
    UIStyle.Border(handle, 3, C.Gold)
    shopLabel.Text = "LOJA"
    shopLabel.TextSize = 24
    shopLabel.Size = UDim2.new(1, -8, 0.4, 0)
    shopLabel.Position = UDim2.new(0, 4, 0.55, 0)
    shop.MouseButton1Click:Connect(function()
        openShop(not state.shopOpen)
    end)

    local daily, dailyLabel = button(screenGui, "DIÁRIA", C.Purple, { dims = UDim2.new(0, 96, 0, 44), textSize = 17 })
    ui.dailyButton, ui.dailyLabel = daily, dailyLabel
    daily.Name = "DailyButton"
    daily.MouseButton1Click:Connect(function()
        Remotes.ClaimDailyReward:FireServer()
    end)

    local drive, driveLabel = button(screenGui, "DIRIGIR", C.Green, { dims = UDim2.new(0, 170, 0, 64), textSize = 30, radius = 16 })
    ui.driveButton, ui.driveLabel = drive, driveLabel
    drive.Name = "DriveButton"
    drive.MouseButton1Click:Connect(startTrip)
    ui.driveHint = UIStyle.Label(screenGui, { text = "ou chegue no jipe e aperte E", size = 14, color = C.Muted, dims = UDim2.new(0, 220, 0, 18) })
end

-- ==================== RANKING DO SERVIDOR ====================
-- As 5 bases por renda $/s (exibição passiva: só nome e renda, sem interação)

local RANK_ROWS = BasesConfig.Count

local function createRanking()
    local panel = UIStyle.Panel(screenGui, nil, nil, { dims = UDim2.new(0, 210, 0, 34 + RANK_ROWS * 24), transparency = 0.2 })
    ui.ranking = panel
    panel.Name = "Ranking"
    UIStyle.Label(panel, { text = "RANKING  $/s", size = 16, color = C.Gold, dims = UDim2.new(1, 0, 0, 22), pos = UDim2.new(0, 0, 0, 6) })
    ui.rankRows = {}
    for i = 1, RANK_ROWS do
        local y = 30 + (i - 1) * 24
        local name = UIStyle.Label(panel, { text = "", size = 15, align = Enum.TextXAlignment.Left, truncate = true, dims = UDim2.new(0.6, -10, 0, 22), pos = UDim2.new(0, 10, 0, y) })
        local value = UIStyle.Label(panel, { text = "", size = 15, color = C.Money, align = Enum.TextXAlignment.Right, dims = UDim2.new(0.4, -10, 0, 22), pos = UDim2.new(0.6, 0, 0, y) })
        ui.rankRows[i] = { name = name, value = value }
    end
end

local function refreshRanking()
    local root = Workspace:FindFirstChild("Bases")
    local entries = {}
    for _, plot in ipairs(root and root:GetChildren() or {}) do
        local owner = plot:IsA("Model") and plot:GetAttribute("OwnerName")
        if owner and owner ~= "" then
            table.insert(entries, { name = owner, income = plot:GetAttribute("Income") or 0, me = plot:GetAttribute("OwnerId") == localPlayer.UserId })
        end
    end
    table.sort(entries, function(a, b)
        if a.income ~= b.income then return a.income > b.income end
        return a.name < b.name
    end)
    -- Só as linhas usadas (com 1 jogador o painel é pequeno e não encosta no DIRIGIR)
    ui.ranking.Size = UDim2.new(0, 210, 0, 34 + math.max(#entries, 1) * 24)
    for i, row in ipairs(ui.rankRows) do
        local entry = entries[i]
        row.name.Text = entry and (i .. ". " .. entry.name) or ""
        row.name.TextColor3 = (entry and entry.me) and C.Gold or C.Text
        row.value.Text = entry and Utils.FormatIncome(entry.income) or ""
    end
    -- Placa de ranking no funil (WorldBuilder monta, aqui só escreve)
    local track = Workspace:FindFirstChild("Track")
    local board = track and track:FindFirstChild("RankingBoard", true)
    local gui = board and board:FindFirstChild("Ranking", true)
    if gui then
        for i = 1, BasesConfig.Count do
            local label = gui:FindFirstChild("Row" .. i)
            local entry = entries[i]
            if label then
                label.Text = entry and string.format("%d. %s   %s", i, entry.name, Utils.FormatIncome(entry.income)) or ""
                label.TextColor3 = (entry and entry.me) and C.Gold or C.Text
            end
        end
    end
end

-- ==================== LOJA ====================

local function createShopPanel()
    local panel = UIStyle.Panel(screenGui, nil, nil, { dims = UDim2.new(0, 440, 0, 540) })
    ui.shopPanel = panel
    panel.Name = "ShopPanel"

    -- Abas e fechar
    local tabs = {}
    for i, spec in ipairs({ { id = "upgrades", text = "UPGRADES", color = C.Gold }, { id = "paint", text = "CORES", color = C.Purple } }) do
        local tab = button(panel, spec.text, C.PanelLight, { dims = UDim2.new(0, 150, 0, 38), pos = UDim2.new(0, 12 + (i - 1) * 158, 0, 10), textSize = 18 })
        tab:SetAttribute("TabColor", spec.color)
        tab.MouseButton1Click:Connect(function()
            selectTab(spec.id)
        end)
        tabs[spec.id] = tab
    end
    ui.tabs = tabs
    local close = button(panel, "X", C.Red, { dims = UDim2.new(0, 40, 0, 38), pos = UDim2.new(1, -12, 0, 10), anchor = Vector2.new(1, 0), textSize = 20 })
    close.MouseButton1Click:Connect(function()
        openShop(false)
    end)

    -- ===== Upgrades =====
    local upgrades = Instance.new("Frame")
    upgrades.BackgroundTransparency = 1
    upgrades.Size = UDim2.new(1, 0, 1, -56)
    upgrades.Position = UDim2.new(0, 0, 0, 56)
    upgrades.Parent = panel
    ui.upgradesPage = upgrades

    ui.stageLabel = UIStyle.Label(upgrades, { text = "", size = 15, color = C.Muted, align = Enum.TextXAlignment.Left, dims = UDim2.new(1, -28, 0, 18), pos = UDim2.new(0, 14, 0, 0) })
    ui.upgradeTitle = UIStyle.Label(upgrades, { text = "", size = 21, color = C.Gold, align = Enum.TextXAlignment.Left, truncate = true, dims = UDim2.new(1, -28, 0, 24), pos = UDim2.new(0, 14, 0, 20) })
    ui.upgradeDescription = UIStyle.Label(upgrades, { text = "", size = 15, color = C.Muted, wrapped = true, align = Enum.TextXAlignment.Left, dims = UDim2.new(1, -28, 0, 38), pos = UDim2.new(0, 14, 0, 44) })
    ui.upgradeNext = UIStyle.Label(upgrades, { text = "", size = 16, color = C.Green, truncate = true, align = Enum.TextXAlignment.Left, dims = UDim2.new(1, -28, 0, 20), pos = UDim2.new(0, 14, 0, 82) })

    local list = Instance.new("ScrollingFrame")
    list.BackgroundTransparency = 1
    list.BorderSizePixel = 0
    list.ScrollBarThickness = 6
    list.ScrollBarImageColor3 = C.PanelEdge
    list.ScrollingDirection = Enum.ScrollingDirection.Y
    list.AutomaticCanvasSize = Enum.AutomaticSize.Y
    list.CanvasSize = UDim2.new()
    list.Parent = upgrades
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
        local buyIcon = UIStyle.MoneyIcon(buy, 14, UDim2.new(0, 6, 0.5, -7))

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

    -- ===== Cores =====
    local paint = Instance.new("Frame")
    paint.BackgroundTransparency = 1
    paint.Size = UDim2.new(1, -24, 1, -64)
    paint.Position = UDim2.new(0, 12, 0, 60)
    paint.Parent = panel
    ui.paintPage = paint
    local grid = Instance.new("UIGridLayout")
    grid.CellSize = UDim2.new(0, 128, 0, 108)
    grid.CellPadding = UDim2.new(0, 10, 0, 10)
    grid.SortOrder = Enum.SortOrder.LayoutOrder
    grid.Parent = paint
    ui.paintGrid = grid

    ui.swatches = {}
    for index, entry in ipairs(CustomizationConfig.Colors) do
        local swatch = Instance.new("TextButton")
        swatch.AutoButtonColor = false
        swatch.Text = ""
        swatch.BackgroundColor3 = C.PanelLight
        swatch.LayoutOrder = index
        swatch.Parent = paint
        UIStyle.Corner(swatch, 12)
        UIStyle.Border(swatch, 2)
        local color = Instance.new("Frame")
        color.BackgroundColor3 = entry.color
        color.Size = UDim2.new(1, -16, 0.52, 0)
        color.Position = UDim2.new(0, 8, 0, 8)
        color.Parent = swatch
        UIStyle.Corner(color, 10)
        UIStyle.Shine(color)
        UIStyle.Label(swatch, { text = entry.name, size = 16, dims = UDim2.new(1, 0, 0.18, 0), pos = UDim2.new(0, 0, 0.6, 0) })
        local price = UIStyle.Label(swatch, { text = "", size = 14, color = C.Gold, dims = UDim2.new(1, 0, 0.16, 0), pos = UDim2.new(0, 0, 0.79, 0) })
        swatch.MouseButton1Click:Connect(function()
            click()
            Remotes.SetVehicleColor:FireServer(entry.id)
        end)
        ui.swatches[entry.id] = { swatch = swatch, price = price, entry = entry }
    end
end

local STAGE_COLORS = { C.Gray, C.Blue, C.Green, C.Orange, C.Gold }

local function refreshShop()
    local vehicle = state.vehicle
    ui.shopPanel.Visible = state.shopOpen
    for id, tab in pairs(ui.tabs) do
        local selected = id == state.tab
        tab.BackgroundColor3 = selected and tab:GetAttribute("TabColor") or C.PanelLight
        UIStyle.SetSelected(tab, selected)
    end
    ui.upgradesPage.Visible = state.tab == "upgrades"
    ui.paintPage.Visible = state.tab == "paint"
    if not vehicle or not state.shopOpen then return end

    ui.stageLabel.Text = "Estágio do jipe: " .. tostring(vehicle.stageName or "Básico") .. "  (" .. (vehicle.stage or 1) .. "/" .. #UpgradesConfig.Stages .. ")"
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

-- Faixa de evolução (5 estágios) embaixo, com a Loja aberta no PC
local function createEvolution()
    local strip = Instance.new("Frame")
    strip.BackgroundColor3 = C.Panel
    strip.BackgroundTransparency = 0.1
    strip.Size = UDim2.new(0, 620, 0, 64)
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
        pillFrame.Size = UDim2.new(0, 108, 1, 0)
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

-- ==================== RENDA COM O JOGO FECHADO ====================

local function createOfflinePanel()
    local panel = UIStyle.Panel(screenGui, "ENQUANTO VOCÊ ESTAVA FORA", C.Money, {
        dims = UDim2.new(0, 420, 0, 250), pos = UDim2.new(0.5, 0, 0.5, 0), anchor = Vector2.new(0.5, 0.5),
    })
    panel.ZIndex = 5
    panel.Visible = false
    ui.offlinePanel = panel
    panel.Name = "OfflinePanel"
    UIStyle.MoneyIcon(panel, 34, UDim2.new(0.5, -150, 0, 66))
    ui.offlineAmount = UIStyle.Label(panel, { text = "+$0", size = 46, color = C.Money, dims = UDim2.new(1, -40, 0, 52), pos = UDim2.new(0, 40, 0, 56), strokeThickness = 3 })
    ui.offlineDetail = UIStyle.Label(panel, { text = "", size = 15, color = C.Muted, wrapped = true, dims = UDim2.new(1, -40, 0, 40), pos = UDim2.new(0, 20, 0, 112) })
    local collect = button(panel, "COLETAR", C.Green, { dims = UDim2.new(1, -80, 0, 54), pos = UDim2.new(0.5, 0, 1, -18), anchor = Vector2.new(0.5, 1), textSize = 26 })
    collect.Name = "CollectButton"
    collect.MouseButton1Click:Connect(function()
        local amount = state.offline and state.offline.amount or 0
        state.offline = nil
        panel.Visible = false
        Remotes.ClaimOfflineIncome:FireServer()
        if amount > 0 then toast("+" .. Utils.FormatMoney(amount) .. " da renda do tempo fora!", C.Money) end
    end)
end

local function showOffline(info)
    if not info or (info.amount or 0) <= 0 then return end
    state.offline = info
    local seconds = info.seconds or 0
    local hours, minutes = math.floor(seconds / 3600), math.floor(seconds % 3600 / 60)
    local away = hours > 0 and (hours .. "h " .. minutes .. "min") or (math.max(minutes, 1) .. " min")
    ui.offlineAmount.Text = "+" .. Utils.FormatMoney(info.amount)
    ui.offlineDetail.Text = "Seus bichos renderam por " .. away .. " (" .. math.floor(BasesConfig.Offline.rate * 100)
        .. "% da renda, até " .. math.floor(BasesConfig.Offline.maxSeconds / 3600) .. "h)."
    ui.offlinePanel.Visible = true
    UIStyle.PopIn(ui.offlinePanel)
end

-- ==================== LAYOUT (PC x CELULAR) ====================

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

-- Onde o jipe aparece com a Loja aberta: no meio do espaço livre à direita do painel
local function updateFocus()
    local viewport = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize
    if not viewport or viewport.X <= 1 or not state.shopOpen then return end
    local left = ui.shopPanel.AbsolutePosition.X + ui.shopPanel.AbsoluteSize.X
    local right = viewport.X
    local free = math.max(right - left, 1)
    local center = (left + right) / 2 / viewport.X
    local zoom = math.clamp(0.6 / (free / viewport.X), 1, 1.5)
    ShopCamera.SetFocus(center, zoom)
end

function applyLayout()
    local camera = Workspace.CurrentCamera
    if not camera or not screenGui then return end
    local viewport = camera.ViewportSize
    if viewport.X <= 1 or viewport.Y <= 1 then return end
    local height = viewport.Y - GuiService:GetGuiInset().Y
    local compact = height < COMPACT_MAX_HEIGHT
    local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
    state.compact, state.touch = compact, touch
    local shop = state.shopOpen
    local scale

    if compact then
        scale = math.clamp(height / COMPACT_REFERENCE_HEIGHT, 0.6, 1)
        ui.logo.Visible = false
        ui.evolution.Visible = false
        ui.coinsFrame.Size = UDim2.new(0, 240, 0, 42)
        ui.coinsFrame.Position = UDim2.new(0.5, 0, 0, 6)
        ui.toast.Position = UDim2.new(0.5, 0, 0, 52)

        -- Loja: o painel ocupa a esquerda, do topo ao rodapé; o jipe fica à direita
        ui.shopPanel.Size = UDim2.new(0, 420, 1, -60)
        ui.shopPanel.Position = UDim2.new(0, 10, 0, 52)
        ui.shopPanel.AnchorPoint = Vector2.new(0, 0)
        ui.upgradeDescription.Visible = false
        ui.upgradeNext.Position = UDim2.new(0, 14, 0, 46)
        ui.upgradeList.Position = UDim2.new(0, 10, 0, 70)
        ui.upgradeList.Size = UDim2.new(1, -16, 1, -76)
        ui.paintGrid.CellSize = UDim2.new(0, 124, 0, 100)
        layoutRows(ROW_COMPACT)
    else
        scale = math.clamp(math.min(viewport.X / WIDE_REFERENCE.X, height / WIDE_REFERENCE.Y), 0.6, 1)
        ui.logo.Visible = not shop
        ui.evolution.Visible = shop
        ui.coinsFrame.Size = UDim2.new(0, 260, 0, 46)
        ui.coinsFrame.Position = UDim2.new(0.5, 0, 0, 12)
        ui.toast.Position = UDim2.new(0.5, 0, 0, 66)

        ui.shopPanel.Size = UDim2.new(0, 440, 0, 560)
        ui.shopPanel.Position = UDim2.new(0, 18, 0.5, 10)
        ui.shopPanel.AnchorPoint = Vector2.new(0, 0.5)
        ui.upgradeDescription.Visible = true
        ui.upgradeNext.Position = UDim2.new(0, 14, 0, 82)
        ui.upgradeList.Position = UDim2.new(0, 12, 0, 108)
        ui.upgradeList.Size = UDim2.new(1, -18, 1, -114)
        ui.paintGrid.CellSize = UDim2.new(0, 128, 0, 108)
        layoutRows(ROW_WIDE)
        -- Evolução embaixo do jipe, no espaço à direita do painel
        ui.evolution.Position = UDim2.new(0, 476 + (viewport.X / scale - 476) / 2, 1, -16)
    end
    uiScale.Scale = scale

    -- Botões da base (somem com a Loja aberta, menos o dinheiro)
    ui.shopButton.Visible = not shop
    ui.dailyButton.Visible = not shop
    ui.driveButton.Visible = not shop
    ui.driveHint.Visible = not shop and not touch
    ui.ranking.Visible = not shop
    local leftX = compact and 10 or 18
    ui.shopButton.Position = UDim2.new(0, leftX, 0.5, -70)
    ui.shopButton.AnchorPoint = Vector2.new(0, 0.5)
    ui.dailyButton.Position = UDim2.new(0, leftX, 0.5, 4)
    ui.dailyButton.AnchorPoint = Vector2.new(0, 0)
    -- Ranking: canto superior direito (abaixo da barra do Roblox)
    ui.ranking.AnchorPoint = Vector2.new(1, 0)
    ui.ranking.Position = UDim2.new(1, -10, 0, compact and 6 or 12)
    if touch then
        -- Celular: DIRIGIR à direita, acima do botão de pular do Roblox (canto inferior direito)
        ui.driveButton.AnchorPoint = Vector2.new(1, 1)
        ui.driveButton.Position = UDim2.new(1, -16, 1, -(108 / scale))
    else
        ui.driveButton.AnchorPoint = Vector2.new(1, 1)
        ui.driveButton.Position = UDim2.new(1, -24, 1, -40)
        ui.driveHint.AnchorPoint = Vector2.new(1, 1)
        ui.driveHint.Position = UDim2.new(1, -24, 1, -16)
    end
    task.defer(updateFocus)
end

-- ==================== ATUALIZAÇÃO GERAL ====================

function refreshAll()
    ui.coins.Text = Utils.FormatMoney(state.coins)
    ui.income.Text = Utils.FormatIncome(state.income)
    ui.dailyLabel.Text = state.dailyReady and "DIÁRIA!" or "DIÁRIA"
    ui.dailyButton.BackgroundColor3 = state.dailyReady and C.Orange or C.Purple
    refreshShop()
    refreshEvolution()
end

local function showBase(visible)
    screenGui.Enabled = visible
    if not visible then
        openShop(false)
    else
        applyLayout()
    end
    BaseView.SetPromptEnabled(visible and not state.shopOpen)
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

-- O servidor refaz o jipe da vaga depois da compra: comemora no jipe novo quando ele chegar
local function celebrateWhenRebuilt(oldJeep)
    task.spawn(function()
        local started = os.clock()
        while os.clock() - started < 3 do
            local jeep = BaseView.GetMyJeep()
            if jeep and jeep ~= oldJeep and jeep.PrimaryPart then
                ShopCamera.Celebrate(jeep)
                return
            end
            task.wait(0.05)
        end
    end)
end

-- ==================== EVENTOS DO SERVIDOR ====================

local function connectServerEvents()
    Remotes.VehicleUpdated.OnClientEvent:Connect(function(vehicle)
        local bought = upgradedId(state.vehicle, vehicle)
        local repainted = state.vehicle and state.vehicle.colorId ~= vehicle.colorId
        local oldStage = state.vehicle and state.vehicle.stage or nil
        state.vehicle = vehicle
        refreshAll()
        if bought or repainted then
            celebrateWhenRebuilt(BaseView.GetMyJeep())
        end
        if bought then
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
        elseif key == "offline" then
            showOffline(value)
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
        state.running = true
        showBase(false)
        RunUI.Start(info)
    end)

    Remotes.RunResults.OnClientEvent:Connect(RunUI.ShowResults)
end

-- ==================== INICIALIZAÇÃO ====================

-- Sem lista de jogadores do Roblox (regra "sem social"; o ranking da base mostra só nome e renda)
pcall(function()
    StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

screenGui = Instance.new("ScreenGui")
screenGui.Name = "BaseUI"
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
createBaseButtons()
createRanking()
createShopPanel()
createEvolution()
createOfflinePanel()

ShopCamera.SetJeepGetter(BaseView.GetMyJeep)
BaseView.OnEnter(startTrip)
BaseView.Start()

RunUI.Create({
    onGiveUp = function()
        Remotes.EndRun:FireServer()
    end,
    onBack = function()
        state.running = false
        RunUI.Hide()
        showBase(true)
    end,
})

-- Refaz o layout quando a tela muda de tamanho ou a entrada preferida muda (toque ↔ teclado)
local cameraConnection = nil
local function watchCamera()
    if cameraConnection then cameraConnection:Disconnect() end
    local camera = Workspace.CurrentCamera
    if camera then
        cameraConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyLayout)
    end
    applyLayout()
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(applyLayout)

connectServerEvents()
refreshAll()
showBase(true)
watchCamera()

-- Ranking e enquadramento da Loja (as posições reais dos painéis só existem depois de desenhar)
task.spawn(function()
    while true do
        task.wait(0.5)
        if screenGui.Enabled then
            refreshRanking()
            updateFocus()
        end
    end
end)

-- Teste no Studio: no simulador de aparelhos os cliques não chegam aos botões; o atributo local
-- "DebugShop" no jogador abre/fecha a Loja (não existe no jogo publicado)
if game:GetService("RunService"):IsStudio() then
    localPlayer:GetAttributeChangedSignal("DebugShop"):Connect(function()
        openShop(localPlayer:GetAttribute("DebugShop") == true)
    end)
end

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
    refreshAll()
    showOffline(data.offline)
end)
