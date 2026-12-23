-- Não testa nada: para em cada sala da planta fixa, para conferir o visual. As posições são
-- relativas ao centro do módulo, já com a rotação dele.
local Harness = require(script.Parent.Parent.Harness)
local clientController = script.Parent.Parent.Parent.ClientController
local Network = require(clientController.Core.Network)

local SECONDS_PER_VIEW = 12

local VIEWS = {
	-- Mais tempo: logo que o jogo abre, o Roblox ainda calcula as luzes.
	{ Module = "Entrance_1", From = { 5, 9 }, To = { -3, 4, -10 }, Seconds = 60 },
	{ Module = "CorridorCross_2", From = { 0, 10 }, To = { 0, 4, -12 } },
	{ Module = "CorridorStraight_6", From = { 1, 9 }, To = { 0, 3, -8 } },
	{ Module = "Infirmary_5", From = { -8, 8 }, To = { 12, 3, -6 } },
	{ Module = "Laboratory_8", From = { 20, 8 }, To = { -8, 3, -6 } },
	{ Module = "Containment_14", From = { -10, 20 }, To = { 4, 3, -6 } },
	{ Module = "SecurityRoom_9", From = { 5, 8 }, To = { -2, 4.5, -10 } },
	{ Module = "Archive_11", From = { 1, 10 }, To = { -1, 4, -10 } },
	{ Module = "Office_13", From = { 8, 9 }, To = { -5, 3, -7 } },
	{ Module = "Storage_3", From = { 1, 10 }, To = { -2, 3, -8 } },
	{ Module = "GeneratorRoom_4", From = { -5, 9 }, To = { 2, 3, -7 } },
	{ Module = "SecretRoom_16", From = { 4, 9 }, To = { -2, 4, -9 } },
	{ Module = "Extraction_17", From = { 2, 9 }, To = { -1, 4, -10 } },
	{ Module = "CorridorJunction_7", From = { 0, 10 }, To = { -3, 5, -6 } },
}

return function()
	repeat
		task.wait(1)
		local _, isPlaced = Network.request("TestCommand", "Teleport", 48, 122)
	until isPlaced == true
	for _, view in VIEWS do
		local module = workspace.ActiveMission:FindFirstChild(view.Module)
		local pivot = module:GetPivot()
		local from = pivot:PointToWorldSpace(Vector3.new(view.From[1], 3, view.From[2]))
		Network.request("TestCommand", "Teleport", from.X, from.Z)
		Harness.lookAt(pivot:PointToWorldSpace(Vector3.new(view.To[1], view.To[2], view.To[3])))
		Network.request("TestCommand", "Contaminate", -100)
		task.wait(view.Seconds or SECONDS_PER_VIEW)
	end
	Harness.lookAt(nil)
end
