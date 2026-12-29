--!strict
-- O que as habilidades mostram através das paredes.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local Tags = require(ReplicatedStorage.Shared.Tags)

-- Kind: Creature, Item ou Objective; dá a cor da marca.
export type Mark = { Position: Vector3, Kind: string, Label: string }

local Reveals = {}

-- Os itens soltos no mapa até esta distância; com itemId, só os desse tipo.
function Reveals.findItems(origin: Vector3, range: number, itemId: string?): { Mark }
	local marks: { Mark } = {}
	for _, target in CollectionService:GetTagged(Tags.Interactable) do
		local id = target:GetAttribute("ItemId") :: string?
		if id and ItemConfig[id] and (not itemId or id == itemId) and target:IsA("Model") and target:IsDescendantOf(workspace) then
			local position = target:GetPivot().Position
			if (position - origin).Magnitude <= range then
				table.insert(marks, { Position = position, Kind = "Item", Label = ItemConfig[id].Name })
			end
		end
	end
	return marks
end

return Reveals
