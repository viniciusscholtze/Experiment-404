--!strict
--[[
	Tela do agente, na base: nível, créditos, criaturas registradas e as classes. Desenha o que o servidor
	enviou e pede para escolher, desbloquear ou melhorar; quem decide é ele.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Button = require(script.Parent.Parent.UI.Button)
local ClassConfig = require(ReplicatedStorage.Configurations.ClassConfig)
local ClassStats = require(ReplicatedStorage.Modules.ClassStats)
local Create = require(script.Parent.Parent.UI.Create)
local ExperimentConfig = require(ReplicatedStorage.Configurations.ExperimentConfig)
local Network = require(script.Parent.Parent.Core.Network)
local Profile = require(script.Parent.Parent.Core.Profile)
local Progression = require(ReplicatedStorage.Modules.Progression)
local Screen = require(script.Parent.Parent.UI.Screen)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

local WIDTH, HEIGHT = 940, 600
local SIDE, LIST = 250, 200
local GAP = 28

local AgentController = {}

local screen: Screen.Screen
-- A classe à mostra, que pode não ser a em uso.
local shownClass = ClassConfig.Order[1]

local function text(content: string, size: number, color: Color3, order: number): TextLabel
	return Create("TextLabel", {
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		FontFace = Theme.Body,
		TextSize = size,
		TextColor3 = color,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = content,
	})
end

local function label(content: string, size: number, color: Color3, order: number): TextLabel
	local line = text(content, size, color, order)
	line.FontFace = Theme.Label
	return line
end

local function column(name: string, x: number, width: UDim, children: { Instance })
	table.insert(children, Create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }))
	Create("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.new(width, UDim.new(1, 0)),
		Parent = screen.Body,
	}, children)
end

local function spacer(height: number, order: number): Frame
	return Create("Frame", { LayoutOrder = order, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height) })
end

local function describe(passive: ClassConfig.Passive, value: number): string
	local amount: string
	if passive.Format == "Studs" then
		-- Um stud tem cerca de 0,28 m; um terço já basta para dar a ideia.
		amount = `{math.round(value * 0.28)} m`
	else
		amount = `{math.round(math.abs(value - 1) * 100)}%`
	end
	-- Uma função no lugar do texto: nele, o % do número seria um código.
	return (string.gsub(passive.Text, "%%s", function()
		return amount
	end))
end

local function drawAgent(profile: Profile.Snapshot)
	local level = Progression.getLevel(profile.XP)
	local current, total = Progression.getStep(profile.XP)
	local isMax = level >= Progression.MaxLevel
	local children: { Instance } = {
		label(string.format(Texts.Agent.Level, level), 30, Theme.Light, 1),
		Create("Frame", {
			Name = "XPBar",
			LayoutOrder = 2,
			BackgroundColor3 = Theme.Surface,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 6),
		}, {
			Create("Frame", {
				Name = "Fill",
				BackgroundColor3 = Theme.Energy,
				BorderSizePixel = 0,
				Size = UDim2.fromScale(math.clamp(current / total, 0, 1), 1),
			}),
		}),
		text(if isMax then Texts.Agent.MaxLevel else string.format(Texts.Agent.NextLevel, current, total), 15, Theme.LightMuted, 3),
		spacer(6, 4),
		label(Texts.Agent.Credits, 13, Theme.LightMuted, 5),
		label(tostring(profile.Credits), 24, Theme.Light, 6),
		label(Texts.Agent.ResearchData, 13, Theme.LightMuted, 7),
		label(tostring(profile.ResearchData), 24, Theme.Light, 8),
		spacer(6, 9),
		label(Texts.Agent.Discovered, 13, Theme.LightMuted, 10),
		label(Texts.Agent.Statistics, 13, Theme.LightMuted, 40),
	}
	local kinds: { string } = {}
	for kind in ExperimentConfig.Experiments do
		table.insert(kinds, kind)
	end
	table.sort(kinds, function(a: string, b: string)
		return ExperimentConfig.Experiments[a].Code < ExperimentConfig.Experiments[b].Code
	end)
	for index, kind in kinds do
		local experiment = ExperimentConfig.Experiments[kind]
		local isKnown = table.find(profile.DiscoveredExperiments, kind) ~= nil
		table.insert(
			children,
			text(
				if isKnown then `{experiment.Code}  {experiment.Name}` else Texts.Agent.Unknown,
				17,
				if isKnown then Theme.Light else Theme.LightMuted,
				10 + index
			)
		)
	end
	for index, statistic in Texts.Agent.StatisticNames do
		table.insert(children, text(`{statistic.Name}: {profile.Statistics[statistic.Id] or 0}`, 17, Theme.Light, 40 + index))
	end
	local warning = if RunService:IsStudio() then Texts.Agent.Studio elseif not profile.IsSaved then Texts.Agent.Temporary else nil
	if warning then
		table.insert(children, text(warning, 14, Theme.Contamination, 60))
	end
	column("Agent", 0, UDim.new(0, SIDE), children)
end

local function drawClasses(profile: Profile.Snapshot, draw: () -> ())
	local children: { Instance } = { label(Texts.Agent.Classes, 13, Theme.LightMuted, 1) }
	for index, classId in ClassConfig.Order do
		local class = ClassConfig.Classes[classId]
		local level = profile.Classes[classId]
		local status = if profile.SelectedClass == classId
			then Texts.Agent.InUse
			elseif level then string.format(Texts.Agent.ClassLevel, level)
			else Texts.Agent.Locked
		local button = Button({
			Text = class.Name,
			LayoutOrder = 1 + index,
			IsSelected = classId == shownClass,
			OnActivated = function()
				shownClass = classId
				draw()
			end,
		})
		button.Size = UDim2.new(1, 0, 0, 56)
		button.TextYAlignment = Enum.TextYAlignment.Top
		button.TextColor3 = if level then Theme.Light else Theme.LightMuted
		Create("UIPadding", { PaddingTop = UDim.new(0, 8), Parent = button })
		Create("TextLabel", {
			Name = "Status",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, -7),
			Size = UDim2.new(1, 0, 0, 16),
			FontFace = Theme.Body,
			TextSize = 14,
			TextColor3 = if profile.SelectedClass == classId then Theme.Energy else Theme.LightMuted,
			Text = status,
			Parent = button,
		})
		table.insert(children, button)
	end
	column("Classes", SIDE + GAP, UDim.new(0, LIST), children)
end

local function getCost(cost: ClassConfig.Level): string
	local parts = { string.format(Texts.Agent.CostCredits, cost.Credits) }
	if cost.ResearchData > 0 then
		table.insert(parts, string.format(Texts.Agent.CostData, cost.ResearchData))
	end
	if cost.AgentLevel > 1 then
		table.insert(parts, string.format(Texts.Agent.CostLevel, cost.AgentLevel))
	end
	return table.concat(parts, "  ·  ")
end

local function drawDetail(profile: Profile.Snapshot)
	local class = ClassConfig.Classes[shownClass]
	local owned = profile.Classes[shownClass] or 0
	-- Bloqueada, mostra como ela é no primeiro nível.
	local level = math.max(owned, 1)
	local nextCost = ClassConfig.Levels[owned + 1]
	local children: { Instance } = {
		label(class.Name, 26, class.Color, 1),
		text(class.Role, 16, Theme.LightMuted, 2),
		spacer(4, 3),
		label(Texts.Agent.Always, 13, Theme.LightMuted, 4),
		label(string.format(Texts.Agent.Ability, class.Ability.Cooldown[level]), 13, Theme.LightMuted, 20),
		text(`{class.Ability.Name}. {class.Ability.Text}`, 17, Theme.Light, 21),
		label(Texts.Agent.Mastery, 13, Theme.LightMuted, 22),
		text(class.Mastery, 17, if owned >= #ClassConfig.Levels then Theme.Light else Theme.LightMuted, 23),
		spacer(4, 30),
	}
	for index, passive in class.Passives do
		local line = describe(passive, ClassStats.getValue(shownClass, level, passive.Stat))
		table.insert(children, text(line, 17, Theme.Light, 4 + index))
	end
	if owned > 0 and nextCost then
		local gains = {}
		for _, passive in class.Passives do
			table.insert(gains, describe(passive, ClassStats.getValue(shownClass, level + 1, passive.Stat)))
		end
		table.insert(children, text(string.format(Texts.Agent.Next, string.lower(table.concat(gains, "; "))), 14, Theme.LightMuted, 31))
	end
	if owned > 0 then
		local isInUse = profile.SelectedClass == shownClass
		table.insert(
			children,
			Button({
				Text = if isInUse then Texts.Agent.Selected else Texts.Agent.Select,
				LayoutOrder = 40,
				IsPrimary = not isInUse,
				IsDisabled = isInUse,
				OnActivated = function()
					Network.fire("SelectClass", shownClass)
				end,
			})
		)
	end
	if nextCost then
		local canPay = profile.Credits >= nextCost.Credits
			and profile.ResearchData >= nextCost.ResearchData
			and Progression.getLevel(profile.XP) >= nextCost.AgentLevel
		table.insert(children, text(getCost(nextCost), 15, if canPay then Theme.Light else Theme.Contamination, 41))
		table.insert(
			children,
			Button({
				Text = if owned == 0 then Texts.Agent.Unlock else string.format(Texts.Agent.Upgrade, owned + 1),
				LayoutOrder = 42,
				IsPrimary = owned == 0,
				IsDisabled = not canPay,
				OnActivated = function()
					Network.fire("UpgradeClass", shownClass)
				end,
			})
		)
	else
		table.insert(children, text(Texts.Agent.Maxed, 16, Theme.Energy, 41))
	end
	local x = SIDE + LIST + GAP * 2
	column("Detail", x, UDim.new(1, -x), children)
end

local function draw()
	screen.Body:ClearAllChildren()
	local profile = Profile.get()
	if not profile then
		text(Texts.Notifications.ProfileLoading, 18, Theme.Light, 1).Parent = screen.Body
		return
	end
	drawAgent(profile)
	drawClasses(profile, draw)
	drawDetail(profile)
end

function AgentController.open()
	local profile = Profile.get()
	shownClass = (profile and profile.SelectedClass) or shownClass
	screen:open()
	draw()
end

function AgentController.Init()
	screen = Screen.new("Agent", Texts.Agent.Title, WIDTH, HEIGHT)
end

function AgentController.Start()
	Network.on("OpenAgent", AgentController.open)
	Profile.Changed:connect(function()
		if screen:isOpen() then
			draw()
		end
	end)
	ReplicatedStorage.SessionState
		:GetAttributeChangedSignal(SessionAttributes.ServerRole)
		:Connect(function()
			screen:close()
		end)
end

return AgentController
