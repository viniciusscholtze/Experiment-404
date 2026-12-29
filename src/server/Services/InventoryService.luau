--!strict
--[[
	Itens que cada jogador carrega na missão, a carga de cada um e qual está na mão. O cliente pede
	para segurar, usar ou largar um espaço; o servidor confere o que há nele. Tudo é publicado em
	atributos do Player: Inventory, Charges e HeldItem.

	Quem morre ou sai larga tudo onde estava, para que nenhum item de missão se perca.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CharacterService = require(ServerScriptService.Services.CharacterService)
local ClassStats = require(ReplicatedStorage.Modules.ClassStats)
local InventoryConfig = require(ReplicatedStorage.Configurations.InventoryConfig)
local InventoryRules = require(ServerScriptService.Rules.InventoryRules)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local ItemSpawner = require(ServerScriptService.Services.ItemSpawner)
local NoiseService = require(ServerScriptService.Services.NoiseService)
local Network = require(ServerScriptService.Core.Network)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Signal = require(ReplicatedStorage.Modules.Signal)

-- Aplica o efeito de um item. Retorna a chave do aviso se ele não teria utilidade agora.
export type EffectHandler = (player: Player, effect: ItemConfig.Effect, index: number) -> string?

local InventoryService = {
	-- Mudou o que o jogador carrega ou o que ele tem na mão. (player: Player)
	Changed = Signal.new(),
}

-- Só existe para quem já guardou algum item com o personagem atual. Charges segue as mesmas
-- posições de Items; 0 onde não há carga.
type Carried = { Items: InventoryRules.Inventory, Charges: { number } }
local carried: { [Player]: Carried } = {}
-- O espaço na mão. O cliente também começa pelo primeiro.
local selected: { [Player]: number } = {}
local effects: { [string]: EffectHandler } = {}
-- Quem não pode segurar nada: derrubado, só larga itens, liga a lanterna ou usa o próprio kit.
local busyHands: { [Player]: boolean } = {}
local BUSY_EFFECTS = { Light = true, Revive = true }

local function publishCharges(player: Player)
	local own = carried[player]
	local encoded: string? = nil
	if own then
		local parts = {}
		for index, charge in own.Charges do
			-- Para cima: uma bateria só aparece vazia quando está mesmo.
			parts[index] = tostring(math.ceil(charge))
		end
		encoded = table.concat(parts, ",")
	end
	player:SetAttribute(SessionAttributes.Charges, encoded)
end

local function publish(player: Player)
	local own = carried[player]
	-- As cargas primeiro: quem reage aos itens já as encontra certas.
	publishCharges(player)
	player:SetAttribute(SessionAttributes.Inventory, if own then table.concat(own.Items, ",") else nil)
	local _, itemId = InventoryService.getSelected(player)
	player:SetAttribute(SessionAttributes.HeldItem, itemId)
	InventoryService.Changed:fire(player)
end

-- Tira o que está neste espaço. Retorna o item e a carga que ele tinha.
local function removeAt(own: Carried, index: number): (string?, number)
	local itemId = InventoryRules.remove(own.Items, index)
	local charge = own.Charges[index] or 0
	if itemId then
		own.Charges[index] = 0
	end
	return itemId, charge
end

local function use(player: Player, index: number)
	local own = carried[player]
	local itemId = own and InventoryRules.get(own.Items, index)
	local effect = itemId and ItemConfig[itemId].Effect
	if not own or not effect or not CharacterService.getPosition(player) then
		return
	elseif busyHands[player] and not BUSY_EFFECTS[effect.Kind] then
		return
	end
	local refusal = effects[effect.Kind](player, effect, index)
	if refusal then
		Network.send(player, "Notify", refusal)
		return
	end
	if not effect.IsReusable then
		removeAt(own, index)
		publish(player)
	end
end

local function drop(player: Player, index: number)
	local own, root = carried[player], CharacterService.getCFrame(player)
	if not own or not root then
		return
	end
	local itemId, charge = removeAt(own, index)
	if itemId then
		publish(player)
		ItemSpawner.drop(itemId, root.Position, root.LookVector, charge)
		NoiseService.emit(root.Position, "ItemDrop")
	end
end

local function dropAll(player: Player, where: CFrame)
	local own = carried[player]
	if not own then
		return
	end
	carried[player] = nil
	publish(player)
	for index = 1, #own.Items do
		local itemId = InventoryRules.get(own.Items, index)
		if itemId then
			-- Em leque, para os itens não ficarem um dentro do outro.
			local angle = index / #own.Items * 2 * math.pi
			ItemSpawner.drop(
				itemId,
				where.Position,
				Vector3.new(math.sin(angle), 0, math.cos(angle)),
				own.Charges[index]
			)
		end
	end
end

function InventoryService.registerEffect(kind: string, handler: EffectHandler)
	assert(not effects[kind], `o efeito {kind} já tem um tratador`)
	effects[kind] = handler
end

-- Guarda um item, com a carga dada ou a de um novo. Retorna false se não houver espaço.
function InventoryService.give(player: Player, itemId: string, charge: number?): boolean
	local item = ItemConfig[itemId]
	assert(item, `item desconhecido: {itemId}`)
	if not CharacterService.getPosition(player) then
		return false
	end
	local own = carried[player]
		or {
			Items = InventoryRules.new(InventoryConfig.Slots),
			Charges = table.create(#InventoryConfig.Slots, 0),
		}
	local index = InventoryRules.add(own.Items, InventoryConfig.Slots, itemId, item.Category, item.Size)
	if not index then
		return false
	end
	own.Charges[index] = charge or item.Charges or 0
	carried[player] = own
	publish(player)
	return true
end

-- Em que espaço está o primeiro item deste tipo.
function InventoryService.find(player: Player, itemId: string): number?
	local own = carried[player]
	return if own then table.find(own.Items, itemId) else nil
end

-- Tira um item deste tipo de quem o carrega. Retorna false se não houver.
function InventoryService.take(player: Player, itemId: string): boolean
	local own, index = carried[player], InventoryService.find(player, itemId)
	if not own or not index then
		return false
	end
	removeAt(own, index)
	publish(player)
	return true
end

-- O espaço na mão e o item que há nele, se houver.
function InventoryService.getSelected(player: Player): (number, string?)
	local own, index = carried[player], selected[player] or 1
	return index, if own and not busyHands[player] then InventoryRules.get(own.Items, index) else nil
end

-- De mãos ocupadas, o jogador continua carregando tudo, mas não segura nada.
function InventoryService.setHandsBusy(player: Player, isBusy: boolean)
	if (busyHands[player] == true) ~= isBusy then
		busyHands[player] = if isBusy then true else nil
		publish(player)
	end
end

function InventoryService.getCharge(player: Player, index: number): number
	local own = carried[player]
	return if own then own.Charges[index] or 0 else 0
end

function InventoryService.setCharge(player: Player, index: number, charge: number)
	local own = carried[player]
	if own and InventoryRules.get(own.Items, index) then
		own.Charges[index] = charge
		publishCharges(player)
	end
end

function InventoryService.Init()
	InventoryService.registerEffect("Heal", function(player, effect)
		if CharacterService.isHealthFull(player) then
			return "HealthFull"
		end
		CharacterService.heal(player, (effect.Amount or 0) * ClassStats.get(player, "HealPower"))
		return nil
	end)
	InventoryService.registerEffect("Treat", function(player, effect)
		if CharacterService.getContamination(player) <= 0 then
			return "NotContaminated"
		end
		CharacterService.addContamination(player, -(effect.Amount or 0))
		return nil
	end)
	Network.onEvent("UseItem", use)
	Network.onEvent("DropItem", drop)
	Network.onEvent("SelectSlot", function(player, index)
		if (selected[player] or 1) ~= index then
			selected[player] = index
			publish(player)
		end
	end)
	CharacterService.CharacterLost:connect(dropAll)
	Players.PlayerRemoving:Connect(function(player)
		selected[player] = nil
		busyHands[player] = nil
	end)
end

return InventoryService
