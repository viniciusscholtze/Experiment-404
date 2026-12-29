-- Etapa 09 com dois jogadores: socorro, eliminação, espectador, saída no meio e fim da missão.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CharacterService = require(ServerScriptService.Services.CharacterService)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local LifeConfig = require(ReplicatedStorage.Configurations.LifeConfig)
local LifeService = require(ServerScriptService.Services.LifeService)
local MissionService = require(ServerScriptService.Services.MissionService)
local MultiHarness = require(ServerScriptService.Services.MultiHarness)
local ObjectiveService = require(ServerScriptService.Services.ObjectiveService)
local Texts = require(ReplicatedStorage.Configurations.Texts)

local test, waitUntil, ask, place = MultiHarness.test, MultiHarness.waitUntil, MultiHarness.ask, MultiHarness.place
local state = ReplicatedStorage.SessionState
local KIT = LifeConfig.ReviveItem

local LifeTest = {}

local function empty(player)
	for itemId in ItemConfig do
		while InventoryService.take(player, itemId) do
		end
	end
end

local function getState(player)
	return LifeService.getState(player)
end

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

-- Missão nova, com todos de pé, juntos no corredor e sem itens.
local function restart(players)
	MissionService.abortLocally()
	task.wait(1)
	waitForMission(players)
	task.wait(1)
	for index, player in players do
		empty(player)
		place(player, 48, 88 + index * 4, 48, 30)
	end
	task.wait(1)
end

local function getExit()
	for _, module in workspace.ActiveMission:GetChildren() do
		if string.find(module.Name, "Extraction") then
			return module:GetPivot().Position
		end
	end
	error("sem extração")
end

local function run(everyone)
	local first, second = everyone[1], everyone[2]

	test("em grupo, ninguém ganha o kit de quem parte sozinho", function()
		-- A primeira partida começou com um só conectado; nesta, já estão os dois.
		MissionService.abortLocally()
		task.wait(1)
		waitForMission(everyone)
		task.wait(1)
		assert(InventoryService.find(first, "Flashlight"), "sem lanterna")
		assert(first:GetAttribute("AgentNumber") ~= second:GetAttribute("AgentNumber"), "dois agentes com o mesmo número")
		assert(not InventoryService.find(first, KIT) and not InventoryService.find(second, KIT), "kit sobrando")
	end)

	test("os dois veem quem foi derrubado: tela, lista, marcador e pedido de ajuda", function()
		restart(everyone)
		InventoryService.give(second, "ContainmentPistol")
		CharacterService.damage(second, 1000)
		assert(getState(second) == "Downed", getState(second))
		expectAll(everyone, "life", { Name = second.Name, State = "Downed" }, "não vê o colega derrubado")
		expectAll({ second }, "gui", { Name = "Downed", Enabled = true }, "sem a tela de derrubado")
		expectAll({ first }, "gui", { Name = "Downed", Enabled = false }, "tela de derrubado em quem está de pé")
		expectAll({ first }, "marker", true, "sem marcador")
		expectAll(everyone, "lying", { Name = second.Name, IsLying = true }, "o corpo não está deitado")
		expectAll(everyone, "lying", { Name = first.Name, IsLying = false }, "quem está de pé aparece deitado")
		expectAll({ first }, "teamText", Texts.Life.Downed, "a lista não mostra")
		ask({ second }, "send", "CallForHelp")
		expectAll({ first }, "message", "pedindo ajuda", "o pedido não chegou")
		-- Derrubado, não atira.
		local charge = InventoryService.getCharge(second, 1)
		ask({ second }, "fire")
		task.wait(0.5)
		assert(InventoryService.getCharge(second, 1) == charge, "atirou derrubado")
	end)

	test("socorro: sem kit é recusado; com kit leva o tempo todo, gasta um e conta para quem ajudou", function()
		restart(everyone)
		CharacterService.damage(second, 1000)
		ask({ first }, "revive", second.Name)
		task.wait(0.5)
		assert(getState(second) == "Downed", "reviveu sem kit")
		InventoryService.give(first, KIT)
		local startedAt = os.clock()
		-- Durante o socorro, os clientes sabem quem ajuda e quem é ajudado, para mostrar as posturas.
		local wereSeen = false
		task.spawn(function()
			wereSeen = waitUntil(function()
				return first:GetAttribute("IsHelping") == true and second:GetAttribute("IsBeingHelped") == true
			end, 5)
		end)
		ask({ first }, "revive", second.Name)
		assert(waitUntil(function()
			return getState(second) == "Alive"
		end, 3), "não reviveu")
		assert(os.clock() - startedAt > 4, "rápido demais")
		assert(wereSeen, "o socorro não foi anunciado")
		assert(waitUntil(function()
			return not first:GetAttribute("IsHelping") and not second:GetAttribute("IsBeingHelped")
		end, 3), "o socorro continua anunciado")
		assert(not InventoryService.find(first, KIT), "o kit não foi gasto")
		assert(second.Character.Humanoid.Health == LifeConfig.ReviveHealth, "vida errada")
		-- Logo depois de se levantar, nada o fere; em seguida, sim.
		assert(not CharacterService.damage(second, 10), "ferido sem proteção")
		task.wait(LifeConfig.ProtectionSeconds + 0.1)
		assert(CharacterService.damage(second, 10), "protegido para sempre")
		assert(LifeService.getRevives(first) == 1 and LifeService.getRevives(second) == 0, "contagem de socorros")
		expectAll(everyone, "life", { Name = second.Name, State = "Alive" }, "não vê o colega de pé")
		expectAll({ first }, "marker", false, "o marcador ficou")
		expectAll(everyone, "lying", { Name = second.Name, IsLying = false }, "continua deitado")
	end)

	test("socorro: vale o kit do derrubado, que não pode usá-lo com um colega de pé", function()
		restart(everyone)
		InventoryService.give(second, KIT)
		CharacterService.damage(second, 1000)
		ask({ second }, "useItem", InventoryService.find(second, KIT))
		task.wait(0.5)
		assert(getState(second) == "Downed" and InventoryService.find(second, KIT), "usou o próprio kit")
		ask({ first }, "revive", second.Name)
		assert(waitUntil(function()
			return getState(second) == "Alive"
		end, 3), "não reviveu")
		assert(not InventoryService.find(second, KIT), "o kit não foi gasto")
	end)

	test("sem socorro, é eliminado, larga tudo, não renasce e acompanha o colega", function()
		restart(everyone)
		InventoryService.give(second, "BioSample")
		CharacterService.damage(second, 1000)
		task.wait(1)
		assert(second:GetAttribute("BleedLeft") < LifeConfig.BleedSeconds[1], "o tempo não corre")
		local before = #workspace.DynamicObjects:GetChildren()
		-- O mesmo fim do tempo esgotado, sem esperar um minuto.
		CharacterService.kill(second)
		assert(waitUntil(function()
			return getState(second) == "Eliminated"
		end, 3), "não foi eliminado")
		assert(waitUntil(function()
			return #workspace.DynamicObjects:GetChildren() == before + 1
		end, 3), "a amostra sumiu")
		task.wait(7)
		assert(second.Character == nil, "renasceu ou deixou o corpo")
		assert(state:GetAttribute("MissionPhase") == "InProgress", "a missão acabou com um de pé")
		expectAll({ second }, "gui", { Name = "Spectator", Enabled = true }, "sem a tela de espectador")
		expectAll({ second }, "watching", first.Name, "a câmera não acompanha o colega")
		expectAll({ first }, "teamText", Texts.Life.Eliminated, "a lista não mostra")
		assert(second.ReplicationFocus == first.Character.PrimaryPart, "o mapa não acompanha o espectador")
		-- Um espectador não muda nada na missão.
		ask({ second }, "send", "CallForHelp")
		assert(not CharacterService.heal(second, 10) and not InventoryService.give(second, KIT), "ainda interfere")
	end)

	test("a retirada parte sem o eliminado, e os resultados dizem o que houve com cada um", function()
		-- Continua do teste anterior, com o segundo eliminado.
		assert(getState(second) == "Eliminated", "o teste anterior falhou")
		for _, objective in table.clone(ObjectiveService.getStates()) do
			for _ = 1, objective.Goal do
				ObjectiveService.advance(objective.Id)
			end
		end
		local exit = getExit()
		local panel
		for _, descendant in workspace.ActiveMission:GetDescendants() do
			panel = if descendant:GetAttribute("Kind") == "ExtractionPanel" and descendant:IsA("Model") then descendant else panel
		end
		local anchor = panel.PromptAnchor.Position
		local stand = anchor + ((exit - anchor) * Vector3.new(1, 0, 1)).Unit * 4
		place(first, stand.X, stand.Z, anchor.X, anchor.Z)
		task.wait(1)
		ask({ first }, "focus", "ExtractionPanel")
		ask({ first }, "trigger", 0)
		assert(waitUntil(function()
			return state:GetAttribute("MissionPhase") == "Results"
		end, 20), `não partiu: {state:GetAttribute("MissionPhase")}`)
		expectAll(everyone, "resultsText", `{second.DisplayName}  –  {Texts.Mission.Outcomes.Eliminated}`, "sem o eliminado")
		expectAll(everyone, "resultsText", `{first.DisplayName}  –  {Texts.Mission.Outcomes.Extracted}`, "sem o retirado")
		waitForMission(everyone)
		task.wait(2)
		assert(getState(second) == "Alive", "continua eliminado na missão seguinte")
		expectAll(everyone, "gui", { Name = "Spectator", Enabled = false }, "espectador preso")
		expectAll(everyone, "isFirstPerson", nil, "não voltou à primeira pessoa")
	end)

	test("os dois derrubados e sem kit: a missão fracassa", function()
		restart(everyone)
		CharacterService.damage(first, 1000)
		CharacterService.damage(second, 1000)
		assert(waitUntil(function()
			return state:GetAttribute("MissionPhase") == "Results"
		end, LifeConfig.TeamLostSeconds + 3), "a missão continuou")
		expectAll(everyone, "resultsText", Texts.Mission.FailedTitle, "a tela não diz que fracassou")
		waitForMission(everyone)
	end)

	test("quem sai no meio não prende a missão, e o derrubado que fica sem ninguém a encerra", function()
		restart(everyone)
		InventoryService.give(second, "BioSample")
		CharacterService.damage(first, 1000)
		local before = #workspace.DynamicObjects:GetChildren()
		second:Kick("fim do teste")
		assert(waitUntil(function()
			return #Players:GetPlayers() == 1 and #workspace.DynamicObjects:GetChildren() == before + 1
		end, 10), "a amostra de quem saiu sumiu")
		assert(waitUntil(function()
			return state:GetAttribute("MissionPhase") == "Results"
		end, LifeConfig.TeamLostSeconds + 4), "a missão ficou presa")
		waitForMission({ first })
		assert(getState(first) == "Alive", "não recomeçou de pé")
	end)
end

function LifeTest.Start()
	MultiHarness.run(run)
end

return LifeTest
