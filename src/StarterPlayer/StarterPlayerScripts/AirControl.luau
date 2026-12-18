--[[
    AirControl.luau (StarterPlayerScripts)
    Jipe no ar (manobras, 2026-12-18, mecânica do "Subida de Colina"):
    - Com as 4 rodas fora do chão por um instante, o jipe flutua um pouco (AirLift = parte do peso
      para cima): com a gravidade do Roblox um pulo de rampa duraria só 0,2 s
    - Segurando ré (S) no ar o jipe dá mortal para trás; segurando virar, o pião de lado (AirSpin).
      Sem tocar em nada (ou acelerando) ele se nivela sozinho. Enquanto gira, o "Upright" (que segura o jipe em pé) fica desligado aqui no cliente;
      soltou ou encostou no chão, ele volta e endireita o jipe. Sem tocar em nada no ar, nada muda.

    A física do jipe é deste cliente (dono da rede), então ligar/desligar aqui vale na hora. O servidor
    cria as constraints desligadas (RunManager) e detecta e paga as manobras sozinho (não confia aqui).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TripConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("TripConfig"))
local AIR = TripConfig.Stunts.air

local AirControl = {}

local localPlayer = Players.LocalPlayer
local connection = nil
local car = nil
local parts = nil -- { chassis, seat, rollers, lift, spin, upright, mass }
local airSince = nil
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function release()
    if not parts then return end
    parts.lift.Enabled = false
    parts.spin.Enabled = false
    local upright = parts.upright
    if upright then
        upright.Enabled = true
        upright.MaxTorque = parts.uprightTorque
        upright.MaxAngularVelocity = parts.uprightSpeed
    end
end

-- Peso de tudo que voa junto: jipe (chassi, cubos, rodas) + boneco sentado
local function totalMass()
    local mass = 0
    for _, part in ipairs(car:GetDescendants()) do
        if part:IsA("BasePart") and not part.Massless then
            mass += part:GetMass()
        end
    end
    local character = localPlayer.Character
    if character then
        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") and not part.Massless then
                mass += part:GetMass()
            end
        end
    end
    return mass
end

local function bind()
    local runs = Workspace:FindFirstChild("Runs")
    car = runs and runs:FindFirstChild("Car_" .. localPlayer.UserId)
    if not car then return false end
    local seat = car:FindFirstChild("DriverSeat")
    local lift = car:FindFirstChild("AirLift", true)
    local spin = car:FindFirstChild("AirSpin", true)
    if not (seat and lift and spin) then return false end
    local rollers = {}
    for _, part in ipairs(car:GetDescendants()) do
        if part:IsA("BasePart") and string.sub(part.Name, 1, 7) == "Roller_" then
            table.insert(rollers, part)
        end
    end
    if #rollers == 0 then return false end
    local upright = car:FindFirstChild("Upright", true)
    parts = {
        chassis = lift.Parent, seat = seat, rollers = rollers, lift = lift, spin = spin,
        upright = upright, mass = 0,
        uprightTorque = upright and upright.MaxTorque or 0, uprightSpeed = upright and upright.MaxAngularVelocity or 0,
    }
    rayParams.FilterDescendantsInstances = { runs, localPlayer.Character }
    return true
end

local function groundedCount()
    local count = 0
    for _, roller in ipairs(parts.rollers) do
        if Workspace:Raycast(roller.Position, Vector3.new(0, -(roller.Size.Y / 2 + AIR.groundProbe), 0), rayParams) then
            count += 1
        end
    end
    return count
end

local floating = false
local holdBack, holdSide = nil, nil -- desde quando ré / virar estão seguros no ar

local function stopFloating()
    floating = false
    holdBack, holdSide = nil, nil
    airSince = nil
    release()
end

local function step()
    if not parts or not car or not car.Parent then
        if not bind() then return end
    end
    local seat = parts.seat
    local humanoid = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.SeatPart ~= seat then
        stopFloating()
        return
    end

    -- Começa a flutuar: 4 rodas fora do chão por um instante, ou saindo de rampa (subindo rápido com
    -- as rodas da frente já no ar: com a gravidade do Roblox a de trás nunca sairia do chão).
    -- Para de flutuar quando pelo menos 2 rodas tocam o chão.
    local count = groundedCount()
    local now = os.clock()
    if floating then
        -- Pousou: 3+ rodas no chão, ou 2 sem estar mais subindo (na saída da rampa as de trás ainda
        -- estão nela enquanto o jipe sobe; isso não é pouso)
        if count >= 3 or (count >= 2 and parts.chassis.AssemblyLinearVelocity.Y < 0.5) then
            stopFloating()
            return
        end
    else
        if count == 0 then
            airSince = airSince or now
        else
            airSince = nil
        end
        local launching = count <= 2 and parts.chassis.AssemblyLinearVelocity.Y > AIR.launchSpeed
        if not (launching or (airSince and now - airSince >= AIR.liftDelay)) then
            return
        end
        floating = true
    end

    if parts.mass <= 0 then parts.mass = totalMass() end
    parts.lift.Force = Vector3.new(0, parts.mass * Workspace.Gravity * AIR.liftFraction, 0)
    parts.lift.Enabled = true

    -- No ar quem segura a atitude do jipe é o AirSpin (velocidade angular no referencial do chassi):
    -- sem tocar em nada ele nivela o jipe (bico e lados); segurando ré gira no bico (mortal para trás)
    -- e virar gira de lado (pião), sempre nivelando o outro eixo. Testado no Studio: só com o Upright
    -- a última roda a sair da rampa dava um tranco de lado e o jipe nível 1 caía de lado.
    -- Pedais da tela (MobileDrive) ou teclado/controle (assento).
    local throttle = localPlayer:GetAttribute("TouchThrottle") or seat.ThrottleFloat
    local steer = localPlayer:GetAttribute("TouchSteer") or seat.SteerFloat
    local cf = parts.chassis.CFrame
    local noseUp = math.asin(math.clamp(cf.ZVector.Y, -1, 1))  -- +Z do chassi = frente
    local leftUp = math.asin(math.clamp(cf.XVector.Y, -1, 1))  -- +X do chassi = lado esquerdo
    local level = AIR.levelGain
    local pitch = math.clamp(noseUp * level, -AIR.levelRate, AIR.levelRate)   -- X positivo baixa o bico
    local roll = math.clamp(-leftUp * level, -AIR.levelRate, AIR.levelRate)   -- Z positivo sobe o lado esquerdo
    -- Giro só segurando de propósito (spinHold s no ar): quem acelera ou corrige a direção ao
    -- passar na rampa não capota sem querer. Acelerar (W) no ar só nivela.
    local spinning = false
    local now2 = os.clock()
    holdBack = (count == 0 and throttle < -0.1) and (holdBack or now2) or nil
    holdSide = (count == 0 and math.abs(steer) > 0.3) and (holdSide or now2) or nil
    if holdBack and now2 - holdBack >= AIR.spinHold then
        pitch = -AIR.spinRate                        -- ré (S) = bico para cima: mortal para trás
        spinning = true
    end
    if holdSide and now2 - holdSide >= AIR.spinHold then
        roll = math.sign(steer) * AIR.spinRate       -- virar à direita = pião para a direita
        spinning = true
    end
    if cf.YVector.Y < 0 and not spinning then
        -- De cabeça para baixo sem tocar em nada: o nivelamento acima não sabe para que lado virar;
        -- deixa o Upright cuidar (gira pelo lado mais curto)
        parts.spin.Enabled = false
        if parts.upright then parts.upright.Enabled = true end
        return
    end
    parts.spin.AngularVelocity = Vector3.new(pitch, 0, roll)
    parts.spin.Enabled = true
    if parts.upright then parts.upright.Enabled = false end
end

function AirControl.Start()
    AirControl.Stop()
    parts, car, airSince, floating = nil, nil, nil, false
    connection = RunService.PreSimulation:Connect(step)
end

function AirControl.Stop()
    if connection then
        connection:Disconnect()
        connection = nil
    end
    release()
    parts, car = nil, nil
end

return AirControl
