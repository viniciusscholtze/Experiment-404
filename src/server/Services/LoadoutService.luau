--!strict
--[[
	O equipamento escolhido na loja, na missão: entrega ao começar e devolve ao estoque os consumíveis que
	quem embarcou trouxe de volta.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ExtractionService = require(ServerScriptService.Services.ExtractionService)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local Network = require(ServerScriptService.Core.Network)
local ProfileService = require(ServerScriptService.Services.ProfileService)
local ShopConfig = require(ReplicatedStorage.Configurations.ShopConfig)
local ShopRules = require(ServerScriptService.Rules.ShopRules)

local LoadoutService = {}

-- Consumíveis que cada um tirou do próprio estoque nesta missão, por UserId.
local taken: { [number]: { string } } = {}

function LoadoutService.reset()
	taken = {}
end

-- Entrega o que o agente escolheu. Só sai do estoque o que coube no inventário.
function LoadoutService.give(player: Player)
	local profile = ProfileService.get(player)
	if not profile then
		return
	end
	local supplies: { string } = {}
	for _, itemId in ShopRules.getAvailable(profile) do
		if InventoryService.give(player, itemId) and ShopConfig.Products[itemId].Kind == "Supply" then
			table.insert(supplies, itemId)
		end
	end
	if #supplies == 0 then
		return
	end
	taken[player.UserId] = supplies
	ProfileService.change(player, function(own)
		for _, itemId in supplies do
			ShopRules.takeSupply(own, itemId)
		end
		return nil
	end)
end

local function returnUnused(player: Player)
	local supplies = taken[player.UserId]
	taken[player.UserId] = nil
	local returned: { string } = {}
	for _, itemId in supplies or {} do
		if InventoryService.take(player, itemId) then
			table.insert(returned, itemId)
		end
	end
	if #returned > 0 then
		ProfileService.change(player, function(own)
			for _, itemId in returned do
				ShopRules.returnSupply(own, itemId)
			end
			return nil
		end)
		Network.send(player, "Notify", "SuppliesReturned")
	end
end

function LoadoutService.Init()
	ExtractionService.Boarding:connect(returnUnused)
	Players.PlayerRemoving:Connect(function(player)
		taken[player.UserId] = nil
	end)
end

return LoadoutService
