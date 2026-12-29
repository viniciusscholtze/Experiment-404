--!strict
-- Resultado da missão, mostrado até a volta à base: à esquerda, o do grupo; à direita, o que este jogador
-- recebeu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Create = require(script.Parent.Parent.UI.Create)
local MissionConfig = require(ReplicatedStorage.Configurations.MissionConfig)
local Network = require(script.Parent.Parent.Core.Network)
local Panel = require(script.Parent.Parent.UI.Panel)
local Progression = require(ReplicatedStorage.Modules.Progression)
local Screen = require(script.Parent.Parent.UI.Screen)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

local GROUP_WIDTH = 0.5

-- Como em EconomyService.Payment.
type Line = { Id: string, Count: number, Credits: number, XP: number, ResearchData: number }
type Payment = {
	Reward: { Lines: { Line }, Credits: number, XP: number, ResearchData: number },
	XPBefore: number,
	XPAfter: number,
}

local ResultsController = {}

local state = ReplicatedStorage.SessionState

local function createColumn(name: string, x: number, parent: Instance): Frame
	return Create("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(x, 0),
		Size = UDim2.fromScale(GROUP_WIDTH - 0.02, 1),
		Parent = parent,
	}, { Create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
end

local function addTo(column: Frame, text: string, size: number, color: Color3, order: number): TextLabel
	local line = Panel.line(text, size, color)
	line.LayoutOrder = order
	-- Um nome comprido não pode invadir a outra coluna.
	line.AutomaticSize = Enum.AutomaticSize.None
	line.Size = UDim2.new(1, 0, 0, size + 3)
	line.TextTruncate = Enum.TextTruncate.AtEnd
	line.Parent = column
	return line
end

local function drawPayment(column: Frame, payment: Payment)
	local reward = payment.Reward
	addTo(column, Texts.Rewards.Title, 14, Theme.LightMuted, 1)
	if #reward.Lines == 0 then
		addTo(column, Texts.Rewards.Nothing, 17, Theme.LightMuted, 2)
		return
	end
	for index, line in reward.Lines do
		local count = if line.Count > 1 then `  x{line.Count}` else ""
		local gains = {}
		if line.Credits > 0 then
			table.insert(gains, `+{line.Credits}`)
		end
		table.insert(gains, `{line.XP} XP`)
		local row = Create("Frame", {
			Name = line.Id,
			LayoutOrder = 1 + index,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 21),
			Parent = column,
		}, { Panel.line(`{Texts.Rewards.Lines[line.Id]}{count}`, 17, Theme.Light) })
		local amount = Panel.line(table.concat(gains, "   "), 17, Theme.Energy)
		amount.AnchorPoint = Vector2.new(1, 0)
		amount.Position = UDim2.fromScale(1, 0)
		amount.TextXAlignment = Enum.TextXAlignment.Right
		amount.Parent = row
	end
	local total = string.format(Texts.Rewards.Total, reward.Credits, reward.XP, reward.ResearchData)
	addTo(column, total, 18, Theme.Light, 40)
	local level = Progression.getLevel(payment.XPAfter)
	if level > Progression.getLevel(payment.XPBefore) then
		addTo(column, string.format(Texts.Rewards.LevelUp, level), 22, Theme.Contamination, 41)
	end
end

function ResultsController.Start()
	local screen = Screen.new("Results", Texts.Mission.ResultsTitle, 940, 580)

	Network.on("MissionResults", function(results: any, payment: Payment?)
		screen.Body:ClearAllChildren()
		screen:setTitle(if results.IsSuccess then Texts.Mission.ResultsTitle else Texts.Mission.FailedTitle)
		local group = createColumn("Group", 0, screen.Body)
		if payment then
			drawPayment(createColumn("Payment", 1 - GROUP_WIDTH + 0.02, screen.Body), payment)
		end
		local function addLine(text: string, size: number, color: Color3, order: number): TextLabel
			return addTo(group, text, size, color, order)
		end
		addLine(MissionConfig.Missions[results.MissionId].Title, 22, Theme.Energy, 1)
		addLine(
			string.format("%s  %02d:%02d", Texts.Mission.ResultsTime, results.Seconds // 60, results.Seconds % 60),
			18,
			Theme.Light,
			2
		)
		local extracted = 0
		for index, member in results.Members do
			local isExtracted = member.Outcome == "Extracted"
			extracted += if isExtracted then 1 else 0
			local revives = if member.Revives > 0 then `   {Texts.Mission.ResultsRevives}: {member.Revives}` else ""
			addLine(
				`{member.Name}  –  {(Texts.Mission.Outcomes :: any)[member.Outcome]}{revives}`,
				17,
				if isExtracted then Theme.Light else Theme.LightMuted,
				3 + index
			)
		end
		addLine(`{Texts.Mission.ResultsTeam}  {extracted}/{#results.Members}`, 18, Theme.Light, 3)
		for index, objective in results.Objectives do
			local isDone = objective.Progress >= objective.Goal
			local count = if objective.Goal > 1 then `  {objective.Progress}/{objective.Goal}` else ""
			addLine(
				`{if isDone then "✓" else "–"}  {MissionConfig.Objectives[objective.Id].Title}{count}`,
				18,
				if isDone then Theme.Light else Theme.LightMuted,
				20 + index
			)
		end
		local returning = addLine("", 16, Theme.LightMuted, 50)
		screen:open()
		while returning.Parent and state:GetAttribute(SessionAttributes.MissionPhase) == "Results" do
			local endsAt = (state:GetAttribute(SessionAttributes.PhaseEndsAt) :: number?) or 0
			returning.Text = `{Texts.Mission.Returning} {math.max(0, math.ceil(endsAt - workspace:GetServerTimeNow()))} s`
			task.wait(0.25)
		end
		screen:close()
	end)
end

return ResultsController
