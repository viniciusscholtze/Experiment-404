--!strict
-- Ponto de entrada do cliente: espera o servidor, inicia os controladores e avisa que está
-- pronto para receber eventos.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Lifecycle = require(ReplicatedStorage.Modules.Lifecycle)
local Log = require(ReplicatedStorage.Modules.Log)
local Network = require(script.Core.Network)
local Session = require(script.Core.Session)

Session.waitForServer()

local Controllers = script.Controllers

Lifecycle.run({
	-- Os dois primeiros: os outros leem as opções ao se montarem.
	{ Name = "Profile", Module = require(script.Core.Profile) },
	{ Name = "Preferences", Module = require(script.Core.Preferences) },
	{ Name = "MovementController", Module = require(Controllers.MovementController) },
	{ Name = "CameraController", Module = require(Controllers.CameraController) },
	{ Name = "HudController", Module = require(Controllers.HudController) },
	{ Name = "EffectsController", Module = require(Controllers.EffectsController) },
	{ Name = "NotificationController", Module = require(Controllers.NotificationController) },
	{ Name = "InteractionController", Module = require(Controllers.InteractionController) },
	{ Name = "PromptSightController", Module = require(Controllers.PromptSightController) },
	{ Name = "LightController", Module = require(Controllers.LightController) },
	{ Name = "DoorController", Module = require(Controllers.DoorController) },
	{ Name = "CreatureController", Module = require(Controllers.CreatureController) },
	{ Name = "WorldSoundController", Module = require(Controllers.WorldSoundController) },
	{ Name = "CreatureSoundController", Module = require(Controllers.CreatureSoundController) },
	{ Name = "AgentSoundController", Module = require(Controllers.AgentSoundController) },
	{ Name = "SoundscapeController", Module = require(Controllers.SoundscapeController) },
	{ Name = "InventoryController", Module = require(Controllers.InventoryController) },
	{ Name = "ViewmodelController", Module = require(Controllers.ViewmodelController) },
	{ Name = "WeaponController", Module = require(Controllers.WeaponController) },
	{ Name = "FlashlightController", Module = require(Controllers.FlashlightController) },
	{ Name = "DetectorController", Module = require(Controllers.DetectorController) },
	{ Name = "DownedController", Module = require(Controllers.DownedController) },
	{ Name = "AgentPoseController", Module = require(Controllers.AgentPoseController) },
	{ Name = "TeamController", Module = require(Controllers.TeamController) },
	{ Name = "SpectatorController", Module = require(Controllers.SpectatorController) },
	{ Name = "SettingsController", Module = require(Controllers.SettingsController) },
	{ Name = "InfoController", Module = require(Controllers.InfoController) },
	{ Name = "ArchiveController", Module = require(Controllers.ArchiveController) },
	{ Name = "AgentController", Module = require(Controllers.AgentController) },
	{ Name = "ShopController", Module = require(Controllers.ShopController) },
	{ Name = "RevealController", Module = require(Controllers.RevealController) },
	{ Name = "AbilityController", Module = require(Controllers.AbilityController) },
	{ Name = "PartyController", Module = require(Controllers.PartyController) },
	{ Name = "PingController", Module = require(Controllers.PingController) },
	{ Name = "MenuController", Module = require(Controllers.MenuController) },
	{ Name = "ObjectivesController", Module = require(Controllers.ObjectivesController) },
	{ Name = "EventsController", Module = require(Controllers.EventsController) },
	{ Name = "DocumentController", Module = require(Controllers.DocumentController) },
	{ Name = "ConsoleController", Module = require(Controllers.ConsoleController) },
	{ Name = "ResultsController", Module = require(Controllers.ResultsController) },
	{ Name = "LoadingController", Module = require(Controllers.LoadingController) },
	{ Name = "TitleController", Module = require(Controllers.TitleController) },
})

Network.fire("ClientReady")
Log.new("Client").info(`conectado a um servidor {Session.getRole()}`)
