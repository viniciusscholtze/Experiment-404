--!strict
-- O arquivo da A.R.C.: as criaturas que o agente já viu e os documentos que já leu. O resto fica em branco.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Button = require(script.Parent.Parent.UI.Button)
local Create = require(script.Parent.Parent.UI.Create)
local DocumentConfig = require(ReplicatedStorage.Configurations.DocumentConfig)
local ExperimentConfig = require(ReplicatedStorage.Configurations.ExperimentConfig)
local Layout = require(script.Parent.Parent.UI.Layout)
local Profile = require(script.Parent.Parent.Core.Profile)
local Screen = require(script.Parent.Parent.UI.Screen)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

local WIDTH, HEIGHT = 940, 660
local LIST, GAP = 290, 32

type Tab = "Creatures" | "Documents"

local ArchiveController = {}

local screen: Screen.Screen
local tab: Tab = "Creatures"
local shown: { [string]: string? } = {}

local creatures: { string } = {}
for id in ExperimentConfig.Experiments do
	table.insert(creatures, id)
end
table.sort(creatures, function(a, b)
	return ExperimentConfig.Experiments[a].Code < ExperimentConfig.Experiments[b].Code
end)
-- Na ordem da história.
local documents: { string } = {}
for id in DocumentConfig do
	table.insert(documents, id)
end
table.sort(documents, function(a, b)
	local first, second = DocumentConfig[a], DocumentConfig[b]
	return if first.Chapter ~= second.Chapter then first.Chapter < second.Chapter else a < b
end)

local function isKnown(profile: Profile.Snapshot, id: string): boolean
	return table.find(if tab == "Creatures" then profile.DiscoveredExperiments else profile.DiscoveredDocuments, id) ~= nil
end

local function getTitle(id: string, known: boolean): string
	if tab == "Creatures" then
		local experiment = ExperimentConfig.Experiments[id]
		return if known then `{experiment.Code}  ·  {experiment.Name}` else Texts.Agent.Unknown
	end
	return if known then DocumentConfig[id].Title else string.format(Texts.Archive.UnknownDocument, DocumentConfig[id].Chapter)
end

local function drawList(profile: Profile.Snapshot, draw: () -> ())
	local ids = if tab == "Creatures" then creatures else documents
	local found = 0
	local children: { Instance } = {}
	local tabs: { Instance } = {
		Create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	}
	for index, id in { "Creatures", "Documents" } :: { Tab } do
		table.insert(
			tabs,
			Button({
				Text = (Texts.Archive :: any)[id],
				Width = (LIST - 8) / 2,
				LayoutOrder = index,
				IsSelected = tab == id,
				OnActivated = function()
					tab = id
					draw()
				end,
			})
		)
	end
	table.insert(children, Create("Frame", { Name = "Tabs", LayoutOrder = 1, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40) }, tabs))
	for index, id in ids do
		local known = isKnown(profile, id)
		found += if known then 1 else 0
		local button = Button({
			Text = getTitle(id, known),
			LayoutOrder = 10 + index,
			IsSelected = shown[tab] == id,
			IsDisabled = not known,
			OnActivated = function()
				shown[tab] = id
				draw()
			end,
		})
		button.TextSize = 16
		button.Size = UDim2.new(1, 0, 0, 36)
		table.insert(children, button)
	end
	table.insert(children, Layout.heading(string.format(Texts.Archive.Count, found, #ids), 2))
	Layout.column(screen.Body, "List", 0, UDim.new(0, LIST), children)
end

local function drawDetail(profile: Profile.Snapshot)
	local id = shown[tab]
	local children: { Instance } = {}
	if not id or not isKnown(profile, id) then
		table.insert(children, Layout.text((Texts.Archive.Empty :: any)[tab], 17, Theme.LightMuted, 1))
	elseif tab == "Creatures" then
		local experiment = ExperimentConfig.Experiments[id]
		table.insert(children, Layout.label(`{experiment.Code}  ·  {experiment.Name}`, 26, Theme.Danger, 1))
		for index, field in Texts.Archive.Fields do
			table.insert(children, Layout.heading(field.Name, index * 10))
			table.insert(children, Layout.text((experiment :: any)[field.Id], 17, Theme.Light, index * 10 + 1))
			table.insert(children, Layout.spacer(2, index * 10 + 2))
		end
	else
		local document = DocumentConfig[id]
		table.insert(children, Layout.label(document.Title, 26, Theme.Light, 1))
		table.insert(children, Layout.text(document.Source, 15, Theme.LightMuted, 2))
		table.insert(children, Layout.spacer(4, 3))
		local body = Layout.text(document.Body, 19, Theme.Light, 4)
		body.LineHeight = 1.25
		table.insert(children, body)
	end
	local x = LIST + GAP
	Layout.column(screen.Body, "Detail", x, UDim.new(1, -x), children)
end

local function draw()
	screen.Body:ClearAllChildren()
	local profile = Profile.get()
	if not profile then
		Layout.text(Texts.Notifications.ProfileLoading, 18, Theme.Light, 1).Parent = screen.Body
		return
	end
	drawList(profile, draw)
	drawDetail(profile)
end

-- Abre no primeiro registro conhecido, se nenhum foi escolhido antes.
function ArchiveController.open(first: Tab?)
	tab = first or tab
	local profile = Profile.get()
	if profile then
		shown.Creatures = shown.Creatures or profile.DiscoveredExperiments[1]
		shown.Documents = shown.Documents or profile.DiscoveredDocuments[1]
	end
	screen:open()
	draw()
end

function ArchiveController.Init()
	screen = Screen.new("Archive", Texts.Archive.Title, WIDTH, HEIGHT)
end

function ArchiveController.Start()
	Profile.Changed:connect(function()
		if screen:isOpen() then
			draw()
		end
	end)
end

return ArchiveController
