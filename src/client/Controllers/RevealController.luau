--!strict
--[[
	Marcas sobre o mundo. As das habilidades (scanner e pulso) e as que os colegas sinalizam vêm do servidor
	e atravessam as paredes. As
	das passivas são deste cliente e só mostram o que está à vista: o Cientista reconhece as criaturas, e o
	Explorador percebe os itens.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClassStats = require(ReplicatedStorage.Modules.ClassStats)
local Create = require(script.Parent.Parent.UI.Create)
local ExperimentConfig = require(ReplicatedStorage.Configurations.ExperimentConfig)
local InterfaceSound = require(script.Parent.Parent.Core.InterfaceSound)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local Life = require(script.Parent.Parent.Core.Life)
local Network = require(script.Parent.Parent.Core.Network)
local PingConfig = require(ReplicatedStorage.Configurations.PingConfig)
local Sight = require(ReplicatedStorage.Modules.Sight)
local Tags = require(ReplicatedStorage.Shared.Tags)
local Theme = require(script.Parent.Parent.UI.Theme)

type Mark = { Position: Vector3, Kind: string, Label: string }

local GUI_NAME = "Reveal"
local PASSIVE_SECONDS = 0.25
-- Itens a esta distância já mostram o próprio aviso de coleta.
local PICKUP_DISTANCE = 7
local COLORS = { Creature = Theme.Danger, Item = Theme.Energy, Objective = Theme.Contamination } :: { [string]: Color3 }

local RevealController = {}

local localPlayer = Players.LocalPlayer
-- Uma marca na tela e o ponto do mundo a que ela se prende.
type Shown = { Gui: BillboardGui, Attachment: Attachment, Label: TextLabel, Mark: Mark }
-- As marcas de cada origem: uma habilidade ou uma passiva.
local shown: { [string]: { Shown } } = {}
local generation: { [string]: number } = {}

local function clear(source: string)
	for _, entry in shown[source] or {} do
		entry.Gui:Destroy()
		entry.Attachment:Destroy()
	end
	shown[source] = nil
end

local function place(entry: Shown, mark: Mark)
	entry.Mark = mark
	entry.Attachment.WorldPosition = mark.Position
	local distance = (workspace.CurrentCamera.CFrame.Position - mark.Position).Magnitude
	entry.Label.Text = `{mark.Label}  {math.round(distance * 0.28)} m`
end

local function addMark(mark: Mark): Shown
	local attachment = Instance.new("Attachment")
	attachment.Parent = workspace.Terrain
	local color = COLORS[mark.Kind] or Theme.Light
	-- O texto dos itens fica embaixo do ponto, e o dos outros, em cima: um item costuma estar ao lado de um
	-- objetivo, e os textos se cobririam.
	local isBelow = mark.Kind == "Item"
	local label: TextLabel = Create("TextLabel", {
		Name = "Label",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, if isBelow then 36 else 0),
		Size = UDim2.new(1, 0, 0, 18),
		FontFace = Theme.Label,
		TextSize = 14,
		TextColor3 = color,
		TextStrokeColor3 = Theme.Ink,
		TextStrokeTransparency = 0.4,
	})
	local gui: BillboardGui = Create("BillboardGui", {
		Name = GUI_NAME,
		Adornee = attachment,
		AlwaysOnTop = true,
		LightInfluence = 0,
		Size = UDim2.fromOffset(190, 54),
		-- Direto no PlayerGui: uma pasta seria apagada quando o personagem renasce.
		ResetOnSpawn = false,
		Parent = localPlayer:WaitForChild("PlayerGui"),
	}, {
		Create("Frame", {
			Name = "Dot",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(9, 9),
			Rotation = 45,
			BackgroundColor3 = color,
			BorderSizePixel = 0,
		}),
		label,
	})
	local entry: Shown = { Gui = gui, Attachment = attachment, Label = label, Mark = mark }
	place(entry, mark)
	return entry
end

-- As mesmas marcas de antes, na mesma ordem? Então basta movê-las.
local function isSame(entries: { Shown }, marks: { Mark }): boolean
	if #entries ~= #marks then
		return false
	end
	for index, entry in entries do
		if entry.Mark.Label ~= marks[index].Label or entry.Mark.Kind ~= marks[index].Kind then
			return false
		end
	end
	return true
end

-- Mostra as marcas de uma origem no lugar das anteriores. Sem seconds, ficam até a próxima chamada.
local function show(source: string, marks: { Mark }, seconds: number?)
	local current = (generation[source] or 0) + 1
	generation[source] = current
	local entries = shown[source]
	if entries and isSame(entries, marks) then
		for index, entry in entries do
			place(entry, marks[index])
		end
	else
		clear(source)
		local added: { Shown } = {}
		for _, mark in marks do
			table.insert(added, addMark(mark))
		end
		shown[source] = added
	end
	if seconds then
		task.delay(seconds, function()
			if generation[source] == current then
				clear(source)
			end
		end)
	end
end

-- Quantas marcas estão na tela agora, por origem.
function RevealController.count(source: string): number
	return #(shown[source] or {})
end

local function findCreatures(eye: Vector3, range: number): { Mark }
	local marks: { Mark } = {}
	for _, model in CollectionService:GetTagged(Tags.Experiment) do
		local position = if model:IsA("Model") and model:IsDescendantOf(workspace) then model:GetPivot().Position else nil
		if not position or (position - eye).Magnitude > range or not Sight.isClear(eye, position, model) then
			continue
		end
		for _, profile in ExperimentConfig.Experiments do
			if profile.Model == model.Name then
				table.insert(marks, { Position = position + Vector3.new(0, 3, 0), Kind = "Creature", Label = `{profile.Code}  {profile.Name}` })
			end
		end
	end
	return marks
end

local function findItems(eye: Vector3, range: number): { Mark }
	local marks: { Mark } = {}
	for _, target in CollectionService:GetTagged(Tags.Interactable) do
		local itemId = target:GetAttribute("ItemId") :: string?
		if not itemId or not ItemConfig[itemId] or not target:IsA("Model") or not target:IsDescendantOf(workspace) then
			continue
		end
		local position = target:GetPivot().Position
		local distance = (position - eye).Magnitude
		if distance <= range and distance > PICKUP_DISTANCE and Sight.isClear(eye, position, target) then
			table.insert(marks, { Position = position + Vector3.new(0, 0.6, 0), Kind = "Item", Label = ItemConfig[itemId].Name })
		end
	end
	return marks
end

function RevealController.Start()
	Network.on("Reveal", function(source: string, marks: { Mark }, seconds: number?)
		show(source, marks, seconds)
		if string.sub(source, 1, #PingConfig.Source) == PingConfig.Source then
			InterfaceSound.ping()
		end
	end)
	while true do
		local camera = workspace.CurrentCamera
		local isAble = camera ~= nil and Life.getRoot(localPlayer) ~= nil and not Life.isDowned(localPlayer)
		local identify = if isAble then ClassStats.get(localPlayer, "IdentifyRange") else 0
		local resources = if isAble then ClassStats.get(localPlayer, "ResourceRange") else 0
		if identify > 0 or RevealController.count("Identify") > 0 then
			-- O scanner já marca todas: duas marcas na mesma criatura só confundem.
			local isScanning = RevealController.count("BioScan") > 0
			show("Identify", if identify > 0 and not isScanning then findCreatures(camera.CFrame.Position, identify) else {})
		end
		if resources > 0 or RevealController.count("Resources") > 0 then
			local isPulsing = RevealController.count("TrackingPulse") > 0
			show("Resources", if resources > 0 and not isPulsing then findItems(camera.CFrame.Position, resources) else {})
		end
		task.wait(PASSIVE_SECONDS)
	end
end

return RevealController
