--[[
    GarageUI.lua (StarterGui)
    Interface da garagem de montagem.

    Componentes:
    - Hotbar de peças (embaixo) — categorias com scroll
    - Stats do veículo (direita) — velocidade, tração, combustível, peso
    - Botões de ação (esquerda) — Correr, Limpar, Salvar, Loja
    - Info de moedas (topo)
    - Controles de rotação (mobile)

    CROSS-PLATFORM:
    - PC: hotbar + mouse
    - Mobile: hotbar + botões na tela + touch
    - Gamepad: seleção com d-pad, A para colocar
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local PartsConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("PartsConfig"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local GarageUI = {}

-- ==================== DETECÇÃO DE PLATAFORMA ====================

local function isMobile()
    return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function isGamepad()
    return UserInputService.GamepadEnabled
end

-- ==================== CRIAR UI ====================

function GarageUI.Create(buildController)
    -- ScreenGui principal
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "GarageUI"
    screenGui.ResetOnSpawn = false
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.Parent = playerGui

    -- ==================== BARRA DE MOEDAS (TOPO) ====================
    local topBar = Instance.new("Frame")
    topBar.Name = "TopBar"
    topBar.Size = UDim2.new(0, 200, 0, 40)
    topBar.Position = UDim2.new(1, -210, 0, 10)
    topBar.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    topBar.BackgroundTransparency = 0.3
    topBar.Parent = screenGui

    local topCorner = Instance.new("UICorner")
    topCorner.CornerRadius = UDim.new(0, 12)
    topCorner.Parent = topBar

    local coinIcon = Instance.new("TextLabel")
    coinIcon.Size = UDim2.new(0, 30, 1, 0)
    coinIcon.Position = UDim2.new(0, 10, 0, 0)
    coinIcon.BackgroundTransparency = 1
    coinIcon.Text = "🪙"
    coinIcon.TextSize = 18
    coinIcon.Parent = topBar

    local coinLabel = Instance.new("TextLabel")
    coinLabel.Name = "CoinLabel"
    coinLabel.Size = UDim2.new(1, -50, 1, 0)
    coinLabel.Position = UDim2.new(0, 40, 0, 0)
    coinLabel.BackgroundTransparency = 1
    coinLabel.Text = "0"
    coinLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
    coinLabel.TextSize = 20
    coinLabel.Font = Enum.Font.GothamBold
    coinLabel.TextXAlignment = Enum.TextXAlignment.Left
    coinLabel.Parent = topBar

    -- ==================== STATS DO VEÍCULO (DIREITA) ====================
    local statsPanel = Instance.new("Frame")
    statsPanel.Name = "StatsPanel"
    statsPanel.Size = UDim2.new(0, 160, 0, 200)
    statsPanel.Position = UDim2.new(1, -170, 0.5, -100)
    statsPanel.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    statsPanel.BackgroundTransparency = 0.3
    statsPanel.Parent = screenGui

    local statsCorner = Instance.new("UICorner")
    statsCorner.CornerRadius = UDim.new(0, 12)
    statsCorner.Parent = statsPanel

    local statsTitle = Instance.new("TextLabel")
    statsTitle.Size = UDim2.new(1, 0, 0, 30)
    statsTitle.BackgroundTransparency = 1
    statsTitle.Text = "STATS"
    statsTitle.TextColor3 = Color3.fromRGB(150, 200, 255)
    statsTitle.TextSize = 12
    statsTitle.Font = Enum.Font.GothamBold
    statsTitle.Parent = statsPanel

    local statNames = {"Velocidade", "Tracao", "Combustivel", "Peso", "Durabilidade"}
    local statColors = {
        Color3.fromRGB(66, 165, 245),
        Color3.fromRGB(76, 175, 80),
        Color3.fromRGB(255, 152, 0),
        Color3.fromRGB(158, 158, 158),
        Color3.fromRGB(239, 83, 80),
    }

    for i, statName in ipairs(statNames) do
        local row = Instance.new("Frame")
        row.Name = "Stat_" .. statName
        row.Size = UDim2.new(1, -20, 0, 28)
        row.Position = UDim2.new(0, 10, 0, 28 + (i - 1) * 32)
        row.BackgroundTransparency = 1
        row.Parent = statsPanel

        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(0.6, 0, 0, 14)
        label.BackgroundTransparency = 1
        label.Text = statName
        label.TextColor3 = Color3.fromRGB(180, 180, 190)
        label.TextSize = 11
        label.Font = Enum.Font.Gotham
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Parent = row

        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(1, 0, 0, 6)
        bar.Position = UDim2.new(0, 0, 0, 18)
        bar.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
        bar.Parent = row

        local barCorner = Instance.new("UICorner")
        barCorner.CornerRadius = UDim.new(0, 3)
        barCorner.Parent = bar

        local fill = Instance.new("Frame")
        fill.Name = "Fill"
        fill.Size = UDim2.new(0, 0, 1, 0)
        fill.BackgroundColor3 = statColors[i]
        fill.Parent = bar

        local fillCorner = Instance.new("UICorner")
        fillCorner.CornerRadius = UDim.new(0, 3)
        fillCorner.Parent = fill

        local value = Instance.new("TextLabel")
        value.Name = "Value"
        value.Size = UDim2.new(0.4, 0, 0, 14)
        value.Position = UDim2.new(0.6, 0, 0, 0)
        value.BackgroundTransparency = 1
        value.Text = "0"
        value.TextColor3 = statColors[i]
        value.TextSize = 12
        value.Font = Enum.Font.GothamBold
        value.TextXAlignment = Enum.TextXAlignment.Right
        value.Parent = row
    end

    -- Indicador de veículo válido/inválido
    local statusLabel = Instance.new("TextLabel")
    statusLabel.Name = "StatusLabel"
    statusLabel.Size = UDim2.new(1, -20, 0, 20)
    statusLabel.Position = UDim2.new(0, 10, 1, -25)
    statusLabel.BackgroundTransparency = 1
    statusLabel.Text = "Sem motor"
    statusLabel.TextColor3 = Color3.fromRGB(239, 83, 80)
    statusLabel.TextSize = 11
    statusLabel.Font = Enum.Font.Gotham
    statusLabel.Parent = statsPanel

    -- ==================== HOTBAR DE PEÇAS (EMBAIXO) ====================
    local hotbar = Instance.new("Frame")
    hotbar.Name = "Hotbar"
    hotbar.Size = UDim2.new(0.8, 0, 0, 90)
    hotbar.Position = UDim2.new(0.1, 0, 1, -100)
    hotbar.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    hotbar.BackgroundTransparency = 0.3
    hotbar.Parent = screenGui

    local hotbarCorner = Instance.new("UICorner")
    hotbarCorner.CornerRadius = UDim.new(0, 12)
    hotbarCorner.Parent = hotbar

    -- Tabs de categoria
    local categories = {"Structure", "Wheels", "Engines", "Fuel", "Specials"}
    local categoryNames = {
        Structure = "Blocos",
        Wheels = "Rodas",
        Engines = "Motores",
        Fuel = "Tanques",
        Specials = "Especiais",
    }

    local tabBar = Instance.new("Frame")
    tabBar.Name = "TabBar"
    tabBar.Size = UDim2.new(1, 0, 0, 24)
    tabBar.BackgroundTransparency = 1
    tabBar.Parent = hotbar

    local tabLayout = Instance.new("UIListLayout")
    tabLayout.FillDirection = Enum.FillDirection.Horizontal
    tabLayout.Padding = UDim.new(0, 4)
    tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    tabLayout.Parent = tabBar

    -- ScrollFrame para peças
    local partScroll = Instance.new("ScrollingFrame")
    partScroll.Name = "PartScroll"
    partScroll.Size = UDim2.new(1, -16, 0, 56)
    partScroll.Position = UDim2.new(0, 8, 0, 28)
    partScroll.BackgroundTransparency = 1
    partScroll.ScrollBarThickness = 0
    partScroll.CanvasSize = UDim2.new(0, 0, 0, 0) -- auto-resize
    partScroll.ScrollingDirection = Enum.ScrollingDirection.X
    partScroll.Parent = hotbar

    local partLayout = Instance.new("UIListLayout")
    partLayout.FillDirection = Enum.FillDirection.Horizontal
    partLayout.Padding = UDim.new(0, 6)
    partLayout.Parent = partScroll

    -- Função para popular peças de uma categoria
    local function showCategory(category)
        -- Limpar peças atuais
        for _, child in ipairs(partScroll:GetChildren()) do
            if child:IsA("TextButton") then
                child:Destroy()
            end
        end

        local categoryTable = PartsConfig[category]
        if not categoryTable then return end

        -- Filtrar apenas itens com "name" (não pegar Rarities)
        for partId, config in pairs(categoryTable) do
            if type(config) == "table" and config.name then
                local btn = Instance.new("TextButton")
                btn.Name = partId
                btn.Size = UDim2.new(0, 70, 0, 52)
                btn.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
                btn.AutoButtonColor = true
                btn.Parent = partScroll

                local btnCorner = Instance.new("UICorner")
                btnCorner.CornerRadius = UDim.new(0, 8)
                btnCorner.Parent = btn

                -- Nome da peça (truncado)
                local nameLabel = Instance.new("TextLabel")
                nameLabel.Size = UDim2.new(1, -4, 0, 14)
                nameLabel.Position = UDim2.new(0, 2, 0, 2)
                nameLabel.BackgroundTransparency = 1
                nameLabel.Text = string.sub(config.name, 1, 10)
                nameLabel.TextColor3 = Color3.fromRGB(220, 220, 230)
                nameLabel.TextSize = 9
                nameLabel.Font = Enum.Font.GothamBold
                nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
                nameLabel.Parent = btn

                -- Cor de raridade
                local rarityColor = (PartsConfig.Rarities[config.rarity or "common"] or {}).color
                    or Color3.fromRGB(180, 180, 180)

                local rarityDot = Instance.new("Frame")
                rarityDot.Size = UDim2.new(0, 6, 0, 6)
                rarityDot.Position = UDim2.new(1, -10, 0, 5)
                rarityDot.BackgroundColor3 = rarityColor
                rarityDot.Parent = btn

                local dotCorner = Instance.new("UICorner")
                dotCorner.CornerRadius = UDim.new(1, 0)
                dotCorner.Parent = rarityDot

                -- Preço
                local priceLabel = Instance.new("TextLabel")
                priceLabel.Size = UDim2.new(1, -4, 0, 14)
                priceLabel.Position = UDim2.new(0, 2, 1, -16)
                priceLabel.BackgroundTransparency = 1
                priceLabel.TextSize = 10
                priceLabel.Font = Enum.Font.Gotham

                if config.price == 0 then
                    priceLabel.Text = "Gratis"
                    priceLabel.TextColor3 = Color3.fromRGB(76, 175, 80)
                else
                    priceLabel.Text = tostring(config.price)
                    priceLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
                end
                priceLabel.Parent = btn

                -- Clique
                btn.MouseButton1Click:Connect(function()
                    if buildController then
                        buildController.SelectPart(partId, category)
                    end

                    -- Highlight visual
                    for _, sibling in ipairs(partScroll:GetChildren()) do
                        if sibling:IsA("TextButton") then
                            sibling.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
                        end
                    end
                    btn.BackgroundColor3 = Color3.fromRGB(66, 165, 245)
                end)
            end
        end

        -- Atualizar canvas size
        partLayout:ApplyLayout()
        partScroll.CanvasSize = UDim2.new(0, partLayout.AbsoluteContentSize.X + 10, 0, 0)
    end

    -- Criar tabs de categoria
    for _, category in ipairs(categories) do
        local tab = Instance.new("TextButton")
        tab.Name = "Tab_" .. category
        tab.Size = UDim2.new(0, 70, 0, 22)
        tab.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
        tab.Text = categoryNames[category] or category
        tab.TextColor3 = Color3.fromRGB(180, 180, 190)
        tab.TextSize = 10
        tab.Font = Enum.Font.GothamBold
        tab.AutoButtonColor = true
        tab.Parent = tabBar

        local tabCorner = Instance.new("UICorner")
        tabCorner.CornerRadius = UDim.new(0, 6)
        tabCorner.Parent = tab

        tab.MouseButton1Click:Connect(function()
            showCategory(category)
            -- Highlight tab ativa
            for _, sibling in ipairs(tabBar:GetChildren()) do
                if sibling:IsA("TextButton") then
                    sibling.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
                    sibling.TextColor3 = Color3.fromRGB(180, 180, 190)
                end
            end
            tab.BackgroundColor3 = Color3.fromRGB(66, 165, 245)
            tab.TextColor3 = Color3.fromRGB(255, 255, 255)
        end)
    end

    -- Mostrar primeira categoria por padrão
    showCategory("Structure")

    -- ==================== BOTÕES DE AÇÃO (ESQUERDA) ====================
    local actionPanel = Instance.new("Frame")
    actionPanel.Name = "ActionPanel"
    actionPanel.Size = UDim2.new(0, 60, 0, 220)
    actionPanel.Position = UDim2.new(0, 10, 0.5, -110)
    actionPanel.BackgroundTransparency = 1
    actionPanel.Parent = screenGui

    local actionLayout = Instance.new("UIListLayout")
    actionLayout.Padding = UDim.new(0, 8)
    actionLayout.Parent = actionPanel

    local actionButtons = {
        { name = "Correr", color = Color3.fromRGB(76, 175, 80), icon = "▶" },
        { name = "Limpar", color = Color3.fromRGB(239, 83, 80), icon = "✕" },
        { name = "Salvar", color = Color3.fromRGB(66, 165, 245), icon = "💾" },
        { name = "Loja", color = Color3.fromRGB(255, 152, 0), icon = "🛒" },
    }

    for _, btnConfig in ipairs(actionButtons) do
        local btn = Instance.new("TextButton")
        btn.Name = "Action_" .. btnConfig.name
        btn.Size = UDim2.new(1, 0, 0, 48)
        btn.BackgroundColor3 = btnConfig.color
        btn.Text = btnConfig.icon .. "\n" .. btnConfig.name
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.TextSize = 10
        btn.Font = Enum.Font.GothamBold
        btn.AutoButtonColor = true
        btn.Parent = actionPanel

        local btnCorner = Instance.new("UICorner")
        btnCorner.CornerRadius = UDim.new(0, 10)
        btnCorner.Parent = btn

        btn.MouseButton1Click:Connect(function()
            if btnConfig.name == "Correr" then
                -- TODO: abrir tela de seleção de bioma
                print("[UI] Botão Correr — abrir seleção de bioma")
            elseif btnConfig.name == "Limpar" then
                if buildController then
                    buildController.ClearVehicle()
                end
            elseif btnConfig.name == "Salvar" then
                Remotes.SaveVehicle:FireServer("Slot1")
            elseif btnConfig.name == "Loja" then
                -- TODO: abrir tela da loja
                print("[UI] Botão Loja — abrir loja")
            end
        end)
    end

    -- ==================== CONTROLES MOBILE (ROTAÇÃO) ====================
    if isMobile() then
        local mobileControls = Instance.new("Frame")
        mobileControls.Name = "MobileControls"
        mobileControls.Size = UDim2.new(0, 120, 0, 50)
        mobileControls.Position = UDim2.new(1, -130, 1, -160)
        mobileControls.BackgroundTransparency = 1
        mobileControls.Parent = screenGui

        local rotateBtn = Instance.new("TextButton")
        rotateBtn.Size = UDim2.new(0, 50, 0, 50)
        rotateBtn.BackgroundColor3 = Color3.fromRGB(66, 165, 245)
        rotateBtn.Text = "↻"
        rotateBtn.TextSize = 24
        rotateBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        rotateBtn.Parent = mobileControls

        local rotCorner = Instance.new("UICorner")
        rotCorner.CornerRadius = UDim.new(0, 25)
        rotCorner.Parent = rotateBtn

        rotateBtn.MouseButton1Click:Connect(function()
            if buildController then
                buildController.RotatePart("Y")
            end
        end)

        local placeBtn = Instance.new("TextButton")
        placeBtn.Size = UDim2.new(0, 50, 0, 50)
        placeBtn.Position = UDim2.new(0, 60, 0, 0)
        placeBtn.BackgroundColor3 = Color3.fromRGB(76, 175, 80)
        placeBtn.Text = "✓"
        placeBtn.TextSize = 24
        placeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        placeBtn.Parent = mobileControls

        local placeCorner = Instance.new("UICorner")
        placeCorner.CornerRadius = UDim.new(0, 25)
        placeCorner.Parent = placeBtn

        placeBtn.MouseButton1Click:Connect(function()
            if buildController then
                buildController.PlacePart()
            end
        end)
    end

    -- ==================== ATALHOS (TOPO ESQUERDO) ====================
    local controlsHint = Instance.new("TextLabel")
    controlsHint.Name = "ControlsHint"
    controlsHint.Size = UDim2.new(0, 300, 0, 20)
    controlsHint.Position = UDim2.new(0, 10, 0, 10)
    controlsHint.BackgroundTransparency = 1
    controlsHint.TextColor3 = Color3.fromRGB(150, 150, 160)
    controlsHint.TextSize = 10
    controlsHint.Font = Enum.Font.Gotham
    controlsHint.TextXAlignment = Enum.TextXAlignment.Left
    controlsHint.Parent = screenGui

    if isMobile() then
        controlsHint.Text = "Toque para colocar | ↻ Rotacionar"
    elseif isGamepad() then
        controlsHint.Text = "A: Colocar | B: Cancelar | RB: Rotacionar | X: Limpar"
    else
        controlsHint.Text = "Click: Colocar | R: Rotacionar | X: Cancelar | C: Limpar"
    end

    -- ==================== ATUALIZAR COM DADOS ====================

    -- Atualizar moedas
    Remotes.DataUpdated.OnClientEvent:Connect(function(key, value)
        if key == "coins" then
            coinLabel.Text = tostring(value)
        end
    end)

    -- Atualizar stats quando veículo muda
    Remotes.VehicleUpdated.OnClientEvent:Connect(function(data)
        -- Atualizar status
        if data.isValid then
            statusLabel.Text = "Pronto!"
            statusLabel.TextColor3 = Color3.fromRGB(76, 175, 80)
        elseif data.errors and #data.errors > 0 then
            statusLabel.Text = data.errors[1]
            statusLabel.TextColor3 = Color3.fromRGB(239, 83, 80)
        end
    end)

    -- Carregar dados iniciais
    task.spawn(function()
        local data = Remotes.GetPlayerData:InvokeServer()
        if data then
            coinLabel.Text = tostring(data.coins)
        end
    end)

    -- Guardar referência
    GarageUI._gui = screenGui

    return screenGui
end

-- Destruir UI
function GarageUI.Destroy()
    if GarageUI._gui then
        GarageUI._gui:Destroy()
        GarageUI._gui = nil
    end
end

return GarageUI
