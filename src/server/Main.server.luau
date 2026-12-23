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
	{ Name = "AmbienceService", Module = require(Services.AmbienceService) },
	{ Name = "CharacterService", Module = require(Services.CharacterService) },
	{ Name = "HazardService", Module = require(Services.HazardService) },
	{ Name = "InteractionService", Module = require(Services.InteractionService) },
	{ Name = "ButtonService", Module = require(Services.ButtonService) },
	{ Name = "DoorService", Module = require(Services.DoorService) },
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
	{ Name = "MissionTeleport", Module = require(Services.MissionTeleport) },
	{ Name = "PartyService", Module = require(Services.PartyService) },
	-- Por último: começa a partida ou abre a base.
	{ Name = "MissionService", Module = require(Services.MissionService) },
})

SessionService.markReady()
Log.new("Main").info(`{GameConfig.Name} {GameConfig.Version}: servidor {SessionService.getRole()} pronto`)
