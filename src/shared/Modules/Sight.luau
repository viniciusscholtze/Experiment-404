--!strict
-- Linha de visão até um objeto. Só o cenário bloqueia; pessoas e o próprio objeto, não.
local Players = game:GetService("Players")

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
	params.FilterDescendantsInstances = ignored
	return workspace:Raycast(from, to - from, params) == nil
end

return Sight
