-- Etapa 11: classe na base, passivas e habilidades na missão, recompensa no fim e progresso guardado.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClassConfig = require(ReplicatedStorage.Configurations.ClassConfig)
local ExperimentConfig = require(ReplicatedStorage.Configurations.ExperimentConfig)
local MissionConfig = require(ReplicatedStorage.Configurations.MissionConfig)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local WeaponConfig = require(ReplicatedStorage.Configurations.WeaponConfig)
local Harness = require(script.Parent.Parent.Harness)
local clientController = script.Parent.Parent.Parent.ClientController
local AgentController = require(clientController.Controllers.AgentController)
local InventoryController = require(clientController.Controllers.InventoryController)
local Network = require(clientController.Core.Network)
local Profile = require(clientController.Core.Profile)
local RevealController = require(clientController.Controllers.RevealController)
local Screen = require(clientController.UI.Screen)

local test, equal, waitUntil = Harness.test, Harness.equal, Harness.waitUntil
local player = Players.LocalPlayer
local playerGui = player.PlayerGui
local state = ReplicatedStorage.SessionState
local remotes = ReplicatedStorage.Remotes

local function command(name: string, first: any?, second: number?): any
	local ok, result = Network.request("TestCommand", name, first, second)
	assert(ok, `{name}: {result}`)
	return result
end

local function expect(message: string, condition: () -> boolean, timeout: number?)
	assert(waitUntil(condition, timeout or 3), message)
end

local function expectPhase(phase: string?, timeout: number)
	assert(waitUntil(function()
		return state:GetAttribute("MissionPhase") == phase
	end, timeout), `fase {state:GetAttribute("MissionPhase")}, esperada {phase}`)
end

local function expectMessage(text: string)
	local label = playerGui.Notifications.Message
	assert(waitUntil(function()
		return label.Text == text
	end, 4), `aviso "{label.Text}", esperado "{text}"`)
end

local function waitForCharacter()
	expect("sem personagem", function()
		return player.Character ~= nil and player.Character:FindFirstChild("HumanoidRootPart") ~= nil
	end, 30)
	expect("o servidor não reconheceu o personagem", function()
		local position = player.Character.HumanoidRootPart.Position
		return command("Teleport", position.X, position.Z)
	end, 15)
end

local function hasText(root: Instance, text: string): boolean
	for _, descendant in root:GetDescendants() do
		if (descendant:IsA("TextLabel") or descendant:IsA("TextButton")) and string.find(descendant.Text, text, 1, true) then
			return true
		end
	end
	return false
end

-- Nenhum texto cortado e nada para fora do painel.
local function checkLayout(gui: Instance, name: string)
	local body = gui:FindFirstChild("Body", true) :: Frame
	local bottom, right = body.AbsolutePosition.Y + body.AbsoluteSize.Y, body.AbsolutePosition.X + body.AbsoluteSize.X
	for _, descendant in body:GetDescendants() do
		if (descendant:IsA("TextLabel") or descendant:IsA("TextButton")) and descendant.Text ~= "" then
			assert(descendant.TextFits, `{name}: "{descendant.Text}" não cabe`)
			local farX = descendant.AbsolutePosition.X + descendant.AbsoluteSize.X
			local farY = descendant.AbsolutePosition.Y + descendant.AbsoluteSize.Y
			assert(farY <= bottom + 4, `{name}: "{descendant.Text}" passa {math.round(farY - bottom)} px do fim`)
			assert(farX <= right + 4, `{name}: "{descendant.Text}" passa {math.round(farX - right)} px do lado`)
		end
	end
end

-- Há uma marca com este texto sobre o mundo?
local function hasMark(text: string): boolean
	for _, child in playerGui:GetChildren() do
		if child.Name == "Reveal" and hasText(child, text) then
			return true
		end
	end
	return false
end

local function findTarget(name: string, index: number?): Instance
	local position = command("GoTo", name, index or 1)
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
	return target :: Instance
end

local function use(name: string, index: number?)
	Harness.trigger(Harness.focus(findTarget(name, index)))
end

local function charge(slot: number): number
	return tonumber(string.split(player:GetAttribute("Charges") or "", ",")[slot]) or 0
end

local function becomes(classId: string, level: number, studioName: string)
	command("SetClass", `{studioName} {level}`)
	expect(`não virou {classId}`, function()
		return player:GetAttribute("Class") == classId and player:GetAttribute("ClassLevel") == level
	end)
end

local function isReady(): boolean
	return (player:GetAttribute("AbilityReadyAt") or 0) <= workspace:GetServerTimeNow()
end

local function useAbility()
	Network.fire("UseAbility")
	expect("a habilidade não foi usada", function()
		return not isReady()
	end)
end

local function getProgress(id: string): number
	local entry = ReplicatedStorage.Objectives:FindFirstChild(id)
	return if entry then entry:GetAttribute("Progress") :: number else -1
end

return function()
	local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
	controls:Disable()
	waitForCharacter()

	test("um agente novo tem 500 créditos, nível 1 e nenhuma classe", function()
		expect("o progresso não chegou", function()
			return Profile.get() ~= nil
		end, 10)
		local profile = Profile.get() :: Profile.Snapshot
		equal(profile.Credits, 500)
		equal(profile.XP, 0)
		equal(profile.SelectedClass, nil)
		equal(player:GetAttribute("Level"), 1)
		equal(player:GetAttribute("Class"), nil)
		equal(playerGui.AbilityHUD.Corner.Ability.Visible, false)
		Network.fire("UseAbility")
		expectMessage(Texts.Notifications.NoClass)
		equal(player:GetAttribute("AbilityReadyAt"), nil)
	end)

	test("o terminal do agente mostra as cinco classes, e nenhum texto é cortado", function()
		local terminal = Harness.findTargets(function(target)
			return target.Name == "AgentTerminal"
		end)[1]
		assert(terminal, "sem terminal na base")
		local anchor = Harness.getAnchor(terminal)
		local stand = (anchor.CFrame * CFrame.new(0, 0, -4)).Position
		equal(command("Teleport", stand.X, stand.Z), true)
		task.wait(0.5)
		Harness.trigger(Harness.focus(terminal))
		expect("a tela não abriu", function()
			return playerGui.Agent.Enabled
		end)
		for _, classId in ClassConfig.Order do
			assert(hasText(playerGui.Agent, ClassConfig.Classes[classId].Name), classId)
		end
		assert(hasText(playerGui.Agent, Texts.Agent.Unlock), "sem botão de desbloquear")
		task.wait(0.2)
		checkLayout(playerGui.Agent, "classe bloqueada")
		Screen.closeAny()
	end)

	test("os créditos iniciais desbloqueiam uma classe; pedidos inválidos não mudam nada", function()
		remotes.UpgradeClass:FireServer("Hack")
		remotes.UpgradeClass:FireServer(5)
		remotes.SelectClass:FireServer("Security")
		expectMessage(Texts.Notifications.ClassLocked)
		equal((Profile.get() :: any).Credits, 500)
		-- Os pedidos inválidos contam no limite de frequência.
		task.wait(2)
		Network.fire("UpgradeClass", "Medic")
		expect("não desbloqueou", function()
			return player:GetAttribute("Class") == "Medic"
		end)
		equal(player:GetAttribute("ClassLevel"), 1)
		equal((Profile.get() :: any).Credits, 0)
		Network.fire("UpgradeClass", "Security")
		expectMessage(Texts.Notifications.NotEnoughCredits)
		task.wait(1)
		Network.fire("UpgradeClass", "Medic")
		expectMessage(Texts.Notifications.AgentLevelTooLow)
		equal((Profile.get() :: any).Classes.Security, nil)
	end)

	test("sobem de nível, e a tela de cada classe cabe em qualquer nível", function()
		command("Grant", "/xp 8000")
		command("Grant", "/creditos 100000")
		command("Grant", "/dados 500")
		for _ = 1, 4 do
			Network.fire("UpgradeClass", "Medic")
			task.wait(0.6)
		end
		equal(player:GetAttribute("ClassLevel"), 5)
		equal(player:GetAttribute("Level"), 20)
		for _, studioName in { "seguranca", "cientista", "engenheiro", "medico", "explorador" } do
			for _, level in { 1, 4, 5 } do
				command("SetClass", `{studioName} {level}`)
				task.wait(0.15)
				AgentController.open()
				task.wait(0.15)
				checkLayout(playerGui.Agent, `{studioName} {level}`)
				Screen.closeAny()
			end
		end
	end)

	test("o grupo mostra a classe de cada um", function()
		becomes("Engineer", 2, "engenheiro")
		Network.fire("CreateParty")
		command("OpenTerminal")
		expect("a classe não aparece no grupo", function()
			return playerGui.Parties.Enabled and hasText(playerGui.Parties, "Engenheiro 2")
		end)
		assert(hasText(playerGui.Parties, Texts.Party.ChooseClass), "sem botão de classes")
		task.wait(0.2)
		checkLayout(playerGui.Parties, "grupo")
		Screen.closeAny()
	end)

	local before: Profile.Snapshot
	test("na missão a classe não muda mais", function()
		Network.fire("SelectMission", "BiologicalRecovery", "Small")
		task.wait(0.5)
		Network.fire("StartMission")
		expectPhase("InProgress", 60)
		waitForCharacter()
		before = Profile.get() :: Profile.Snapshot
		Network.fire("SelectClass", "Medic")
		Network.fire("UpgradeClass", "Engineer")
		task.wait(0.8)
		equal(player:GetAttribute("Class"), "Engineer")
		equal(player:GetAttribute("ClassLevel"), 2)
		equal((Profile.get() :: any).Credits, before.Credits)
	end)

	test("Médico: cura, gasta a habilidade só quando serve e aproveita melhor o kit", function()
		becomes("Medic", 1, "medico")
		command("Heal", 200)
		Network.fire("UseAbility")
		expectMessage(Texts.Notifications.NobodyToHeal)
		equal(isReady(), true)
		command("Damage", 80)
		command("Contaminate", 50)
		useAbility()
		expect("não curou", function()
			return command("GetServerHealth") == 20 + ClassConfig.Classes.Medic.Ability.Amount[1]
		end)
		expect("não tratou", function()
			return player:GetAttribute("Contamination") == 50 - ClassConfig.CareTreatment
		end)
		-- Durante a espera, nada acontece.
		Network.fire("UseAbility")
		task.wait(0.5)
		equal(command("GetServerHealth"), 45)
		command("Contaminate", -100)
		command("GiveItem", "MedicalKit")
		local slot = InventoryController.findSlot("MedicalKit")
		expect("sem kit", function()
			slot = InventoryController.findSlot("MedicalKit")
			return slot ~= nil
		end)
		local healthBefore = command("GetServerHealth")
		Network.fire("UseItem", slot)
		expect("o kit não curou 20% a mais", function()
			return math.abs(command("GetServerHealth") - math.min(100, healthBefore + 60)) < 0.5
		end)
	end)

	test("Segurança: sofre menos, bloqueia todos os golpes por alguns segundos e anda devagar", function()
		becomes("Security", 5, "seguranca")
		command("Heal", 200)
		local position = player.Character.HumanoidRootPart.Position
		equal(command("StrikeFrom", position.X + 5, position.Z), false)
		equal(command("GetServerHealth"), 92.5)
		useAbility()
		equal(command("StrikeFrom", position.X + 5, position.Z), true)
		equal(command("StrikeFrom", position.X - 5, position.Z), true)
		equal(command("GetServerHealth"), 92.5)
		expect("não ficou mais lento", function()
			return command("GetLife").WalkSpeed < 10
		end)
		assert(playerGui.AbilityHUD.Corner.Ability.Visible, "a habilidade não aparece no HUD")
		task.wait(ClassConfig.Classes.Security.Ability.Seconds[5])
		equal(command("StrikeFrom", position.X + 5, position.Z), false)
		expect("continuou lento", function()
			return command("GetLife").WalkSpeed > 13
		end)
		command("Heal", 200)
	end)

	test("Segurança: recarrega mais rápido", function()
		command("ClearInventory")
		command("GiveItem", "ContainmentPistol", 1)
		command("GiveItem", "PistolCell")
		InventoryController.select(1)
		expect("sem arma na mão", function()
			return player:GetAttribute("HeldItem") == "ContainmentPistol"
		end)
		Network.fire("ReloadWeapon")
		expect("não começou a recarregar", function()
			return player:GetAttribute("IsReloading") == true
		end)
		local startedAt = os.clock()
		expect("não terminou", function()
			return charge(1) == 4
		end, 5)
		local seconds, full = os.clock() - startedAt, WeaponConfig.ContainmentPistol.ReloadSeconds
		assert(seconds < full * 0.9, `recarga em {seconds} s, contra {full} s`)
	end)

	test("Engenheiro: religa o gerador bem antes e recarrega baterias", function()
		becomes("Engineer", 1, "engenheiro")
		command("ClearInventory")
		command("GiveItem", "Flashlight", 20)
		local full = MissionConfig.HoldSeconds.Generator
		local prompt = Harness.focus(findTarget("Generator"))
		expect(`tempo {prompt.HoldDuration}`, function()
			return math.abs(prompt.HoldDuration - full * 0.8) < 0.01
		end)
		useAbility()
		expect(`a lanterna ficou em {charge(2)}`, function()
			return charge(2) >= 50
		end)
		expect(`tempo no reparo {prompt.HoldDuration}`, function()
			return math.abs(prompt.HoldDuration - full * 0.8 * ClassConfig.RepairTime) < 0.01
		end)
		local startedAt = os.clock()
		Harness.trigger(prompt)
		expect("o servidor não aceitou o tempo menor", function()
			return getProgress("RestorePower") == 1
		end)
		assert(os.clock() - startedAt < full * 0.6, `levou {os.clock() - startedAt} s`)
	end)

	test("sem o reparo, o servidor recusa quem segura menos que a classe permite", function()
		-- O painel da retirada pede 2 s; o Engenheiro, 1,6.
		becomes("Engineer", 1, "engenheiro")
		task.wait(ClassConfig.Classes.Engineer.Ability.Seconds[1])
		local prompt = Harness.focus(findTarget("ExtractionPanel"))
		playerGui.Notifications.Message.Text = ""
		Harness.trigger(prompt, 0.5)
		task.wait(0.8)
		assert(playerGui.Notifications.Message.Text ~= Texts.Notifications.ObjectivesPending, "aceitou meio segundo")
		task.wait(0.5)
		Harness.trigger(Harness.focus(prompt.Parent.Parent))
		expectMessage(Texts.Notifications.ObjectivesPending)
	end)

	test("Cientista: reconhece a criatura à vista, que entra no registro, e o scanner a acha", function()
		becomes("Scientist", 1, "cientista")
		command("GoToModule", "Extraction")
		task.wait(0.5)
		local position = player.Character.HumanoidRootPart.Position
		command("SpawnObserver", position.X, position.Z - 8)
		command("StunObserver", 200)
		expect("a criatura não chegou ao cliente", function()
			return CollectionService:GetTagged("Experiment")[1] ~= nil
		end, 8)
		Harness.lookAt(Vector3.new(position.X, position.Y + 1, position.Z - 8))
		local observer = ExperimentConfig.Experiments.Observer
		expect("não reconheceu", function()
			return RevealController.count("Identify") == 1
		end, 5)
		assert(hasMark(observer.Code), "sem o código")
		expectMessage(string.format(Texts.Notifications.CreatureDiscovered, `{observer.Code}, {observer.Name}`))
		useAbility()
		expect("o scanner não achou", function()
			return RevealController.count("BioScan") >= 1
		end)
		expect("as marcas ficaram na tela", function()
			return RevealController.count("BioScan") == 0
		end, ClassConfig.Classes.Scientist.Ability.Seconds[1] + 4)
		command("ClearCreatures")
		Harness.lookAt(nil)
	end)

	test("Explorador: o pulso acha itens e objetivos, e os passos são ouvidos menos longe", function()
		becomes("Explorer", 5, "explorador")
		useAbility()
		expect("o pulso não achou nada", function()
			return RevealController.count("TrackingPulse") >= 2
		end)
		assert(hasMark(Texts.Objects.SampleContainer), "sem os objetivos pendentes")
		command("GoToModule", "Entrance")
		task.wait(0.5)
		local humanoid = player.Character.Humanoid
		local function isHeard(): boolean
			local home = player.Character.HumanoidRootPart.Position
			humanoid:MoveTo(home + Vector3.new(0, 0, 7))
			local heard = command("HearsSteps", 12)
			humanoid:MoveTo(home)
			task.wait(1)
			return heard
		end
		equal(isHeard(), false)
		becomes("Medic", 1, "medico")
		equal(isHeard(), true)
	end)

	local paid: any
	test("a missão paga o que foi feito, uma vez, e o resultado mostra cada linha", function()
		becomes("Scientist", 5, "cientista")
		command("ClearInventory")
		for index = 1, 3 do
			use("BioSample", 1)
			task.wait(0.5)
			use("SampleContainer")
			expect(`amostra {index} não contou`, function()
				return getProgress("CollectSamples") == index
			end)
		end
		use("Document", 1)
		expect("o documento não abriu", function()
			return playerGui.Document.Enabled
		end)
		Screen.closeAny()
		task.wait(0.3)
		local connection = remotes.MissionResults.OnClientEvent:Connect(function(_, payment)
			paid = payment
		end)
		use("ExtractionPanel")
		expectPhase("Extracting", 4)
		command("GoToModule", "Extraction")
		expectPhase("Results", 25)
		expect("sem pagamento", function()
			return paid ~= nil
		end)
		connection:Disconnect()
		local lines = {}
		for _, line in paid.Reward.Lines do
			lines[line.Id] = line
		end
		equal(lines.Sample.Count, 3)
		equal(lines.Sample.Credits, 225)
		equal(lines.Document.Count, 1)
		equal(lines.Discovery.Count, 1)
		equal(lines.PrimaryObjective.Credits, 200)
		assert(lines.TeamExtraction, "sem a retirada")
		-- O Cientista no nível 5 ganha o dobro de dados.
		equal(lines.Discovery.ResearchData, 8)
		expect("os créditos não entraram", function()
			return (Profile.get() :: any).Credits == before.Credits + paid.Reward.Credits
		end)
		task.wait(0.3)
		assert(hasText(playerGui.Results, Texts.Rewards.Lines.Sample), "a tela não mostra as linhas")
		checkLayout(playerGui.Results, "resultado")
	end)

	test("de volta à base, o progresso está guardado e volta depois de sair", function()
		expectPhase(nil, 20)
		waitForCharacter()
		local expected = before.Credits + paid.Reward.Credits
		equal((Profile.get() :: any).Credits, expected)
		local saved = command("ReloadProfile")
		equal(saved.Credits, expected)
		equal(saved.SelectedClass, "Scientist")
		equal(saved.DiscoveredExperiments[1], "Observer")
		equal(saved.Statistics.MissionsPlayed, 1)
		equal(saved.Statistics.SuccessfulExtractions, 1)
		equal(#saved.Claims, 1)
		AgentController.open()
		task.wait(0.2)
		assert(hasText(playerGui.Agent, ExperimentConfig.Experiments.Observer.Name), "a criatura não está no registro")
		Screen.closeAny()
	end)

	Harness.lookAt(nil)
	controls:Enable()
end
