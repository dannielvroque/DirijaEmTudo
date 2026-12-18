--[[
    UIStyle.luau (StarterPlayerScripts)
    Estilo visual da interface (referência: docs/referencias-visuais/01-identidade-visual-telas.png):
    painéis azul-marinho com borda clara, destaque amarelo-dourado no selecionado,
    botão de ação verde, texto branco arredondado com contorno escuro.
    Usado pela base e pela Loja (BaseUI) e pela corrida (RunUI) para tudo ter a mesma cara.
]]

local TweenService = game:GetService("TweenService")

local UIStyle = {}

UIStyle.Font = Enum.Font.FredokaOne

UIStyle.Colors = {
    Panel = Color3.fromRGB(22, 30, 58),
    PanelLight = Color3.fromRGB(38, 52, 92),
    PanelEdge = Color3.fromRGB(95, 120, 185),
    Text = Color3.fromRGB(255, 255, 255),
    Muted = Color3.fromRGB(170, 185, 220),
    Green = Color3.fromRGB(70, 205, 70),
    Red = Color3.fromRGB(235, 64, 64),
    Blue = Color3.fromRGB(45, 150, 245),
    Gold = Color3.fromRGB(255, 200, 35),
    Orange = Color3.fromRGB(255, 140, 30),
    Purple = Color3.fromRGB(150, 80, 230),
    Gray = Color3.fromRGB(80, 88, 112),
    Outline = Color3.fromRGB(12, 16, 32),
    Money = Color3.fromRGB(110, 225, 95),     -- valores de dinheiro (o dourado fica para raridade/variante)
    MoneyNote = Color3.fromRGB(56, 160, 70),  -- nota verde do ícone
}

-- Ícone de dinheiro: nota verde com borda clara e "$" no meio (só UI, sem asset externo).
-- size = altura em pixels (a nota é mais larga que alta)
function UIStyle.MoneyIcon(parent, size, pos, anchor)
    local note = Instance.new("Frame")
    note.Name = "MoneyIcon"
    note.BackgroundColor3 = UIStyle.Colors.MoneyNote
    note.Size = UDim2.new(0, math.floor(size * 1.5), 0, size)
    note.Position = pos or UDim2.new()
    note.AnchorPoint = anchor or Vector2.zero
    note.Parent = parent
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, math.max(2, math.floor(size / 6)))
    corner.Parent = note
    local stroke = Instance.new("UIStroke")
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Thickness = math.max(1, math.floor(size / 12))
    stroke.Color = Color3.fromRGB(200, 245, 190)
    stroke.Parent = note
    local sign = Instance.new("TextLabel")
    sign.BackgroundTransparency = 1
    sign.Size = UDim2.new(1, 0, 1, 0)
    sign.Font = UIStyle.Font
    sign.Text = "$"
    sign.TextColor3 = Color3.fromRGB(235, 255, 225)
    sign.TextSize = math.floor(size * 0.8)
    sign.Parent = note
    local outline = Instance.new("UIStroke")
    outline.Thickness = 1
    outline.Color = Color3.fromRGB(20, 70, 30)
    outline.Parent = sign
    return note
end

local PRESS_TWEEN = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local POP_TWEEN = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

function UIStyle.Corner(parent, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius or 12)
    corner.Parent = parent
    return corner
end

-- Contorno de borda (frames e botões)
function UIStyle.Border(parent, thickness, color)
    local stroke = Instance.new("UIStroke")
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Thickness = thickness or 3
    stroke.Color = color or UIStyle.Colors.Outline
    stroke.Parent = parent
    return stroke
end

-- Gradiente vertical leve (mais claro em cima)
function UIStyle.Shine(parent)
    local gradient = Instance.new("UIGradient")
    gradient.Rotation = 90
    gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200))
    gradient.Parent = parent
    return gradient
end

-- Texto cartoon: branco (ou cor dada) com contorno preto grosso
function UIStyle.Label(parent, props)
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Font = props.font or UIStyle.Font
    label.Text = props.text or ""
    label.TextColor3 = props.color or UIStyle.Colors.Text
    label.TextSize = props.size or 18
    label.TextScaled = props.scaled or false
    label.TextWrapped = props.wrapped or false
    label.TextXAlignment = props.align or Enum.TextXAlignment.Center
    label.Size = props.dims or UDim2.new(1, 0, 0, 24)
    label.Position = props.pos or UDim2.new()
    label.AnchorPoint = props.anchor or Vector2.zero
    label.TextTruncate = props.truncate and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None
    label.Parent = parent

    if props.stroke ~= false then
        local stroke = Instance.new("UIStroke")
        stroke.Thickness = props.strokeThickness or 2
        stroke.Color = UIStyle.Colors.Outline
        stroke.Parent = label
    end
    return label
end

-- Botão cartoon: cor sólida, borda escura, gradiente e "afunda" ao apertar
function UIStyle.Button(parent, text, color, props)
    props = props or {}
    local button = Instance.new("TextButton")
    button.AutoButtonColor = false
    button.BackgroundColor3 = color or UIStyle.Colors.Blue
    button.Text = ""
    button.Size = props.dims or UDim2.new(0, 120, 0, 44)
    button.Position = props.pos or UDim2.new()
    button.AnchorPoint = props.anchor or Vector2.zero
    button.Parent = parent
    UIStyle.Corner(button, props.radius or 12)
    UIStyle.Border(button, 3)
    UIStyle.Shine(button)

    local scale = Instance.new("UIScale")
    scale.Parent = button

    local label = UIStyle.Label(button, {
        text = text,
        size = props.textSize or 18,
        dims = UDim2.new(1, -8, 1, 0),
        pos = UDim2.new(0, 4, 0, 0),
        wrapped = true,
    })
    button:SetAttribute("BaseColor", button.BackgroundColor3)

    button.MouseButton1Down:Connect(function()
        TweenService:Create(scale, PRESS_TWEEN, { Scale = 0.92 }):Play()
    end)
    local function release()
        TweenService:Create(scale, PRESS_TWEEN, { Scale = 1 }):Play()
    end
    button.MouseButton1Up:Connect(release)
    button.MouseLeave:Connect(release)

    return button, label
end

-- Painel azul-marinho com borda clara e título à esquerda (com faixa de cor opcional)
function UIStyle.Panel(parent, title, accentColor, props)
    local panel = Instance.new("Frame")
    panel.BackgroundColor3 = UIStyle.Colors.Panel
    panel.BackgroundTransparency = props and props.transparency or 0.08
    panel.Size = props and props.dims or UDim2.new(0, 220, 0, 200)
    panel.Position = props and props.pos or UDim2.new()
    panel.AnchorPoint = props and props.anchor or Vector2.zero
    panel.Parent = parent
    UIStyle.Corner(panel, 14)
    UIStyle.Border(panel, 2, UIStyle.Colors.PanelEdge)

    if title then
        if accentColor then
            local accent = Instance.new("Frame")
            accent.Name = "Accent"
            accent.BackgroundColor3 = accentColor
            accent.Size = UDim2.new(0, 6, 0, 26)
            accent.Position = UDim2.new(0, 12, 0, 10)
            accent.Parent = panel
            UIStyle.Corner(accent, 3)
        end
        UIStyle.Label(panel, {
            text = title, size = 22, align = Enum.TextXAlignment.Left,
            dims = UDim2.new(1, -40, 0, 30), pos = UDim2.new(0, accentColor and 26 or 14, 0, 8),
        })
    end
    return panel
end

-- Borda dourada de "selecionado" (liga/desliga)
function UIStyle.SetSelected(guiObject, selected)
    local stroke = guiObject:FindFirstChildOfClass("UIStroke")
    if stroke then
        stroke.Color = selected and UIStyle.Colors.Gold or UIStyle.Colors.Outline
        stroke.Thickness = selected and 3 or 2
    end
end

-- Barra de nível em segmentos (ex.: 10 quadradinhos verdes); retorna o frame e set(nível)
function UIStyle.LevelBar(parent, segments, props)
    local bar = Instance.new("Frame")
    bar.BackgroundTransparency = 1
    bar.Size = props and props.dims or UDim2.new(1, 0, 0, 10)
    bar.Position = props and props.pos or UDim2.new()
    bar.Parent = parent

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.Padding = UDim.new(0, 3)
    layout.Parent = bar

    -- Segmento vazio mais escuro que a linha (PanelLight): senão some e não dá para ver
    -- quantos níveis faltam
    local emptyColor = UIStyle.Colors.Panel
    local cells = {}
    for i = 1, segments do
        local cell = Instance.new("Frame")
        cell.Size = UDim2.new(1 / segments, -3, 1, 0)
        cell.BackgroundColor3 = emptyColor
        cell.Parent = bar
        UIStyle.Corner(cell, 3)
        cells[i] = cell
    end

    local function set(level)
        for i, cell in ipairs(cells) do
            cell.BackgroundColor3 = i <= level and UIStyle.Colors.Green or emptyColor
        end
    end
    return bar, set
end

-- Barra de progresso; retorna o frame e uma função set(0..1)
function UIStyle.ProgressBar(parent, color, props)
    local bar = Instance.new("Frame")
    bar.BackgroundColor3 = UIStyle.Colors.PanelLight
    bar.Size = props and props.dims or UDim2.new(1, 0, 0, 14)
    bar.Position = props and props.pos or UDim2.new()
    bar.AnchorPoint = props and props.anchor or Vector2.zero
    bar.Parent = parent
    UIStyle.Corner(bar, 7)
    UIStyle.Border(bar, 2)

    local fill = Instance.new("Frame")
    fill.BackgroundColor3 = color
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.Parent = bar
    UIStyle.Corner(fill, 7)
    UIStyle.Shine(fill)

    local function set(ratio)
        fill.Size = UDim2.new(math.clamp(ratio, 0, 1), 0, 1, 0)
    end
    return bar, set
end

-- Escala a tela inteira para caber em telas menores que a de referência (celular).
-- A interface é desenhada em pixels para ~refWidth x refHeight; acima disso fica em 1.
function UIStyle.AutoScale(screenGui, refWidth, refHeight)
    local scale = Instance.new("UIScale")
    scale.Name = "AutoScale"
    scale.Parent = screenGui

    local function update()
        local camera = workspace.CurrentCamera
        if not camera then return end
        local viewport = camera.ViewportSize
        if viewport.X <= 1 or viewport.Y <= 1 then return end
        -- ViewportSize inclui a barra do topo do Roblox; a interface fica abaixo dela
        local inset = game:GetService("GuiService"):GetGuiInset()
        local height = viewport.Y - inset.Y
        scale.Scale = math.clamp(math.min(viewport.X / refWidth, height / refHeight), 0.4, 1)
    end

    local cameraConnection = nil
    local function watchCamera()
        if cameraConnection then cameraConnection:Disconnect() end
        local camera = workspace.CurrentCamera
        if camera then
            cameraConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
        end
        update()
    end
    workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
    watchCamera()
    return scale
end

-- Entrada com "pulo" (para cartões e letreiros)
function UIStyle.PopIn(guiObject)
    local scale = guiObject:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
    scale.Parent = guiObject
    scale.Scale = 0.4
    TweenService:Create(scale, POP_TWEEN, { Scale = 1 }):Play()
end

return UIStyle
