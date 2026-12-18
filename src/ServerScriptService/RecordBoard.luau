--[[
    RecordBoard.luau (ServerScriptService)
    Bandeiras de recorde na estrada (2026-12-18, referência "Subida de Colina"): cada jogador do
    servidor tem uma bandeira no ponto exato do seu melhor percurso (data.records.pista e a lateral
    em data.records.pista_x, salvos pelo DataManager).

    O servidor só publica os dados: ReplicatedStorage.RecordFlags tem um Configuration por jogador
    (atributos Distance, Lateral, Name, UserId). Quem desenha é o cliente (RecordFlags), sem colisão e
    sem interação (regra 5 do CLAUDE.md: exibição passiva). Nome = DisplayName (já filtrado pelo Roblox).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataManager = require(ServerScriptService:WaitForChild("DataManager"))

local RecordBoard = {}

RecordBoard.KEY = "pista"

local folder = ReplicatedStorage:FindFirstChild("RecordFlags") or Instance.new("Folder")
folder.Name = "RecordFlags"
folder.Parent = ReplicatedStorage

local function entry(name)
    local item = folder:FindFirstChild(name)
    if not item then
        item = Instance.new("Configuration")
        item.Name = name
        item.Parent = folder
    end
    return item
end

-- Publica (ou atualiza) a bandeira de um jogador com o recorde salvo
function RecordBoard.Publish(player)
    local data = DataManager.GetData(player)
    if not data then return end
    local item = entry(tostring(player.UserId))
    item:SetAttribute("UserId", player.UserId)
    item:SetAttribute("Name", player.DisplayName)
    item:SetAttribute("Distance", math.floor(data.records[RecordBoard.KEY] or 0))
    item:SetAttribute("Lateral", data.records[RecordBoard.KEY .. "_x"] or 0)
end

function RecordBoard.Remove(player)
    local item = folder:FindFirstChild(tostring(player.UserId))
    if item then item:Destroy() end
end

-- Só para teste no Studio (DebugHooks): bandeira de um "jogador" falso
function RecordBoard.SetFake(name, distance, lateral)
    local item = entry("fake_" .. name)
    if not distance then
        item:Destroy()
        return
    end
    item:SetAttribute("UserId", 0)
    item:SetAttribute("Name", name)
    item:SetAttribute("Distance", distance)
    item:SetAttribute("Lateral", lateral or 0)
end

return RecordBoard
