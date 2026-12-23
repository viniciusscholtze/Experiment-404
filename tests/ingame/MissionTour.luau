-- Não testa nada: passa pelas telas da Etapa 06, parando em cada uma, para conferir o visual.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Harness = require(script.Parent.Parent.Harness)
local clientController = script.Parent.Parent.Parent.ClientController
local Network = require(clientController.Core.Network)
local Screen = require(clientController.UI.Screen)

local PAUSE = 14
local player = Players.LocalPlayer
local state = ReplicatedStorage.SessionState

local function command(name: string, first: any?, second: number?): any
	local _, result = Network.request("TestCommand", name, first, second)
	return result
end

local function view(name: string, index: number?)
	local position = command("GoTo", name, index or 1)
	if position then
		task.wait(0.6)
		Harness.lookAt(position)
	end
	return position
end

local function step(title: string, seconds: number?)
	print(`[TESTE] vista: {title}`)
	task.wait(seconds or PAUSE)
end

return function()
	repeat
		task.wait(1)
	until player.Character and command("Teleport", 0, 2)
	Harness.lookAt(Vector3.new(0, 4, -12))
	step("recepção")
	view("Terminal")
	task.wait(0.5)
	Network.fire("CreateParty")
	command("OpenTerminal")
	step("painel de missões")
	Screen.closeAny()
	Network.fire("SelectMission", "BiologicalRecovery", "Small")
	task.wait(0.5)
	Network.fire("StartMission")
	repeat
		task.wait(0.2)
	until state:GetAttribute("MissionPhase") == "Preparing"
	step("carregamento", 4)
	repeat
		task.wait(0.5)
	until state:GetAttribute("MissionPhase") == "InProgress" and player.Character
	task.wait(6)
	view("Generator")
	step("sala do gerador sem energia")
	command("Advance", "RestorePower")
	command("PowerOn")
	step("sala do gerador com energia", 8)
	view("Document")
	command("ShowDocument", "LastMessage")
	step("documento")
	Screen.closeAny()
	view("SampleContainer")
	command("Advance", "CollectSamples", 3)
	step("extração liberada", 8)
	local position = view("ExtractionPanel")
	local panel = Harness.findTargets(function(candidate)
		local anchor = candidate:FindFirstChild("PromptAnchor") :: BasePart?
		return anchor ~= nil and (anchor.Position - position).Magnitude < 0.5
	end)[1]
	Harness.trigger(Harness.focus(panel))
	step("alarme", 3)
	repeat
		task.wait(0.5)
	until state:GetAttribute("MissionPhase") == "Results"
	step("resultados", 4)
	Harness.lookAt(nil)
end
