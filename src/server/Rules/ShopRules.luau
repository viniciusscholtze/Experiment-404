--!strict
--[[
	Compras e o que o agente leva para a missão. Trabalha sobre o progresso (ProfileRules.Profile).

	As funções que podem recusar retornam o motivo, que é também uma chave de Texts.Notifications, e então
	não mudaram nada.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local InventoryConfig = require(ReplicatedStorage.Configurations.InventoryConfig)
local InventoryRules = require(ServerScriptService.Rules.InventoryRules)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local Progression = require(ReplicatedStorage.Modules.Progression)
local ShopConfig = require(ReplicatedStorage.Configurations.ShopConfig)

-- A parte do progresso que a loja usa.
export type Belongings = {
	XP: number,
	Credits: number,
	ResearchData: number,
	-- Desbloqueios permanentes: equipamentos, melhorias e uniformes.
	UnlockedEquipment: { string },
	-- Unidades de cada consumível em estoque.
	Inventory: { [string]: number },
	-- Itens escolhidos para a missão. Um consumível repetido leva duas unidades.
	Loadout: { string },
	Suit: string,
}

local ShopRules = {}

local function count(list: { string }, id: string): number
	local total = 0
	for _, entry in list do
		total += if entry == id then 1 else 0
	end
	return total
end

-- O que é de graça é de todos.
function ShopRules.isOwned(own: Belongings, productId: string): boolean
	local product = ShopConfig.Products[productId]
	if not product or product.Kind == "Supply" then
		return false
	end
	return (product.Credits == 0 and product.ResearchData == 0) or table.find(own.UnlockedEquipment, productId) ~= nil
end

function ShopRules.buy(own: Belongings, productId: string): string?
	local product = ShopConfig.Products[productId]
	if not product then
		return "ProductUnknown"
	end
	local stock = own.Inventory[productId] or 0
	if ShopRules.isOwned(own, productId) then
		return "AlreadyOwned"
	elseif product.Kind == "Supply" and stock >= ShopConfig.MaxStock then
		return "StockFull"
	elseif Progression.getLevel(own.XP) < product.AgentLevel then
		return "AgentLevelTooLow"
	elseif own.Credits < product.Credits then
		return "NotEnoughCredits"
	elseif own.ResearchData < product.ResearchData then
		return "NotEnoughData"
	end
	own.Credits -= product.Credits
	own.ResearchData -= product.ResearchData
	if product.Kind == "Supply" then
		own.Inventory[productId] = stock + 1
	else
		table.insert(own.UnlockedEquipment, productId)
	end
	return nil
end

-- Cabe tudo isto nos espaços do agente?
local function fits(loadout: { string }): boolean
	local slots = InventoryRules.new(InventoryConfig.Slots)
	for _, itemId in loadout do
		local item = ItemConfig[itemId]
		if not InventoryRules.add(slots, InventoryConfig.Slots, itemId, item.Category, item.Size) then
			return false
		end
	end
	return true
end

-- Põe um item na mochila. Um equipamento toma o lugar do que ocupa o mesmo espaço; um consumível, não.
function ShopRules.equip(own: Belongings, itemId: string): string?
	local product, item = ShopConfig.Products[itemId], ItemConfig[itemId]
	if not product or not item or (product.Kind ~= "Equipment" and product.Kind ~= "Supply") then
		return "ProductUnknown"
	end
	local loadout = table.clone(own.Loadout)
	if product.Kind == "Supply" then
		if (own.Inventory[itemId] or 0) <= count(loadout, itemId) then
			return "OutOfStock"
		end
	elseif not ShopRules.isOwned(own, itemId) then
		return "NotOwned"
	else
		for index = #loadout, 1, -1 do
			if ItemConfig[loadout[index]].Category == item.Category then
				table.remove(loadout, index)
			end
		end
	end
	table.insert(loadout, itemId)
	if not fits(loadout) then
		return "LoadoutFull"
	end
	own.Loadout = loadout
	return nil
end

-- Tira um item da mochila. Tirar o que não está nela não faz nada.
function ShopRules.unequip(own: Belongings, itemId: string)
	local index = table.find(own.Loadout, itemId)
	if index then
		table.remove(own.Loadout, index)
	end
end

function ShopRules.wear(own: Belongings, suitId: string): string?
	local product = ShopConfig.Products[suitId]
	if not product or product.Kind ~= "Suit" then
		return "ProductUnknown"
	elseif not ShopRules.isOwned(own, suitId) then
		return "NotOwned"
	end
	own.Suit = suitId
	return nil
end

-- Uma unidade saiu do estoque para a missão. Retorna false se não havia.
function ShopRules.takeSupply(own: Belongings, itemId: string): boolean
	local stock = own.Inventory[itemId] or 0
	if stock <= 0 then
		return false
	end
	own.Inventory[itemId] = if stock > 1 then stock - 1 else nil
	return true
end

-- Uma unidade levada voltou sem uso.
function ShopRules.returnSupply(own: Belongings, itemId: string)
	own.Inventory[itemId] = math.min((own.Inventory[itemId] or 0) + 1, ShopConfig.MaxStock)
end

-- O que da mochila dá para levar agora, na ordem. O que acabou no estoque continua escolhido, à espera de
-- mais.
function ShopRules.getAvailable(own: Belongings): { string }
	local available: { string } = {}
	for _, itemId in own.Loadout do
		local isSupply = ShopConfig.Products[itemId].Kind == "Supply"
		if not isSupply or (own.Inventory[itemId] or 0) > count(available, itemId) then
			table.insert(available, itemId)
		end
	end
	return available
end

-- As melhorias compradas, na ordem do catálogo.
function ShopRules.getUpgrades(own: Belongings): { string }
	local upgrades: { string } = {}
	for _, productId in ShopConfig.Order do
		if ShopConfig.Products[productId].Kind == "Upgrade" and ShopRules.isOwned(own, productId) then
			table.insert(upgrades, productId)
		end
	end
	return upgrades
end

-- Lê do que foi salvo a parte da loja. O que não existe mais ou está estragado fica de fora.
function ShopRules.sanitize(own: Belongings, raw: any)
	if type(raw.UnlockedEquipment) == "table" then
		for _, id in raw.UnlockedEquipment :: { any } do
			local product = if type(id) == "string" then ShopConfig.Products[id] else nil
			if product and product.Kind ~= "Supply" and not ShopRules.isOwned(own, id) then
				table.insert(own.UnlockedEquipment, id)
			end
		end
	end
	if type(raw.Inventory) == "table" then
		for id, product in ShopConfig.Products do
			local stock = raw.Inventory[id]
			-- Escrito assim para que NaN também fique de fora.
			if product.Kind == "Supply" and type(stock) == "number" and stock >= 1 then
				own.Inventory[id] = math.min(math.floor(stock), ShopConfig.MaxStock)
			end
		end
	end
	if type(raw.Loadout) == "table" then
		local loadout: { string } = {}
		for _, id in raw.Loadout :: { any } do
			local product = if type(id) == "string" then ShopConfig.Products[id] else nil
			local isUsable = product ~= nil
				and (product.Kind == "Supply" or (product.Kind == "Equipment" and ShopRules.isOwned(own, id)))
			if isUsable then
				table.insert(loadout, id)
				if not fits(loadout) then
					table.remove(loadout)
				end
			end
		end
		own.Loadout = loadout
	end
	if type(raw.Suit) == "string" then
		ShopRules.wear(own, raw.Suit)
	end
end

return ShopRules
