--[[
    RecordFlags.luau (StarterPlayerScripts)
    Bandeiras de recorde na estrada (2026-12-18, mecânica do "Subida de Colina"):
    - "SEU RECORDE" (dourada) no ponto exato do seu melhor percurso
    - As dos outros jogadores do servidor (até TripConfig.Flags.maxOthers), azuis, com o nome
    Só para ver: sem colisão, sem toque, sem raycast (regra 5 do CLAUDE.md). 2 peças + 1 nome cada.
    Os dados vêm do servidor (ReplicatedStorage.RecordFlags, RecordBoard). Ao passar uma bandeira na
    viagem, avisa (callback onPassed) uma vez por viagem.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local TripConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("TripConfig"))
local TrackLayout = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrackLayout"))

local RecordFlags = {}

local FLAGS = TripConfig.Flags
local localPlayer = Players.LocalPlayer
local GOLD = Color3.fromRGB(255, 200, 30)
local BLUE = Color3.fromRGB(60, 160, 255)

local folder = nil
local flags = {}       -- entry (Configuration) -> { model, distance, mine, name }
local passed = {}      -- entry -> true (nesta viagem)
local lastDistance = nil
local onPassed = nil

local function newPart(parent, name, size, cframe, color, material)
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.CFrame = cframe
    p.Color = color
    p.Material = material or Enum.Material.SmoothPlastic
    p.Anchored = true
    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.CastShadow = false
    p.Parent = parent
    return p
end

local function isMine(entry)
    return entry:GetAttribute("UserId") == localPlayer.UserId
end

local function build(entry)
    local old = flags[entry]
    if old then old.model:Destroy() end
    flags[entry] = nil

    local distance = entry:GetAttribute("Distance") or 0
    if distance < FLAGS.minRecord then return end
    local mine = isMine(entry)
    if not mine then
        -- No máximo maxOthers bandeiras dos outros
        local others = 0
        for _, flag in pairs(flags) do
            if not flag.mine then others += 1 end
        end
        if others >= FLAGS.maxOthers then return end
    end

    -- Na beira do ponto (fica de pé ao lado do lugar exato, para não tapar a estrada)
    local lateral = math.clamp(entry:GetAttribute("Lateral") or 0, -90, 90)
    local pos = TrackLayout.ToWorld(distance, lateral) + Vector3.new(0, Workspace:GetAttribute("TrackSurfaceY") or 0, 0)
    local frame = CFrame.new(pos) * TrackLayout.FlatFrame(distance).Rotation
    local color = mine and GOLD or BLUE
    local name = mine and "SEU RECORDE" or tostring(entry:GetAttribute("Name") or "?")

    local model = Instance.new("Model")
    model.Name = mine and "MyRecordFlag" or "RecordFlag"
    local pole = newPart(model, "Pole", Vector3.new(0.35, 9, 0.35), frame * CFrame.new(0, 4.5, 0), Color3.fromRGB(245, 245, 250))
    -- Pano virado para quem vem pela estrada, para o lado de fora (longe do meio da estrada)
    local side = lateral >= 0 and 1 or -1
    newPart(model, "Cloth", Vector3.new(3.6, 2.4, 0.12), frame * CFrame.new(side * 1.85, 7.7, 0), color, Enum.Material.Fabric)

    local gui = Instance.new("BillboardGui")
    gui.Size = UDim2.fromScale(12, 2) -- em studs: longe fica pequeno (no celular não tapa a estrada)
    gui.StudsOffsetWorldSpace = Vector3.new(0, 6.2, 0) -- acima do mastro
    gui.MaxDistance = FLAGS.nameDistance
    gui.LightInfluence = 0
    gui.Adornee = pole
    gui.Parent = model
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromScale(1, 1)
    label.Font = Enum.Font.FredokaOne
    label.TextScaled = true
    label.TextColor3 = color
    label.Text = name .. "  " .. distance .. " m"
    label.Parent = gui
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 2
    stroke.Parent = label

    model.Parent = folder
    flags[entry] = { model = model, distance = distance, mine = mine, name = name }
end

local function watch(entry)
    build(entry)
    entry.AttributeChanged:Connect(function()
        if entry.Parent then build(entry) end
    end)
end

function RecordFlags.Init(callback)
    onPassed = callback
    folder = Instance.new("Folder")
    folder.Name = "RecordFlags"
    folder.Parent = Workspace
    local source = ReplicatedStorage:WaitForChild("RecordFlags")
    for _, entry in ipairs(source:GetChildren()) do
        watch(entry)
    end
    source.ChildAdded:Connect(watch)
    source.ChildRemoved:Connect(function(entry)
        local flag = flags[entry]
        if flag then flag.model:Destroy() end
        flags[entry] = nil
    end)
end

-- Começo da viagem: todas as bandeiras podem ser passadas de novo
function RecordFlags.StartRun()
    passed = {}
    lastDistance = 0
end

function RecordFlags.StopRun()
    lastDistance = nil
end

-- Distância da viagem (RunProgress): avisa ao cruzar uma bandeira
function RecordFlags.SetProgress(distance)
    if not lastDistance then return end
    for entry, flag in pairs(flags) do
        if not passed[entry] and lastDistance < flag.distance and distance >= flag.distance then
            passed[entry] = true
            if onPassed then onPassed(flag.mine, flag.name) end
        end
    end
    lastDistance = distance
end

-- Próxima bandeira à frente (para o "faltam X m"): devolve nome, metros, se é a minha
function RecordFlags.NextAhead(distance)
    local best = nil
    for entry, flag in pairs(flags) do
        if not passed[entry] and flag.distance > distance and (not best or flag.distance < best.distance) then
            best = flag
        end
    end
    if best then
        return best.name, best.distance - distance, best.mine
    end
    return nil
end

return RecordFlags
