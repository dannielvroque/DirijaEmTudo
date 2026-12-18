--[[
    GarageUI.client.luau (StarterPlayerScripts)
    LocalScript que liga o cliente: interface da garagem, cena 3D (GarageView) e corrida (RunUI).
    Referências: docs/referencias-visuais/01 (identidade) e 10 (upgrades, evolução, personalização).

    - Esquerda: logo e menu (Jogar, Garagem, Upgrades, Personalizar, Diária)
    - Topo: moedas
    - Direita: cartão do veículo (estágio, atributos, recorde)
    - Centro-esquerda: painel de Upgrades ou de Personalização
    - Embaixo: faixa de evolução do jipe (Básico → Máximo)

    Não decide nada: pede ao servidor e mostra o estado que ele manda.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Config")
local UpgradesConfig = require(Config:WaitForChild("UpgradesConfig"))
local VehiclesConfig = require(Config:WaitForChild("VehiclesConfig"))
local CustomizationConfig = require(Config:WaitForChild("CustomizationConfig"))
local GarageConfig = require(Config:WaitForChild("GarageConfig"))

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
local ICON_COIN = "rbxassetid://15993201893" -- imagem dentro do decal 15993201917 (Creator Store)
local SOUND_CLICK = "rbxassetid://88442833509532"

local state = {
    coins = 0,
    record = 0,
    vehicle = nil,       -- estado do servidor (vehicleId, levels, stats, stage, colorId, ownedColors)
    tab = "garage",      -- "garage", "upgrades", "paint"
    selectedUpgrade = "motor",
    dailyReady = false,
}

local ui = {}
local screenGui = nil
local clickSound = nil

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

local function coinIcon(parent, size, pos)
    local icon = Instance.new("ImageLabel")
    icon.BackgroundTransparency = 1
    icon.Image = ICON_COIN
    icon.Size = UDim2.new(0, size, 0, size)
    icon.Position = pos
    icon.Parent = parent
    return icon
end

-- ==================== TOPO E LOGO ====================

local function createTop()
    local logo = Instance.new("Frame")
    logo.BackgroundTransparency = 1
    logo.Size = UDim2.new(0, 300, 0, 80)
    logo.Position = UDim2.new(0, 18, 0, 12)
    logo.Parent = screenGui
    UIStyle.Label(logo, { text = "DIRIJA POR TUDO", size = 22, align = Enum.TextXAlignment.Left, dims = UDim2.new(1, 0, 0, 26) })
    UIStyle.Label(logo, { text = "E PEGUE ANIMAIS", size = 30, color = C.Gold, align = Enum.TextXAlignment.Left, dims = UDim2.new(1, 0, 0, 36), pos = UDim2.new(0, 0, 0, 26), strokeThickness = 3 })

    local coins = Instance.new("Frame")
    coins.BackgroundColor3 = C.Panel
    coins.BackgroundTransparency = 0.1
    coins.Size = UDim2.new(0, 200, 0, 46)
    coins.Position = UDim2.new(0.5, 0, 0, 12)
    coins.AnchorPoint = Vector2.new(0.5, 0)
    coins.Parent = screenGui
    UIStyle.Corner(coins, 23)
    UIStyle.Border(coins, 2, C.PanelEdge)
    coinIcon(coins, 32, UDim2.new(0, 10, 0.5, -16))
    ui.coins = UIStyle.Label(coins, { text = "0", size = 26, align = Enum.TextXAlignment.Left, dims = UDim2.new(1, -56, 1, 0), pos = UDim2.new(0, 50, 0, 0) })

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

local function selectTab(tab)
    state.tab = tab
    refreshAll()
end

local function createMenu()
    local menu = Instance.new("Frame")
    menu.BackgroundTransparency = 1
    menu.Size = UDim2.new(0, 220, 0, 340)
    menu.Position = UDim2.new(0, 18, 0.5, 0)
    menu.AnchorPoint = Vector2.new(0, 0.5)
    menu.Parent = screenGui

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 10)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = menu

    ui.menu = {}
    for index, item in ipairs(MENU) do
        local height = item.id == "play" and 62 or 50
        local btn, label = button(menu, item.text, item.color or C.Panel, { dims = UDim2.new(1, 0, 0, height), textSize = item.id == "play" and 28 or 20 })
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
        ui.menu[item.id] = { button = btn, label = label }
    end
end

-- ==================== CARTÃO DO VEÍCULO (DIREITA) ====================

local STAT_ROWS = {
    { key = "speed", name = "Velocidade", max = GarageConfig.statMax.speed },
    { key = "grip", name = "Tração", max = GarageConfig.statMax.grip },
    { key = "suspension", name = "Estabilidade", max = GarageConfig.statMax.suspension },
    { key = "fuel", name = "Tanque", max = GarageConfig.statMax.fuel, unit = " s" },
    { key = "durability", name = "Resistência", max = 300 },
}

local function createVehicleCard()
    local card = UIStyle.Panel(screenGui, "Jipe Off-Road", nil, {
        dims = UDim2.new(0, 300, 0, 360), pos = UDim2.new(1, -18, 0.5, 0), anchor = Vector2.new(1, 0.5),
    })
    ui.card = card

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

    ui.record = UIStyle.Label(card, { text = "Recorde: 0 m", size = 18, color = C.Gold, dims = UDim2.new(1, 0, 0, 22), pos = UDim2.new(0, 0, 1, -76) })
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

    for key, entry in pairs(ui.statRows) do
        local amount = vehicle.stats[key] or 0
        entry.set(amount / entry.row.max)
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
        dims = UDim2.new(0, 440, 0, 500), pos = UDim2.new(0, 256, 0.5, -16), anchor = Vector2.new(0, 0.5),
    })
    ui.upgradesPanel = panel

    -- Detalhe do upgrade selecionado
    ui.upgradeTitle = UIStyle.Label(panel, { text = "", size = 22, color = C.Gold, align = Enum.TextXAlignment.Left, dims = UDim2.new(1, -28, 0, 26), pos = UDim2.new(0, 14, 0, 44) })
    ui.upgradeDescription = UIStyle.Label(panel, { text = "", size = 15, color = C.Muted, wrapped = true, align = Enum.TextXAlignment.Left, dims = UDim2.new(1, -28, 0, 40), pos = UDim2.new(0, 14, 0, 70) })

    local list = Instance.new("Frame")
    list.BackgroundTransparency = 1
    list.Size = UDim2.new(1, -24, 1, -128)
    list.Position = UDim2.new(0, 12, 0, 116)
    list.Parent = panel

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
        row.Size = UDim2.new(1, 0, 0, 42)
        row.LayoutOrder = index
        row.Parent = list
        UIStyle.Corner(row, 10)
        UIStyle.Border(row, 2)

        local icon = Instance.new("Frame")
        icon.BackgroundColor3 = upgrade.color
        icon.Size = UDim2.new(0, 32, 0, 32)
        icon.Position = UDim2.new(0, 6, 0.5, -16)
        icon.Parent = row
        UIStyle.Corner(icon, 8)
        UIStyle.Label(icon, { text = string.sub(upgrade.name, 1, 1), size = 22, dims = UDim2.new(1, 0, 1, 0) })

        UIStyle.Label(row, { text = upgrade.name, size = 18, align = Enum.TextXAlignment.Left, dims = UDim2.new(0, 160, 0, 20), pos = UDim2.new(0, 50, 0, 3) })
        local levelText = UIStyle.Label(row, { text = "", size = 13, color = C.Muted, align = Enum.TextXAlignment.Left, dims = UDim2.new(0, 120, 0, 16), pos = UDim2.new(0, 168, 0, 5) })
        local _, setLevel = UIStyle.LevelBar(row, upgrade.maxLevel, { dims = UDim2.new(0, 200, 0, 9), pos = UDim2.new(0, 50, 0, 26) })

        local buy, buyLabel = button(row, "", C.Green, { dims = UDim2.new(0, 110, 0, 32), pos = UDim2.new(1, -6, 0.5, 0), anchor = Vector2.new(1, 0.5), textSize = 17 })
        buyLabel.Position = UDim2.new(0, 26, 0, 0)
        buyLabel.Size = UDim2.new(1, -30, 1, 0)
        local buyIcon = coinIcon(buy, 20, UDim2.new(0, 6, 0.5, -10))

        row.MouseButton1Click:Connect(function()
            click()
            state.selectedUpgrade = upgradeId
            refreshAll()
        end)
        buy.MouseButton1Click:Connect(function()
            state.selectedUpgrade = upgradeId
            Remotes.UpgradeVehicle:FireServer(upgradeId)
        end)

        ui.upgradeRows[upgradeId] = { row = row, levelText = levelText, setLevel = setLevel, buy = buy, buyLabel = buyLabel, buyIcon = buyIcon }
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
    local nextText = level < selected.maxLevel and ("  ·  Nível " .. level .. " → " .. (level + 1)) or "  ·  Nível máximo"
    ui.upgradeTitle.Text = selected.name .. nextText
    ui.upgradeDescription.Text = selected.description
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
        ui.swatches[entry.id] = { swatch = swatch, price = price, entry = entry }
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
            item.price.Text = Utils.FormatNumber(item.entry.price) .. " moedas"
            item.price.TextColor3 = C.Gold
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

-- ==================== ATUALIZAÇÃO GERAL ====================

function refreshAll()
    ui.coins.Text = Utils.FormatNumber(state.coins)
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
    else
        GarageView.Hide()
    end
end

-- ==================== EVENTOS DO SERVIDOR ====================

local function connectServerEvents()
    Remotes.VehicleUpdated.OnClientEvent:Connect(function(vehicle)
        state.vehicle = vehicle
        GarageView.SetVehicle(vehicle)
        refreshAll()
    end)

    Remotes.DataUpdated.OnClientEvent:Connect(function(key, value)
        if key == "coins" then
            state.coins = value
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
        toast("Diária dia " .. streak .. ": +" .. Utils.FormatNumber(reward.amount or 0) .. " moedas", C.Gold)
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
-- Layout em pixels pensado para ~1040x700 (menu + painel + cartão lado a lado):
-- em celular a tela inteira encolhe junto, sem nada cair para fora ou se sobrepor
UIStyle.AutoScale(screenGui, 1040, 700)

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

connectServerEvents()
refreshAll()
showGarage(true)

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
    state.record = data.record or 0
    state.dailyReady = data.dailyReady
    state.vehicle = data.vehicle
    GarageView.SetVehicle(data.vehicle)
    refreshAll()
end)
