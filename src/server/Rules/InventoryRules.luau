--!strict
--[[
	Espaços do inventário. Cada espaço aceita uma categoria, e um item maior ocupa espaços
	vizinhos da mesma categoria.

	Em cada posição: "" (vazio), o id do item ou "+" (continuação do item anterior).
]]
local InventoryRules = {}

export type Inventory = { string }

local EMPTY, CONTINUATION = "", "+"

function InventoryRules.new(slots: { string }): Inventory
	return table.create(#slots, EMPTY)
end

local function fits(inventory: Inventory, slots: { string }, first: number, category: string, size: number): boolean
	for index = first, first + size - 1 do
		if slots[index] ~= category or inventory[index] ~= EMPTY then
			return false
		end
	end
	return true
end

-- Guarda o item no primeiro lugar em que couber. Retorna a posição, ou nil se não houver espaço.
function InventoryRules.add(
	inventory: Inventory,
	slots: { string },
	itemId: string,
	category: string,
	size: number
): number?
	for first = 1, #slots do
		if fits(inventory, slots, first, category, size) then
			inventory[first] = itemId
			for index = first + 1, first + size - 1 do
				inventory[index] = CONTINUATION
			end
			return first
		end
	end
	return nil
end

-- O item que começa nesta posição, se houver.
function InventoryRules.get(inventory: Inventory, index: number): string?
	local itemId = inventory[index]
	return if itemId == nil or itemId == EMPTY or itemId == CONTINUATION then nil else itemId
end

-- Retira o item que começa nesta posição e o retorna.
function InventoryRules.remove(inventory: Inventory, index: number): string?
	local itemId = InventoryRules.get(inventory, index)
	if itemId then
		inventory[index] = EMPTY
		local following = index + 1
		while inventory[following] == CONTINUATION do
			inventory[following] = EMPTY
			following += 1
		end
	end
	return itemId
end

return InventoryRules
