--!strict
-- A habilidade da classe: a tecla e o mostrador da espera. O som é do AgentSoundController.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local ClassConfig = require(ReplicatedStorage.Configurations.ClassConfig)
local ClassStats = require(ReplicatedStorage.Modules.ClassStats)
local Create = require(script.Parent.Parent.UI.Create)
local Life = require(script.Parent.Parent.Core.Life)
local Network = require(script.Parent.Parent.Core.Network)
local Panel = require(script.Parent.Parent.UI.Panel)
local Screen = require(script.Parent.Parent.UI.Screen)
local ScreenScale = require(script.Parent.Parent.UI.ScreenScale)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

local ACTION = "UseAbility"
local UPDATE_SECONDS = 0.1
local MARGIN = 28
local WIDTH = 190
-- No toque, à direita de vida e energia.
local TOUCH_LEFT = 218

local AbilityController = {}

local localPlayer = Players.LocalPlayer

local function readTime(name: string): number
	return (localPlayer:GetAttribute(name) :: number?) or 0
end

function AbilityController.use()
	if not Screen.isAnyOpen() and not Life.isDowned(localPlayer) and Life.getRoot(localPlayer) then
		Network.fire("UseAbility")
	end
end

function AbilityController.Start()
	local isTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local key: TextLabel = Create("TextLabel", {
		Name = "Key",
		Size = UDim2.fromOffset(26, 26),
		BackgroundColor3 = Theme.Light,
		FontFace = Theme.Number,
		TextSize = 16,
		TextColor3 = Theme.Ink,
		Text = Texts.Hud.AbilityKey,
		Visible = not isTouch,
	}, { Panel.corner() })
	local name = Panel.line("", 15, Theme.Light)
	name.Name = "AbilityName"
	name.Position = UDim2.fromOffset(34, -2)
	local status = Panel.line("", 14, Theme.LightMuted)
	status.Name = "Status"
	status.Position = UDim2.fromOffset(34, 14)
	for _, line in { name, status } do
		line.TextStrokeColor3 = Theme.Ink
		line.TextStrokeTransparency = 0.5
	end
	local fill: Frame = Create("Frame", { Name = "Fill", BackgroundColor3 = Theme.Energy, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) })
	local panel: Frame = Create("Frame", {
		Name = "Ability",
		Position = UDim2.fromOffset(if isTouch then TOUCH_LEFT else 0, 0),
		Size = UDim2.fromOffset(WIDTH, 42),
		BackgroundTransparency = 1,
		Visible = false,
	}, {
		key,
		name,
		status,
		Create("Frame", {
			Name = "Bar",
			BackgroundColor3 = Theme.Ink,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, 37),
			Size = UDim2.new(1, 0, 0, 5),
		}, { fill }),
	})
	-- No canto de baixo à direita, do outro lado de vida e energia. No toque, esse canto é do pulo.
	local corner: Frame = Create("Frame", {
		Name = "Corner",
		AnchorPoint = if isTouch then Vector2.zero else Vector2.one,
		Position = if isTouch then UDim2.fromOffset(MARGIN, MARGIN) else UDim2.new(1, -MARGIN, 1, -MARGIN),
		Size = UDim2.fromOffset(if isTouch then TOUCH_LEFT + WIDTH else WIDTH, 42),
		BackgroundTransparency = 1,
	}, { panel })
	ScreenScale.attach(corner)
	Create("ScreenGui", { Name = "AbilityHUD", ResetOnSpawn = false, Parent = localPlayer:WaitForChild("PlayerGui") }, { corner })

	-- Sem classe não há botão de toque; no teclado, a tecla explica o que falta.
	local function bind()
		ContextActionService:UnbindAction(ACTION)
		ContextActionService:BindAction(ACTION, function(_, inputState: Enum.UserInputState)
			if inputState == Enum.UserInputState.Begin then
				AbilityController.use()
			end
			return Enum.ContextActionResult.Pass
		end, ClassStats.getClass(localPlayer) ~= nil, Enum.KeyCode.Q, Enum.KeyCode.ButtonL2)
		ContextActionService:SetTitle(ACTION, Texts.Hud.AbilityButton)
	end
	localPlayer:GetAttributeChangedSignal(SessionAttributes.Class):Connect(bind)
	bind()

	while true do
		local classId, level = ClassStats.getClass(localPlayer)
		panel.Visible = classId ~= nil and Life.getRoot(localPlayer) ~= nil and not Life.isDowned(localPlayer)
		if classId and level > 0 and panel.Visible then
			local ability = ClassConfig.Classes[classId].Ability
			local now = workspace:GetServerTimeNow()
			local remaining = readTime(SessionAttributes.AbilityReadyAt) - now
			local active = readTime(SessionAttributes.AbilityEndsAt) - now
			name.Text = ability.Name
			if active > 0 then
				status.Text = `{math.ceil(active)} s`
				fill.Size = UDim2.fromScale(math.clamp(active / ability.Seconds[level], 0, 1), 1)
				fill.BackgroundColor3 = Theme.Contamination
			else
				status.Text = if remaining > 0 then `{math.ceil(remaining)} s` else Texts.Hud.AbilityReady
				fill.Size = UDim2.fromScale(1 - math.clamp(remaining / ability.Cooldown[level], 0, 1), 1)
				fill.BackgroundColor3 = if remaining > 0 then Theme.LightMuted else Theme.Energy
			end
			name.TextColor3 = if remaining > 0 and active <= 0 then Theme.LightMuted else Theme.Light
		end
		task.wait(UPDATE_SECONDS)
	end
end

return AbilityController
