--!strict
-- Segurança: enquanto dura, o DefenseService recusa os golpes. Aqui fica só o preço, que é andar devagar.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AbilityTypes = require(ServerScriptService.Abilities.AbilityTypes)
local CharacterService = require(ServerScriptService.Services.CharacterService)
local ClassConfig = require(ReplicatedStorage.Configurations.ClassConfig)

local MODIFIER = "DefensiveBlock"

local use: AbilityTypes.Use = function(player, ability, level)
	CharacterService.setModifier(player, "Speed", MODIFIER, ClassConfig.BlockSpeed)
	task.delay(ability.Seconds[level], CharacterService.setModifier, player, "Speed", MODIFIER, nil)
	return {}
end

return use
