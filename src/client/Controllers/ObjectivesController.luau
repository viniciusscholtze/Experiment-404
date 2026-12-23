--!strict
-- Lista de objetivos da partida e a contagem da retirada. A lista fica à esquerda: o canto direito
-- é da lista de jogadores do Roblox.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Create = require(script.Parent.Parent.UI.Create)
local MissionConfig = require(ReplicatedStorage.Configurations.MissionConfig)
local Panel = require(script.Parent.Parent.UI.Panel)
local ScreenScale = require(script.Parent.Parent.UI.ScreenScale)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

local MARGIN = 28
-- Abaixo dos botões do Roblox, no canto superior esquerdo.
local LIST_TOP = 96
local ACTIVE_PHASES = { InProgress = true, Extracting = true, Boarding = true }

local ObjectivesController = {}

local localPlayer = Players.LocalPlayer
local state = ReplicatedStorage.SessionState
local folder = ReplicatedStorage.Objectives
local list: Frame
local timer: TextLabel
local isRefreshing = false

local function getPhase(): string
	return (state:GetAttribute(SessionAttributes.MissionPhase) :: string?) or ""
end

local function getOrder(entry: Instance): number
	return (entry:GetAttribute("Order") :: number?) or 0
end

local function addLine(text: string, size: number, color: Color3, order: number)
	local line = Panel.line(text, size, color)
	line.LayoutOrder = order
	line.TextXAlignment = Enum.TextXAlignment.Left
	line.TextStrokeColor3 = Theme.Ink
	line.TextStrokeTransparency = 0.5
	line.Parent = list
end

local function draw()
	for _, child in list:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	local entries = folder:GetChildren()
	local isPrimaryDone, hasSecondary = #entries > 0, false
	addLine(Texts.Mission.Primary, 14, Theme.LightMuted, 0)
	for _, entry in entries do
		local config = MissionConfig.Objectives[entry.Name]
		local goal = (entry:GetAttribute("Goal") :: number?) or 1
		local progress = (entry:GetAttribute("Progress") :: number?) or 0
		local isPrimary, isDone = entry:GetAttribute("IsPrimary") == true, entry:GetAttribute("IsDone") == true
		if isPrimary then
			isPrimaryDone = isPrimaryDone and isDone
		elseif not hasSecondary then
			hasSecondary = true
			addLine(Texts.Mission.Secondary, 14, Theme.LightMuted, 100)
		end
		local count = if goal > 1 then `  {progress}/{goal}` else ""
		addLine(
			`{if isDone then "✓  " else ""}{config.Title}{count}`,
			if isPrimary then 19 else 17,
			if isDone then Theme.Energy else Theme.Light,
			(if isPrimary then 10 else 110) + getOrder(entry)
		)
	end
	if isPrimaryDone then
		addLine(Texts.Mission.Extract, 19, Theme.Contamination, 90)
	end
end

local function refresh()
	if not isRefreshing then
		isRefreshing = true
		task.defer(function()
			isRefreshing = false
			draw()
		end)
	end
end

local function updateTimer()
	local phase = getPhase()
	local endsAt = state:GetAttribute(SessionAttributes.PhaseEndsAt) :: number?
	timer.Visible = endsAt ~= nil and (phase == "Extracting" or phase == "Boarding")
	if endsAt then
		local seconds = math.max(0, math.ceil(endsAt - workspace:GetServerTimeNow()))
		local title = if phase == "Boarding" then Texts.Mission.Boarding else Texts.Mission.Arriving
		timer.Text = `{title}  {seconds}`
	end
end

function ObjectivesController.Start()
	list = Create("Frame", {
		Name = "List",
		Position = UDim2.fromOffset(MARGIN, LIST_TOP),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
	}, {
		Create("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			Padding = UDim.new(0, 5),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local function message(name: string, position: UDim2, font: Font, size: number, color: Color3): TextLabel
		return Create("TextLabel", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = position,
			Size = UDim2.fromOffset(600, 44),
			BackgroundTransparency = 1,
			FontFace = font,
			TextSize = size,
			TextColor3 = color,
			TextStrokeColor3 = Theme.Ink,
			TextStrokeTransparency = 0.3,
			Text = "",
			Visible = false,
		})
	end
	timer = message("Timer", UDim2.new(0.5, 0, 0, MARGIN), Theme.Number, 28, Theme.Danger)
	local waiting = message("Extracted", UDim2.fromScale(0.5, 0.16), Theme.Label, 22, Theme.Light)
	waiting.Text = Texts.Mission.Extracted
	for _, element in { list, timer, waiting } :: { GuiObject } do
		ScreenScale.attach(element)
	end
	local gui = Create("ScreenGui", {
		Name = "Objectives",
		ResetOnSpawn = false,
		Parent = localPlayer:WaitForChild("PlayerGui"),
	}, { list, timer, waiting })

	local function updateVisibility()
		gui.Enabled = ACTIVE_PHASES[getPhase()] == true
		waiting.Visible = localPlayer:GetAttribute(SessionAttributes.IsExtracted) == true
	end
	state:GetAttributeChangedSignal(SessionAttributes.MissionPhase):Connect(updateVisibility)
	localPlayer:GetAttributeChangedSignal(SessionAttributes.IsExtracted):Connect(updateVisibility)
	updateVisibility()

	local function watch(entry: Instance)
		entry.AttributeChanged:Connect(refresh)
		refresh()
	end
	folder.ChildAdded:Connect(watch)
	folder.ChildRemoved:Connect(refresh)
	for _, entry in folder:GetChildren() do
		watch(entry)
	end

	while true do
		updateTimer()
		task.wait(0.2)
	end
end

return ObjectivesController
