--[[
    BaseManager.luau (ServerScriptService)
    Bases dos jogadores (dono, 2026-12-18): 5 bases em fila viradas para o funil que leva à largada.
    Os lotes (chão, cercadinho, placa, vaga) são montados pelo WorldBuilder; aqui fica quem ocupa cada um.

    - Cada jogador recebe uma base livre ao entrar e a perde ao sair (a base volta a ficar neutra)
    - Jipe do dono estacionado na vaga, virado para o funil, com a evolução e a pintura (CarFactory).
      Some enquanto o dono está na estrada (o jipe da corrida sai da vaga) e volta no fim da viagem.
    - Placa grande com o nome e a renda total $/s
    - Bichos expostos: só os BasesConfig.MaxShownAnimals de maior renda (o resto conta só na renda).
      Vão como dados no atributo "Display" do lote; quem desenha e anima é o cliente (BaseView).
    - Exibição passiva (regra 5): ninguém mexe na base de outro; os carros não colidem com nada dos
      outros jogadores.

    Atributos do lote (Workspace.Bases.Base_N): OwnerId, OwnerName, Income ($/s com o passe 2x),
    Display (JSON: { a = bicho, v = variante, s = tamanho, n = quantidade, i = renda $/s }).
]]

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Config")
local BasesConfig = require(Config:WaitForChild("BasesConfig"))
local AnimalsConfig = require(Config:WaitForChild("AnimalsConfig"))
local CustomizationConfig = require(Config:WaitForChild("CustomizationConfig"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarFactory = require(Shared:WaitForChild("CarFactory"))
local Utils = require(Shared:WaitForChild("Utils"))

local DataManager = require(ServerScriptService:WaitForChild("DataManager"))
local GarageManager = require(ServerScriptService:WaitForChild("GarageManager"))
local AnimalManager = require(ServerScriptService:WaitForChild("AnimalManager"))

local BaseManager = {}

local CAR_GROUP = "Cars" -- mesmo grupo dos carros da corrida (não colide com os personagens)
-- Ordem de entrega das bases: do meio para as pontas (quem chega primeiro fica de frente para a rua)
local ASSIGN_ORDER = { 3, 2, 4, 1, 5 }

local plots = {}          -- index -> Model do lote
local owners = {}         -- index -> { player = Player?, fake = table?, userId, name }
local baseOf = {}         -- userId -> index
local onTheRoad = {}      -- userId -> true enquanto o jipe dele está na estrada

-- ==================== AJUDANTES ====================

local function plotOf(player)
    local index = baseOf[player.UserId]
    return index and plots[index], index
end

local function setPlotColor(plot, color)
    for _, child in ipairs(plot:FindFirstChild("Trim"):GetChildren()) do
        child.Color = color
    end
    for _, rail in ipairs(plot:FindFirstChild("PenFence"):GetChildren()) do
        if rail.Name == "FenceRail" then rail.Color = color end
    end
    local board = plot:FindFirstChild("SignBoard")
    if board then board.Color = color end
end

local function writeSign(plot, name, income)
    local gui = plot:FindFirstChild("SignBoard") and plot.SignBoard:FindFirstChild("SignGui")
    if not gui then return end
    gui.OwnerName.Text = name ~= "" and string.upper(name) or "BASE LIVRE"
    gui.Income.Text = name ~= "" and Utils.FormatIncome(income) or ""
end

-- Bichos expostos e renda total de um álbum (os de maior renda primeiro)
local function displayOf(album, multiplier)
    local list = {}
    for animalId, entry in pairs(album or {}) do
        if AnimalsConfig.Animals[animalId] then
            local items = entry.items
            if not items then
                items = {}
                for variantId, count in pairs(entry.variants or {}) do
                    items[AnimalsConfig.ItemKey(variantId, "normal")] = count
                end
            end
            for key, count in pairs(items) do
                if count > 0 then
                    local variantId, sizeId = AnimalsConfig.SplitKey(key)
                    local income = AnimalsConfig.IncomeOf(animalId, variantId, sizeId)
                        * (1 + AnimalsConfig.Income.duplicateFactor * (count - 1)) * multiplier
                    table.insert(list, { a = animalId, v = variantId, s = sizeId, n = count, i = income })
                end
            end
        end
    end
    table.sort(list, function(x, y)
        if x.i ~= y.i then return x.i > y.i end
        return x.a < y.a -- mesma renda: ordem fixa (não troca de lugar à toa)
    end)
    local shown = {}
    for i = 1, math.min(#list, BasesConfig.MaxShownAnimals) do
        shown[i] = list[i]
    end
    return shown, AnimalsConfig.TotalIncome(album) * multiplier
end

-- ==================== JIPE ESTACIONADO ====================

local function removeJeep(plot)
    local old = plot:FindFirstChild("Jeep")
    if old then old:Destroy() end
end

-- Monta o jipe parado na vaga (ancorado). state = { vehicleId, levels, colorId }
local function placeJeep(plot, state, ownerId)
    removeJeep(plot)
    if not state then return end
    local paint = CustomizationConfig.GetColor(state.colorId)
    local ok, car, info = pcall(CarFactory.Build, state.vehicleId, state.levels, { color = paint and paint.color })
    if not ok then
        warn("[BaseManager] Falha ao montar o jipe da base: " .. tostring(car))
        return
    end
    car.Name = "Jeep"
    for _, descendant in ipairs(car:GetDescendants()) do
        if descendant:IsA("BasePart") then
            descendant.Anchored = true
            descendant.CollisionGroup = CAR_GROUP
            descendant.CanTouch = false
            -- Miudezas sem sombra (parado, a sombra delas não aparece e custa no celular)
            if math.max(descendant.Size.X, descendant.Size.Y, descendant.Size.Z) < BasesConfig.JeepDetailSize then
                descendant.CastShadow = false
            end
        elseif descendant:IsA("Fire") or descendant:IsA("ParticleEmitter") then
            descendant.Enabled = false -- parado: sem chama nem fumaça
        end
    end
    local parking = plot:GetAttribute("ParkingCFrame")
    car:PivotTo(parking * CFrame.new(0, info.groundOffset, 0))
    car:SetAttribute("OwnerId", ownerId)
    car:SetAttribute("Stage", info.stage)
    car.Parent = plot
end

-- ==================== ATUALIZAÇÕES ====================

local function refreshPlot(index)
    local plot, owner = plots[index], owners[index]
    if not owner then
        plot:SetAttribute("OwnerId", 0)
        plot:SetAttribute("OwnerName", "")
        plot:SetAttribute("Income", 0)
        plot:SetAttribute("Display", "[]")
        writeSign(plot, "", 0)
        setPlotColor(plot, BasesConfig.NeutralColor)
        removeJeep(plot)
        return
    end
    local album, multiplier
    if owner.fake then
        album, multiplier = owner.fake.animals, 1
    else
        local data = DataManager.GetData(owner.player)
        album, multiplier = data and data.animals or {}, DataManager.MoneyMultiplier(owner.player)
    end
    local shown, income = displayOf(album, multiplier)
    plot:SetAttribute("OwnerId", owner.userId)
    plot:SetAttribute("OwnerName", owner.name)
    plot:SetAttribute("Income", income)
    plot:SetAttribute("Display", HttpService:JSONEncode(shown))
    writeSign(plot, owner.name, income)
    setPlotColor(plot, BasesConfig.Colors[index] or BasesConfig.NeutralColor)
end

-- Renda e bichos expostos de um jogador (captura nova, passe 2x)
function BaseManager.RefreshAnimals(player)
    local _, index = plotOf(player)
    if index then refreshPlot(index) end
end

-- Jipe do jogador na vaga (depois de upgrade/pintura, ou no fim da viagem)
function BaseManager.RefreshJeep(player)
    local plot = plotOf(player)
    if not plot then return end
    if onTheRoad[player.UserId] then
        removeJeep(plot)
        return
    end
    placeJeep(plot, GarageManager.GetVehicleState(player), player.UserId)
end

-- O jipe saiu para a estrada (some da vaga) ou voltou (aparece de novo)
function BaseManager.SetOnTheRoad(player, value)
    onTheRoad[player.UserId] = value or nil
    BaseManager.RefreshJeep(player)
end

-- ==================== OCUPAÇÃO ====================

-- Dá uma base livre ao jogador. Devolve o índice (ou nil se o servidor estiver cheio)
function BaseManager.Assign(player)
    if baseOf[player.UserId] then return baseOf[player.UserId] end
    for _, index in ipairs(ASSIGN_ORDER) do
        if plots[index] and not owners[index] then
            owners[index] = { player = player, userId = player.UserId, name = player.DisplayName }
            baseOf[player.UserId] = index
            player:SetAttribute("BaseIndex", index)
            refreshPlot(index)
            BaseManager.RefreshJeep(player)
            return index
        end
    end
    -- Mais gente que bases (só acontece se o tamanho do servidor não for 5): fica sem base
    warn("[BaseManager] Sem base livre para " .. player.Name)
    return nil
end

-- Jogador saiu: a base volta a ficar vazia e neutra
function BaseManager.Release(player)
    local index = baseOf[player.UserId]
    baseOf[player.UserId] = nil
    onTheRoad[player.UserId] = nil
    if index then
        owners[index] = nil
        refreshPlot(index)
    end
end

-- Onde o jogador nasce/volta: ao lado do jipe dele (ou no funil, se ficou sem base)
function BaseManager.SpawnCFrame(player)
    local plot = plotOf(player)
    if plot then
        return plot:GetAttribute("SpawnCFrame")
    end
    local spawn = Workspace.Bases:FindFirstChild("FunnelSpawn")
    return spawn and (spawn.CFrame + Vector3.new(0, 3.5, 0)) or CFrame.new(0, 10, 380)
end

-- Vaga do jipe (topo do chão da vaga, virado para o funil), ou nil se o jogador não tem base
function BaseManager.ParkingCFrame(player)
    local plot = plotOf(player)
    return plot and plot:GetAttribute("ParkingCFrame") or nil
end

function BaseManager.GetIndex(player)
    return baseOf[player.UserId]
end

-- ==================== TESTE (só no Studio) ====================
-- Jogador falso numa base livre, para medir o desempenho com o servidor cheio sem 5 contas.
-- fake = { name, animals (álbum no formato do DataManager), vehicle = { vehicleId, levels, colorId } }
function BaseManager.SetFake(index, fake)
    if not plots[index] then return false end
    local current = owners[index]
    if current and not current.fake then return false end -- base de jogador de verdade: não mexe
    if fake then
        owners[index] = { fake = fake, userId = -index, name = fake.name or ("Teste " .. index) }
        refreshPlot(index)
        placeJeep(plots[index], fake.vehicle, -index)
    else
        owners[index] = nil
        refreshPlot(index)
    end
    return true
end

function BaseManager.Init()
    local root = Workspace:WaitForChild("Bases")
    for index = 1, BasesConfig.Count do
        local plot = root:WaitForChild("Base_" .. index)
        plots[index] = plot
        refreshPlot(index)
    end
    -- Compras na Loja e capturas atualizam o que aparece na base
    GarageManager.OnStateChanged(function(player)
        BaseManager.RefreshJeep(player)
    end)
    AnimalManager.OnIncomeChanged(function(player)
        BaseManager.RefreshAnimals(player)
    end)
end

return BaseManager
