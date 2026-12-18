--[[
    DriveEffects.luau (StarterPlayerScripts)
    Efeitos das rodas na pista: lama espirrando, respingo nas poças, poeira de terra
    (e, quando os biomas entrarem, poeira de areia e spray de neve).

    - Só no carro do próprio jogador (Workspace.Runs.Car_<UserId>), só no cliente
    - Lê o chão embaixo das rodas traseiras com raycast (terreno e peças da pista)
    - O efeito vem de dados: BiomesConfig.Biomes[bioma].terrain.driveEffects (material → efeito)
      e BiomesConfig.DriveEffects (como cada efeito é); uma peça pode forçar um efeito com o
      atributo DriveEffect (ex.: poças)
    - Taxa proporcional à velocidade, com limite baixo; desliga parado, no ar ou fora do material
    - Rajada curta ao entrar num material novo (sensação de velocidade, sem nuvem tapando a visão)

    Ligado pelo RunUI: DriveEffects.Start() quando a corrida começa, DriveEffects.Stop() quando acaba.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BiomesConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("BiomesConfig"))
local TrackLayout = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrackLayout"))

local DriveEffects = {}

local WHEELS = { "Tire_RL", "Tire_RR" }  -- só as traseiras: metade do custo, é onde o efeito aparece
local UPDATE_EVERY = 0.05                 -- segundos entre leituras do chão
local GROUND_MARGIN = 0.8                 -- folga abaixo da roda para contar como "no chão"
local RAY_LIFT = 3                        -- o raio sai um pouco acima do centro da roda

local localPlayer = Players.LocalPlayer
local session = nil                       -- estado da corrida atual (nil = parado)

-- ==================== EMISSORES ====================

local function numberRange(pair, default)
    if not pair then return NumberRange.new(default) end
    return NumberRange.new(pair[1], pair[2] or pair[1])
end

-- Cria o ParticleEmitter de um efeito a partir dos dados (desligado: Rate = 0)
local function makeEmitter(def, attachment)
    local emitter = Instance.new("ParticleEmitter")
    emitter.Name = "DriveEffect"
    emitter.Texture = def.texture
    local colors = def.colors or { Color3.new(1, 1, 1) }
    emitter.Color = ColorSequence.new(colors[1], colors[2] or colors[1])
    local size = def.size or { 0.5, 0.5 }
    -- Nasce pequeno e cresce/encolhe: sem "pipocar"
    emitter.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, size[1] * 0.4),
        NumberSequenceKeypoint.new(0.15, size[1]),
        NumberSequenceKeypoint.new(1, size[2] or size[1]),
    })
    local transparency = def.transparency or { 0, 0.4 }
    emitter.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.1, transparency[1]),
        NumberSequenceKeypoint.new(1, math.max(transparency[2], 0.9)),
    })
    emitter.Lifetime = numberRange(def.lifetime, 0.5)
    emitter.Speed = numberRange(def.speed, 5)
    emitter.SpreadAngle = Vector2.new(def.spread or 20, def.spread or 20)
    emitter.Acceleration = def.acceleration or Vector3.zero
    emitter.Drag = def.drag or 0
    emitter.Rotation = NumberRange.new(0, 360)
    emitter.RotSpeed = numberRange(def.rotSpeed, 0)
    emitter.LightEmission = def.lightEmission or 0
    emitter.LightInfluence = 1
    emitter.EmissionDirection = Enum.NormalId.Top
    emitter.Rate = 0
    emitter.Parent = attachment
    return emitter
end

-- Emissor de um efeito numa roda (criado na primeira vez que o efeito aparece)
local function emitterFor(wheel, effectName)
    local emitter = wheel.emitters[effectName]
    if emitter then return emitter end
    local def = BiomesConfig.DriveEffects[effectName]
    if not def then return nil end
    -- Inclina a emissão para trás do carro (o carro anda em +Z do chassi)
    local attachment = Instance.new("Attachment")
    attachment.Name = "DriveEffect_" .. effectName
    attachment.CFrame = CFrame.new(wheel.contact) * CFrame.Angles(-math.rad(def.tilt or 30), 0, 0)
    attachment.Parent = session.chassis
    emitter = makeEmitter(def, attachment)
    wheel.emitters[effectName] = emitter
    return emitter
end

-- ==================== LEITURA DO CHÃO ====================

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.IgnoreWater = false

-- Efeito do chão embaixo de uma roda (nil = nenhum ou roda no ar)
local function groundEffect(wheel, biomeEffects)
    local tire = wheel.part
    -- Começa acima da roda: com a roda dentro d'água (vau), o raio precisa achar a superfície da água
    local reach = wheel.radius + GROUND_MARGIN + RAY_LIFT
    local hit = Workspace:Raycast(tire.Position + Vector3.new(0, RAY_LIFT, 0), Vector3.new(0, -reach, 0), rayParams)
    if not hit then return nil end
    local forced = hit.Instance:GetAttribute("DriveEffect")
    if forced then return forced end
    return biomeEffects[hit.Material.Name]
end

local function biomeEffectsAt(position)
    local distance = TrackLayout.Project(position) -- a estrada faz curvas: distância ao longo dela
    local segment = BiomesConfig.GetSegmentAt(math.max(distance, 0))
    return (segment and segment.config.terrain and segment.config.terrain.driveEffects) or {}
end

local function update()
    local s = session
    if not s or not s.chassis.Parent then return end
    local velocity = s.chassis.AssemblyLinearVelocity
    local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
    local biomeEffects = biomeEffectsAt(s.chassis.Position)

    for _, wheel in ipairs(s.wheels) do
        local effectName = groundEffect(wheel, biomeEffects)
        local def = effectName and BiomesConfig.DriveEffects[effectName]
        local active = def and speed >= (def.minSpeed or 3)
        for name, emitter in pairs(wheel.emitters) do
            if name ~= effectName or not active then
                emitter.Rate = 0
            end
        end
        if active then
            local emitter = emitterFor(wheel, effectName)
            if emitter then
                emitter.Rate = math.min(speed * (def.ratePerSpeed or 1), def.maxRate or 20)
                -- Rajada curta ao entrar no material (só uma vez por entrada)
                if wheel.current ~= effectName and def.burst then
                    emitter:Emit(def.burst)
                end
            end
        end
        wheel.current = active and effectName or nil
    end
end

-- ==================== API ====================

-- Prepara as rodas do carro (pontos de contato no espaço do chassi)
local function attachToCar(car)
    local chassis = car.PrimaryPart or car:FindFirstChild("Chassis")
    if not chassis then return false end
    local wheels = {}
    for _, name in ipairs(WHEELS) do
        local tire = car:FindFirstChild(name, true)
        if tire and tire:IsA("BasePart") then
            local radius = tire.Size.Y / 2
            local local_ = chassis.CFrame:PointToObjectSpace(tire.Position)
            table.insert(wheels, {
                part = tire,
                radius = radius,
                contact = local_ - Vector3.new(0, radius - 0.2, 0.3),
                emitters = {},
                current = nil,
            })
        end
    end
    if #wheels == 0 then return false end
    local track = Workspace:FindFirstChild("Track")
    rayParams.FilterDescendantsInstances = track and { Workspace.Terrain, track } or { Workspace.Terrain }
    session.chassis = chassis
    session.wheels = wheels
    return true
end

-- Começa a acompanhar o carro do jogador (espera ele aparecer em Workspace.Runs)
function DriveEffects.Start()
    DriveEffects.Stop()
    local s = { token = {} }
    session = s
    task.spawn(function()
        local carName = "Car_" .. localPlayer.UserId
        local deadline = os.clock() + 15
        local car = nil
        while session == s and os.clock() < deadline do
            local runs = Workspace:FindFirstChild("Runs")
            car = runs and runs:FindFirstChild(carName)
            if car and car.PrimaryPart then break end
            task.wait(0.2)
        end
        if session ~= s or not car or not attachToCar(car) then return end
        local elapsed = 0
        s.connection = RunService.Heartbeat:Connect(function(dt)
            elapsed += dt
            if elapsed < UPDATE_EVERY then return end
            elapsed = 0
            if not s.chassis.Parent then
                DriveEffects.Stop()
                return
            end
            update()
        end)
    end)
end

-- Para tudo e apaga os emissores
function DriveEffects.Stop()
    local s = session
    session = nil
    if not s then return end
    if s.connection then s.connection:Disconnect() end
    for _, wheel in ipairs(s.wheels or {}) do
        for _, emitter in pairs(wheel.emitters) do
            if emitter.Parent then emitter.Parent:Destroy() end
        end
    end
end

return DriveEffects
