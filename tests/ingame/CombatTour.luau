-- Não testa nada: mostra cada arma e equipamento na mão, em primeira pessoa e de fora, parando
-- alguns segundos, para conferir o visual.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Harness = require(script.Parent.Parent.Harness)
local clientController = script.Parent.Parent.Parent.ClientController
local InventoryController = require(clientController.Controllers.InventoryController)
local Network = require(clientController.Core.Network)
local WeaponController = require(clientController.Controllers.WeaponController)

local player = Players.LocalPlayer
local SECONDS = 9

local function command(name: string, first: any?, second: number?): any
	local _, result = Network.request("TestCommand", name, first, second)
	return result
end

local function step(title: string, seconds: number?)
	print(`[TESTE] vista: {title}`)
	task.wait(seconds or SECONDS)
end

local function hold(slot: number, itemId: string)
	command("ClearInventory")
	command("GiveItem", itemId)
	InventoryController.select(slot)
	task.wait(0.8)
end

return function()
	local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
	repeat
		task.wait(1)
	until player.Character and command("Teleport", 48, 48)
	controls:Disable()
	command("SetPower", 1)
	Harness.lookAt(Vector3.new(48, 5, 30))
	-- A criatura vem de longe: há tempo de vê-la no radar antes de ela chegar.
	command("Teleport", 48, 100)
	command("SpawnObserver", 48, 40)
	command("ReleaseObserver")
	hold(2, "MotionDetector")
	step("detector", 9)
	command("Heal", 200)
	command("Teleport", 48, 48)
	command("SpawnObserver", 48, 30)
	command("FaceObserver", 48, 48)
	command("StunObserver", 500)
	Harness.lookAt(Vector3.new(48, 5, 30))
	hold(1, "ContainmentPistol")
	step("pistola")
	hold(1, "ExperimentalRifle")
	WeaponController.fire()
	step("rifle")
	hold(2, "PortableShield")
	step("escudo")
	command("Teleport", 48, 48)
	command("SpawnObserver", 48, 30)
	command("FaceObserver", 48, 48)
	command("StunObserver", 500)
	command("SetPower", 0)
	hold(2, "Flashlight")
	Network.fire("UseItem", 2)
	step("lanterna no escuro")
	command("SetPower", 1)
	Network.fire("UseItem", 2)
	-- De fora: a cópia presa ao personagem, com o braço erguido.
	hold(1, "ExperimentalRifle")
	player.CameraMode = Enum.CameraMode.Classic
	player.CameraMinZoomDistance, player.CameraMaxZoomDistance = 7, 7
	Harness.lookAt(nil)
	RunService:BindToRenderStep("TourOutside", Enum.RenderPriority.Last.Value, function()
		local viewmodel = workspace.CurrentCamera:FindFirstChild("Viewmodel")
		if viewmodel then
			viewmodel:Destroy()
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local position = (root.CFrame * CFrame.new(5, 1.5, -7)).Position
			workspace.CurrentCamera.CFrame = CFrame.lookAt(position, root.Position + Vector3.new(0, 0.6, 0))
		end
	end)
	step("rifle visto de fora", 10)
	RunService:UnbindFromRenderStep("TourOutside")
	controls:Enable()
end
