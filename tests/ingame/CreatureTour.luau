-- Não testa nada: mostra o Observador em cada estado, parando alguns segundos, para conferir o visual.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Harness = require(script.Parent.Parent.Harness)
local clientController = script.Parent.Parent.Parent.ClientController
local Network = require(clientController.Core.Network)

local player = Players.LocalPlayer

local function command(name: string, first: any?, second: number?): any
	local _, result = Network.request("TestCommand", name, first, second)
	return result
end

local function step(title: string, seconds: number)
	print(`[TESTE] vista: {title}`)
	task.wait(seconds)
end

local function fidget(seconds: number)
	local humanoid = (player.Character :: Model):FindFirstChildOfClass("Humanoid") :: Humanoid
	local started = os.clock()
	while os.clock() - started < seconds do
		local angle = (os.clock() - started) * 5
		humanoid:Move(Vector3.new(math.cos(angle), 0, math.sin(angle)) * 0.3)
		RunService.RenderStepped:Wait()
	end
	humanoid:Move(Vector3.zero)
end

return function()
	local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
	repeat
		task.wait(1)
	until player.Character and command("Teleport", 48, 52)
	controls:Disable()
	command("SetPower", 1)
	command("Teleport", 48, 46)
	Harness.lookAt(Vector3.new(48, 3.8, 32))
	for number, poses in { { "Sleeping", "Watching", "Suspicious", "Searching" }, { "Chasing", "AttackWindup", "Stunned", "Down" } } do
		for index, pose in poses do
			command("ShowPose", pose, index)
		end
		step(`posturas {number}`, 14)
		command("ClearPoses")
	end
	command("SetPower", 0)
	command("SpawnObserver", 48, 24)
	command("FaceObserver", 48, 44)
	step("no escuro", 12)
	command("SetPower", 1)
	fidget(6)
	step("depois da perseguição", 8)
	Harness.lookAt(nil)
	controls:Enable()
end
