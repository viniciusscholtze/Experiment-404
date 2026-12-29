--!strict
-- Engenheiro: recarrega baterias. O tempo menor nos equipamentos, enquanto dura, sai de ClassStats.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AbilityTypes = require(ServerScriptService.Abilities.AbilityTypes)
local CharacterService = require(ServerScriptService.Services.CharacterService)
local ClassConfig = require(ReplicatedStorage.Configurations.ClassConfig)
local EquipmentService = require(ServerScriptService.Services.EquipmentService)

local use: AbilityTypes.Use = function(player, ability, level)
	local origin = CharacterService.getPosition(player) :: Vector3
	local amount = (ability.Amount :: ClassConfig.Values)[level]
	local range = (ability.Range :: ClassConfig.Values)[level]
	EquipmentService.recharge(player, amount)
	local helped = 0
	for _, other in Players:GetPlayers() do
		local position = if other ~= player then CharacterService.getPosition(other) else nil
		if range > 0 and position and (position - origin).Magnitude <= range and EquipmentService.recharge(other, amount) then
			helped += 1
		end
	end
	return { Helped = helped }
end

return use
