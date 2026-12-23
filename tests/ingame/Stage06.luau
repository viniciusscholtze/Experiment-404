-- Etapa 06: o ciclo completo. Da base, forma um grupo, joga as três missões e volta.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DocumentConfig = require(ReplicatedStorage.Configurations.DocumentConfig)
local MissionConfig = require(ReplicatedStorage.Configurations.MissionConfig)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Harness = require(script.Parent.Parent.Harness)
local clientController = script.Parent.Parent.Parent.ClientController
local Network = require(clientController.Core.Network)
local Screen = require(clientController.UI.Screen)

local test, equal, waitUntil = Harness.test, Harness.equal, Harness.waitUntil
local player = Players.LocalPlayer
local playerGui = player.PlayerGui
local state = ReplicatedStorage.SessionState
local parties, objectives = ReplicatedStorage.Parties, ReplicatedStorage.Objectives
local remotes = ReplicatedStorage.Remotes

local function command(name: string, first: any?, second: number?): any
	local ok, result = Network.request("TestCommand", name, first, second)
	assert(ok, `{name}: {result}`)
	return result
end

local function expectPhase(phase: string?, timeout: number)
	assert(waitUntil(function()
		return state:GetAttribute("MissionPhase") == phase
	end, timeout), `fase {state:GetAttribute("MissionPhase")}, esperada {phase}`)
end

local function expectMessage(key: string)
	local label = playerGui.Notifications.Message
	assert(waitUntil(function()
		return label.Text == Texts.Notifications[key]
	end, 4), `aviso "{label.Text}", esperado {key}`)
end

local function waitForCharacter()
	assert(waitUntil(function()
		return player.Character ~= nil and player.Character:FindFirstChild("HumanoidRootPart") ~= nil
	end, 15), "sem personagem")
	assert(waitUntil(function()
		return command("Teleport", player.Character.HumanoidRootPart.Position.X, player.Character.HumanoidRootPart.Position.Z)
	end, 10), "o servidor não reconheceu o personagem")
end

local function hasText(root: Instance, text: string): boolean
	for _, descendant in root:GetDescendants() do
		if (descendant:IsA("TextLabel") or descendant:IsA("TextButton")) and string.find(descendant.Text, text, 1, true) then
			return true
		end
	end
	return false
end

-- Vai até um equipamento ou item e o aciona como um jogador.
local function use(name: string, index: number?)
	local position = command("GoTo", name, index or 1)
	assert(position, `não há {name} número {index or 1}`)
	local target: Instance? = nil
	assert(waitUntil(function()
		target = Harness.findTargets(function(candidate)
			local anchor = candidate:FindFirstChild("PromptAnchor") :: BasePart?
			return anchor ~= nil and (anchor.Position - position).Magnitude < 0.5
		end)[1]
		return target ~= nil
	end, 8), `{name} não chegou ao cliente`)
	task.wait(0.5)
	Harness.trigger(Harness.focus(target :: Instance))
end

local function getProgress(id: string): number
	local entry = objectives:FindFirstChild(id)
	return if entry then entry:GetAttribute("Progress") :: number else -1
end

local function expectProgress(id: string, progress: number)
	assert(waitUntil(function()
		return getProgress(id) == progress
	end, 4), `{id} em {getProgress(id)}, esperado {progress}`)
end

local function getOwnParty(): Instance?
	for _, party in parties:GetChildren() do
		if string.find(`,{party:GetAttribute("Members")},`, `,{player.UserId},`, 1, true) then
			return party
		end
	end
	return nil
end

-- Uma tentativa anterior pode ter parado no meio de uma partida.
local function recover()
	if state:GetAttribute("MissionPhase") ~= nil then
		Screen.closeAny()
		command("AbortMission")
		expectPhase(nil, 20)
		task.wait(2)
	end
	waitForCharacter()
end

local function startMission(missionId: string)
	recover()
	Network.fire("SelectMission", missionId, "Small")
	assert(waitUntil(function()
		local party = getOwnParty()
		return party ~= nil and party:GetAttribute("MissionId") == missionId and party:GetAttribute("Size") == "Small"
	end, 4), "missão não mudou")
	Network.fire("StartMission")
	expectPhase("Preparing", 5)
	assert(playerGui.Loading.Enabled, "sem tela de carregamento")
	assert(hasText(playerGui.Loading, MissionConfig.Missions[missionId].Title), "carregamento sem o nome da missão")
	expectPhase("InProgress", 60)
	waitForCharacter()
	equal(state:GetAttribute("ServerRole"), "Mission")
	equal(workspace:FindFirstChild("Lobby"), nil)
	assert(waitUntil(function()
		return not playerGui.Loading.Enabled
	end, 15), "o carregamento não saiu da tela")
end

local function restorePower()
	assert(command("CountDarkRooms") > 0, "as salas deveriam começar sem energia")
	use("Generator")
	expectProgress("RestorePower", 1)
	equal(command("CountDarkRooms"), 0)
end

local function readDocuments(total: number)
	for index = 1, total do
		use("Document", index)
		assert(waitUntil(function()
			return playerGui.Document.Enabled
		end, 3), "o documento não abriu")
		Screen.closeAny()
		task.wait(0.3)
	end
end

local function extract()
	use("ExtractionPanel")
	expectPhase("Extracting", 4)
	command("GoToModule", "Extraction")
	expectPhase("Results", 15)
	assert(waitUntil(function()
		return playerGui.Results.Enabled
	end, 3), "sem tela de resultados")
	assert(hasText(playerGui.Results, player.DisplayName), "resultado sem a equipe")
end

local function expectReturn()
	expectPhase(nil, 15)
	equal(state:GetAttribute("ServerRole"), "Lobby")
	waitForCharacter()
	assert(workspace:FindFirstChild("Lobby"), "a base não voltou")
	equal(#workspace.ActiveMission:GetChildren(), 0)
	equal(#objectives:GetChildren(), 0)
	equal(playerGui.Results.Enabled, false)
	local party = getOwnParty()
	assert(party and party:GetAttribute("IsStarting") == false, "o grupo não voltou a ficar disponível")
end

return function()
	local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
	controls:Disable()
	waitForCharacter()

	test("o jogador começa na recepção da base", function()
		local position = player.Character.HumanoidRootPart.Position
		assert(math.abs(position.X) < 35 and math.abs(position.Z) < 23 and position.Y < 6, tostring(position))
	end)

	test("o painel abre a tela de missões, solta o mouse e fecha", function()
		use("Terminal")
		assert(waitUntil(function()
			return playerGui.Parties.Enabled
		end, 3), "não abriu")
		equal(ProximityPromptService.Enabled, false)
		equal(playerGui.Parties.Backdrop.Modal, true)
		assert(hasText(playerGui.Parties, Texts.Party.Create), "sem botão de criar grupo")
		Screen.closeAny()
		equal(ProximityPromptService.Enabled, true)
	end)

	test("criar um grupo me torna líder, e a tela mostra missões e tamanhos", function()
		use("Terminal")
		Network.fire("CreateParty")
		assert(waitUntil(function()
			return getOwnParty() ~= nil
		end, 3), "sem grupo")
		task.wait(0.3)
		for _, missionId in MissionConfig.Order do
			assert(hasText(playerGui.Parties, MissionConfig.Missions[missionId].Title), missionId)
		end
		assert(hasText(playerGui.Parties, Texts.Party.Start), "sem botão de iniciar")
		Network.fire("CreateParty")
		expectMessage("AlreadyInParty")
		equal(#parties:GetChildren(), 1)
		Screen.closeAny()
	end)

	test("missão ou tamanho inventado pelo cliente é recusado", function()
		remotes.SelectMission:FireServer("Hack", "Small")
		remotes.SelectMission:FireServer("Investigation", "Gigante")
		remotes.JoinParty:FireServer("1")
		task.wait(0.6)
		equal((getOwnParty() :: Instance):GetAttribute("MissionId"), MissionConfig.Order[1])
	end)

	test("recuperação biológica: energia, amostras, extração e volta", function()
		startMission("BiologicalRecovery")
		assert(hasText(playerGui.Objectives, MissionConfig.Objectives.CollectSamples.Title), "objetivo fora da tela")

		use("ExtractionPanel")
		expectMessage("ObjectivesPending")
		equal(state:GetAttribute("MissionPhase"), "InProgress")
		use("SampleContainer")
		expectMessage("NoSample")

		restorePower()
		for index = 1, 3 do
			use("BioSample", 1)
			assert(waitUntil(function()
				return string.find(player:GetAttribute("Inventory") or "", "BioSample", 1, true) ~= nil
			end, 3), "não pegou a amostra")
			use("SampleContainer")
			expectProgress("CollectSamples", index)
		end
		assert(hasText(playerGui.Objectives, Texts.Mission.Extract), "a tela não mandou extrair")
		extract()
		expectReturn()
	end)

	test("falha de contenção: sem energia não reativa; retirada perdida pode ser chamada de novo", function()
		startMission("ContainmentFailure")
		equal(command("GoTo", "SampleContainer", 1), nil)
		use("Containment")
		expectMessage("NoPower")
		equal(getProgress("ReactivateContainment"), 0)
		restorePower()
		use("Containment")
		expectProgress("ReactivateContainment", 1)

		use("ExtractionPanel")
		expectPhase("Extracting", 4)
		assert(state:GetAttribute("PhaseEndsAt") > workspace:GetServerTimeNow(), "sem contagem")
		task.wait(0.4)
		assert(playerGui.Objectives.Timer.Visible, "a contagem não aparece")
		equal(game:GetService("Lighting").Alarm.Enabled, true)
		command("GoToModule", "Entrance")
		-- O embarque dura MissionConfig.BoardingSeconds, já encurtado na variante de teste.
		expectPhase("Boarding", 10)
		expectPhase("InProgress", MissionConfig.BoardingSeconds + 8)
		expectMessage("ExtractionMissed")
		equal(game:GetService("Lighting").Alarm.Enabled, false)
		extract()
		expectReturn()
	end)

	test("investigação: console abre portas à distância, e documentos contam uma vez", function()
		startMission("Investigation")
		use("Console")
		expectMessage("NoPower")
		restorePower()
		use("Console")
		assert(waitUntil(function()
			return playerGui.Console.Enabled
		end, 3), "o console não abriu")
		expectProgress("AccessConsole", 1)
		local buttons = playerGui.Console.Panel.Body.Doors:GetChildren()
		assert(#buttons > 6, "poucas portas no console")
		assert(not hasText(playerGui.Console, "Painel solto"), "o console entrega a passagem secreta")

		-- Uma porta inexistente não muda nada e devolve a lista.
		local before = command("CountOpenDoors")
		local _, doors = Network.request("SetConsoleDoor", 1000, true)
		equal(command("CountOpenDoors"), before)
		local id
		for _, door in doors do
			id = id or (if door.IsOpen then nil else door.Id)
		end
		Network.request("SetConsoleDoor", id, true)
		task.wait(0.3)
		equal(command("CountOpenDoors"), before + 1)
		Screen.closeAny()

		command("GoToModule", "Entrance")
		task.wait(0.5)
		Network.request("SetConsoleDoor", id, false)
		task.wait(0.3)
		equal(command("CountOpenDoors"), before + 1)

		use("Document", 1)
		expectProgress("FindDocuments", 1)
		Screen.closeAny()
		task.wait(0.4)
		use("Document", 1)
		task.wait(0.5)
		equal(getProgress("FindDocuments"), 1)
		Screen.closeAny()
		readDocuments(3)
		expectProgress("FindDocuments", 3)
		if objectives:FindFirstChild("FindSecretRoom") then
			command("GoToModule", "SecretRoom")
			expectProgress("FindSecretRoom", 1)
		end
		extract()
		expectReturn()
	end)

	test("o texto de todos os documentos cabe na tela", function()
		for id, document in DocumentConfig do
			command("ShowDocument", id)
			assert(waitUntil(function()
				return playerGui.Document.Enabled and hasText(playerGui.Document, document.Title)
			end, 3), `{id} não abriu`)
			task.wait(0.1)
			for _, descendant in playerGui.Document:GetDescendants() do
				if descendant:IsA("TextLabel") and descendant.Text == document.Body then
					assert(descendant.TextFits, `{id} não cabe`)
				end
			end
			Screen.closeAny()
		end
	end)

	Harness.lookAt(nil)
	controls:Enable()
end
