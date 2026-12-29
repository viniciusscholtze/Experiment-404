-- Não testa nada: abre as telas da Etapa 11 e usa as habilidades, para conferir a aparência.
local Players = game:GetService("Players")

local Harness = require(script.Parent.Parent.Harness)
local clientController = script.Parent.Parent.Parent.ClientController
local AgentController = require(clientController.Controllers.AgentController)
local Network = require(clientController.Core.Network)
local Screen = require(clientController.UI.Screen)

local player = Players.LocalPlayer
local state = game:GetService("ReplicatedStorage").SessionState

local function command(name: string, first: any?, second: number?): any
	local _, result = Network.request("TestCommand", name, first, second)
	return result
end

local function step(title: string)
	task.wait(1.5)
	print(`[TESTE] vista: {title}`)
	-- O registro do Studio só é gravado aos blocos: estas linhas empurram o aviso para o disco.
	for line = 1, 60 do
		print(`[percurso] {title} {line} {string.rep(".", 120)}`)
	end
	task.wait(5)
end

return function()
	local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
	repeat
		task.wait(1)
	until player.Character and player:GetAttribute("Energy") and player:GetAttribute("Level")
	controls:Disable()

	local terminal = Harness.findTargets(function(target)
		return target.Name == "AgentTerminal"
	end)[1]
	local anchor = Harness.getAnchor(terminal)
	local stand = (anchor.CFrame * CFrame.new(1.5, 0, -8)).Position
	command("Teleport", stand.X, stand.Z)
	Harness.lookAt(anchor.Position - Vector3.new(0, 1, 0))
	step("terminal do agente")
	AgentController.open()
	step("agente novo")
	command("Grant", "/xp 900")
	command("Grant", "/creditos 1800")
	command("Grant", "/dados 12")
	command("SetClass", "engenheiro 2")
	Screen.closeAny()
	AgentController.open()
	step("agente com classe")
	Screen.closeAny()
	Network.fire("CreateParty")
	command("OpenTerminal")
	step("grupo com classe")
	Screen.closeAny()

	Network.fire("SelectMission", "BiologicalRecovery", "Small")
	task.wait(0.5)
	Network.fire("StartMission")
	repeat
		task.wait(0.5)
	until state:GetAttribute("MissionPhase") == "InProgress" and player.Character and command("GetMapReport")
	task.wait(8)
	command("PowerOn")
	command("GoToModule", "Laboratory")
	Harness.lookAt(player.Character.HumanoidRootPart.Position + Vector3.new(3, 1.5, -10))
	task.wait(12)
	step("laboratório com energia")
	command("SetClass", "explorador 5")
	command("GoToModule", "Extraction")
	task.wait(1)
	local position = player.Character.HumanoidRootPart.Position
	Harness.lookAt(position + Vector3.new(0, 1.5, -10))
	-- O Roblox leva um tempo para calcular as luzes de um lugar novo.
	task.wait(12)
	step("sala de extração")
	Network.fire("UseAbility")
	step("pulso do explorador")
	command("SpawnObserver", position.X, position.Z - 9)
	command("StunObserver", 200)
	command("SetClass", "cientista 3")
	Network.fire("UseAbility")
	step("scanner do cientista")
	command("ClearCreatures")
	command("Advance", "RestorePower", 1)
	command("Advance", "CollectSamples", 3)
	command("GoTo", "ExtractionPanel", 1)
	local panel = Harness.findTargets(function(target)
		return target:GetAttribute("Kind") == "ExtractionPanel"
	end)[1]
	task.wait(1)
	Harness.trigger(Harness.focus(panel))
	command("GoToModule", "Extraction")
	repeat
		task.wait(0.2)
	until state:GetAttribute("MissionPhase") == "Results"

	print("[TESTE] vista: resultado")
	for line = 1, 60 do
		print(`[percurso] resultado {line} {string.rep(".", 120)}`)
	end
	task.wait(5)
	Harness.lookAt(nil)
	controls:Enable()
end
