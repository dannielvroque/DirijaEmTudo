--[[
    BuildController.lua (StarterPlayerScripts)
    Controla a interação do jogador com a garagem:
    - Selecionar peça da hotbar
    - Preview (ghost) no grid
    - Colocar/remover/rotacionar peças
    - Input cross-platform (mouse, touch, gamepad)

    NÃO faz validação — manda pro servidor via Remotes.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Módulos
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local PartFactory = require(Shared:WaitForChild("PartFactory"))
local PartsConfig = require(ReplicatedStorage:WaitForChild("Config"):WaitForChild("PartsConfig"))

local BuildController = {}

-- Estado
local player = Players.LocalPlayer
local mouse = player:GetMouse()
local camera = workspace.CurrentCamera

local isBuilding = false
local selectedPart = nil      -- {id, category}
local ghostModel = nil        -- Model de preview
local currentRotation = Vector3.new(0, 0, 0)
local gridSize = PartFactory.GRID_SIZE

-- Offset da garagem (deve bater com GarageManager.CONFIG.buildPadOffset)
local buildPadOffset = Vector3.new(0, 5, 0)

-- ==================== GRID HELPERS ====================

-- Snap posição ao grid
local function snapToGrid(position)
    return Vector3.new(
        math.round(position.X / gridSize) * gridSize,
        math.round(position.Y / gridSize) * gridSize,
        math.round(position.Z / gridSize) * gridSize
    )
end

-- Converter posição do mundo para posição do grid
local function worldToGrid(worldPos)
    local localPos = worldPos - buildPadOffset
    return Vector3.new(
        math.round(localPos.X / gridSize),
        math.round(localPos.Y / gridSize),
        math.round(localPos.Z / gridSize)
    )
end

-- Obter posição do mouse no grid (raycast)
local function getMouseGridPosition()
    local ray = camera:ScreenPointToRay(mouse.X, mouse.Y)

    -- Raycast para achar onde o mouse aponta
    local raycastParams = RaycastParams.new()
    raycastParams.FilterType = Enum.RaycastFilterType.Exclude

    -- Excluir o ghost do raycast
    local filterList = {}
    if ghostModel then
        table.insert(filterList, ghostModel)
    end
    raycastParams.FilterDescendantsInstances = filterList

    local result = workspace:Raycast(ray.Origin, ray.Direction * 100, raycastParams)

    if result then
        -- Snap ao grid
        local snapped = snapToGrid(result.Position + result.Normal * (gridSize / 2))
        return snapped, worldToGrid(snapped)
    end

    return nil, nil
end

-- ==================== GHOST PREVIEW ====================

-- Criar ghost da peça selecionada
local function createGhost()
    destroyGhost()

    if not selectedPart then return end

    local config = nil
    local categoryTable = PartsConfig[selectedPart.category]
    if categoryTable then
        config = categoryTable[selectedPart.id]
    end

    if not config then return end

    ghostModel = PartFactory.CreateGhost(selectedPart.id, selectedPart.category, config)
    if ghostModel then
        ghostModel.Parent = workspace
    end
end

-- Destruir ghost
function destroyGhost()
    if ghostModel then
        ghostModel:Destroy()
        ghostModel = nil
    end
end

-- Atualizar posição do ghost
local function updateGhost()
    if not ghostModel or not ghostModel.PrimaryPart then return end

    local worldPos, _ = getMouseGridPosition()
    if worldPos then
        ghostModel:PivotTo(
            CFrame.new(worldPos) * CFrame.Angles(
                math.rad(currentRotation.X),
                math.rad(currentRotation.Y),
                math.rad(currentRotation.Z)
            )
        )

        -- Cor verde = válido (simplificado — servidor faz validação real)
        for _, part in ipairs(ghostModel:GetDescendants()) do
            if part:IsA("BasePart") then
                part.Color = Color3.fromRGB(100, 200, 100)
            end
        end
    end
end

-- ==================== AÇÕES ====================

-- Selecionar peça (chamado pela UI)
function BuildController.SelectPart(partId, category)
    selectedPart = { id = partId, category = category }
    currentRotation = Vector3.new(0, 0, 0)
    createGhost()
end

-- Desselecionar peça
function BuildController.DeselectPart()
    selectedPart = nil
    destroyGhost()
end

-- Colocar peça
function BuildController.PlacePart()
    if not selectedPart then return end

    local worldPos, gridPos = getMouseGridPosition()
    if not gridPos then return end

    -- Mandar pro servidor validar e colocar
    Remotes.PlacePart:FireServer(
        selectedPart.id,
        selectedPart.category,
        gridPos,
        currentRotation
    )

    -- Feedback visual (servidor vai confirmar/negar)
    -- Não desselecionar — permite colocar várias da mesma peça
end

-- Remover peça (clicar em peça existente)
function BuildController.RemovePartAt(partModel)
    if not partModel then return end

    -- Encontrar o índice da peça pelo nome/posição
    -- O servidor gerencia por index, o cliente manda a referência
    local index = partModel:GetAttribute("SlotIndex")
    if index then
        Remotes.RemovePart:FireServer(index)
    end
end

-- Rotacionar peça
function BuildController.RotatePart(axis)
    if axis == "Y" then
        currentRotation = Vector3.new(
            currentRotation.X,
            (currentRotation.Y + 90) % 360,
            currentRotation.Z
        )
    elseif axis == "X" then
        currentRotation = Vector3.new(
            (currentRotation.X + 90) % 360,
            currentRotation.Y,
            currentRotation.Z
        )
    end

    -- Atualizar ghost
    if ghostModel and ghostModel.PrimaryPart then
        updateGhost()
    end
end

-- Limpar veículo
function BuildController.ClearVehicle()
    Remotes.ClearVehicle:FireServer()
    BuildController.DeselectPart()
end

-- ==================== INPUT ====================

-- Entrar no modo construção
function BuildController.EnterBuildMode()
    isBuilding = true
    -- Conectar update do ghost
    BuildController._ghostConnection = RunService.RenderStepped:Connect(function()
        if isBuilding and selectedPart then
            updateGhost()
        end
    end)
end

-- Sair do modo construção
function BuildController.ExitBuildMode()
    isBuilding = false
    BuildController.DeselectPart()

    if BuildController._ghostConnection then
        BuildController._ghostConnection:Disconnect()
        BuildController._ghostConnection = nil
    end
end

-- Input handler (PC + Mobile + Gamepad)
local function onInputBegan(input, gameProcessed)
    if gameProcessed then return end
    if not isBuilding then return end

    -- PC: Click esquerdo = colocar, Click direito = remover
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        BuildController.PlacePart()
    end

    -- PC: R = rotacionar Y, T = rotacionar X
    if input.UserInputType == Enum.UserInputType.Keyboard then
        if input.KeyCode == Enum.KeyCode.R then
            BuildController.RotatePart("Y")
        elseif input.KeyCode == Enum.KeyCode.T then
            BuildController.RotatePart("X")
        elseif input.KeyCode == Enum.KeyCode.X then
            BuildController.DeselectPart()
        elseif input.KeyCode == Enum.KeyCode.C then
            BuildController.ClearVehicle()
        end
    end

    -- Mobile: Touch = colocar (via botão na UI, não direto)
    if input.UserInputType == Enum.UserInputType.Touch then
        -- Touch é gerenciado pela GarageUI para evitar conflitos
    end

    -- Gamepad: A = colocar, B = cancelar, RB = rotacionar
    if input.UserInputType == Enum.UserInputType.Gamepad1 then
        if input.KeyCode == Enum.KeyCode.ButtonA then
            BuildController.PlacePart()
        elseif input.KeyCode == Enum.KeyCode.ButtonB then
            BuildController.DeselectPart()
        elseif input.KeyCode == Enum.KeyCode.ButtonR1 then
            BuildController.RotatePart("Y")
        elseif input.KeyCode == Enum.KeyCode.ButtonX then
            BuildController.ClearVehicle()
        end
    end
end

UserInputService.InputBegan:Connect(onInputBegan)

-- ==================== SERVER RESPONSES ====================

-- Ouvir erros do servidor
Remotes.NotifyError.OnClientEvent:Connect(function(errorType, message)
    -- Flash vermelho no ghost
    if ghostModel then
        for _, part in ipairs(ghostModel:GetDescendants()) do
            if part:IsA("BasePart") then
                part.Color = Color3.fromRGB(255, 80, 80)
            end
        end
        task.delay(0.3, function()
            if ghostModel then
                for _, part in ipairs(ghostModel:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.Color = Color3.fromRGB(100, 200, 100)
                    end
                end
            end
        end)
    end

    warn("[Build] " .. errorType .. ": " .. message)
end)

-- Ouvir atualização do veículo
Remotes.VehicleUpdated.OnClientEvent:Connect(function(vehicleData)
    -- A GarageUI escuta isso também para atualizar stats
    -- Aqui só logamos
    if vehicleData.isValid then
        print("[Build] Veículo válido! Pronto para correr.")
    else
        print("[Build] Veículo incompleto: " .. table.concat(vehicleData.errors, ", "))
    end
end)

return BuildController
