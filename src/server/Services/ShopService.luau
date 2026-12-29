--!strict
-- A loja, só na base: comprar, escolher o que levar para a missão e o uniforme. Quem confere preço, nível,
-- estoque e espaço é ShopRules; o cliente só diz o que quer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local InteractionService = require(ServerScriptService.Services.InteractionService)
local Network = require(ServerScriptService.Core.Network)
local ProfileRules = require(ServerScriptService.Rules.ProfileRules)
local ProfileService = require(ServerScriptService.Services.ProfileService)
local SessionService = require(ServerScriptService.Services.SessionService)
local ShopRules = require(ServerScriptService.Rules.ShopRules)
local Texts = require(ReplicatedStorage.Configurations.Texts)

local ShopService = {}

local function onRequest(name: string, action: (profile: ProfileRules.Profile, id: string, value: any) -> string?)
	Network.onEvent(name, function(player, id, value)
		if SessionService.getRole() ~= "Lobby" then
			return
		end
		local refusal = ProfileService.change(player, function(profile)
			return action(profile, id, value)
		end)
		if refusal then
			Network.send(player, "Notify", refusal)
		end
	end)
end

function ShopService.Init()
	onRequest("BuyProduct", ShopRules.buy)
	onRequest("WearSuit", ShopRules.wear)
	onRequest("SetLoadoutItem", function(profile, itemId, isTaken: boolean)
		if isTaken then
			return ShopRules.equip(profile, itemId)
		end
		ShopRules.unequip(profile, itemId)
		return nil
	end)
	InteractionService.registerHandler("ShopTerminal", {
		getActionText = function()
			return Texts.Actions.ChooseMission
		end,
		getObjectText = function()
			return Texts.Objects.ShopTerminal
		end,
		interact = function(player)
			Network.send(player, "OpenShop")
		end,
	})
end

return ShopService
