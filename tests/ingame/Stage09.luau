-- Etapa 09, sozinho: derrubado, levantar-se com o próprio kit, e a missão fracassada.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Harness = require(script.Parent.Parent.Harness)
local LifeConfig = require(ReplicatedStorage.Configurations.LifeConfig)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local clientController = script.Parent.Parent.Parent.ClientController
local InventoryController = require(clientController.Controllers.InventoryController)
local Network = require(clientController.Core.Network)

local test, equal, waitUntil = Harness.test, Harness.equal, Harness.waitUntil
local player = Players.LocalPlayer
local playerGui = player.PlayerGui
local state = ReplicatedStorage.SessionState

local function command(name: string, first: any?, second: number?): any
	local ok, result = Network.request("TestCommand", name, first, second)
	assert(ok, `{name}: {result}`)
	return result
end

local function expect(message: string, condition: () -> boolean, timeout: number?)
	assert(waitUntil(condition, timeout or 4), message)
end

local function expectLife(expected: string?)
	expect(`estado {player:GetAttribute("LifeState")}, esperado {expected}`, function()
		return player:GetAttribute("LifeState") == expected
	end)
end

local function waitForMission()
	expect(`fase {state:GetAttribute("MissionPhase")}`, function()
		return state:GetAttribute("MissionPhase") == "InProgress"
	end, 60)
	expect("o servidor não reconheceu o personagem", function()
		return player.Character ~= nil and command("Teleport", 48, 96) == true
	end, 30)
end

-- Uma missão nova, com o jogador de pé e as quedas zeradas.
local function restart()
	command("AbortMission")
	task.wait(1)
	waitForMission()
	expect("sem o equipamento inicial", function()
		return InventoryController.findSlot("Flashlight") ~= nil
	end)
end

return function()
	local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
	controls:Disable()
	waitForMission()

	test("quem parte sozinho leva um kit de revivificação", function()
		restart()
		expect("sem kit", function()
			return InventoryController.findSlot(LifeConfig.ReviveItem) ~= nil
		end)
	end)

	test("um golpe fatal derruba: rasteja, sem arma na mão, e nada mais o fere", function()
		restart()
		command("GiveItem", "ContainmentPistol")
		InventoryController.select(1)
		expect("a pistola não foi para a mão", function()
			return player:GetAttribute("HeldItem") == "ContainmentPistol"
		end)
		local old = player.Character
		command("Damage", 1000)
		expectLife("Downed")
		equal(player.Character, old)
		task.wait(0.4)
		local life = command("GetLife")
		equal(life.IsDowned, true)
		equal(life.WalkSpeed, LifeConfig.CrawlSpeed)
		equal(life.HasTarget, true)
		equal(player:GetAttribute("HeldItem"), nil)
		equal(playerGui.Downed.Enabled, true)
		equal(playerGui.WeaponUI.Crosshair.Visible, false)
		equal(playerGui.Downed.Panel.Hint.Text, Texts.Life.SelfHint)
		command("Damage", 1000)
		command("Heal", 50)
		equal(command("GetLife").Health, 1)
		-- Um cliente adulterado tenta atirar e correr.
		local charges = player:GetAttribute("Charges")
		Network.fire("FireWeapon", Vector3.new(0, 0, -1))
		Network.fire("SetSprinting", true)
		task.wait(0.5)
		equal(player:GetAttribute("Charges"), charges)
		equal(command("GetLife").WalkSpeed, LifeConfig.CrawlSpeed)
		Network.fire("SetSprinting", false)
	end)

	test("sozinho, o próprio kit o levanta, gasto uma vez", function()
		restart()
		command("Damage", 1000)
		expectLife("Downed")
		local first = player:GetAttribute("BleedLeft")
		expect("o tempo não corre", function()
			return player:GetAttribute("BleedLeft") < first
		end)
		Network.fire("UseItem", InventoryController.findSlot(LifeConfig.ReviveItem))
		expectLife("Alive")
		local life = command("GetLife")
		equal(life.Health, LifeConfig.ReviveHealth)
		equal(life.HasTarget, false)
		expect("o kit não foi gasto", function()
			return InventoryController.findSlot(LifeConfig.ReviveItem) == nil
		end)
		equal(playerGui.Downed.Enabled, false)
		-- A proteção de quem acabou de se levantar é conferida em LifeTest, sem depender dos quadros.
		task.wait(LifeConfig.ProtectionSeconds)
		command("Damage", 10)
		equal(command("GetLife").Health, LifeConfig.ReviveHealth - 10)
	end)

	test("a criatura perde o interesse em quem caiu", function()
		restart()
		command("SetPower", 1)
		command("Teleport", 48, 52)
		command("SpawnObserver", 48, 30)
		command("FaceObserver", 48, 52)
		command("Damage", 1000)
		expectLife("Downed")
		task.wait(3)
		assert(command("GetObserver").State ~= "Chasing" and command("GetObserver").State ~= "Attacking", command("GetObserver").State)
	end)

	test("sem kit, a missão fracassa, a tela diz isso, e outra começa com tudo zerado", function()
		restart()
		command("ClearInventory")
		command("Damage", 1000)
		expectLife("Downed")
		expect("sem fim de missão", function()
			return state:GetAttribute("MissionPhase") == "Results"
		end, LifeConfig.TeamLostSeconds + 3)
		expect("sem resultados", function()
			return playerGui.Results.Enabled
		end)
		equal(playerGui.Results.Panel.Title.Text, Texts.Mission.FailedTitle)
		equal(playerGui.Downed.Enabled, false)
		waitForMission()
		equal(player:GetAttribute("LifeState"), nil)
		equal(command("GetLife").Health, 100)
	end)

	controls:Enable()
end
