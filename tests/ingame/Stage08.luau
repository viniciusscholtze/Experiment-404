-- Etapa 08: armas e equipamentos, na planta fixa. As posições são as da Etapa 07: a criatura em
-- (48, 30), o jogador em (48, 52), a porta do laboratório em (60, 48).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EquipmentConfig = require(ReplicatedStorage.Configurations.EquipmentConfig)
local ExperimentConfig = require(ReplicatedStorage.Configurations.ExperimentConfig)
local Harness = require(script.Parent.Parent.Harness)
local WeaponConfig = require(ReplicatedStorage.Configurations.WeaponConfig)
local clientController = script.Parent.Parent.Parent.ClientController
local InventoryController = require(clientController.Controllers.InventoryController)
local Network = require(clientController.Core.Network)
local WeaponController = require(clientController.Controllers.WeaponController)

local test, equal, waitUntil = Harness.test, Harness.equal, Harness.waitUntil
local player = Players.LocalPlayer
local OBSERVER = ExperimentConfig.Experiments.Observer
local PISTOL, RIFLE = WeaponConfig.ContainmentPistol, WeaponConfig.ExperimentalRifle

local function command(name: string, first: any?, second: number?): any
	local ok, result = Network.request("TestCommand", name, first, second)
	assert(ok, `{name}: {result}`)
	return result
end

local function charge(slot: number): number
	return tonumber(string.split(player:GetAttribute("Charges") or "", ",")[slot]) or 0
end

local function expect(message: string, condition: () -> boolean, timeout: number?)
	assert(waitUntil(condition, timeout or 2), message)
end

local function creature(): any
	return CollectionService:GetTagged("Experiment")[1]
end

-- Deixa o jogador só com estes itens, segurando o primeiro.
local function equip(slot: number, ...: string)
	command("ClearInventory")
	for _, itemId in { ... } do
		equal(command("GiveItem", itemId), true)
	end
	InventoryController.select(slot)
	local held = ...
	expect(`{held} não foi para a mão`, function()
		return player:GetAttribute("HeldItem") == held
	end)
	task.wait(0.3)
end

local function setup(x: number?, z: number?)
	command("Heal", 200)
	command("SetPower", 1)
	command("CloseDoorAt", 60, 48)
	equal(command("Teleport", x or 48, z or 52), true)
	command("SpawnObserver", 48, 30)
	command("FaceObserver", 48, 52)
	task.wait(1)
end

-- Com a criatura fora de ação: o barulho dos disparos a traria até o jogador.
local function setupSafely(x: number?, z: number?)
	setup(x, z)
	command("StunObserver", 200)
end

-- Mira em uma peça da criatura e dispara pelo mesmo caminho do clique.
local function shootAt(partName: string)
	Harness.lookAt(creature()[partName].Position)
	task.wait(0.25)
	-- A cabeça se mexe: corrige a mira no último instante.
	Harness.lookAt(creature()[partName].Position)
	task.wait()
	task.wait()
	WeaponController.fire()
end

return function()
	local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
	controls:Disable()

	test("a missão começa com uma lanterna, que acende, gasta bateria e apaga", function()
		expect(`inventário inicial: {player:GetAttribute("Inventory")}`, function()
			return player:GetAttribute("Inventory") == ",Flashlight,RevivalKit,,"
		end, 60)
		equal(charge(2), 100)
		Network.fire("UseItem", 2)
		expect("não acendeu", function()
			return workspace.CurrentCamera:FindFirstChild("FlashlightBeam") ~= nil
		end)
		expect("não gastou bateria", function()
			return charge(2) < 100
		end, 6)
		Network.fire("UseItem", 2)
		expect("não apagou", function()
			return workspace.CurrentCamera:FindFirstChild("FlashlightBeam") == nil
		end)
		-- Descarregada, ela se apaga sozinha e não volta a acender logo.
		command("SetCharge", 2, 50)
		Network.fire("UseItem", 2)
		task.wait(0.3)
		command("SetCharge", 2, 0.1)
		expect("continuou acesa sem bateria", function()
			return player:GetAttribute("IsFlashlightOn") == nil
		end)
		Network.fire("UseItem", 2)
		task.wait(0.5)
		equal(player:GetAttribute("IsFlashlightOn"), nil)
	end)

	test("a arma vai para a mão: visível para o jogador e para os outros", function()
		equip(1, "ContainmentPistol")
		equal(charge(1), 4)
		assert(workspace.CurrentCamera:FindFirstChild("Viewmodel"), "sem item em primeira pessoa")
		equal(player.PlayerGui.WeaponUI.Crosshair.Visible, true)
		-- A mão envolve o cabo: fica a menos de meio stud do centro da arma.
		local viewmodel = workspace.CurrentCamera.Viewmodel
		local glove = viewmodel:WaitForChild("Right", 5)
		assert(glove and viewmodel:FindFirstChild("Sleeve"), "sem mão em primeira pessoa")
		task.wait(0.5)
		local reach = (glove:GetPivot().Position - viewmodel:GetPivot().Position).Magnitude
		assert(reach < 0.5, `mão a {reach} studs da arma`)
		local held = command("GetHeldModel")
		equal(held.ItemId, "ContainmentPistol")
		assert(held.Distance < 3, `a {held.Distance} studs do corpo`)
		equal(held.HasArm, true)
		InventoryController.select(3)
		expect("continuou na mão", function()
			return command("GetHeldModel") == nil and workspace.CurrentCamera:FindFirstChild("Viewmodel") == nil
		end)
		equal(player.PlayerGui.WeaponUI.Crosshair.Visible, false)
	end)

	test("o disparo sai de onde o jogador enxerga", function()
		setup()
		equip(1, "ContainmentPistol")
		local worst = 0
		for _ = 1, 12 do
			local eye = command("GetEye")
			local camera = workspace.CurrentCamera.CFrame
			local offset = camera.Position - Vector3.new(eye.X, eye.Y, eye.Z)
			-- A câmera fica um pouco atrás, na linha da mira; só o desvio para os lados conta.
			worst = math.max(worst, (offset - camera.LookVector * offset:Dot(camera.LookVector)).Magnitude)
			task.wait(0.4)
		end
		assert(worst < 0.25, `até {worst} studs de diferença`)
	end)

	test("um tiro no corpo atordoa a criatura e gasta uma carga", function()
		setup()
		equip(1, "ContainmentPistol")
		shootAt("HumanoidRootPart")
		expect("não atordoou", function()
			return command("GetObserver").State == "Stunned"
		end)
		equal(charge(1), 3)
		local status = command("GetObserverHealth")
		equal(status.Health, OBSERVER.Health - PISTOL.Damage)
		assert(status.StunnedFor > PISTOL.StunSeconds - 1.5 and status.StunnedFor <= PISTOL.StunSeconds, status.StunnedFor)
	end)

	test("no olho, o rifle causa o dobro de dano; no corpo, a criatura vem atrás de quem disparou", function()
		setup(48, 48)
		equip(1, "ExperimentalRifle")
		shootAt("HumanoidRootPart")
		expect("não causou dano", function()
			return command("GetObserverHealth").Health == OBSERVER.Health - RIFLE.Damage
		end)
		assert(command("GetObserver").State ~= "Patrolling", "ignorou o disparo")
		setup(48, 44)
		task.wait(0.3)
		shootAt("Eye")
		expect(`vida {command("GetObserverHealth").Health}`, function()
			return command("GetObserverHealth").Health == OBSERVER.Health - RIFLE.Damage * RIFLE.WeakSpotMultiplier
		end)
	end)

	test("a porta fechada segura o disparo", function()
		setup(68, 48)
		command("SpawnObserver", 48, 48)
		equal(command("IsDoorOpenAt", 60, 48), false)
		equip(1, "ExperimentalRifle")
		shootAt("HumanoidRootPart")
		expect("não disparou", function()
			return charge(1) == 3
		end)
		equal(command("GetObserverHealth").Health, OBSERVER.Health)
	end)

	test("pedidos adiantados, repetidos ou forjados não disparam", function()
		setupSafely()
		equip(1, "ContainmentPistol")
		for _ = 1, 4 do
			Network.fire("FireWeapon", Vector3.new(0, 0, 1))
		end
		task.wait(0.6)
		equal(charge(1), 3)
		task.wait(1)
		for _, forged in { Vector3.new(0, 0, 500), Vector3.new(0 / 0, 0, 0), "tudo" } :: { any } do
			Network.fire("FireWeapon", forged)
		end
		task.wait(0.5)
		equal(charge(1), 3)
		-- Sem a arma na mão, nada acontece.
		InventoryController.select(2)
		task.wait(1)
		Network.fire("FireWeapon", Vector3.new(0, 0, 1))
		task.wait(0.5)
		equal(charge(1), 3)
	end)

	test("vazia, não dispara; recarregar leva tempo e gasta uma carga do inventário", function()
		setupSafely()
		equip(1, "ContainmentPistol", "PistolCell")
		command("SetCharge", 1, 0)
		task.wait(0.3)
		Network.fire("FireWeapon", Vector3.new(0, 0, 1))
		task.wait(0.3)
		equal(charge(1), 0)
		-- O clique com a arma vazia começa a recarga; trocar de item a interrompe, sem gastar.
		WeaponController.fire()
		expect("não começou a recarregar", function()
			return player:GetAttribute("IsReloading") == true
		end)
		InventoryController.select(2)
		expect("não interrompeu", function()
			return player:GetAttribute("IsReloading") == nil
		end)
		InventoryController.select(1)
		task.wait(PISTOL.ReloadSeconds + 0.3)
		equal(charge(1), 0)
		equal(player:GetAttribute("Inventory"), "ContainmentPistol,,PistolCell,,")
		WeaponController.reload()
		task.wait(PISTOL.ReloadSeconds * 0.6)
		equal(charge(1), 0)
		expect("não recarregou", function()
			return charge(1) == 4
		end, 3)
		equal(player:GetAttribute("Inventory"), "ContainmentPistol,,,,")
	end)

	test("a arma largada guarda as cargas que tinha", function()
		setupSafely()
		equip(1, "ContainmentPistol")
		command("SetCharge", 1, 2)
		Network.fire("DropItem", 1)
		expect("não largou", function()
			return player:GetAttribute("Inventory") == ",,,,"
		end)
		equal(command("CountFloatingItems"), 0)
		local target = Harness.findTargets(function(item)
			return item:GetAttribute("ItemId") == "ContainmentPistol"
		end)[1]
		Harness.trigger(Harness.focus(target))
		expect("não pegou de volta", function()
			return player:GetAttribute("HeldItem") == "ContainmentPistol"
		end)
		equal(charge(1), 2)
	end)

	test("dano suficiente derruba a criatura, que depois se levanta inteira", function()
		setup(48, 44)
		-- Parada, a mira não erra; menos que a queda, para dar para distinguir as duas.
		command("StunObserver", 30)
		equip(1, "ExperimentalRifle")
		for _ = 1, 4 do
			shootAt("Eye")
			task.wait(RIFLE.FireSeconds)
		end
		local status = command("GetObserverHealth")
		assert(status.IsDown, `de pé, com {status.Health} de vida`)
		assert(status.StunnedFor > OBSERVER.DownSeconds - 6, status.StunnedFor)
		equal(creature().Eye.GazeOrigin.Gaze.Enabled, false)
		command("WakeObserver", 0.5)
		expect("não se levantou", function()
			return not command("GetObserverHealth").IsDown
		end, 4)
		equal(command("GetObserverHealth").Health, OBSERVER.Health)
		equal(creature().Eye.GazeOrigin.Gaze.Enabled, true)
	end)

	test("o escudo segura golpes de frente, e só de frente, até quebrar", function()
		setup(48, 60)
		equip(2, "PortableShield")
		Harness.lookAt(Vector3.new(48, 4, 30))
		task.wait(0.6)
		local health = player:GetAttribute("Health")
		equal(command("StrikeFrom", 48, 70), false)
		expect("golpe pelas costas não feriu", function()
			return player:GetAttribute("Health") == health - 10
		end)
		for left = 2, 0, -1 do
			equal(command("StrikeFrom", 48, 50), true)
			task.wait(0.2)
			equal(charge(2), left)
		end
		equal(player:GetAttribute("Health"), health - 10)
		equal(player:GetAttribute("Inventory"), ",,,,")
		equal(command("StrikeFrom", 48, 50), false)
	end)

	test("a criatura que ataca o escudo fica atordoada", function()
		setup(48, 35)
		equip(2, "PortableShield")
		Harness.lookAt(Vector3.new(48, 4, 30))
		expect("o escudo não foi usado", function()
			return charge(2) == 2
		end, 12)
		equal(player:GetAttribute("Health"), 100)
		local history = command("GetObserver").History
		assert(string.find(history, "Attacking Stunned"), history)
	end)

	test("o detector mostra quem se mexe, e ignora quem está parado", function()
		setup(48, 60)
		equip(2, "MotionDetector")
		local dial = player.PlayerGui.DetectorUI.Detector.Dial
		equal(player.PlayerGui.DetectorUI.Detector.Visible, true)
		task.wait(1.5)
		equal(dial:FindFirstChild("Blip"), nil)
		command("ReleaseObserver")
		expect("não mostrou a criatura andando", function()
			return dial:FindFirstChild("Blip") ~= nil
		end, 5)
		assert(charge(2) < 100, "não gastou bateria")
		InventoryController.select(1)
		expect("continuou aberto", function()
			return not player.PlayerGui.DetectorUI.Detector.Visible
		end)
	end)

	test("o dispositivo de distração atrai a criatura e some no fim", function()
		-- Do sul do corredor, lança para o norte, e a criatura desce até lá.
		setup(48, 84)
		equip(3, "NoiseMaker")
		Harness.lookAt(Vector3.new(48, 4, 30))
		task.wait(0.5)
		local before = command("CountItems")
		Network.fire("UseItem", 3)
		expect("continuou no inventário", function()
			return player:GetAttribute("Inventory") == ",,,,"
		end)
		equal(command("CountItems"), before + 1)
		expect(`não foi investigar: {command("GetObserver").State}`, function()
			return command("GetObserver").Z > 45
		end, 9)
		expect("o dispositivo não sumiu", function()
			return command("CountItems") == before
		end, EquipmentConfig.NoiseMaker.Seconds + 2)
	end)

	Harness.lookAt(nil)
	controls:Enable()
end
