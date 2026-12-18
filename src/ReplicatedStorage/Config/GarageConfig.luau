--[[
    GarageConfig.luau
    Garagem: onde o carro fica em exibição e valores de referência da UI.
]]

local GarageConfig = {}

-- Centro do elevador onde o carro fica em exibição (chão da garagem em y = 1)
GarageConfig.displayPosition = Vector3.new(0, 1.6, 0)

-- Câmera da garagem (relativa ao centro do elevador)
GarageConfig.cameraOffset = Vector3.new(-13, 7, 15)

-- Valores de referência para as barras de stats na UI
GarageConfig.statMax = {
    speed = 3.5,
    grip = 3.5,
    suspension = 3.5,
    fuel = 120,
}

return GarageConfig
