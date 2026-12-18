--[[
    CustomizationConfig.luau
    Personalização do veículo: cores de pintura.
    Cor nova = entrada nova aqui (preço 0 = grátis).

    Pinturas com desenho (camuflado, chamas, caveira, galáxia) entram quando houver
    imagens do Creator Store escolhidas para elas.
]]

local CustomizationConfig = {}

CustomizationConfig.DefaultColor = "vermelho"

CustomizationConfig.Colors = {
    { id = "vermelho", name = "Vermelho", color = Color3.fromRGB(220, 40, 35), price = 0 },
    { id = "azul", name = "Azul", color = Color3.fromRGB(35, 120, 235), price = 250 },
    { id = "verde", name = "Verde", color = Color3.fromRGB(50, 170, 60), price = 250 },
    { id = "amarelo", name = "Amarelo", color = Color3.fromRGB(245, 190, 25), price = 250 },
    { id = "roxo", name = "Roxo", color = Color3.fromRGB(140, 65, 220), price = 500 },
    { id = "branco", name = "Branco", color = Color3.fromRGB(240, 240, 245), price = 500 },
}

-- Cor pelo id (nil se não existir)
function CustomizationConfig.GetColor(colorId)
    for _, entry in ipairs(CustomizationConfig.Colors) do
        if entry.id == colorId then
            return entry
        end
    end
    return nil
end

return CustomizationConfig
