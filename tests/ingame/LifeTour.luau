-- Percurso visual da Etapa 09, com dois jogadores: para em cada situação para ser fotografada.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CharacterService = require(ServerScriptService.Services.CharacterService)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local MultiHarness = require(ServerScriptService.Services.MultiHarness)
local PowerService = require(ServerScriptService.Services.PowerService)

local VIEW_SECONDS = 28

local LifeTour = {}

local function view(name)
	-- Vai para o log ao vivo do Studio.
	print(`[TESTE] vista: {name}`)
	task.wait(VIEW_SECONDS)
end

local function run(everyone)
	local first, second = everyone[1], everyone[2]
	assert(MultiHarness.waitUntil(function()
		return ReplicatedStorage.SessionState:GetAttribute("MissionPhase") == "InProgress"
	end, 60))
	PowerService.setPowered(true)
	MultiHarness.place(first, 48, 60, 48, 50)
	MultiHarness.place(second, 48, 51, 48, 30)
	task.wait(1)
	InventoryService.give(first, "RevivalKit")
	CharacterService.damage(first, 45)
	CharacterService.damage(second, 1000)
	MultiHarness.ask({ first }, "look", Vector3.new(48, 1, 51))
	MultiHarness.ask({ second }, "send", "CallForHelp")
	view("derrubado")
	CharacterService.kill(second)
	task.wait(8)
	view("espectador")
end

function LifeTour.Start()
	MultiHarness.run(run)
end

return LifeTour
