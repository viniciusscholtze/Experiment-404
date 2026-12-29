--!strict
-- Médico: cura quem está de pé por perto, inclusive ele, e trata parte da contaminação.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AbilityTypes = require(ServerScriptService.Abilities.AbilityTypes)
local CharacterService = require(ServerScriptService.Services.CharacterService)
local ClassConfig = require(ReplicatedStorage.Configurations.ClassConfig)
local Network = require(ServerScriptService.Core.Network)

local use: AbilityTypes.Use = function(player, ability, level)
	local origin = CharacterService.getPosition(player) :: Vector3
	local range = (ability.Range :: ClassConfig.Values)[level]
	local treated: { Player } = {}
	for _, other in Players:GetPlayers() do
		local position = CharacterService.getPosition(other)
		if
			position
			and (position - origin).Magnitude <= range
			and not CharacterService.isDowned(other)
			and (not CharacterService.isHealthFull(other) or CharacterService.getContamination(other) > 0)
		then
			table.insert(treated, other)
		end
	end
	if #treated == 0 then
		return { Refusal = "NobodyToHeal" }
	end
	local helped = 0
	for _, other in treated do
		CharacterService.heal(other, (ability.Amount :: ClassConfig.Values)[level])
		CharacterService.addContamination(other, -ClassConfig.CareTreatment)
		if other ~= player then
			helped += 1
			Network.send(other, "Notify", "CaredBy", player.DisplayName)
		end
	end
	return { Helped = helped }
end

return use
