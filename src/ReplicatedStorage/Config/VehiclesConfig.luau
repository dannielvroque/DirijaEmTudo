--[[
    VehiclesConfig.luau
    Veículos do jogo. Cada um tem visual, preço e stats base; os upgrades
    (UpgradesConfig) melhoram os stats a partir daqui.

    COMO ADICIONAR VEÍCULO NOVO:
    1. Adicione uma entrada em VehiclesConfig.Vehicles
    2. bodyStyle escolhe o desenho no CarFactory ("jipe", "conversivel", "esportivo", "buggy", "carroca")
    3. Ajuste preço, ordem na garagem e stats base

    STATS BASE:
    - speed: velocidade (1 = jipe inicial)
    - grip: aderência dos pneus (lama, areia, gelo)
    - suspension: estabilidade e altura do chão
    - fuel: combustível em segundos
    - wheelRadius: raio da roda em studs (o upgrade de Pneus aumenta)
]]

local VehiclesConfig = {}

VehiclesConfig.DefaultVehicle = "jipe"

VehiclesConfig.Vehicles = {
    jipe = {
        name = "Jipe",
        order = 1,
        price = 0,
        bodyStyle = "jipe",
        color = Color3.fromRGB(220, 40, 35),
        material = Enum.Material.SmoothPlastic,
        offroadTires = true, -- pneus com cravos desde o nível 1
        terrain = "land", -- land / water / space (futuro: biomas que exigem tipo de veículo)
        base = {
            speed = 1.0,
            grip = 1.0,
            suspension = 1.0,
            fuel = 45, -- segundos acelerando. Com os galões (TripConfig.Fuel) o nível 1 em linha reta chega ao fim
                       -- da Floresta; caçando monstros fora da estrada acaba entre ~900 e 1.200 m (conta no GDD)
            wheelRadius = 1.55,
        },
    },
}

-- Veículos em ordem de exibição
function VehiclesConfig.GetOrdered()
    local list = {}
    for id, vehicle in pairs(VehiclesConfig.Vehicles) do
        table.insert(list, { id = id, config = vehicle })
    end
    table.sort(list, function(a, b)
        return a.config.order < b.config.order
    end)
    return list
end

return VehiclesConfig
