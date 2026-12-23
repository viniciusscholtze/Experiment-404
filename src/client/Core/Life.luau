--!strict
-- Leitura do estado de vida dos jogadores, a partir dos atributos que o servidor publica.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)

local ACTIVE_PHASES = { InProgress = true, Extracting = true, Boarding = true }

local Life = {}

local sessionState = ReplicatedStorage.SessionState

-- A missão está em andamento?
function Life.isPlaying(): boolean
	return ACTIVE_PHASES[(sessionState:GetAttribute(SessionAttributes.MissionPhase) or "") :: string] == true
end

function Life.isDowned(player: Player): boolean
	return player:GetAttribute(SessionAttributes.LifeState) == "Downed"
end

function Life.isEliminated(player: Player): boolean
	return player:GetAttribute(SessionAttributes.LifeState) == "Eliminated"
end

function Life.isExtracted(player: Player): boolean
	return player:GetAttribute(SessionAttributes.IsExtracted) == true
end

function Life.getBleedLeft(player: Player): number
	return (player:GetAttribute(SessionAttributes.BleedLeft) :: number?) or 0
end

function Life.getRoot(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Quem ainda está no mapa, de pé ou derrubado, fora o próprio jogador.
function Life.getActiveTeammates(): { Player }
	local found: { Player } = {}
	for _, player in Players:GetPlayers() do
		if player ~= Players.LocalPlayer and not Life.isEliminated(player) and not Life.isExtracted(player) and Life.getRoot(player) then
			table.insert(found, player)
		end
	end
	-- A mesma ordem em todas as consultas.
	table.sort(found, function(a: Player, b: Player)
		return a.UserId < b.UserId
	end)
	return found
end

return Life
