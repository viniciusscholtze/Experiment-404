--!strict
-- Escolha, desbloqueio e nível das classes, só na base. O que cada classe muda no jogo é lido por
-- ClassStats, a partir dos atributos que o ProfileService publica.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local InteractionService = require(ServerScriptService.Services.InteractionService)
local Network = require(ServerScriptService.Core.Network)
local ProfileRules = require(ServerScriptService.Rules.ProfileRules)
local ProfileService = require(ServerScriptService.Services.ProfileService)
local SessionService = require(ServerScriptService.Services.SessionService)
local Texts = require(ReplicatedStorage.Configurations.Texts)

local ClassService = {}

local function onRequest(name: string, action: (profile: ProfileRules.Profile, classId: string) -> string?)
	Network.onEvent(name, function(player, classId)
		if SessionService.getRole() ~= "Lobby" then
			return
		end
		local refusal = ProfileService.change(player, function(profile)
			return action(profile, classId)
		end)
		if refusal then
			Network.send(player, "Notify", refusal)
		end
	end)
end

function ClassService.Init()
	onRequest("SelectClass", ProfileRules.selectClass)
	onRequest("UpgradeClass", ProfileRules.upgradeClass)
	InteractionService.registerHandler("AgentTerminal", {
		getActionText = function()
			return Texts.Actions.ChooseMission
		end,
		getObjectText = function()
			return Texts.Objects.AgentTerminal
		end,
		interact = function(player)
			Network.send(player, "OpenAgent")
		end,
	})
end

return ClassService
