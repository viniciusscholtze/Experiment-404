-- Etapa 10: os acontecimentos aleatórios, na planta fixa, com o jogador no cruzamento em (48, 52).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local EventConfig = require(ReplicatedStorage.Configurations.EventConfig)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Harness = require(script.Parent.Parent.Harness)
local clientController = script.Parent.Parent.Parent.ClientController
local Network = require(clientController.Core.Network)
local Screen = require(clientController.UI.Screen)

local test, equal, waitUntil = Harness.test, Harness.equal, Harness.waitUntil
local player = Players.LocalPlayer
local folder = ReplicatedStorage.Events

local function command(name: string, first: any?, second: number?): any
	local ok, result = Network.request("TestCommand", name, first, second)
	assert(ok, `{name}: {result}`)
	return result
end

local function expect(message: string, condition: () -> boolean, timeout: number)
	assert(waitUntil(condition, timeout), message)
end

local function expectPhase(kind: string, phase: string?)
	expect(`{kind} não chegou a {phase}`, function()
		local entry = folder:FindFirstChild(kind)
		return (if entry then entry:GetAttribute("Phase") else nil) == phase
	end, 4)
end

local function expectMessage(key: string)
	local label = player.PlayerGui.Notifications.Message
	expect(`aviso "{label.Text}", esperado {key}`, function()
		return label.Text == Texts.Notifications[key]
	end, 4)
end

local function countAlerts(alert: string): number
	local count = 0
	for _, fixture in CollectionService:GetTagged("LightFixture") do
		count += if fixture:IsDescendantOf(workspace) and fixture:GetAttribute("Alert") == alert then 1 else 0
	end
	return count
end

local function setup(hasPower: boolean?)
	command("StopEvents")
	command("ResetEvents")
	command("ClearCreatures")
	command("Recover")
	command("Contaminate", -100)
	command("SetPhase", "InProgress")
	command("SetPower", if hasPower == false then 0 else 1)
	equal(command("Teleport", 48, 52), true)
	task.wait(0.6)
end

-- Começa um acontecimento e confere o aviso na tela.
local function start(kind: string)
	equal(command("StartEvent", kind), "")
	expectPhase(kind, "Warning")
	local list = player.PlayerGui.Events.List
	expect(`{kind} sem aviso na tela`, function()
		local notice = list:FindFirstChild(kind)
		return notice ~= nil
			and notice.Title.Text == Texts.Events.Titles[kind]
			and notice.Hint.Visible
			and string.find(notice.Hint.Text, Texts.Events.Warnings[kind], 1, true) ~= nil
	end, 3)
end

local function activate(kind: string)
	command("SkipEventPhase")
	expectPhase(kind, "Active")
	expect(`{kind} sem instrução na tela`, function()
		local notice = player.PlayerGui.Events.List:FindFirstChild(kind)
		return notice ~= nil and string.find(notice.Hint.Text, Texts.Events.Hints[kind], 1, true) ~= nil
	end, 3)
end

-- Vai até um equipamento e o aciona como um jogador.
local function use(name: string)
	local position = command("GoTo", name, 1)
	assert(position, `não há {name}`)
	local target: Instance? = nil
	expect(`{name} não chegou ao cliente`, function()
		target = Harness.findTargets(function(candidate)
			local anchor = candidate:FindFirstChild("PromptAnchor") :: BasePart?
			return anchor ~= nil and (anchor.Position - position).Magnitude < 0.5
		end)[1]
		return target ~= nil
	end, 8)
	task.wait(0.5)
	Harness.trigger(Harness.focus(target :: Instance))
	Harness.lookAt(nil)
end

-- A tela do console só abre quando a resposta do servidor chega; fechada antes disso, ela ficaria aberta e
-- esconderia os avisos dos testes seguintes.
local function closeConsole()
	expect("a tela do console não abriu", Screen.isAnyOpen, 8)
	Screen.closeAny()
end

return function()
	local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
	controls:Disable()
	expect("sem personagem", function()
		return player.Character ~= nil and command("Teleport", 48, 52)
	end, 60)
	-- Liga o gerador pelo caminho normal: ele precisa estar gasto para o apagão devolvê-lo.
	use("Generator")
	task.wait(1)

	test("sem energia não há apagão nem bloqueio; com a retirada chamada, nada começa", function()
		setup(false)
		equal(command("StartEvent", "Blackout"), "NoPower")
		equal(command("StartEvent", "Lockdown"), "NoPower")
		setup()
		command("SetPhase", "Extracting")
		for kind in EventConfig.Events do
			equal(command("StartEvent", kind), "NotInProgress")
		end
		command("SetPhase", "InProgress")
	end)

	test("apagão: as luzes avisam, o setor escurece, e religar o gerador o desfaz", function()
		setup()
		equal(command("CountDarkRooms"), 0)
		start("Blackout")
		expect("as luzes não falharam", function()
			return countAlerts("Failing") > 0
		end, 2)
		equal(command("CountDarkRooms"), 0)
		activate("Blackout")
		assert(command("CountDarkRooms") > 0, "nada escureceu")
		equal(countAlerts("Failing"), 0)
		equal(command("StartEvent", "Lockdown"), "Incompatible")
		equal(command("StartEvent", "ContainmentBreach"), "Incompatible")
		use("Generator")
		expectPhase("Blackout", nil)
		expectMessage("BlackoutOver")
		equal(command("CountDarkRooms"), 0)
	end)

	test("apagão: sem resposta, a energia volta sozinha", function()
		setup()
		start("Blackout")
		activate("Blackout")
		command("SkipEventPhase")
		expectPhase("Blackout", nil)
		equal(command("CountDarkRooms"), 0)
	end)

	test("vazamento: só contamina depois do aviso, e para quando acaba", function()
		setup()
		start("ChemicalLeak")
		local function getZone(): BasePart?
			for _, zone in CollectionService:GetTagged("ContaminationZone") do
				if zone:IsDescendantOf(workspace) and zone.Parent and zone.Parent.Name == "ChemicalLeak" then
					return zone :: BasePart
				end
			end
			return nil
		end
		local zone: BasePart? = nil
		expect("sem névoa", function()
			zone = getZone()
			return zone ~= nil
		end, 3)
		local center = (zone :: BasePart).Position
		command("Teleport", center.X, center.Z)
		task.wait(1.2)
		equal(player:GetAttribute("Contamination"), 0)
		activate("ChemicalLeak")
		expect("não contaminou", function()
			return (player:GetAttribute("Contamination") :: number) > 5
		end, 4)
		command("SkipEventPhase")
		expectPhase("ChemicalLeak", nil)
		task.wait(0.6)
		local level = player:GetAttribute("Contamination") :: number
		task.wait(1.5)
		equal(player:GetAttribute("Contamination"), level)
	end)

	test("bloqueio: tranca portas sem isolar nada essencial, e o console as libera", function()
		setup()
		start("Lockdown")
		activate("Lockdown")
		local locked = {}
		expect("nenhuma porta trancou", function()
			locked = {}
			for _, door in CollectionService:GetTagged("Door") do
				if door:IsDescendantOf(workspace) and door:GetAttribute("Lockdown") then
					table.insert(locked, door)
				end
			end
			return #locked > 0
		end, 4)
		for _, door in locked do
			equal(door:GetAttribute("Open"), false)
		end
		-- A navegação leva um instante para perceber as portas trancadas.
		task.wait(2)
		equal(command("GetCutOff"), "")
		equal(command("StartEvent", "ContainmentBreach"), "Incompatible")
		-- Uma porta trancada recusa, e explica.
		local door = locked[1]
		local anchor = Harness.getAnchor(door)
		local side = anchor.CFrame.LookVector * 4
		command("Teleport", anchor.Position.X + side.X, anchor.Position.Z + side.Z)
		task.wait(0.8)
		Harness.trigger(Harness.focus(door))
		Harness.lookAt(nil)
		expectMessage("DoorLockdown")
		equal(door:GetAttribute("Open"), false)
		use("Console")
		expectPhase("Lockdown", nil)
		expect("a porta continuou trancada", function()
			return door:GetAttribute("Lockdown") == nil
		end, 3)
		closeConsole()
	end)

	test("bloqueio: a retirada chamada libera as portas na hora", function()
		setup()
		start("Lockdown")
		activate("Lockdown")
		command("SetPhase", "Extracting")
		expectPhase("Lockdown", nil)
		command("SetPhase", "InProgress")
	end)

	test("alarme falso: a sirene atrai a criatura, e o console a desliga", function()
		setup()
		command("SpawnObserver", 48, 30)
		start("FalseAlarm")
		activate("FalseAlarm")
		assert(countAlerts("Alarm") > 0, "as luzes não ficaram vermelhas")
		expect(`o Observador não foi ver: {command("GetObserver").State}`, function()
			local state = command("GetObserver").State
			return state == "Investigating" or state == "Searching"
		end, 6)
		command("ClearCreatures")
		use("Console")
		expectPhase("FalseAlarm", nil)
		equal(countAlerts("Alarm"), 0)
		closeConsole()
	end)

	test("contenção violada: o EX-027 sai longe do jogador, e reativar a contenção o recolhe", function()
		setup()
		start("ContainmentBreach")
		assert(countAlerts("Alarm") > 0, "a sala não avisou")
		equal(command("GetCrawler"), nil)
		activate("ContainmentBreach")
		local first = nil
		expect("a criatura não surgiu", function()
			first = command("GetCrawler")
			return first ~= nil
		end, 3)
		local distance = (Vector3.new(first.X, 0, first.Z) - Vector3.new(48, 0, 52)).Magnitude
		assert(distance >= EventConfig.BreachDistance - 4, `surgiu a {distance} studs`)
		equal(command("StartEvent", "Blackout"), "Incompatible")
		use("Containment")
		expectMessage("CrawlerRecalled")
		expectPhase("ContainmentBreach", nil)
		expect("a criatura não foi embora", function()
			return command("GetCrawler") == nil
		end, 50)
		equal(command("StartEvent", "ContainmentBreach"), "NothingToEscape")
	end)

	test("no Studio, o comando de chat começa e encerra um acontecimento", function()
		setup()
		local channel = TextChatService:WaitForChild("TextChannels", 5):WaitForChild("RBXGeneral", 5) :: TextChannel
		-- O envio de um comando não retorna nunca: não dá para esperar por ele.
		task.spawn(channel.SendAsync, channel, "/evento vazamento")
		expectPhase("ChemicalLeak", "Warning")
		task.spawn(channel.SendAsync, channel, "/evento fim")
		expectPhase("ChemicalLeak", nil)
	end)

	test("sozinha, a missão sorteia um acontecimento permitido", function()
		setup()
		command("SetEventsEnabled", 1)
		-- O primeiro vem de 60 a 90 s depois do início.
		expect("nada aconteceu", function()
			return #folder:GetChildren() > 0
		end, EventConfig.FirstDelay[2] + 5)
		print(`[TESTE] sorteado: {folder:GetChildren()[1].Name}`)
		command("SetEventsEnabled", 0)
		command("StopEvents")
	end)

	controls:Enable()
end
