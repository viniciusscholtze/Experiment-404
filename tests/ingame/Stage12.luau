-- Etapa 12: tela inicial, menu, loja, equipamento na missão, uniforme, opções, arquivo e sinalização.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local AgentConfig = require(ReplicatedStorage.Configurations.AgentConfig)
local AmbienceConfig = require(ReplicatedStorage.Configurations.AmbienceConfig)
local MissionConfig = require(ReplicatedStorage.Configurations.MissionConfig)
local ShopConfig = require(ReplicatedStorage.Configurations.ShopConfig)
local SoundConfig = require(ReplicatedStorage.Configurations.SoundConfig)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Harness = require(script.Parent.Parent.Harness)
local clientController = script.Parent.Parent.Parent.ClientController
local Controllers = clientController.Controllers
local ArchiveController = require(Controllers.ArchiveController)
local MenuController = require(Controllers.MenuController)
local MovementController = require(Controllers.MovementController)
local Network = require(clientController.Core.Network)
local Preferences = require(clientController.Core.Preferences)
local Profile = require(clientController.Core.Profile)
local RevealController = require(Controllers.RevealController)
local Screen = require(clientController.UI.Screen)
local ShopController = require(Controllers.ShopController)
local TitleController = require(Controllers.TitleController)

local test, equal, waitUntil = Harness.test, Harness.equal, Harness.waitUntil
local hasText, checkLayout = Harness.hasText, Harness.checkLayout
local player = Players.LocalPlayer
local playerGui = player.PlayerGui
local state = ReplicatedStorage.SessionState
local remotes = ReplicatedStorage.Remotes
local pingSource = `Ping_{player.UserId}`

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

local function profile(): Profile.Snapshot
	return Profile.get() :: Profile.Snapshot
end

local function buy(id: string)
	local before = profile().Credits
	Network.fire("BuyProduct", id)
	expect(`não comprou {id}`, function()
		return profile().Credits == before - ShopConfig.Products[id].Credits
	end)
	-- Abaixo do limite de pedidos.
	task.wait(0.25)
end

local function take(id: string, isTaken: boolean)
	Network.fire("SetLoadoutItem", id, isTaken)
	task.wait(0.4)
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

local function hasMark(text: string): boolean
	for _, child in playerGui:GetChildren() do
		if child.Name == "Reveal" and hasText(child, text) then
			return true
		end
	end
	return false
end

-- Aponta para o ponto como quem mira, e espera a marca voltar do servidor.
local function pingAt(position: Vector3, text: string)
	Harness.lookAt(position)
	task.wait(0.3)
	remotes.Ping:FireServer((position - workspace.CurrentCamera.CFrame.Position).Unit)
	expect(`sem a marca "{text}"`, function()
		return RevealController.count(pingSource) == 1 and hasMark(text)
	end)
	-- Abaixo do limite de sinais.
	task.wait(0.8)
end

return function()
	local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
	controls:Disable()
	waitForCharacter()
	expect("o progresso não chegou", function()
		return Profile.get() ~= nil
	end, 10)

	test("a tela inicial aparece na chegada, segura o jogo e abre as opções por cima", function()
		equal(script.Parent.Parent.Runner:GetAttribute("SawTitle"), true)
		equal(ProximityPromptService.Enabled, true)
		TitleController.open()
		equal(ProximityPromptService.Enabled, false)
		equal(Screen.isAnyOpen(), true)
		task.wait(0.3)
		local content = playerGui.Title.Content
		for _, text in { Texts.Title.Name, Texts.Title.Enter, Texts.Menu.Settings, Texts.Menu.Help, Texts.Menu.Credits } do
			assert(hasText(content, text), text)
		end
		for _, descendant in content:GetDescendants() do
			if descendant:IsA("TextLabel") then
				assert(descendant.TextFits, `"{descendant.Text}" não cabe`)
			end
		end
		require(Controllers.SettingsController).open()
		equal(playerGui.Settings.Enabled, true)
		-- Fechar as opções volta à tela inicial, e não ao jogo.
		Screen.closeAny()
		equal(ProximityPromptService.Enabled, false)
		TitleController.close()
		equal(ProximityPromptService.Enabled, true)
		expect("a tela inicial não sumiu", function()
			return playerGui:FindFirstChild("Title") == nil
		end)
		controls:Disable()
	end)

	test("o menu da base leva a todas as telas, e nenhum texto é cortado", function()
		MenuController.toggle()
		equal(playerGui.Menu.Enabled, true)
		for _, name in { "Missions", "Agent", "Shop", "Archive", "Settings", "Help", "Credits" } do
			assert(hasText(playerGui.Menu, (Texts.Menu :: any)[name]), name)
		end
		task.wait(0.2)
		checkLayout(playerGui.Menu, "menu")
		MenuController.toggle()
		equal(playerGui.Menu.Enabled, false)
		for name, open in
			{
				Parties = require(Controllers.PartyController).open,
				Agent = require(Controllers.AgentController).open,
				Shop = ShopController.open,
				Archive = ArchiveController.open,
				Settings = require(Controllers.SettingsController).open,
				Help = require(Controllers.InfoController).openHelp,
				Credits = require(Controllers.InfoController).openCredits,
			} :: { [string]: () -> () }
		do
			open()
			equal(playerGui[name].Enabled, true)
			task.wait(0.2)
			checkLayout(playerGui[name], name)
		end
		-- Uma de cada vez.
		local count = 0
		for _, name in { "Menu", "Parties", "Agent", "Shop", "Archive", "Settings", "Help", "Credits" } do
			count += if playerGui[name].Enabled then 1 else 0
		end
		equal(count, 1)
		Screen.closeAny()
	end)

	test("o balcão da base abre a loja, e todo produto cabe na tela", function()
		local counters = Harness.findTargets(function(target)
			return target.Name == "ShopTerminal"
		end)
		equal(#counters, 2)
		local anchor = Harness.getAnchor(counters[1])
		local stand = (anchor.CFrame * CFrame.new(0, 0, -4)).Position
		equal(command("Teleport", stand.X, stand.Z), true)
		task.wait(0.5)
		Harness.trigger(Harness.focus(counters[1]))
		expect("a loja não abriu", function()
			return playerGui.Shop.Enabled
		end)
		for _, id in ShopConfig.Order do
			ShopController.show(id)
			task.wait(0.1)
			checkLayout(playerGui.Shop, id)
			local preview = playerGui.Shop:FindFirstChild("Preview", true)
			equal(preview ~= nil, ShopConfig.Products[id].Kind ~= "Upgrade")
			assert(not preview or preview.Item:FindFirstChildWhichIsA("Model"), `{id} sem miniatura`)
		end
		Screen.closeAny()
	end)

	test("pedidos inválidos, sem nível ou sem créditos não mudam nada", function()
		local before = profile()
		remotes.BuyProduct:FireServer("BioSample")
		remotes.BuyProduct:FireServer(5)
		remotes.SetLoadoutItem:FireServer("ExperimentalRifle", "sim")
		Network.fire("BuyProduct", "ContainmentPistol")
		expectMessage(Texts.Notifications.AgentLevelTooLow)
		Network.fire("SetLoadoutItem", "ExperimentalRifle", true)
		expectMessage(Texts.Notifications.NotOwned)
		Network.fire("WearSuit", "NightSuit")
		task.wait(0.5)
		equal(profile().Credits, before.Credits)
		equal(#profile().UnlockedEquipment, 0)
		equal(table.concat(profile().Loadout, ","), "Flashlight")
		equal(profile().Suit, "StandardSuit")
		task.wait(2)
	end)

	test("compra, escolhe o que levar e vê a mudança na tela", function()
		command("Grant", "/xp 8000")
		command("Grant", "/creditos 20000")
		command("Grant", "/dados 200")
		ShopController.open()
		for _, id in { "ContainmentPistol", "PortableShield", "MedicalKit", "MedicalKit", "NoiseMaker", "InsulatedGloves", "NightSuit" } do
			buy(id)
		end
		equal(profile().Inventory.MedicalKit, 2)
		for _, id in { "ContainmentPistol", "PortableShield", "MedicalKit", "NoiseMaker" } do
			take(id, true)
		end
		equal(table.concat(profile().Loadout, ","), "ContainmentPistol,PortableShield,MedicalKit,NoiseMaker")
		Network.fire("SetLoadoutItem", "MedicalKit", true)
		expectMessage(Texts.Notifications.LoadoutFull)
		-- A recusa precisa ser lida com a loja aberta.
		local notifications = playerGui.Notifications
		assert(notifications.DisplayOrder > playerGui.Shop.DisplayOrder, "o aviso fica atrás da loja")
		expect("o aviso sem fundo", function()
			return notifications.Message.BackgroundTransparency < 0.1
		end)
		ShopController.show("MedicalKit")
		task.wait(0.2)
		checkLayout(playerGui.Shop, "loja com compras")
		assert(hasText(playerGui.Shop, string.format(Texts.Shop.Stock, 2)), "sem o estoque")
		local strip = playerGui.Shop:FindFirstChild("Loadout", true)
		for index = 1, 4 do
			assert(strip:FindFirstChild(`Slot{index}`, true).Item:FindFirstChildWhichIsA("Model"), `espaço {index} vazio`)
		end
		equal(player:GetAttribute("Upgrades"), "InsulatedGloves")
		Screen.closeAny()
	end)

	test("o uniforme comprado veste o personagem na hora", function()
		local torso = player.Character.UpperTorso
		equal(torso.Color, AgentConfig.Suits.StandardSuit.Suit)
		Network.fire("WearSuit", "NightSuit")
		expect("o corpo não mudou de cor", function()
			return player.Character.UpperTorso.Color == AgentConfig.Suits.NightSuit.Suit
		end)
		local accent = AgentConfig.getColor(player:GetAttribute("AgentNumber"))
		expect("sem a cor do agente", function()
			local folder = player.Character:FindFirstChild("Uniform")
			for _, piece in if folder then folder:GetChildren() else {} do
				if piece.Color == accent then
					return true
				end
			end
			return false
		end)
	end)

	test("as opções valem na hora e ficam guardadas com o progresso", function()
		Preferences.set("MasterVolume", 50)
		Preferences.set("CreaturesVolume", 40)
		Preferences.set("FieldOfView", 90)
		Preferences.set("Brightness", 100)
		Preferences.set("MouseSensitivity", 60)
		Preferences.set("FieldOfView", 91)
		-- O grupo dos avisos já existe: a loja tocou nele.
		expect("o volume não mudou", function()
			return math.abs(SoundService.Interface.Volume - SoundConfig.Groups.Interface * 0.5) < 0.01
		end)
		expect("o campo de visão não mudou", function()
			return workspace.CurrentCamera.FieldOfView > 89
		end)
		assert(math.abs(Lighting.ExposureCompensation - AmbienceConfig.Lobby.Lighting.ExposureCompensation - 0.6) < 0.01, "claridade")
		assert(math.abs(UserInputService.MouseDeltaSensitivity - 0.6) < 0.01, "mouse")
		local panel = playerGui.MissionHUD.Vitals
		local before = panel.UIScale.Scale
		Preferences.set("InterfaceSize", 130)
		assert(math.abs(panel.UIScale.Scale / before - 1.3) < 0.01, "a interface não cresceu")
		task.wait(0.3)
		require(Controllers.SettingsController).open()
		task.wait(0.2)
		checkLayout(playerGui.Settings, "opções")
		Screen.closeAny()
		remotes.SetSetting:FireServer("Brightness", 33)
		remotes.SetSetting:FireServer("Hack", 1)
		task.wait(1.5)
		local saved = command("ReloadProfile").Settings
		equal(saved.CreaturesVolume, 40)
		equal(saved.FieldOfView, 90)
		equal(saved.Brightness, 100)
		equal(saved.Hack, nil)
		Preferences.reset()
		task.wait(1.2)
		equal(next(command("ReloadProfile").Settings), nil)
	end)

	test("correr sem segurar: um toque começa, e parar encerra", function()
		Preferences.set("SprintToggle", 1)
		command("Teleport", 0, 4)
		task.wait(0.5)
		local humanoid = player.Character.Humanoid
		-- Como os controles do Roblox: a direção, a cada quadro.
		local walking = RunService.RenderStepped:Connect(function()
			humanoid:Move(Vector3.zAxis)
		end)
		task.wait(0.3)
		MovementController.onSprintKey(true)
		MovementController.onSprintKey(false)
		expect("não começou a correr", function()
			return player:GetAttribute("IsSprinting") == true
		end, 1)
		walking:Disconnect()
		humanoid:Move(Vector3.zero)
		expect("continuou correndo parado", function()
			return player:GetAttribute("IsSprinting") ~= true
		end, 5)
		Preferences.set("SprintToggle", 0)
	end)

	test("na missão, chega com o que escolheu; o que não coube continua no estoque", function()
		Network.fire("CreateParty")
		task.wait(0.4)
		Network.fire("SelectMission", "BiologicalRecovery", "Small")
		task.wait(0.4)
		Network.fire("StartMission")
		expectPhase("InProgress", 60)
		waitForCharacter()
		-- Sozinho, o kit de revivificação fica com um dos dois espaços.
		expect(`inventário {player:GetAttribute("Inventory")}`, function()
			return player:GetAttribute("Inventory") == "ContainmentPistol,PortableShield,RevivalKit,MedicalKit,"
		end)
		expect("o estoque não baixou", function()
			return profile().Inventory.MedicalKit == 1
		end)
		equal(profile().Inventory.NoiseMaker, 1)
		equal(player.Character.UpperTorso.Color, AgentConfig.Suits.NightSuit.Suit)
	end)

	test("na missão, a loja não atende, e o menu só mostra o que serve lá", function()
		local credits = profile().Credits
		Network.fire("BuyProduct", "MedicalKit")
		Network.fire("SetLoadoutItem", "MedicalKit", false)
		task.wait(0.6)
		equal(profile().Credits, credits)
		equal(#profile().Loadout, 4)
		MenuController.toggle()
		task.wait(0.2)
		checkLayout(playerGui.Menu, "menu na missão")
		equal(hasText(playerGui.Menu, Texts.Menu.Shop), false)
		equal(hasText(playerGui.Menu, Texts.Menu.Settings), true)
		assert(hasText(playerGui.Menu, Texts.Menu.Running), "sem o aviso")
		MenuController.toggle()
		-- A luz da missão, com a escolha do jogador por cima.
		Preferences.set("Brightness", 0)
		expect("claridade na missão", function()
			return math.abs(Lighting.ExposureCompensation - AmbienceConfig.Mission.Lighting.ExposureCompensation + 0.6) < 0.01
		end)
		Preferences.set("Brightness", 50)
	end)

	test("a melhoria vale: as luvas encurtam o gerador, e o servidor aceita", function()
		local prompt = Harness.focus(findTarget("Generator"))
		local full = MissionConfig.HoldSeconds.Generator
		expect(`tempo {prompt.HoldDuration}`, function()
			return math.abs(prompt.HoldDuration - full * 0.9) < 0.01
		end)
		Harness.trigger(prompt)
		expect("não religou", function()
			return state:GetAttribute("IsPowered") == true
		end)
	end)

	test("sinalizar marca o lugar, o objeto e a criatura; direções inválidas, não", function()
		remotes.Ping:FireServer(Vector3.new(50, 0, 0))
		remotes.Ping:FireServer("frente")
		task.wait(2.2)
		equal(RevealController.count(pingSource), 0)
		local container = findTarget("SampleContainer")
		pingAt(Harness.getAnchor(container).Position, Texts.Objects.SampleContainer)
		command("GoToModule", "Extraction")
		task.wait(0.5)
		local position = player.Character.HumanoidRootPart.Position
		pingAt(position + Vector3.new(2, -3, -4), Texts.Ping.Here)
		command("SpawnObserver", position.X, position.Z - 8)
		command("StunObserver", 200)
		task.wait(2)
		pingAt(Vector3.new(position.X, position.Y + 1, position.Z - 8), Texts.Ping.Danger)
		command("ClearCreatures")
		expect("a marca ficou na tela", function()
			return RevealController.count(pingSource) == 0
		end, 9)
	end)

	test("o que não foi usado volta ao estoque ao embarcar, e o documento lido entra no arquivo", function()
		Harness.trigger(Harness.focus(findTarget("Document", 1)))
		expect("o documento não abriu", function()
			return playerGui.Document.Enabled
		end)
		local title = playerGui.Document:FindFirstChild("Title", true).Text
		Screen.closeAny()
		command("Advance", "CollectSamples", 3)
		task.wait(0.3)
		Harness.trigger(Harness.focus(findTarget("ExtractionPanel")))
		expectPhase("Extracting", 4)
		command("GoToModule", "Extraction")
		expectPhase("Results", 25)
		expect("o kit não voltou", function()
			return profile().Inventory.MedicalKit == 2
		end)
		-- O menu não pode fechar o resultado.
		expect("sem resultado", function()
			return playerGui.Results.Enabled
		end)
		MenuController.toggle()
		equal(playerGui.Results.Enabled, true)
		Harness.lookAt(nil)
		expectPhase(nil, 20)
		waitForCharacter()
		equal(#profile().DiscoveredDocuments, 1)
		ArchiveController.open("Documents")
		task.wait(0.2)
		assert(hasText(playerGui.Archive, title), `sem o documento {title}`)
		checkLayout(playerGui.Archive, "arquivo")
		Screen.closeAny()
		equal(playerGui:FindFirstChild("Title"), nil)
		local saved = command("ReloadProfile")
		equal(saved.Suit, "NightSuit")
		equal(#saved.Loadout, 4)
		equal(saved.Inventory.MedicalKit, 2)
	end)

	Harness.lookAt(nil)
	controls:Enable()
end
