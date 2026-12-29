-- Não testa nada: abre as telas da Etapa 12, para conferir a aparência.
local Players = game:GetService("Players")

local Harness = require(script.Parent.Parent.Harness)
local clientController = script.Parent.Parent.Parent.ClientController
local Controllers = clientController.Controllers
local ArchiveController = require(Controllers.ArchiveController)
local InfoController = require(Controllers.InfoController)
local MenuController = require(Controllers.MenuController)
local Network = require(clientController.Core.Network)
local PartyController = require(Controllers.PartyController)
local Screen = require(clientController.UI.Screen)
local SettingsController = require(Controllers.SettingsController)
local ShopController = require(Controllers.ShopController)
local TitleController = require(Controllers.TitleController)

local player = Players.LocalPlayer
local state = game:GetService("ReplicatedStorage").SessionState

local function command(name: string, first: any?, second: number?): any
	local _, result = Network.request("TestCommand", name, first, second)
	return result
end

local function step(title: string, seconds: number?)
	task.wait(1)
	print(`[TESTE] vista: {title}`)
	-- O registro do Studio só é gravado aos blocos: estas linhas empurram o aviso para o disco.
	for line = 1, 60 do
		print(`[percurso] {title} {line} {string.rep(".", 120)}`)
	end
	task.wait(seconds or 4)
end

return function()
	local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
	repeat
		task.wait(1)
	until player.Character and player:GetAttribute("Energy") and player:GetAttribute("Level")
	task.wait(4)
	TitleController.open()
	step("inicial", 9)
	TitleController.close()
	task.wait(0.6)
	controls:Disable()
	local counter = Harness.findTargets(function(target)
		return target.Name == "ShopTerminal"
	end)[1]
	local anchor = Harness.getAnchor(counter)
	local stand = (anchor.CFrame * CFrame.new(-2, 0, -9)).Position
	command("Teleport", stand.X, stand.Z)
	Harness.lookAt(anchor.Position - Vector3.new(0, 1, 0))
	step("balcao")
	MenuController.toggle()
	step("menu")
	command("Grant", "/xp 2500")
	command("Grant", "/creditos 6000")
	command("Grant", "/dados 60")
	for _, id in { "ContainmentPistol", "PortableShield", "MedicalKit", "MedicalKit", "NoiseMaker", "SoftSoles", "HazardSuit" } do
		Network.fire("BuyProduct", id)
		task.wait(0.3)
	end
	for _, id in { "ContainmentPistol", "MedicalKit", "NoiseMaker" } do
		Network.fire("SetLoadoutItem", id, true)
		task.wait(0.3)
	end
	ShopController.show("ContainmentPistol")
	step("loja armas")
	ShopController.show("MedicalKit")
	Network.fire("SetLoadoutItem", "MedicalKit", true)
	step("loja medico")
	ShopController.show("SoftSoles")
	step("loja melhorias")
	ShopController.show("HazardSuit")
	step("loja aparencia")
	Network.fire("WearSuit", "HazardSuit")
	SettingsController.open()
	step("opcoes")
	InfoController.openHelp()
	step("ajuda")
	InfoController.openCredits()
	step("creditos")
	Screen.closeAny()
	Network.fire("CreateParty")
	task.wait(0.5)
	PartyController.open()
	step("grupo")
	Network.fire("SelectMission", "BiologicalRecovery", "Small")
	task.wait(0.4)
	Network.fire("StartMission")
	repeat
		task.wait(0.5)
	until state:GetAttribute("MissionPhase") == "InProgress" and player.Character
	task.wait(6)
	command("PowerOn")
	command("Advance", "RestorePower")
	command("GoToModule", "Extraction")
	task.wait(1)
	local position = player.Character.HumanoidRootPart.Position
	Harness.lookAt(position + Vector3.new(0, 0.5, -10))
	command("SpawnObserver", position.X, position.Z - 9)
	command("FaceObserver", position.X, position.Z)
	command("StunObserver", 200)
	task.wait(10)
	Network.fire("Ping", workspace.CurrentCamera.CFrame.LookVector)
	step("sinal")
	command("ClearCreatures")
	command("GoTo", "Document", 1)
	local document = Harness.findTargets(function(target)
		return target:GetAttribute("Kind") == "Document"
			and (Harness.getAnchor(target).Position - player.Character.HumanoidRootPart.Position).Magnitude < 9
	end)[1]
	if document then
		Harness.trigger(Harness.focus(document))
		task.wait(0.5)
	end
	Screen.closeAny()
	command("Advance", "CollectSamples", 3)
	command("GoTo", "ExtractionPanel", 1)
	task.wait(1)
	local panel = Harness.findTargets(function(target)
		return target:GetAttribute("Kind") == "ExtractionPanel"
	end)[1]
	Harness.trigger(Harness.focus(panel))
	command("GoToModule", "Extraction")
	repeat
		task.wait(0.2)
	until state:GetAttribute("MissionPhase") == nil
	Harness.lookAt(nil)
	task.wait(3)
	ArchiveController.open("Creatures")
	step("arquivo criaturas")
	ArchiveController.open("Documents")
	step("arquivo documentos")
	Screen.closeAny()
	controls:Enable()
end
