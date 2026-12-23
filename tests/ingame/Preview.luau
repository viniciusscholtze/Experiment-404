-- Não testa nada: para em alguns pontos, com o HUD todo visível, para conferir o visual.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Harness = require(script.Parent.Parent.Harness)
local clientController = script.Parent.Parent.Parent.ClientController
local Network = require(clientController.Core.Network)

local SECONDS_PER_VIEW = 45

local VIEWS = {
	{ X = 0, Z = -26, LookAt = Vector3.new(2, 4, -44) },
	{ X = 15.5, Z = -39, LookAt = Vector3.new(16.6, 4, -44) },
	{ X = -12, Z = -53, LookAt = Vector3.new(-12, 3.2, -58) },
}

return function()
	repeat
		task.wait(1)
		local _, isPlaced = Network.request("TestCommand", "Teleport", 0, 8)
	until isPlaced == true
	Network.request("TestCommand", "Damage", 35)
	Network.request("TestCommand", "Contaminate", 25)
	Network.request("TestCommand", "FillInventory")
	for index, view in VIEWS do
		Network.request("TestCommand", "Teleport", view.X, view.Z)
		Harness.lookAt(view.LookAt)
		print(`[TESTE] vista {index}`)
		task.wait(SECONDS_PER_VIEW)
	end
	Harness.lookAt(nil)
end
