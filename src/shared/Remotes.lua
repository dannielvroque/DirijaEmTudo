--[[
    Remotes.lua (ReplicatedStorage/Shared)
    Define todos os RemoteEvents e RemoteFunctions do jogo.

    CONVENÇÃO:
    - RemoteEvent = ações que não precisam de resposta (fire-and-forget)
    - RemoteFunction = ações que precisam de retorno (request-response)

    USO:
    - Servidor: local Remotes = require(ReplicatedStorage.Shared.Remotes)
    - Cliente:  local Remotes = require(ReplicatedStorage.Shared.Remotes)

    SEGURANÇA: O servidor SEMPRE valida. O cliente NUNCA é confiável.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

-- Pasta onde os remotes ficam
local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
if not remotesFolder then
    remotesFolder = Instance.new("Folder")
    remotesFolder.Name = "Remotes"
    remotesFolder.Parent = ReplicatedStorage
end

-- Helper: criar ou buscar RemoteEvent
local function getOrCreateEvent(name)
    local remote = remotesFolder:FindFirstChild(name)
    if not remote then
        remote = Instance.new("RemoteEvent")
        remote.Name = name
        remote.Parent = remotesFolder
    end
    return remote
end

-- Helper: criar ou buscar RemoteFunction
local function getOrCreateFunction(name)
    local remote = remotesFolder:FindFirstChild(name)
    if not remote then
        remote = Instance.new("RemoteFunction")
        remote.Name = name
        remote.Parent = remotesFolder
    end
    return remote
end

-- ==================== GARAGEM ====================

-- Cliente → Servidor: jogador quer colocar uma peça
-- Args: partId (string), category (string), gridPosition (Vector3), rotation (Vector3)
Remotes.PlacePart = getOrCreateEvent("PlacePart")

-- Cliente → Servidor: jogador quer remover uma peça
-- Args: slotIndex (number)
Remotes.RemovePart = getOrCreateEvent("RemovePart")

-- Cliente → Servidor: jogador quer limpar todas as peças
Remotes.ClearVehicle = getOrCreateEvent("ClearVehicle")

-- Cliente → Servidor: jogador quer salvar o veículo atual
-- Args: slotName (string)
Remotes.SaveVehicle = getOrCreateEvent("SaveVehicle")

-- Cliente → Servidor: jogador quer carregar um veículo salvo
-- Args: slotIndex (number)
Remotes.LoadVehicle = getOrCreateEvent("LoadVehicle")

-- Servidor → Cliente: atualiza o veículo visualmente
-- Args: vehicleData (table com peças e posições)
Remotes.VehicleUpdated = getOrCreateEvent("VehicleUpdated")

-- Servidor → Cliente: notifica erro (peça inválida, sem moedas, etc)
-- Args: errorType (string), message (string)
Remotes.NotifyError = getOrCreateEvent("NotifyError")

-- ==================== CORRIDA ====================

-- Cliente → Servidor: jogador quer iniciar uma corrida
-- Args: biomeId (string)
Remotes.StartRun = getOrCreateEvent("StartRun")

-- Servidor → Cliente: corrida iniciou, envia dados do bioma
-- Args: biomeData (table)
Remotes.RunStarted = getOrCreateEvent("RunStarted")

-- Cliente → Servidor: jogador morreu / ficou sem combustível
-- Args: finalDistance (number)
Remotes.EndRun = getOrCreateEvent("EndRun")

-- Servidor → Cliente: resultado da corrida
-- Args: results (table com coins, record, unlocks)
Remotes.RunResults = getOrCreateEvent("RunResults")

-- ==================== LOJA ====================

-- Cliente → Servidor: jogador quer comprar uma peça
-- Args: partId (string), category (string)
Remotes.BuyPart = getOrCreateEvent("BuyPart")

-- Servidor → Cliente: compra confirmada
-- Args: partId (string), newBalance (number)
Remotes.PurchaseConfirmed = getOrCreateEvent("PurchaseConfirmed")

-- ==================== DADOS ====================

-- Cliente → Servidor: pedir dados atualizados do jogador
-- Returns: playerData (table)
Remotes.GetPlayerData = getOrCreateFunction("GetPlayerData")

-- Servidor → Cliente: dados do jogador mudaram (moedas, peças, etc)
-- Args: dataKey (string), newValue (any)
Remotes.DataUpdated = getOrCreateEvent("DataUpdated")

-- ==================== DAILY / MISSÕES ====================

-- Cliente → Servidor: coletar recompensa diária
Remotes.ClaimDailyReward = getOrCreateEvent("ClaimDailyReward")

-- Servidor → Cliente: recompensa coletada
-- Args: reward (table), newStreak (number)
Remotes.DailyRewardClaimed = getOrCreateEvent("DailyRewardClaimed")

return Remotes
