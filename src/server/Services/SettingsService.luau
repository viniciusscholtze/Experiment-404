--!strict
-- Guarda as opções de cada jogador junto do progresso. Quem as aplica é o cliente (Core/Settings).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Network = require(ServerScriptService.Core.Network)
local ProfileService = require(ServerScriptService.Services.ProfileService)
local Settings = require(ReplicatedStorage.Modules.Settings)
local SettingsConfig = require(ReplicatedStorage.Configurations.SettingsConfig)

local SettingsService = {}

function SettingsService.Init()
	Network.onEvent("SetSetting", function(player, id, value)
		if not Settings.isValid(id, value) then
			return
		end
		ProfileService.change(player, function(profile)
			profile.Settings[id] = if value == SettingsConfig.ById[id].Default then nil else value
			return nil
		end)
	end)
end

return SettingsService
