--!strict
-- Resultado da missão, mostrado até a volta à base.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Create = require(script.Parent.Parent.UI.Create)
local MissionConfig = require(ReplicatedStorage.Configurations.MissionConfig)
local Network = require(script.Parent.Parent.Core.Network)
local Panel = require(script.Parent.Parent.UI.Panel)
local Screen = require(script.Parent.Parent.UI.Screen)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

local ResultsController = {}

local state = ReplicatedStorage.SessionState

function ResultsController.Start()
	local screen = Screen.new("Results", Texts.Mission.ResultsTitle, 620, 580)

	local function addLine(text: string, size: number, color: Color3, order: number): TextLabel
		local line = Panel.line(text, size, color)
		line.LayoutOrder = order
		line.Parent = screen.Body
		return line
	end

	Network.on("MissionResults", function(results: any)
		screen.Body:ClearAllChildren()
		screen:setTitle(if results.IsSuccess then Texts.Mission.ResultsTitle else Texts.Mission.FailedTitle)
		Create("UIListLayout", {
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = screen.Body,
		})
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
