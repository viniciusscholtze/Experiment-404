--!strict
-- Explorador: mostra os itens e os objetivos pendentes por perto, onde estavam no instante do pulso.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AbilityTypes = require(ServerScriptService.Abilities.AbilityTypes)
local CharacterService = require(ServerScriptService.Services.CharacterService)
local ClassConfig = require(ReplicatedStorage.Configurations.ClassConfig)
local Network = require(ServerScriptService.Core.Network)
local ObjectiveService = require(ServerScriptService.Services.ObjectiveService)
local Reveals = require(ServerScriptService.Abilities.Reveals)
local Texts = require(ReplicatedStorage.Configurations.Texts)

local use: AbilityTypes.Use = function(player, ability, level)
	local origin = CharacterService.getPosition(player) :: Vector3
	local range = (ability.Range :: ClassConfig.Values)[level]
	-- No último nível, os objetivos aparecem a qualquer distância.
	local objectiveRange = if level >= #ClassConfig.Levels then math.huge else range
	local marks = Reveals.findItems(origin, range)
	for _, point in ObjectiveService.getPending() do
		if (point.Position - origin).Magnitude <= objectiveRange then
			table.insert(marks, { Position = point.Position, Kind = "Objective", Label = (Texts.Objects :: any)[point.Kind] })
		end
	end
	if #marks == 0 then
		Network.send(player, "Notify", "PulseEmpty")
	end
	Network.send(player, "Reveal", "TrackingPulse", marks, ability.Seconds[level])
	return {}
end

return use
