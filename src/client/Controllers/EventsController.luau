--!strict
--[[
	Avisos dos acontecimentos, no alto da tela: o nome, o lugar e o que fazer. Depois de alguns segundos
	a instrução some, e ficam o nome e o tempo que resta.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Create = require(script.Parent.Parent.UI.Create)
local ScreenScale = require(script.Parent.Parent.UI.ScreenScale)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

-- Abaixo da contagem da retirada.
local TOP = 78
local HINT_SECONDS = 9
local TICK_SECONDS = 0.2
local WARNING_COLOR = Color3.fromRGB(240, 186, 70)

type Notice = { Frame: Frame, Title: TextLabel, Hint: TextLabel, Entry: Instance, PhaseAt: number }

local EventsController = {}

local state = ReplicatedStorage.SessionState
local folder = ReplicatedStorage.Events
local notices: { [Instance]: Notice } = {}

local function line(name: string, font: Font, size: number, order: number): TextLabel
	return Create("TextLabel", {
		Name = name,
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		FontFace = font,
		TextSize = size,
		TextColor3 = Theme.Light,
		TextStrokeColor3 = Theme.Ink,
		TextStrokeTransparency = 0.35,
		TextWrapped = true,
		Text = "",
	})
end

local function update(notice: Notice)
	local kind = notice.Entry.Name
	local isWarning = notice.Entry:GetAttribute("Phase") == "Warning"
	local endsAt = (notice.Entry:GetAttribute("EndsAt") :: number?) or 0
	local seconds = math.max(0, math.ceil(endsAt - workspace:GetServerTimeNow()))
	-- Durante o aviso, os segundos contariam para o começo, e não para o fim: confundiria.
	notice.Title.Text = if isWarning then Texts.Events.Titles[kind] else `{Texts.Events.Titles[kind]}  {seconds}`
	notice.Title.TextColor3 = if isWarning then WARNING_COLOR else Theme.Danger
	local place = string.format(Texts.Events.Place, (notice.Entry:GetAttribute("Place") :: string?) or "")
	notice.Hint.Text = `{place}\n{(if isWarning then Texts.Events.Warnings else Texts.Events.Hints)[kind]}`
	notice.Hint.Visible = isWarning or os.clock() - notice.PhaseAt < HINT_SECONDS
end

function EventsController.Start()
	local list = Create("Frame", {
		Name = "List",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, TOP),
		Size = UDim2.fromOffset(520, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, {
		Create("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	ScreenScale.attach(list)
	local gui = Create("ScreenGui", {
		Name = "Events",
		ResetOnSpawn = false,
		DisplayOrder = 1,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	}, { list })

	local function updateVisibility()
		local phase = state:GetAttribute(SessionAttributes.MissionPhase)
		gui.Enabled = phase == "InProgress" or phase == "Extracting" or phase == "Boarding"
	end
	state:GetAttributeChangedSignal(SessionAttributes.MissionPhase):Connect(updateVisibility)
	updateVisibility()

	local function onAdded(entry: Instance)
		if not Texts.Events.Titles[entry.Name] then
			return
		end
		local title, hint = line("Title", Theme.Label, 22, 1), line("Hint", Theme.Body, 17, 2)
		local frame = Create("Frame", {
			Name = entry.Name,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Parent = list,
		}, { Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }), title, hint })
		local notice: Notice = { Frame = frame, Title = title, Hint = hint, Entry = entry, PhaseAt = os.clock() }
		notices[entry] = notice
		entry:GetAttributeChangedSignal("Phase"):Connect(function()
			notice.PhaseAt = os.clock()
			update(notice)
		end)
		update(notice)
	end
	folder.ChildAdded:Connect(onAdded)
	folder.ChildRemoved:Connect(function(entry)
		local notice = notices[entry]
		if notice then
			notices[entry] = nil
			notice.Frame:Destroy()
		end
	end)
	for _, entry in folder:GetChildren() do
		onAdded(entry)
	end

	while true do
		task.wait(TICK_SECONDS)
		for _, notice in notices do
			update(notice)
		end
	end
end

return EventsController
