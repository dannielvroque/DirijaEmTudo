--[[
    Utils.lua (ReplicatedStorage/Shared)
    Funções auxiliares usadas por cliente e servidor
]]

local Utils = {}

-- Formatar número com separador de milhar
function Utils.FormatNumber(n)
    local formatted = tostring(math.floor(n))
    local k
    while true do
        formatted, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1.%2")
        if k == 0 then break end
    end
    return formatted
end

-- Dinheiro como o jogador vê: "$1.250" (o campo salvo continua "coins")
function Utils.FormatMoney(n)
    return "$" .. Utils.FormatNumber(n)
end

-- Renda por segundo: "+$12/s" (com uma casa decimal abaixo de 10: "+$1,2/s")
function Utils.FormatIncome(perSecond)
    perSecond = perSecond or 0
    if perSecond > 0 and perSecond < 10 and perSecond ~= math.floor(perSecond) then
        return "+$" .. string.gsub(string.format("%.1f", perSecond), "%.", ",") .. "/s"
    end
    return "+$" .. Utils.FormatNumber(perSecond) .. "/s"
end

-- Formatar distância em studs
function Utils.FormatDistance(studs)
    if studs >= 1000 then
        return string.format("%.1fk", studs / 1000)
    end
    return tostring(math.floor(studs))
end

-- Formatar tempo em mm:ss
function Utils.FormatTime(seconds)
    local mins = math.floor(seconds / 60)
    local secs = math.floor(seconds % 60)
    return string.format("%d:%02d", mins, secs)
end

-- Verificar se uma data está entre duas datas
function Utils.IsDateBetween(startDate, endDate)
    local now = os.time()
    local startTime = os.time({
        year = startDate.year, month = startDate.month,
        day = startDate.day, hour = 0
    })
    local endTime = os.time({
        year = endDate.year, month = endDate.month,
        day = endDate.day, hour = 23, min = 59
    })
    return now >= startTime and now <= endTime
end

-- Escolher item aleatório de uma lista com chances
function Utils.WeightedRandom(items, chanceField)
    chanceField = chanceField or "chance"
    local total = 0
    for _, item in ipairs(items) do
        total = total + (item[chanceField] or 0)
    end

    local roll = math.random() * total
    local cumulative = 0
    for _, item in ipairs(items) do
        cumulative = cumulative + (item[chanceField] or 0)
        if roll <= cumulative then
            return item
        end
    end

    return items[#items]
end

-- Deep clone de tabela
function Utils.DeepClone(t)
    if type(t) ~= "table" then return t end
    local copy = {}
    for k, v in pairs(t) do
        copy[k] = Utils.DeepClone(v)
    end
    return copy
end

return Utils
