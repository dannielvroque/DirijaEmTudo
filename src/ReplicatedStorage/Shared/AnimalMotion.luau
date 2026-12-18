--[[
    AnimalMotion.luau (ReplicatedStorage/Shared)
    Movimento dos bichos em "trechos" (legs): de um ponto a outro, com hora de início e velocidade.
    O servidor decide os trechos (passeio, fuga, preso na bolha) e manda para o cliente só quando
    muda; os dois calculam a posição com a mesma conta e a mesma hora (Workspace:GetServerTimeNow).
    Barato: nada de Humanoid nem física, e quase nenhum tráfego de rede.

    leg = { from = Vector3, to = Vector3, t0 = número, speed = studs/s, state = "walk"|"flee"|"idle"|"trapped" }
]]

local AnimalMotion = {}

-- Posição num trecho na hora t (antes de t0 fica no começo, depois do fim fica no ponto final)
function AnimalMotion.LegPosition(leg, t)
    local delta = leg.to - leg.from
    local length = delta.Magnitude
    if length < 1e-3 or leg.speed <= 0 then
        return leg.from
    end
    local alpha = math.clamp((t - leg.t0) * leg.speed / length, 0, 1)
    return leg.from + delta * alpha
end

-- Hora em que o trecho termina
function AnimalMotion.LegEnd(leg)
    local length = (leg.to - leg.from).Magnitude
    if leg.speed <= 0 then return leg.t0 end
    return leg.t0 + length / leg.speed
end

-- Trecho valendo na hora t (o mais novo que já começou). legs em ordem de t0
function AnimalMotion.LegAt(legs, t)
    local current = legs[1]
    for i = 2, #legs do
        if legs[i].t0 <= t then
            current = legs[i]
        else
            break
        end
    end
    return current
end

function AnimalMotion.PositionAt(legs, t)
    local leg = AnimalMotion.LegAt(legs, t)
    return leg and AnimalMotion.LegPosition(leg, t) or nil
end

-- Descarta trechos que já foram substituídos (fica com o atual e os futuros)
function AnimalMotion.Prune(legs, t)
    while #legs > 1 and legs[2].t0 <= t do
        table.remove(legs, 1)
    end
end

-- Direção horizontal do trecho (para virar o bicho), ou nil se parado
function AnimalMotion.Heading(leg)
    local delta = leg.to - leg.from
    local flat = Vector3.new(delta.X, 0, delta.Z)
    if flat.Magnitude < 1e-3 then return nil end
    return flat.Unit
end

return AnimalMotion
