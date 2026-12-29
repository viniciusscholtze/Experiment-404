-- Não testa nada: percorre um mapa sorteado, no escuro, com a reserva e com energia, para conferir a luz.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Harness = require(script.Parent.Parent.Harness)
local Network = require(script.Parent.Parent.Parent.ClientController.Core.Network)

local player = Players.LocalPlayer

local function command(name: string, first: any?, second: number?): any
	local _, result = Network.request("TestCommand", name, first, second)
	return result
end

local function step(title: string)
	task.wait(5)
	print(`[TESTE] vista: {title}`)
	-- O registro do Studio só é gravado aos blocos: estas linhas empurram o aviso para o disco.
	for line = 1, 60 do
		print(`[percurso] {title} {line} {string.rep(".", 120)}`)
	end
	task.wait(6)
end

-- Um módulo de cada tipo, com o Mode das luzes pedido, se houver.
local function visit(name: string, mode: string?): boolean
	for _, fixture in CollectionService:GetTagged("LightFixture") do
		local module = fixture:FindFirstAncestorWhichIsA("Model")
		while module and module.Parent ~= workspace.ActiveMission do
			module = module.Parent
		end
		if module and string.match(module.Name, "^(%a+)_") == name and (not mode or fixture:GetAttribute("Mode") == mode) then
			local at = module:GetPivot() * CFrame.new(0, 3, 9)
			command("Teleport", at.X, at.Z)
			Harness.lookAt((module:GetPivot() * CFrame.new(0, 3, -12)).Position)
			return true
		end
	end
	return false
end

return function()
	local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
	repeat
		task.wait(1)
	until player.Character and command("GetMapReport") and player:GetAttribute("Energy")
	controls:Disable()
	visit("CorridorStraight")
	-- O Roblox leva um tempo para calcular as luzes de um mapa novo.
	task.wait(12)
	step("corredor na reserva")
	command("PowerOn")
	step("corredor com energia")
	command("SetPower", 0)
	command("GoToModule", "Laboratory")
	step("sala sem energia")
	command("SetPower", 1)
	step("sala com energia")
	command("SetPower", 0)
	command("GoToModule", "Storage")
	Network.fire("UseItem", 2)
	step("com a lanterna")
	Harness.lookAt(nil)
	controls:Enable()
end
