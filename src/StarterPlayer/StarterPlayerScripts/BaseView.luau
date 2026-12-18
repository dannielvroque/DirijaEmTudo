--[[
    BaseView.luau (StarterPlayerScripts)
    Desenha as bases no cliente (o servidor só manda os dados, ver BaseManager):

    - Bichos de cada cercadinho, no TAMANHO sorteado (um Colossal é enorme, um Pequeno é pequeno),
      passeando de leve dentro do cercado, com a etiqueta "$X/s" em cima (Shared/AnimalModel).
      Os dados vêm do atributo "Display" do lote (no máximo BasesConfig.MaxShownAnimals por base).
    - Desempenho (celular de entrada): só os cercados perto da câmera animam (AnimateRadius); os
      outros ficam parados. Longe das bases (na estrada) os bichos nem são desenhados (HideRadius).
      Etiquetas só de perto (LabelMaxDistance). Nenhuma luz; o brilho dos Dourado/Arco-íris é o do
      AnimalModel (2 partículas/s).
    - Prompt "Dirigir" no jipe estacionado do próprio jogador (prompt local: só ele vê e aciona).
]]

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local AnimalsConfig = require(Config:WaitForChild("AnimalsConfig"))
local BasesConfig = require(Config:WaitForChild("BasesConfig"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimalModel = require(Shared:WaitForChild("AnimalModel"))
local Utils = require(Shared:WaitForChild("Utils"))
local UIStyle = require(script.Parent:WaitForChild("UIStyle"))

local BaseView = {}

local localPlayer = Players.LocalPlayer
local WALK_FACTOR = 0.45   -- no cercado andam mais devagar que na estrada
local IDLE = { 1.5, 5 }    -- pausa entre passeios (s)
local CHECK_EVERY = 0.5    -- de quanto em quanto tempo confere a distância da câmera
local LABEL_EVERY = 0.2    -- de quanto em quanto tempo escolhe as etiquetas que aparecem

local folder = nil
local pens = {}            -- index -> { plot, animals = { entry }, key, mode = "anim"/"still"/"hidden" }
local onEnter = nil        -- callback do prompt "Dirigir"
local labelPen = nil       -- cercado do jogador (o único com etiquetas)
local prompt = nil
local rng = Random.new()

-- ==================== BICHOS ====================

-- Etiqueta "$X/s" pequena, presa no ponto acima do bicho (LabelPoint do AnimalModel). Nunca AlwaysOnTop
-- (fica atrás da interface); quem decide qual aparece é updateLabels (sem embolar)
local function label(entry)
    local animal = AnimalsConfig.Animals[entry.a]
    local variant = AnimalsConfig.GetVariant(entry.v)
    local size = AnimalsConfig.GetSize(entry.s)
    local dims = BasesConfig.LabelSize
    local gui = Instance.new("BillboardGui")
    gui.Name = "IncomeTag"
    gui.Size = UDim2.fromOffset(dims.X, dims.Y)
    gui.StudsOffsetWorldSpace = Vector3.new(0, 0.6, 0)
    gui.AlwaysOnTop = false
    gui.MaxDistance = BasesConfig.LabelMaxDistance
    gui.LightInfluence = 0
    gui.Enabled = false
    local income = UIStyle.Label(gui, { text = Utils.FormatIncome(entry.i), size = 16, color = UIStyle.Colors.Money, dims = UDim2.new(1, 0, 0, 17) })
    income.Name = "Income"
    local name = animal.name
    if variant and variant.id ~= "normal" then name ..= " " .. variant.name end
    if size.id ~= "normal" then name ..= " " .. size.name end
    if (entry.n or 1) > 1 then name ..= " x" .. entry.n end
    UIStyle.Label(gui, { text = name, size = 11, strokeThickness = 1.5,
        color = (variant and variant.id ~= "normal") and UIStyle.Colors.Gold or AnimalsConfig.GetRarity(animal.rarity).color,
        dims = UDim2.new(1, 0, 0, 13), pos = UDim2.new(0, 0, 0, 17) })
    return gui
end

-- Ponto livre dentro do cercado para um bicho de raio `radius` (coordenadas locais x, z)
local function randomSpot(pen, radius)
    local size = pen.size
    local hx = math.max(size.X / 2 - radius - 1, 0.5)
    local hz = math.max(size.Y / 2 - radius - 1, 0.5)
    return Vector3.new(rng:NextNumber(-hx, hx), 0, rng:NextNumber(-hz, hz))
end

local function placeAnimal(pen, animal, hop, dt, moving)
    local world = pen.frame * CFrame.new(animal.pos + Vector3.new(0, hop or 0, 0))
    local facing = pen.frame:VectorToWorldSpace(animal.facing)
    local base = world.Position
    -- Mesmo jeito de virar do AnimalView: frente do modelo para onde anda; patas e cauda pelo AnimalModel
    AnimalModel.Pose(animal.rig, CFrame.lookAt(base, base - facing) * CFrame.Angles(0, math.pi, 0), dt or 0, moving == true)
end

local function clearPen(pen)
    for _, animal in ipairs(pen.animals) do
        animal.model:Destroy()
    end
    pen.animals = {}
end

-- Refaz os bichos de um cercado com o "Display" do servidor
local function buildPen(pen)
    local raw = pen.plot:GetAttribute("Display") or "[]"
    -- Etiquetas "$X/s" só nos bichos da própria base: as das vizinhas embolavam no fundo (Loja);
    -- dos outros basta a placa com a renda total
    local mine = pen.plot:GetAttribute("OwnerId") == localPlayer.UserId
    local key = raw .. (mine and "|meu" or "")
    if key == pen.key then return end
    pen.key = key
    clearPen(pen)
    if mine then
        labelPen = pen
    elseif labelPen == pen then
        labelPen = nil
    end
    pen.frame = pen.plot:GetAttribute("PenCFrame")
    pen.size = pen.plot:GetAttribute("PenSize") or BasesConfig.Pen.size
    local ok, list = pcall(HttpService.JSONDecode, HttpService, raw)
    if not ok or type(list) ~= "table" then return end
    for i, entry in ipairs(list) do
        if i > BasesConfig.MaxShownAnimals then break end
        local config = AnimalsConfig.Animals[entry.a]
        if config then
            local scale = AnimalsConfig.GetSize(entry.s).scale * BasesConfig.PenAnimalScale
            local model, parts, rig = AnimalModel.Build(entry.a, entry.v, entry.s, BasesConfig.PenAnimalScale)
            model.Name = "PenAnimal"
            local radius = math.max(config.radius * scale, 1)
            local animal = {
                model = model, rig = rig, radius = radius, height = config.height * scale,
                hopFactor = AnimalModel.HopFactor(entry.a),
                speed = config.walkSpeed * WALK_FACTOR, pos = randomSpot(pen, radius),
                facing = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit,
                target = nil, waitUntil = os.clock() + rng:NextNumber(0, IDLE[2]), phase = 0,
            }
            if mine then
                local tag = label(entry)
                tag.Adornee = rig.labelPoint or parts[1]
                tag.Parent = parts[1]
                animal.tag = tag
            end
            placeAnimal(pen, animal)
            model.Parent = pen.mode ~= "hidden" and folder or nil
            table.insert(pen.animals, animal)
        end
    end
end

-- Passeio de leve: anda até um ponto do cercado, para um pouco, escolhe outro. Parado também mexe
-- (cauda, orelhas): só nos cercados perto da câmera (modo "anim"), no máximo 4 peças por bicho
local function animate(pen, dt)
    local now = os.clock()
    for _, animal in ipairs(pen.animals) do
        local hop = 0
        local moving = false
        if animal.target then
            local offset = animal.target - animal.pos
            local distance = offset.Magnitude
            local step = animal.speed * dt
            if distance <= step then
                animal.pos = animal.target
                animal.target = nil
                animal.waitUntil = now + rng:NextNumber(IDLE[1], IDLE[2])
            else
                local dir = offset / distance
                animal.facing = animal.facing:Lerp(dir, math.min(1, dt * 8))
                if animal.facing.Magnitude < 1e-3 then animal.facing = dir end
                animal.facing = animal.facing.Unit
                animal.pos += dir * step
                animal.phase += dt * 9
                moving = true
                hop = math.abs(math.sin(animal.phase)) * 0.2 * math.min(animal.height / 2, 1.2) * animal.hopFactor
            end
        elseif now >= animal.waitUntil then
            animal.target = randomSpot(pen, animal.radius)
        end
        placeAnimal(pen, animal, hop, dt, moving)
    end
end

-- ==================== ETIQUETAS (sem embolar) ====================


-- Há interface (botão, barra, painel) neste ponto da tela?
local function uiAt(x: number, y: number): boolean
    local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
    if not playerGui then return false end
    for _, object in ipairs(playerGui:GetGuiObjectsAtPosition(x, y)) do
        if object.Visible then
            if object:IsA("GuiButton") or object:IsA("TextBox") then return true end
            if object:IsA("Frame") and object.BackgroundTransparency < 0.6 then return true end
            if object:IsA("ImageLabel") and object.ImageTransparency < 0.6 and object.Image ~= "" then return true end
        end
    end
    return false
end

-- Liga só as etiquetas que cabem: as dos bichos mais perto do jogador primeiro, sem encostar uma na
-- outra, fora do topo da tela (barra de dinheiro) e fora dos botões. No máximo LabelMaxShown.
local function updateLabels()
    local camera = Workspace.CurrentCamera
    if not camera or not labelPen then return end
    local character = localPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local from = (root and root.Position) or camera.CFrame.Position
    local eye = camera.CFrame.Position
    local candidates = {}
    for _, animal in ipairs(labelPen.animals) do
        local tag = animal.tag
        if tag then
            local point = (animal.rig.labelPoint and animal.rig.labelPoint.WorldPosition) or animal.model:GetPivot().Position
            if (point - eye).Magnitude <= BasesConfig.LabelMaxDistance then
                table.insert(candidates, { animal = animal, point = point, distance = (point - from).Magnitude })
            else
                tag.Enabled = false
            end
        end
    end
    table.sort(candidates, function(a, b) return a.distance < b.distance end)
    local size = BasesConfig.LabelSize
    local viewport = camera.ViewportSize
    local taken = {}
    for _, item in ipairs(candidates) do
        local tag = item.animal.tag
        local show = false
        if #taken < BasesConfig.LabelMaxShown then
            local screen, onScreen = camera:WorldToViewportPoint(item.point + Vector3.new(0, tag.StudsOffsetWorldSpace.Y, 0))
            if onScreen then
                local left, top = screen.X - size.X / 2, screen.Y - size.Y / 2
                local right, bottom = left + size.X, top + size.Y
                show = top > BasesConfig.LabelTopMargin and bottom < viewport.Y - 8 and left > 4 and right < viewport.X - 4
                for _, other in ipairs(taken) do
                    if show and left < other[3] + 4 and right > other[1] - 4 and top < other[4] + 2 and bottom > other[2] - 2 then
                        show = false
                    end
                end
                if show and (uiAt(screen.X, screen.Y) or uiAt(left + 6, screen.Y) or uiAt(right - 6, screen.Y)) then
                    show = false
                end
                if show then table.insert(taken, { left, top, right, bottom }) end
            end
        end
        tag.Enabled = show
    end
end

-- ==================== DISTÂNCIA DA CÂMERA ====================

local function setMode(pen, mode)
    if pen.mode == mode then return end
    local wasHidden = pen.mode == "hidden"
    pen.mode = mode
    if mode == "hidden" or wasHidden then
        for _, animal in ipairs(pen.animals) do
            animal.model.Parent = mode ~= "hidden" and folder or nil
        end
    end
end

-- Jipe estacionado longe: esconde as miudezas só neste cliente (LocalTransparencyModifier)
local function setJeepDetail(pen, jeep, detailed)
    if pen.jeep ~= jeep then
        pen.jeep, pen.jeepDetailed, pen.jeepSmall = jeep, true, nil
    end
    if not jeep or pen.jeepDetailed == detailed then return end
    if not pen.jeepSmall then
        pen.jeepSmall = {}
        for _, part in ipairs(jeep:GetDescendants()) do
            if part:IsA("BasePart") and math.max(part.Size.X, part.Size.Y, part.Size.Z) < BasesConfig.JeepDetailSize then
                table.insert(pen.jeepSmall, part)
            end
        end
    end
    pen.jeepDetailed = detailed
    for _, part in ipairs(pen.jeepSmall) do
        part.LocalTransparencyModifier = detailed and 0 or 1
    end
end

local function checkDistances()
    local camera = Workspace.CurrentCamera
    if not camera then return end
    local eye = camera.CFrame.Position
    for _, pen in pairs(pens) do
        if pen.frame then
            local distance = (pen.frame.Position - eye).Magnitude
            if distance > BasesConfig.HideRadius then
                setMode(pen, "hidden")
            elseif distance > BasesConfig.AnimateRadius then
                setMode(pen, "still")
            else
                setMode(pen, "anim")
            end
            local jeep = pen.plot:FindFirstChild("Jeep")
            local near = jeep ~= nil and (jeep:GetPivot().Position - eye).Magnitude <= BasesConfig.JeepDetailRadius
            setJeepDetail(pen, jeep, near)
        end
    end
end

-- ==================== PROMPT "DIRIGIR" ====================

local function myPlot()
    for _, pen in pairs(pens) do
        if pen.plot:GetAttribute("OwnerId") == localPlayer.UserId then
            return pen.plot
        end
    end
    return nil
end

-- Jipe estacionado do jogador (ou nil enquanto ele está na estrada)
function BaseView.GetMyJeep()
    local plot = myPlot()
    return plot and plot:FindFirstChild("Jeep") or nil
end

function BaseView.GetMyPlot()
    return myPlot()
end

local function refreshPrompt()
    local jeep = BaseView.GetMyJeep()
    local chassis = jeep and jeep.PrimaryPart
    if prompt and prompt.Parent == chassis then return end
    if prompt then
        prompt:Destroy()
        prompt = nil
    end
    if not chassis then return end
    prompt = Instance.new("ProximityPrompt")
    prompt.Name = "DrivePrompt"
    prompt.ActionText = "Dirigir"
    prompt.ObjectText = "Seu jipe"
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.HoldDuration = 0
    prompt.MaxActivationDistance = 14
    prompt.RequiresLineOfSight = false
    prompt.Parent = chassis
    prompt.Triggered:Connect(function()
        if onEnter then onEnter() end
    end)
end

-- callback() quando o jogador toca em "Dirigir" no jipe
function BaseView.OnEnter(callback)
    onEnter = callback
end

-- Liga/desliga o prompt (na Loja ou na estrada não aparece)
function BaseView.SetPromptEnabled(enabled)
    if prompt then prompt.Enabled = enabled end
end

-- ==================== LIGAR ====================

local function watchPlot(plot)
    local index = plot:GetAttribute("Index")
    if not index or pens[index] then return end
    local pen = { plot = plot, animals = {}, key = nil, mode = "still" }
    pens[index] = pen
    buildPen(pen)
    plot:GetAttributeChangedSignal("Display"):Connect(function()
        buildPen(pen)
    end)
    plot:GetAttributeChangedSignal("OwnerId"):Connect(function()
        buildPen(pen) -- etiquetas só na própria base
        refreshPrompt()
    end)
    plot.ChildAdded:Connect(function(child)
        if child.Name == "Jeep" then task.defer(refreshPrompt) end
    end)
    plot.ChildRemoved:Connect(function(child)
        if child.Name == "Jeep" then task.defer(refreshPrompt) end
    end)
end

function BaseView.Start()
    -- Malhas dos bichos prontas antes de desenhar os cercados (alguns quadros, uma vez só)
    AnimalModel.Preload()
    -- Dourado e Arco-íris ficam prontos logo depois: refaz os cercados que têm algum
    AnimalModel.VariantsReady:Connect(function()
        for _, pen in pairs(pens) do
            local raw = pen.plot:GetAttribute("Display") or ""
            if string.find(raw, "dourado", 1, true) or string.find(raw, "arcoiris", 1, true) then
                pen.key = nil
                buildPen(pen)
            end
        end
    end)
    folder = Instance.new("Folder")
    folder.Name = "BaseAnimals"
    folder.Parent = Workspace

    local root = Workspace:WaitForChild("Bases")
    for _, plot in ipairs(root:GetChildren()) do
        if plot:IsA("Model") then watchPlot(plot) end
    end
    root.ChildAdded:Connect(function(plot)
        if plot:IsA("Model") then
            task.defer(watchPlot, plot)
        end
    end)
    refreshPrompt()

    local sinceCheck, sinceLabels = CHECK_EVERY, 0
    RunService.RenderStepped:Connect(function(dt)
        sinceCheck += dt
        sinceLabels += dt
        if sinceCheck >= CHECK_EVERY then
            sinceCheck = 0
            checkDistances()
        end
        if sinceLabels >= LABEL_EVERY then
            sinceLabels = 0
            updateLabels()
        end
        for _, pen in pairs(pens) do
            if pen.mode == "anim" then
                animate(pen, dt)
            end
        end
    end)
end

-- Números para medir desempenho: bichos desenhados e animando
function BaseView.Stats()
    local drawn, moving = 0, 0
    for _, pen in pairs(pens) do
        if pen.mode ~= "hidden" then drawn += #pen.animals end
        if pen.mode == "anim" then moving += #pen.animals end
    end
    return drawn, moving
end

return BaseView
