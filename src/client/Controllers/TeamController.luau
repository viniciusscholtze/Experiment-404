--!strict
--[[
	Informações da equipe durante a missão: a lista com a vida de cada colega e, sobre quem foi
	derrubado, um marcador visível através das paredes, que pulsa quando ele pede ajuda.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local AgentConfig = require(ReplicatedStorage.Configurations.AgentConfig)
local CharacterConfig = require(ReplicatedStorage.Configurations.CharacterConfig)
local Create = require(script.Parent.Parent.UI.Create)
local Life = require(script.Parent.Parent.Core.Life)
local Network = require(script.Parent.Parent.Core.Network)
local NotificationController = require(script.Parent.NotificationController)
local Panel = require(script.Parent.Parent.UI.Panel)
local ScreenScale = require(script.Parent.Parent.UI.ScreenScale)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

local UPDATE_SECONDS = 0.2
local MARGIN = 28
-- Acima de vida, energia e contaminação.
local LIST_BOTTOM = 170
local BAR_WIDTH = 120
local CALL_SECONDS = 4
local LOW_HEALTH = 0.3

type Row = { Frame: Frame, Number: TextLabel, Name: TextLabel, Status: TextLabel, Bar: Frame, Fill: Frame }
type Marker = { Gui: BillboardGui, Name: TextLabel, Detail: TextLabel }

local TeamController = {}

local localPlayer = Players.LocalPlayer
local rows: { [Player]: Row } = {}
local markers: { [Player]: Marker } = {}
local callingUntil: { [Player]: number } = {}
local list: Frame
local gui: ScreenGui

local function createRow(player: Player): Row
	local name = Panel.line(player.DisplayName, 17, Theme.Light)
	local status = Panel.line("", 14, Theme.LightMuted)
	for _, line in { name, status } do
		line.TextStrokeColor3 = Theme.Ink
		line.TextStrokeTransparency = 0.5
	end
	-- O número que está nas costas do uniforme, na mesma cor.
	local number = Panel.line("", 17, Theme.Light)
	number.FontFace = Theme.Number
	number.TextStrokeColor3 = Theme.Ink
	number.TextStrokeTransparency = 0.5
	number.LayoutOrder, name.LayoutOrder = 1, 2
	local header = Create("Frame", {
		Name = "Header",
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
	}, {
		Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		number,
		name,
	})
	status.LayoutOrder = 2
	local fill = Create("Frame", {
		Name = "Fill",
		BackgroundColor3 = Theme.Health,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	})
	local bar = Create("Frame", {
		Name = "Bar",
		LayoutOrder = 3,
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(BAR_WIDTH, 4),
	}, { fill })
	local frame = Create("Frame", {
		Name = player.Name,
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Parent = list,
	}, {
		Create("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
		header,
		status,
		bar,
	})
	return { Frame = frame, Number = number, Name = name, Status = status, Bar = bar, Fill = fill }
end

local function updateRow(player: Player)
	local row = rows[player]
	if not row then
		row = createRow(player)
		rows[player] = row
	end
	local status: string, color = "", Theme.LightMuted
	if Life.isExtracted(player) then
		status, color = Texts.Life.Extracted, Theme.Energy
	elseif Life.isEliminated(player) then
		status = Texts.Life.Eliminated
	elseif Life.isDowned(player) then
		status, color = `{Texts.Life.Downed}  {Life.getBleedLeft(player)}`, Theme.Danger
	end
	local agentNumber = (player:GetAttribute(SessionAttributes.AgentNumber) :: number?) or 1
	row.Number.Text = string.format("%02d", agentNumber)
	row.Number.TextColor3 = AgentConfig.getColor(agentNumber)
	row.Status.Text, row.Status.TextColor3 = status, color
	row.Status.Visible = status ~= ""
	row.Name.TextColor3 = if status ~= "" then color else Theme.Light
	row.Bar.Visible = status == ""
	local max = (player:GetAttribute(SessionAttributes.MaxHealth) :: number?) or CharacterConfig.MaxHealth
	local ratio = math.clamp(((player:GetAttribute(SessionAttributes.Health) :: number?) or max) / max, 0, 1)
	row.Fill.Size = UDim2.fromScale(ratio, 1)
	row.Fill.BackgroundColor3 = if ratio < LOW_HEALTH then Theme.Danger else Theme.Health
end

local function createMarker(player: Player): Marker
	local function line(size: number, color: Color3, y: number, height: number): TextLabel
		return Create("TextLabel", {
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.new(1, 0, 0, height),
			BackgroundTransparency = 1,
			FontFace = Theme.Label,
			TextSize = size,
			TextColor3 = color,
			TextStrokeColor3 = Theme.Ink,
			TextStrokeTransparency = 0.3,
		})
	end
	local name, detail = line(18, Theme.Light, 0, 22), line(15, Theme.Danger, 21, 18)
	name.Text = player.DisplayName
	local billboard = Create("BillboardGui", {
		Name = "DownedMarker",
		AlwaysOnTop = true,
		LightInfluence = 0,
		Size = UDim2.fromOffset(200, 44),
		StudsOffsetWorldSpace = Vector3.new(0, 1.6, 0),
		ResetOnSpawn = false,
		Parent = localPlayer:WaitForChild("PlayerGui"),
	}, { name, detail })
	return { Gui = billboard, Name = name, Detail = detail }
end

local function updateMarker(player: Player)
	local marker = markers[player]
	local root = Life.getRoot(player)
	if not (Life.isDowned(player) and root) then
		if marker then
			marker.Gui:Destroy()
			markers[player] = nil
		end
		return
	end
	if not marker then
		marker = createMarker(player)
		markers[player] = marker
	end
	marker.Gui.Adornee = root
	local distance = (workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude
	marker.Detail.Text = `{Life.getBleedLeft(player)} s   {math.round(distance)} m`
	local isCalling = os.clock() < (callingUntil[player] or 0)
	-- Alterna a cada duas atualizações.
	local isBright = isCalling and math.floor(os.clock() / (UPDATE_SECONDS * 2)) % 2 == 0
	marker.Name.TextColor3 = if isBright then Theme.Contamination else Theme.Light
	marker.Name.TextSize = if isCalling then 23 else 18
end

local function forget(player: Player)
	local row, marker = rows[player], markers[player]
	if row then
		row.Frame:Destroy()
	end
	if marker then
		marker.Gui:Destroy()
	end
	rows[player], markers[player], callingUntil[player] = nil, nil, nil
end

function TeamController.Start()
	-- No toque, o canto de baixo é do direcional.
	local isTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	list = Create("Frame", {
		Name = "Team",
		AnchorPoint = if isTouch then Vector2.new(1, 0) else Vector2.new(0, 1),
		Position = if isTouch then UDim2.new(1, -MARGIN, 0, 96) else UDim2.new(0, MARGIN, 1, -LIST_BOTTOM),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
	}, {
		Create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.Name }),
	})
	ScreenScale.attach(list)
	gui = Create("ScreenGui", {
		Name = "TeamHUD",
		ResetOnSpawn = false,
		Parent = localPlayer:WaitForChild("PlayerGui"),
	}, { list })

	Players.PlayerRemoving:Connect(forget)
	Network.on("HelpRequested", function(userId: number)
		local player = Players:GetPlayerByUserId(userId)
		if player then
			callingUntil[player] = os.clock() + CALL_SECONDS
			NotificationController.show("TeammateCalls", player.DisplayName)
		end
	end)

	while true do
		gui.Enabled = Life.isPlaying()
		for _, player in Players:GetPlayers() do
			if player ~= localPlayer then
				updateRow(player)
				updateMarker(player)
			end
		end
		task.wait(UPDATE_SECONDS)
	end
end

return TeamController
