--!strict
-- Linha de visão até um objeto. Só o cenário bloqueia; pessoas, criaturas e o próprio objeto, não: uma
-- criatura na passagem não pode impedir ninguém de fechar a porta.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tags = require(ReplicatedStorage.Shared.Tags)

local Sight = {}

function Sight.getCharacters(): { Instance }
	local characters: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(characters, player.Character)
		end
	end
	return characters
end

function Sight.isClear(from: Vector3, to: Vector3, target: Instance): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignored = Sight.getCharacters()
	table.insert(ignored, target)
	for _, creature in CollectionService:GetTagged(Tags.Experiment) do
		table.insert(ignored, creature)
	end
	params.FilterDescendantsInstances = ignored
	return workspace:Raycast(from, to - from, params) == nil
end

return Sight
