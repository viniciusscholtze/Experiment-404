-- Não testa nada: mostra o uniforme, as posturas do derrubado e as mãos com cada item, parando alguns
-- segundos, para conferir o visual.
local Players = game:GetService("Players")

local Harness = require(script.Parent.Parent.Harness)
local clientController = script.Parent.Parent.Parent.ClientController
local AgentPoseController = require(clientController.Controllers.AgentPoseController)
local InventoryController = require(clientController.Controllers.InventoryController)
local Network = require(clientController.Core.Network)

local player = Players.LocalPlayer
local ITEMS = {
	"ContainmentPistol", "ExperimentalRifle", "Flashlight",
}

local function command(name: string, first: any?, second: number?): any
	local _, result = Network.request("TestCommand", name, first, second)
	return result
end

local function step(title: string, seconds: number)
	print(`[TESTE] vista: {title}`)
	task.wait(seconds)
end

local function hold(itemId: string)
	command("ClearInventory")
	command("GiveItem", itemId)
	task.wait(0.3)
	for slot, held in string.split(player:GetAttribute("Inventory") or "", ",") do
		if held == itemId then
			InventoryController.select(slot)
		end
	end
	task.wait(0.9)
end

return function()
	local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
	repeat
		task.wait(1)
	until player.Character and command("Teleport", 48, 52)
	controls:Disable()
	command("SetPower", 1)
	command("ClearInventory")
	-- O Roblox ainda calcula as luzes nos primeiros segundos.
	task.wait(8)
	command("Teleport", 48, 46)
	Harness.lookAt(Vector3.new(48, 2.6, 38))
	command("SpawnAgents", 3, 3)
	task.wait(1.5)
	task.wait(6)
	step("uniforme de frente", 5)
	command("TurnAgents", 0)
	step("uniforme de costas", 5)
	command("ClearAgents")
	Harness.lookAt(Vector3.new(48, 1.2, 38))
	for number, poses in { { "Crawling", "Helped" }, { "Helping", "Rising" } } do
		command("SpawnAgents", 2, 5)
		command("TurnAgents", 60)
		task.wait(0.6)
		for index, pose in poses do
			local agent = workspace.ActiveMission:WaitForChild(`Agent{index}`)
			-- Ancorado, não sai do lugar, mas conta como quem rasteja.
			if pose == "Crawling" then
				agent.PrimaryPart.AssemblyLinearVelocity = agent.PrimaryPart.CFrame.LookVector * 3
			end
			AgentPoseController.track(agent, function()
				return pose
			end)
		end
		step(`posturas do agente {number}`, 5)
		command("ClearAgents")
	end
	Harness.lookAt(Vector3.new(48, 5, 30))
	for _, itemId in ITEMS do
		hold(itemId)
		step(`na mão {itemId}`, 2.5)
	end
	-- A recarga: a mão esquerda traz a carga.
	hold("ContainmentPistol")
	command("GiveItem", "PistolCell")
	Network.fire("FireWeapon", Vector3.new(0, 0.3, -1).Unit)
	task.wait(1.2)
	Network.fire("ReloadWeapon")
	step("recarga", 4)
	Harness.lookAt(nil)
	controls:Enable()
end
