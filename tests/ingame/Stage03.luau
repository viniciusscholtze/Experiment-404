-- Etapa 03: portas, painéis, coleta, uso e largada de itens, e tentativas de trapaça.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CharacterConfig = require(ReplicatedStorage.Configurations.CharacterConfig)
local InteractionConfig = require(ReplicatedStorage.Configurations.InteractionConfig)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Harness = require(script.Parent.Parent.Harness)
local clientController = script.Parent.Parent.Parent.ClientController
local Network = require(clientController.Core.Network)

local test, equal, waitUntil = Harness.test, Harness.equal, Harness.waitUntil
local focus, trigger = Harness.focus, Harness.trigger
local player = Players.LocalPlayer
local remotes = ReplicatedStorage.Remotes
local dynamicObjects = workspace.DynamicObjects
local slideSeconds = InteractionConfig.DoorSlideSeconds

local function command(name: string, first: number?, second: number?): any
	local ok, result = Network.request("TestCommand", name, first, second)
	assert(ok, `{name}: {result}`)
	return result
end

local function getRoot(): BasePart
	local character = player.Character or player.CharacterAdded:Wait()
	return character:WaitForChild("HumanoidRootPart")
end

local function teleport(x: number, z: number)
	equal(command("Teleport", x, z), true)
	task.wait(0.5)
end

local function inventory(): string
	return player:GetAttribute("Inventory") or ",,,,"
end

local function expectInventory(expected: string)
	assert(waitUntil(function()
		return inventory() == expected
	end, 2), `inventário "{inventory()}", esperado "{expected}"`)
end

local function expectMessage(key: string)
	local label = player.PlayerGui.Notifications.Message
	assert(waitUntil(function()
		return label.Text == Texts.Notifications[key] and label.TextTransparency < 0.2
	end, 2), `aviso "{label.Text}"`)
end

local function byLabel(interactionType: string, label: string): { Instance }
	return Harness.findTargets(function(target)
		return target:GetAttribute("InteractionType") == interactionType and target:GetAttribute("Label") == label
	end)
end

-- O item no mundo mais perto de um ponto.
local function getItem(itemId: string, x: number, z: number): Instance
	local best, bestDistance = nil, math.huge
	for _, item in dynamicObjects:GetChildren() do
		local distance = (Harness.getAnchor(item).Position * Vector3.new(1, 0, 1) - Vector3.new(x, 0, z)).Magnitude
		if item:GetAttribute("ItemId") == itemId and distance < bestDistance then
			best, bestDistance = item, distance
		end
	end
	assert(best, `nenhum {itemId} no mundo`)
	return best
end

local function getLeafShift(door: Instance): number
	local leaf = door:FindFirstChild("Leaf") :: Model
	return (leaf:GetPivot().Position - (leaf:GetAttribute("ClosedPivot") :: CFrame).Position).Magnitude
end

local function expectDoor(door: Instance, isOpen: boolean)
	assert(waitUntil(function()
		return door:GetAttribute("Open") == isOpen
	end, 2), `Open não virou {isOpen}`)
	task.wait(slideSeconds + 0.4)
	local offset = (door:FindFirstChild("Leaf") :: Instance):GetAttribute("SlideOffset") :: Vector3
	local expected = if isOpen then offset.Magnitude else 0
	assert(math.abs(getLeafShift(door) - expected) < 0.05, `folha em {getLeafShift(door)}, esperado {expected}`)
end

-- Altera o alcance do aviso a cada quadro, como faria um cliente adulterado.
local function cheatReach(prompt: ProximityPrompt, others: { ProximityPrompt }): () -> ()
	local connection = RunService.RenderStepped:Connect(function()
		prompt.MaxActivationDistance = 1000
		for _, other in others do
			other.MaxActivationDistance = 0
		end
	end)
	return function()
		connection:Disconnect()
	end
end

return function()
	local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
	controls:Disable()

	local door1, door2 = byLabel("Door", "Sala de treino 1")[1], byLabel("Door", "Sala de treino 2")[1]
	local panels = byLabel("Button", "Painel da sala 2")
	table.sort(panels, function(a, b)
		return Harness.getAnchor(a).Position.Z > Harness.getAnchor(b).Position.Z
	end)
	local outerPanel, innerPanel = panels[1], panels[2]

	test("a porta abre, deixa passar e fecha por dentro", function()
		command("SetDoor", 1, 0)
		teleport(-12, -38)
		local prompt = focus(door1)
		equal(prompt.ActionText, Texts.Actions.Open)
		trigger(prompt)
		expectDoor(door1, true)
		equal(prompt.ActionText, Texts.Actions.Close)
		local humanoid = getRoot().Parent:FindFirstChildOfClass("Humanoid") :: Humanoid
		local deadline = os.clock() + 1
		while os.clock() < deadline do
			humanoid:Move(Vector3.new(0, 0, -1))
			RunService.RenderStepped:Wait()
		end
		humanoid:Move(Vector3.zero)
		assert(getRoot().Position.Z < -46, `não passou: Z {getRoot().Position.Z}`)
		teleport(-12, -49)
		trigger(focus(door1))
		expectDoor(door1, false)
	end)

	test("o aviso na tela mostra a ação e o nome do objeto", function()
		command("SetDoor", 1, 0)
		teleport(-12, -38)
		focus(door1)
		task.wait(0.1)
		local panel = player.PlayerGui.Interaction.Prompt
		equal(panel.Visible, true)
		local texts = {}
		for _, descendant in panel:GetDescendants() do
			if descendant:IsA("TextLabel") then
				texts[descendant.Text] = true
			end
		end
		assert(texts[Texts.Actions.Open] and texts["Sala de treino 1"], "textos errados")
	end)

	test("a porta não fecha sobre alguém", function()
		command("SetDoor", 1, 1)
		task.wait(slideSeconds + 0.3)
		teleport(-11, -44)
		equal(command("SetDoor", 1, 0), "Obstructed")
		equal(command("IsDoorOpen", 1), true)
		teleport(-12, -38)
		equal(command("SetDoor", 1, 0), "")
		expectDoor(door1, false)
	end)

	test("clicar com a porta ainda se movendo não perde o pedido", function()
		command("SetDoor", 1, 0)
		task.wait(slideSeconds + 0.3)
		teleport(-12, -38)
		local prompt = focus(door1)
		trigger(prompt)
		task.wait(0.25)
		trigger(prompt)
		task.wait(slideSeconds * 2 + 0.6)
		expectDoor(door1, false)
	end)

	test("fechada com alguém na passagem, a porta se fecha assim que ele sai", function()
		command("SetDoor", 1, 1)
		task.wait(slideSeconds + 0.3)
		teleport(-11, -44)
		trigger(focus(door1))
		expectMessage("DoorObstructed")
		equal(command("IsDoorOpen", 1), true)
		teleport(-12, -38)
		expectDoor(door1, false)
	end)

	test("a porta trancada não abre e explica o motivo", function()
		command("SetDoor", 2, 0)
		teleport(11, -38)
		local prompt = focus(door2)
		equal(prompt.ActionText, Texts.Actions.TryOpen)
		trigger(prompt)
		expectMessage("DoorLocked")
		equal(command("IsDoorOpen", 2), false)
	end)

	test("o painel exige segurar a tecla e abre a porta do seu canal", function()
		teleport(17.5, -39)
		local prompt = focus(outerPanel)
		trigger(prompt, 0.3)
		task.wait(0.5)
		equal(command("IsDoorOpen", 2), false)
		trigger(focus(outerPanel))
		expectDoor(door2, true)
		equal(command("IsDoorOpen", 1), false)
		assert(waitUntil(function()
			return prompt.Enabled
		end, 3), "o painel não voltou a funcionar")
		trigger(focus(outerPanel))
		expectDoor(door2, false)
	end)

	test("um aviso atrás da parede não aparece", function()
		teleport(17.5, -41)
		Harness.lookAt(Harness.getAnchor(innerPanel).Position)
		task.wait(0.5)
		equal(Harness.getPrompt(innerPanel).MaxActivationDistance, 0)
		equal(Harness.isShown(Harness.getPrompt(innerPanel)), false)
	end)

	test("trapaça: acionar através da parede é recusado", function()
		teleport(17.5, -41)
		local prompt = Harness.getPrompt(innerPanel)
		local stop = cheatReach(prompt, { Harness.getPrompt(outerPanel), Harness.getPrompt(door2) })
		local fired = false
		local connection = prompt.Triggered:Connect(function()
			fired = true
		end)
		local ok, err = pcall(function()
			trigger(focus(innerPanel))
			task.wait(1)
		end)
		stop()
		connection:Disconnect()
		assert(ok, err)
		assert(fired, "o cliente nem chegou a acionar; o teste não provou nada")
		equal(command("IsDoorOpen", 2), false)
	end)

	test("trapaça: acionar de longe é recusado", function()
		teleport(-12, -15)
		local prompt = Harness.getPrompt(door1)
		local stop = cheatReach(prompt, {})
		Harness.lookAt(Harness.getAnchor(door1).Position)
		task.wait(1)
		trigger(prompt)
		task.wait(1)
		stop()
		equal(command("IsDoorOpen", 1), false)
	end)

	local hotbar = player.PlayerGui:WaitForChild("InventoryUI").Inventory.Slots

	test("pegar um item o tira do mundo e o mostra no inventário", function()
		teleport(-15, -53.5)
		local before = command("CountItems")
		trigger(focus(getItem("MedicalKit", -15, -58)))
		expectInventory(",,MedicalKit,,")
		equal(command("CountItems"), before - 1)
		assert(hotbar.Slot3.Item:FindFirstChild("MedicalKit"), "sem miniatura")
		equal(hotbar.Slot4.Category.Visible, true)
	end)

	test("usar o kit com a vida cheia não o gasta", function()
		Network.fire("UseItem", 3)
		expectMessage("HealthFull")
		expectInventory(",,MedicalKit,,")
	end)

	test("usar o kit cura e o gasta uma única vez, mesmo com pedidos repetidos", function()
		command("Damage", 80)
		task.wait(0.3)
		for _ = 1, 3 do
			Network.fire("UseItem", 3)
		end
		expectInventory(",,,,")
		task.wait(0.3)
		equal(player:GetAttribute("Health"), CharacterConfig.MaxHealth - 30)
		command("Heal", 100)
	end)

	test("com os espaços cheios, o item fica no mundo", function()
		teleport(-12, -53.5)
		trigger(focus(getItem("MedicalKit", -12, -58)))
		expectInventory(",,MedicalKit,,")
		teleport(-9, -53.5)
		trigger(focus(getItem("Decontaminant", -9, -58)))
		expectInventory(",,MedicalKit,Decontaminant,")
		command("SpawnKit", -16, -50)
		teleport(-16, -54)
		local before = command("CountItems")
		trigger(focus(getItem("MedicalKit", -16, -50)))
		expectMessage("InventoryFull")
		equal(command("CountItems"), before)
		expectInventory(",,MedicalKit,Decontaminant,")
	end)

	test("o descontaminante trata, e só quando há contaminação", function()
		Network.fire("UseItem", 4)
		expectMessage("NotContaminated")
		command("Contaminate", 70)
		task.wait(0.3)
		Network.fire("UseItem", 4)
		expectInventory(",,MedicalKit,,")
		task.wait(0.3)
		equal(player:GetAttribute("Contamination"), 10)
		command("Contaminate", -100)
	end)

	test("item de missão tem espaço próprio e não é gasto ao usar", function()
		teleport(12, -53.5)
		trigger(focus(getItem("BioSample", 12, -58)))
		expectInventory(",,MedicalKit,,BioSample")
		Network.fire("UseItem", 5)
		task.wait(0.5)
		expectInventory(",,MedicalKit,,BioSample")
	end)

	test("largar contra a parede deixa o item no chão, do lado de cá", function()
		teleport(12, -46)
		Harness.lookAt(Vector3.new(12, 4, 0))
		task.wait(0.5)
		Network.fire("DropItem", 5)
		expectInventory(",,MedicalKit,,")
		task.wait(0.3)
		local item = getItem("BioSample", 12, -46)
		local position = Harness.getAnchor(item).Position
		assert(position.Z < -44.5 and position.Z > -50, `Z {position.Z}`)
		assert(position.Y > 0.2 and position.Y < 1, `Y {position.Y}`)
		trigger(focus(item))
		expectInventory(",,MedicalKit,,BioSample")
	end)

	test("pedidos inválidos de usar e largar não mudam nada", function()
		task.wait(1.2)
		for _, name in { "UseItem", "DropItem" } do
			for _, value in { 0, 99, 2.5, "3" } :: { any } do
				remotes[name]:FireServer(value)
			end
			remotes[name]:FireServer()
		end
		task.wait(1.2)
		Network.fire("DropItem", 1)
		Network.fire("UseItem", 4)
		task.wait(0.5)
		expectInventory(",,MedicalKit,,BioSample")
	end)

	test("quem morre larga tudo onde estava", function()
		teleport(30, 20)
		local before = command("CountItems")
		local old = player.Character
		command("Damage", 1000)
		assert(waitUntil(function()
			return player.Character ~= old and player:GetAttribute("Health") == CharacterConfig.MaxHealth
		end, 15), "não renasceu")
		expectInventory(",,,,")
		equal(command("CountItems"), before + 2)
		for _, itemId in { "MedicalKit", "BioSample" } do
			local position = Harness.getAnchor(getItem(itemId, 30, 20)).Position
			assert((position - Vector3.new(30, position.Y, 20)).Magnitude < 4, `{itemId} em {position}`)
		end
		task.wait(1)
	end)

	Harness.lookAt(nil)
	controls:Enable()
end
