-- Etapa 11 com dois jogadores: o que as classes fazem pelos colegas, e quanto cada um recebe no fim.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CharacterService = require(ServerScriptService.Services.CharacterService)
local ClassConfig = require(ReplicatedStorage.Configurations.ClassConfig)
local DefenseService = require(ServerScriptService.Services.DefenseService)
local EconomyConfig = require(ReplicatedStorage.Configurations.EconomyConfig)
local ExperimentService = require(ServerScriptService.Services.ExperimentService)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local LifeConfig = require(ReplicatedStorage.Configurations.LifeConfig)
local LifeService = require(ServerScriptService.Services.LifeService)
local MissionService = require(ServerScriptService.Services.MissionService)
local MultiHarness = require(ServerScriptService.Services.MultiHarness)
local ObjectiveService = require(ServerScriptService.Services.ObjectiveService)
local ProfileService = require(ServerScriptService.Services.ProfileService)
local StudioCommands = require(ServerScriptService.Services.StudioCommands)
local Texts = require(ReplicatedStorage.Configurations.Texts)

local test, waitUntil, ask, place = MultiHarness.test, MultiHarness.waitUntil, MultiHarness.ask, MultiHarness.place
local state = ReplicatedStorage.SessionState

local ClassTest = {}

local function expectAll(players, order, argument, message)
	for index, isRight in ask(players, order, argument) do
		assert(isRight == "true", `{players[index].Name}: {message} ({isRight})`)
	end
end

local function waitForMission(players)
	assert(waitUntil(function()
		if state:GetAttribute("MissionPhase") ~= "InProgress" then
			return false
		end
		for _, player in players do
			if not CharacterService.getPosition(player) then
				return false
			end
		end
		return true
	end, 60), `a missão não começou: {state:GetAttribute("MissionPhase")}`)
end

-- Os dois de pé, com a vida cheia, sem itens e a esta distância um do outro.
local function prepare(first, second, distance)
	for _, player in { first, second } do
		for itemId in ItemConfig do
			while InventoryService.take(player, itemId) do
			end
		end
		CharacterService.heal(player, 1000)
	end
	place(first, 48, 92, 48, 30)
	place(second, 48, 92 - distance, 48, 30)
	task.wait(0.6)
end

local function health(player)
	return player.Character.Humanoid.Health
end

local function useAbility(player)
	ask({ player }, "send", "UseAbility")
	assert(waitUntil(function()
		return (player:GetAttribute("AbilityReadyAt") or 0) > workspace:GetServerTimeNow()
	end, 4), "a habilidade não foi usada")
end

local function run(everyone)
	local first, second = everyone[1], everyone[2]
	MissionService.abortLocally()
	task.wait(1)
	waitForMission(everyone)
	task.wait(1)

	test("cada um vê a classe do outro", function()
		StudioCommands.setClass(first, "/classe medico 1")
		StudioCommands.setClass(second, "/classe seguranca 2")
		expectAll(everyone, "class", { Name = first.Name, Class = "Medic", Level = 1 }, "não vê o médico")
		expectAll(everyone, "class", { Name = second.Name, Class = "Security", Level = 2 }, "não vê o segurança")
	end)

	test("Médico cura o colega por perto, que é avisado; longe, não", function()
		prepare(first, second, 30)
		CharacterService.damage(second, 60)
		ask({ first }, "send", "UseAbility")
		task.wait(0.6)
		assert(health(second) == 40, `curou de longe: {health(second)}`)
		assert(first:GetAttribute("AbilityReadyAt") == nil, "gastou à toa")
		place(second, 48, 84, 48, 30)
		task.wait(0.5)
		useAbility(first)
		assert(health(second) == 40 + ClassConfig.Classes.Medic.Ability.Amount[1], `vida {health(second)}`)
		expectAll({ second }, "message", "cuidou de você", "sem aviso")
	end)

	test("Médico experiente socorre bem mais rápido, e o colega se levanta com mais vida", function()
		prepare(first, second, 5)
		StudioCommands.setClass(first, "/classe medico 5")
		InventoryService.give(first, LifeConfig.ReviveItem)
		CharacterService.damage(second, 1000)
		assert(LifeService.getState(second) == "Downed", "não caiu")
		task.wait(0.5)
		local startedAt = os.clock()
		ask({ first }, "revive", second.Name)
		assert(waitUntil(function()
			return LifeService.getState(second) == "Alive"
		end, 3), "não reviveu")
		local seconds = os.clock() - startedAt
		assert(seconds > 2.4 and seconds < 4.8, `levou {seconds} s`)
		assert(health(second) == LifeConfig.ReviveHealth * 1.6, `vida {health(second)}`)
	end)

	test("Segurança experiente protege o colega ao lado; iniciante, só a si mesmo", function()
		prepare(first, second, 6)
		-- A proteção de quem acabou de se levantar também recusaria o golpe.
		task.wait(LifeConfig.ProtectionSeconds)
		local from = Vector3.new(48, 3, 80)
		StudioCommands.setClass(first, "/classe seguranca 1")
		StudioCommands.setClass(second, "/classe cientista 1")
		useAbility(first)
		assert(DefenseService.strike(first, 10, from), "não bloqueou para si")
		assert(not DefenseService.strike(second, 10, from), "o iniciante protegeu o colega")
		StudioCommands.setClass(first, "/classe seguranca 5")
		useAbility(first)
		local before = health(second)
		assert(DefenseService.strike(second, 10, from), "não protegeu o colega")
		assert(health(second) == before, "o colega se feriu")
		place(second, 48, 70, 48, 30)
		task.wait(0.3)
		assert(not DefenseService.strike(second, 10, from), "protegeu de longe")
	end)

	test("Engenheiro experiente recarrega a lanterna do colega", function()
		prepare(first, second, 8)
		StudioCommands.setClass(first, "/classe engenheiro 5")
		InventoryService.give(second, "Flashlight", 10)
		useAbility(first)
		local charge = InventoryService.getCharge(second, InventoryService.find(second, "Flashlight"))
		assert(charge >= 10 + ClassConfig.Classes.Engineer.Ability.Amount[5], `carga {charge}`)
	end)

	test("o scanner do Cientista experiente aparece para os dois; o do iniciante, só para ele", function()
		prepare(first, second, 8)
		StudioCommands.setClass(second, "/classe medico 1")
		local agent = ExperimentService.spawn("Observer", Vector3.new(48, 0, 30))
		agent:stun(200, os.clock())
		StudioCommands.setClass(first, "/classe cientista 1")
		useAbility(first)
		expectAll({ first }, "reveals", true, "não viu as próprias marcas")
		expectAll({ second }, "reveals", false, "viu as marcas do iniciante")
		task.wait(ClassConfig.Classes.Scientist.Ability.Seconds[1] + 1)
		StudioCommands.setClass(first, "/classe cientista 5")
		useAbility(first)
		expectAll({ second }, "reveals", true, "não viu as marcas do colega")
		ExperimentService.clear()
	end)

	test("no fim, cada um recebe a sua parte: o retirado, inteira; o eliminado, metade", function()
		-- Partida nova, para o registro de cada um começar do zero.
		MissionService.abortLocally()
		task.wait(1)
		waitForMission(everyone)
		task.wait(1)
		prepare(first, second, 5)
		StudioCommands.setClass(first, "/classe medico 1")
		local creditsBefore = { ProfileService.get(first).Credits, ProfileService.get(second).Credits }
		InventoryService.give(first, LifeConfig.ReviveItem)
		CharacterService.damage(second, 1000)
		task.wait(0.5)
		ask({ first }, "revive", second.Name)
		assert(waitUntil(function()
			return LifeService.getState(second) == "Alive"
		end, 3), "não reviveu")
		CharacterService.kill(second)
		assert(waitUntil(function()
			return LifeService.getState(second) == "Eliminated"
		end, 3), "não foi eliminado")
		local secondary = 0
		for _, objective in table.clone(ObjectiveService.getStates()) do
			secondary += if objective.IsPrimary then 0 else 1
			for _ = 1, objective.Goal do
				ObjectiveService.advance(objective.Id)
			end
		end
		local panel, exit
		for _, descendant in workspace.ActiveMission:GetDescendants() do
			panel = if descendant:GetAttribute("Kind") == "ExtractionPanel" and descendant:IsA("Model") then descendant else panel
			exit = if descendant.Parent == workspace.ActiveMission and string.find(descendant.Name, "Extraction") then descendant else exit
		end
		local anchor = panel.PromptAnchor.Position
		local stand = anchor + ((exit:GetPivot().Position - anchor) * Vector3.new(1, 0, 1)).Unit * 4
		place(first, stand.X, stand.Z, anchor.X, anchor.Z)
		task.wait(1)
		ask({ first }, "focus", "ExtractionPanel")
		ask({ first }, "trigger", 0)
		assert(waitUntil(function()
			return state:GetAttribute("MissionPhase") == "Results"
		end, 20), "não partiu")
		local rewards = EconomyConfig.Rewards
		local team = rewards.PrimaryObjective + rewards.SecondaryObjective * secondary
		-- Metade da equipe foi retirada, e o primeiro socorreu uma vez.
		local expected = { team + rewards.TeamExtraction / 2 + rewards.Revive, team / 2 }
		for index, player in { first, second } do
			local gained = ProfileService.get(player).Credits - creditsBefore[index]
			assert(math.abs(gained - expected[index]) <= 1, `{player.Name} recebeu {gained}, esperado {expected[index]}`)
		end
		expectAll({ first }, "resultsText", Texts.Rewards.Lines.Revive, "sem a linha do socorro")
		expectAll({ second }, "resultsText", Texts.Rewards.Lines.PrimaryObjective, "o eliminado não vê o que recebeu")
		waitForMission(everyone)
	end)
end

function ClassTest.Start()
	MultiHarness.run(run)
end

return ClassTest
