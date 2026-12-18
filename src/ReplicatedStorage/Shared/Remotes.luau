--[[
    Remotes.luau (ReplicatedStorage/Shared)
    Define todos os RemoteEvents e RemoteFunctions do jogo.

    CONVENÇÃO:
    - RemoteEvent = ações que não precisam de resposta (fire-and-forget)
    - RemoteFunction = ações que precisam de retorno (request-response)

    O servidor cria a pasta e os remotes. O cliente espera o servidor criá-los.

    SEGURANÇA: O servidor SEMPRE valida. O cliente NUNCA é confiável.
]]

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

local IS_SERVER = RunService:IsServer()

local function getFolder()
    if IS_SERVER then
        local folder = ReplicatedStorage:FindFirstChild("Remotes")
        if not folder then
            folder = Instance.new("Folder")
            folder.Name = "Remotes"
            folder.Parent = ReplicatedStorage
        end
        return folder
    end
    return ReplicatedStorage:WaitForChild("Remotes")
end

local remotesFolder = getFolder()

local function getOrCreate(name, className)
    local remote = remotesFolder:FindFirstChild(name)
    if remote then
        return remote
    end
    if not IS_SERVER then
        return remotesFolder:WaitForChild(name)
    end
    remote = Instance.new(className)
    remote.Name = name
    remote.Parent = remotesFolder
    return remote
end

local function getOrCreateEvent(name)
    return getOrCreate(name, "RemoteEvent")
end

local function getOrCreateFunction(name)
    return getOrCreate(name, "RemoteFunction")
end

-- ==================== LOJA DO JIPE (antes: garagem) ====================

-- Cliente → Servidor: melhorar o veículo equipado
-- Args: upgradeId (string: "motor", "pneus", "suspensao", "tanque")
Remotes.UpgradeVehicle = getOrCreateEvent("UpgradeVehicle")

-- Cliente → Servidor: comprar um veículo
-- Args: vehicleId (string)
Remotes.BuyVehicle = getOrCreateEvent("BuyVehicle")

-- Cliente → Servidor: equipar um veículo que já possui
-- Args: vehicleId (string)
Remotes.EquipVehicle = getOrCreateEvent("EquipVehicle")

-- Cliente → Servidor: pintar o veículo (compra a cor se ainda não tiver)
-- Args: colorId (string)
Remotes.SetVehicleColor = getOrCreateEvent("SetVehicleColor")

-- Servidor → Cliente: veículo atual
-- Args: state (table: vehicleId, levels, stats, stage, stageName, colorId, ownedColors, ownedVehicles)
Remotes.VehicleUpdated = getOrCreateEvent("VehicleUpdated")

-- Servidor → Cliente: erro de uma ação
-- Args: errorType (string), message (string)
Remotes.NotifyError = getOrCreateEvent("NotifyError")

-- ==================== CORRIDA ====================

-- Cliente → Servidor: iniciar corrida (a pista atravessa os biomas em ordem)
Remotes.StartRun = getOrCreateEvent("StartRun")

-- Servidor → Cliente: corrida iniciou
-- Args: info (table: maxFuel, biome, nextCheckpoint...)
Remotes.RunStarted = getOrCreateEvent("RunStarted")

-- Cliente → Servidor: desistir da corrida
Remotes.EndRun = getOrCreateEvent("EndRun")

-- Cliente → Servidor: acionar o turbo (o servidor checa recarga)
Remotes.UseTurbo = getOrCreateEvent("UseTurbo")

-- Cliente → Servidor: usar o guincho (desatola/desvira; o servidor checa usos e se está preso)
Remotes.UseWinch = getOrCreateEvent("UseWinch")

-- Cliente → Servidor: pedais e direção do celular (ver MobileDrive), só quando mudam. Confiável de
-- propósito: um pacote perdido no 4G deixaria o jipe sem acelerar
-- Args: throttle (number -1..1), steer (number -1..1); sem argumentos = voltou ao teclado/controle
Remotes.DriveInput = getOrCreateEvent("DriveInput")

-- Servidor → Cliente: progresso da corrida (HUD)
-- Args: progress (table: distance, speed, fuel, maxFuel, biome, earned, nextCheckpoint)
Remotes.RunProgress = getOrCreateEvent("RunProgress")

-- (As moedas da estrada saíram em 2026-12-18: o dinheiro vem dos bichos, da distância e dos checkpoints)

-- Servidor → Cliente: checkpoint alcançado
-- Args: index (number), bonus (number)
Remotes.CheckpointReached = getOrCreateEvent("CheckpointReached")

-- Servidor → Cliente: resultado da corrida
-- Args: results (table: distance, coins, breakdown, newRecord, record, reason, unlocked)
Remotes.RunResults = getOrCreateEvent("RunResults")

-- Servidor → Cliente: pegou um galão (o servidor conferiu a distância; o cliente some com ele)
-- Args: canId (number), added (number: segundos de combustível), fuel (number), maxFuel (number)
Remotes.FuelCanCollected = getOrCreateEvent("FuelCanCollected")

-- Servidor → Cliente: manobra paga (o servidor detectou pela física replicada e creditou)
-- Args: info (table: tricks = { {kind, text, amount} }, total, combo, multiplier, window)
--       ou info.comboEnded = true quando o combo acaba
Remotes.StuntEvent = getOrCreateEvent("StuntEvent")

-- ==================== BICHOS (captura a pé) ====================

-- (Descer do jipe é no cliente: o boneco é dele; o servidor passa a ver o banco vazio. Pelo servidor,
-- tirar a solda e mover o boneco no mesmo instante dava um tranco no jipe.)

-- Cliente → Servidor: voltar ao jipe (senta pelo sitDriver, de qualquer ponto da coleira)
Remotes.ReturnToVehicle = getOrCreateEvent("ReturnToVehicle")

-- Cliente → Servidor: lançar uma bolha
-- Args: direction (Vector3, unitária), targetId (number ou nil: bicho da mira assistida, só dica),
--       shotId (number: o servidor só devolve no "shot", para o cliente casar com a bolha que lançou)
-- O servidor usa a posição dele do personagem, confere intervalo, alcance, linha de visão e acerto
Remotes.ShootBubble = getOrCreateEvent("ShootBubble")

-- Servidor → Cliente: bichos deste jogador (só ele vê os dele)
-- Args: kind ("spawn" | "move" | "remove" | "shot" | "capture" | "clear"), data (table)
Remotes.AnimalUpdate = getOrCreateEvent("AnimalUpdate")

-- ==================== DADOS ====================

-- Cliente → Servidor: pedir dados do jogador
-- Returns: playerData (table) ou nil se ainda não carregou
Remotes.GetPlayerData = getOrCreateFunction("GetPlayerData")

-- Servidor → Cliente: dados do jogador mudaram
-- Args: dataKey (string), newValue (any)
Remotes.DataUpdated = getOrCreateEvent("DataUpdated")

-- ==================== BASE ====================
-- (Base, jipe estacionado, placa e bichos expostos vão pelos atributos de Workspace.Bases.Base_N,
-- escritos só pelo servidor; ver BaseManager e BaseView.)

-- Cliente → Servidor: coletar a renda do tempo fora (o valor é do servidor; só credita uma vez)
Remotes.ClaimOfflineIncome = getOrCreateEvent("ClaimOfflineIncome")

-- ==================== DAILY ====================

-- Cliente → Servidor: coletar recompensa diária
Remotes.ClaimDailyReward = getOrCreateEvent("ClaimDailyReward")

-- Servidor → Cliente: recompensa coletada
-- Args: reward (table), newStreak (number)
Remotes.DailyRewardClaimed = getOrCreateEvent("DailyRewardClaimed")

return Remotes
