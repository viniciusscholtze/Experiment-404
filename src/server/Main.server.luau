--!strict
-- Ponto de entrada do servidor: define a ordem dos serviços e os inicia.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage.Configurations.GameConfig)
local Lifecycle = require(ReplicatedStorage.Modules.Lifecycle)
local Log = require(ReplicatedStorage.Modules.Log)

local Core = ServerScriptService.Core
local Services = ServerScriptService.Services
local SessionService = require(Services.SessionService)

-- Network vem primeiro: os outros registram tratadores nele durante o Init.
Lifecycle.run({
	{ Name = "Network", Module = require(Core.Network) },
	{ Name = "SessionService", Module = SessionService },
	{ Name = "ProfileService", Module = require(Services.ProfileService) },
	{ Name = "AmbienceService", Module = require(Services.AmbienceService) },
	{ Name = "MapIndex", Module = require(Services.MapIndex) },
	{ Name = "CharacterService", Module = require(Services.CharacterService) },
	-- Antes de o SpawnService criar o primeiro personagem.
	{ Name = "UniformService", Module = require(Services.UniformService) },
	{ Name = "HazardService", Module = require(Services.HazardService) },
	{ Name = "InteractionService", Module = require(Services.InteractionService) },
	{ Name = "ButtonService", Module = require(Services.ButtonService) },
	{ Name = "DoorService", Module = require(Services.DoorService) },
	{ Name = "ClassService", Module = require(Services.ClassService) },
	{ Name = "ShopService", Module = require(Services.ShopService) },
	{ Name = "SettingsService", Module = require(Services.SettingsService) },
	{ Name = "InventoryService", Module = require(Services.InventoryService) },
	{ Name = "HeldItemService", Module = require(Services.HeldItemService) },
	{ Name = "PickupService", Module = require(Services.PickupService) },
	{ Name = "LifeService", Module = require(Services.LifeService) },
	{ Name = "SpawnService", Module = require(Services.SpawnService) },
	{ Name = "ExperimentService", Module = require(Services.ExperimentService) },
	{ Name = "EquipmentService", Module = require(Services.EquipmentService) },
	{ Name = "CombatService", Module = require(Services.CombatService) },
	{ Name = "ObjectiveService", Module = require(Services.ObjectiveService) },
	{ Name = "ConsoleService", Module = require(Services.ConsoleService) },
	{ Name = "ExtractionService", Module = require(Services.ExtractionService) },
	{ Name = "LoadoutService", Module = require(Services.LoadoutService) },
	{ Name = "PingService", Module = require(Services.PingService) },
	{ Name = "EventService", Module = require(Services.EventService) },
	{ Name = "AbilityService", Module = require(Services.AbilityService) },
	{ Name = "EconomyService", Module = require(Services.EconomyService) },
	{ Name = "StudioCommands", Module = require(Services.StudioCommands) },
	{ Name = "MissionTeleport", Module = require(Services.MissionTeleport) },
	{ Name = "PartyService", Module = require(Services.PartyService) },
	-- Por último: começa a partida ou abre a base.
	{ Name = "MissionService", Module = require(Services.MissionService) },
})

SessionService.markReady()
Log.new("Main").info(`{GameConfig.Name} {GameConfig.Version}: servidor {SessionService.getRole()} pronto`)
