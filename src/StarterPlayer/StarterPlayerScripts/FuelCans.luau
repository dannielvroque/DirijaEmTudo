--[[
    FuelCans.luau (StarterPlayerScripts)
    Desenha os galões de combustível da viagem (posições do TrackLayout, iguais às do servidor).
    Leve: só os galões perto do jipe aparecem, com 3 modelos reaproveitados (4 peças cada, sem
    colisão, sem sombra e sem luz). Quem confere a coleta é o servidor (RunManager); aqui o galão só
    some quando o servidor avisa (FuelCanCollected), para quem pegou.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local TripConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("TripConfig"))
local TrackLayout = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrackLayout"))

local FuelCans = {}

local POOL_SIZE = 3
local FUEL = TripConfig.Fuel
local localPlayer = Players.LocalPlayer

local folder = nil
local pool = {}        -- { model, canId }
local taken = {}       -- canId -> true
local progress = 0
local connection = nil

local function newPart(model, name, size, color, material)
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.Color = color
    p.Material = material or Enum.Material.SmoothPlastic
    p.Anchored = true
    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.CastShadow = false
    p.Parent = model
    return p
end

-- Galão vermelho com tampa amarela e alça, e um facho fino para ver de longe
local function buildModel()
    local model = Instance.new("Model")
    model.Name = "FuelCan"
    local body = newPart(model, "Body", Vector3.new(2.2, 2.8, 1.2), Color3.fromRGB(225, 40, 35))
    newPart(model, "Cap", Vector3.new(0.6, 0.5, 0.6), Color3.fromRGB(255, 205, 40), Enum.Material.Neon).CFrame = CFrame.new(0.6, 1.6, 0)
    newPart(model, "Handle", Vector3.new(1.2, 0.35, 0.5), Color3.fromRGB(40, 42, 50)).CFrame = CFrame.new(-0.4, 1.55, 0)
    local beam = newPart(model, "Beam", Vector3.new(0.35, 14, 0.35), Color3.fromRGB(255, 220, 80), Enum.Material.Neon)
    beam.CFrame = CFrame.new(0, 8.6, 0)
    beam.Transparency = 0.55
    body.CFrame = CFrame.new()
    model.PrimaryPart = body
    model.WorldPivot = CFrame.new()
    return model
end

local function surfaceY()
    return Workspace:GetAttribute("TrackSurfaceY") or 0
end

local function update()
    local cans = TrackLayout.Generate().fuelCans
    -- Os mais perto à frente (e um pouco atrás) que ainda não foram pegos
    local wanted = {}
    for _, can in ipairs(cans) do
        if not taken[can.id] and can.distance > progress - FUEL.drawBehind and can.distance < progress + FUEL.drawAhead then
            table.insert(wanted, can)
            if #wanted >= POOL_SIZE then break end
        end
    end
    local t = os.clock()
    for i, slot in ipairs(pool) do
        local can = wanted[i]
        if can then
            if slot.canId ~= can.id then
                slot.canId = can.id
                slot.base = TrackLayout.ToWorld(can.distance, can.x) + Vector3.new(0, surfaceY() + 2.2, 0)
            end
            -- Gira e flutua de leve (só 3 modelos)
            slot.model:PivotTo(CFrame.new(slot.base + Vector3.new(0, math.sin(t * 3 + i) * 0.35, 0)) * CFrame.Angles(0, t * 2 + i, 0))
            slot.model.Parent = folder
        else
            slot.canId = nil
            slot.model.Parent = nil
        end
    end
end

function FuelCans.Start()
    FuelCans.Stop()
    taken, progress = {}, 0
    folder = Instance.new("Folder")
    folder.Name = "FuelCans"
    folder.Parent = Workspace
    pool = {}
    for _ = 1, POOL_SIZE do
        table.insert(pool, { model = buildModel() })
    end
    connection = RunService.RenderStepped:Connect(update)
end

function FuelCans.Stop()
    if connection then
        connection:Disconnect()
        connection = nil
    end
    if folder then
        folder:Destroy()
        folder = nil
    end
    for _, slot in ipairs(pool) do
        slot.model:Destroy()
    end
    pool = {}
end

-- Distância do jipe pela estrada (RunProgress do servidor ou a posição local)
function FuelCans.SetProgress(distance)
    progress = distance
end

-- O servidor confirmou a coleta: um "pop" rápido e o galão some
function FuelCans.Collected(canId)
    taken[canId] = true
    for _, slot in ipairs(pool) do
        if slot.canId == canId and slot.model.Parent then
            local ghost = slot.model:Clone()
            ghost.Parent = folder
            for _, part in ipairs(ghost:GetChildren()) do
                TweenService:Create(part, TweenInfo.new(0.35), { Transparency = 1, Size = part.Size * 1.8 }):Play()
            end
            task.delay(0.4, function() ghost:Destroy() end)
        end
    end
end

return FuelCans
