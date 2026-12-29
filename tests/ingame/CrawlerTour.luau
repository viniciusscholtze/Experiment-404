-- Não testa nada: mostra o Rastejante em cada postura, os dutos e os acontecimentos, para conferir o visual.
local Players = game:GetService("Players")

local Harness = require(script.Parent.Parent.Harness)
local Network = require(script.Parent.Parent.Parent.ClientController.Core.Network)

local player = Players.LocalPlayer

local function command(name: string, first: any?, second: number?): any
	local _, result = Network.request("TestCommand", name, first, second)
	return result
end

local function step(title: string, seconds: number)
	print(`[TESTE] vista: {title}`)
	task.wait(seconds)
end

return function()
	local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
	repeat
		task.wait(1)
	until player.Character and command("Teleport", 48, 47)
	controls:Disable()
	command("SetPower", 1)
	Harness.lookAt(Vector3.new(48, 1.6, 36))
	for number, poses in { { "Patrolling", "Suspicious", "Chasing", "Dazzled" }, { "Attacking", "Down", "Stunned", "Sleeping" } } do
		for index, pose in poses do
			command("ShowCrawlerPose", pose, index)
		end
		task.wait(if number == 1 then 8 else 2)
		step(`rastejante {number}`, 6)
		command("ClearCrawlerPoses")
	end
	command("Teleport", 49, 52)
	Harness.lookAt(Vector3.new(43, 1.2, 45.4))
	task.wait(2)
	step("duto fechado", 5)
	command("EmergeAt", 43, 45)
	task.wait(2.1)
	step("saindo do duto", 5)
	command("ClearCreatures")
	command("Teleport", 48, 56)
	Harness.lookAt(Vector3.new(48, 3, 20))
	for _, kind in { "Blackout", "ChemicalLeak", "FalseAlarm", "Lockdown" } do
		command("StartEvent", kind)
		task.wait(1.5)
		command("SkipEventPhase")
		if kind == "ChemicalLeak" then
			for _, zone in game:GetService("CollectionService"):GetTagged("ContaminationZone") do
				if zone:IsDescendantOf(workspace) and zone.Parent.Name == "ChemicalLeak" then
					-- Da borda, olhando ao longo dela.
					command("Teleport", zone.Position.X, zone.Position.Z + zone.Size.Z / 2 - 3)
					Harness.lookAt(zone.Position)
				end
			end
			task.wait(4)
		end
		task.wait(4)
		step(`evento {kind}`, 5)
		command("StopEvents")
		task.wait(1)
	end
	Harness.lookAt(nil)
	controls:Enable()
end
