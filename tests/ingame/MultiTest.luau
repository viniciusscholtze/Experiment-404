-- Dois jogadores na base e em uma missão: disputa de itens, portas, grupo, viagem e saída.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CharacterService = require(ServerScriptService.Services.CharacterService)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local ItemSpawner = require(ServerScriptService.Services.ItemSpawner)
local MultiHarness = require(ServerScriptService.Services.MultiHarness)
local ObjectiveService = require(ServerScriptService.Services.ObjectiveService)

local test, waitUntil, ask, place = MultiHarness.test, MultiHarness.waitUntil, MultiHarness.ask, MultiHarness.place
local ROUNDS = 5

local MultiTest = {}

local function triggerTogether(players, targetName)
	ask(players, "focus", targetName)
	ask(players, "trigger", workspace:GetServerTimeNow() + 1)
	task.wait(1)
end

local function countHolders(itemId)
	local count = 0
	for _, player in Players:GetPlayers() do
		local _, found = string.gsub(player:GetAttribute("Inventory") or "", itemId, "")
		count += found
	end
	return count
end

local function clearKits()
	for _, item in workspace.DynamicObjects:GetChildren() do
		if item:GetAttribute("ItemId") == "MedicalKit" then
			item:Destroy()
		end
	end
end

local function run(everyone)
	local first, second = everyone[1], everyone[2]

	test(`todos disputam o mesmo item {ROUNDS} vezes, e só um o recebe`, function()
		for round = 1, ROUNDS do
			clearKits()
			ItemSpawner.spawn("MedicalKit", Vector3.new(0, 0, 40), 0)
			for index, player in everyone do
				local angle = index / #everyone * 2 * math.pi
				place(player, 4 * math.cos(angle), 40 + 4 * math.sin(angle), 0, 40)
			end
			task.wait(1)
			local before = countHolders("MedicalKit")
			local ok, err = pcall(triggerTogether, everyone, "MedicalKit")
			assert(ok, `rodada {round}: {err}`)
			local gained = countHolders("MedicalKit") - before
			assert(gained == 1, `rodada {round}: {gained} jogadores receberam`)
			-- Quem recebeu larga o item, para a próxima rodada começar do zero.
			ask(everyone, "drop", 3)
			task.wait(0.5)
			assert(countHolders("MedicalKit") == 0, "o item não foi largado")
		end
	end)

	test("todos acionam a mesma porta juntos e veem o mesmo resultado", function()
		for index, player in everyone do
			place(player, -15 + index * 2, -39, -12, -44)
		end
		task.wait(1)
		triggerTogether(everyone, "Sala de treino 1")
		for index, isRight in ask(everyone, "openDoor", "Sala de treino 1") do
			assert(isRight == "true", `{everyone[index].Name} não vê a porta aberta`)
		end
		-- Passado um instante, o colega pode fechá-la.
		task.wait(1)
		for _, door in game:GetService("CollectionService"):GetTagged("Door") do
			if door:GetAttribute("Label") == "Sala de treino 1" and door:IsDescendantOf(workspace) then
				assert(door:GetAttribute("Open") == true, "a porta se fechou sozinha")
				triggerTogether({ second }, "Sala de treino 1")
				task.wait(0.5)
				assert(door:GetAttribute("Open") == false, "o colega não conseguiu fechar")
				triggerTogether({ first }, "Sala de treino 1")
			end
		end
	end)

	test("um colega na frente não impede a interação", function()
		clearKits()
		ItemSpawner.spawn("MedicalKit", Vector3.new(0, 0, 40), 0)
		place(first, 0, 46, 0, 40)
		place(second, 0, 43, 0, 40)
		task.wait(1)
		triggerTogether({ first }, "MedicalKit")
		assert(countHolders("MedicalKit") == 1, "não pegou")
	end)

	test("todos veem o inventário do colega e o item que ele larga", function()
		local expected = { Name = first.Name, Inventory = first:GetAttribute("Inventory") }
		for index, isRight in ask(everyone, "slots", expected) do
			assert(isRight == "true", `{everyone[index].Name} não vê "{expected.Inventory}"`)
		end
		CharacterService.damage(first, 1000)
		task.wait(1)
		local count = #workspace.DynamicObjects:GetChildren()
		assert(ask({ second }, "items", count)[1] == "true", `não vê os {count} itens`)
		assert(countHolders("MedicalKit") == 0, "o morto ainda carrega o item")
	end)

	local function getParty()
		return ReplicatedStorage.Parties:GetChildren()[1]
	end
	local state = ReplicatedStorage.SessionState

	test("grupo: o segundo entra, só o líder inicia, e só depois de todos confirmarem", function()
		ask({ first }, "send", "CreateParty")
		assert(waitUntil(function()
			return getParty() ~= nil
		end, 5), "sem grupo")
		ask({ second }, "join", tonumber(getParty().Name))
		assert(waitUntil(function()
			return getParty():GetAttribute("Members") == `{first.UserId},{second.UserId}`
		end, 5), `membros: {getParty():GetAttribute("Members")}`)
		ask({ second }, "send", "StartMission")
		ask({ first }, "send", "StartMission")
		task.wait(1)
		assert(not getParty():GetAttribute("IsStarting"), "partiu sem todos prontos")
		ask({ second }, "ready", true)
		assert(waitUntil(function()
			return getParty():GetAttribute("Ready") == tostring(second.UserId)
		end, 5), "não confirmou")
	end)

	test("os dois vão juntos à missão, veem os mesmos objetivos e voltam juntos", function()
		task.wait(2)
		ask({ first }, "send", "StartMission")
		assert(waitUntil(function()
			return state:GetAttribute("MissionPhase") == "InProgress"
		end, 90), "a missão não começou")
		assert(waitUntil(function()
			return CharacterService.getPosition(first) and CharacterService.getPosition(second)
		end, 30), "alguém não entrou")
		for index, isRight in ask(everyone, "objectives", #ReplicatedStorage.Objectives:GetChildren()) do
			assert(isRight == "true", `{everyone[index].Name} não vê os objetivos`)
		end
		for _, objective in table.clone(ObjectiveService.getStates()) do
			for _ = 1, objective.Goal do
				ObjectiveService.advance(objective.Id)
			end
		end
		-- Embarcam os dois: um espera o outro.
		local exit
		for _, module in workspace.ActiveMission:GetChildren() do
			exit = if string.find(module.Name, "Extraction") then module else exit
		end
		local center = exit:GetPivot().Position
		local panel
		for _, descendant in exit:GetDescendants() do
			panel = if descendant:GetAttribute("Kind") == "ExtractionPanel" and descendant:IsA("Model") then descendant else panel
		end
		-- De frente para o painel, a 4 studs, do lado de dentro da sala.
		local anchor = panel.PromptAnchor.Position
		local inward = ((center - anchor) * Vector3.new(1, 0, 1)).Unit
		local stand = anchor + inward * 4
		place(first, stand.X, stand.Z, anchor.X, anchor.Z)
		task.wait(1)
		-- Registra cada fase quando muda: um cliente lento responde depois de a retirada já ter chegado.
		local phases = {}
		local connection = state:GetAttributeChangedSignal("MissionPhase"):Connect(function()
			table.insert(phases, state:GetAttribute("MissionPhase"))
		end)
		ask({ first }, "focus", "ExtractionPanel")
		ask({ first }, "trigger", 0)
		assert(waitUntil(function()
			return table.find(phases, "Boarding") ~= nil
		end, 25), `a retirada não chegou; fases: {table.concat(phases, ", ")}`)
		assert(waitUntil(function()
			return first:GetAttribute("IsExtracted") == true
		end, 5), "o primeiro não embarcou")
		assert(state:GetAttribute("MissionPhase") == "Boarding", `partiu sem esperar o segundo; fases: {table.concat(phases, ", ")}`)
		place(second, center.X, center.Z, center.X, center.Z - 5)
		assert(waitUntil(function()
			return table.find(phases, "Results") ~= nil
		end, 8), `não partiu com os dois a bordo; fases: {table.concat(phases, ", ")}`)
		connection:Disconnect()
		assert(second:GetAttribute("IsExtracted") == true, "o segundo ficou para trás")
		assert(waitUntil(function()
			return state:GetAttribute("ServerRole") == "Lobby"
				and CharacterService.getPosition(first) ~= nil
				and CharacterService.getPosition(second) ~= nil
		end, 40), "nem todos voltaram")
	end)

	test("quem sai do jogo deixa o item de missão onde estava", function()
		place(second, 30, 30, 30, 0)
		task.wait(1)
		assert(InventoryService.give(second, "BioSample"), "não recebeu a amostra")
		local before = #workspace.DynamicObjects:GetChildren()
		second:Kick("fim do teste")
		assert(waitUntil(function()
			return #workspace.DynamicObjects:GetChildren() == before + 1
		end, 10), "a amostra sumiu")
		assert(getParty():GetAttribute("Members") == tostring(first.UserId), "quem saiu continua no grupo")
		local near = false
		for _, item in workspace.DynamicObjects:GetChildren() do
			local position = item:GetPivot().Position
			near = near or (position - Vector3.new(30, position.Y, 30)).Magnitude < 4
		end
		assert(near, "a amostra não está onde o jogador estava")
	end)
end

function MultiTest.Start()
	MultiHarness.run(run)
end

return MultiTest
