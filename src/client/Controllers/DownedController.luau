--!strict
-- A tela de quem foi derrubado: tempo restante, o que fazer e o pedido de ajuda.
local ContextActionService = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Create = require(script.Parent.Parent.UI.Create)
local InventoryController = require(script.Parent.InventoryController)
local Life = require(script.Parent.Parent.Core.Life)
local LifeConfig = require(ReplicatedStorage.Configurations.LifeConfig)
local Network = require(script.Parent.Parent.Core.Network)
local Screen = require(script.Parent.Parent.UI.Screen)
local ScreenScale = require(script.Parent.Parent.UI.ScreenScale)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

local ACTION = "CallForHelp"
local FADE = TweenInfo.new(0.6)
local SATURATION, TINT = -0.75, Color3.fromRGB(255, 198, 190)
local RESET_ATTEMPTS = 10

local DownedController = {}

local localPlayer = Players.LocalPlayer
local state = ReplicatedStorage.SessionState

local function label(order: number, size: number, font: Font, color: Color3): TextLabel
	return Create("TextLabel", {
		LayoutOrder = order,
		Size = UDim2.fromOffset(640, size + 8),
		BackgroundTransparency = 1,
		FontFace = font,
		TextSize = size,
		TextColor3 = color,
		TextStrokeColor3 = Theme.Ink,
		TextStrokeTransparency = 0.4,
		Text = "",
	})
end

local function getHint(): string
	local hasKit = InventoryController.findSlot(LifeConfig.ReviveItem) ~= nil
	for _, teammate in Life.getActiveTeammates() do
		if not Life.isDowned(teammate) then
			return Texts.Life.WaitHint
		end
	end
	return if hasKit then Texts.Life.SelfHint else Texts.Life.AloneHint
end

-- Na missão, reiniciar o personagem pelo menu do Roblox seria uma eliminação sem querer.
local function updateResetButton()
	local isAllowed = state:GetAttribute(SessionAttributes.MissionPhase) == nil
	for _ = 1, RESET_ATTEMPTS do
		-- Falha enquanto o menu do Roblox ainda não carregou.
		if pcall(StarterGui.SetCore, StarterGui, "ResetButtonCallback", isAllowed) then
			return
		end
		task.wait(1)
	end
end

function DownedController.Start()
	local title = label(1, 34, Theme.Label, Theme.Danger)
	title.Text = Texts.Life.Downed
	local seconds = label(2, 44, Theme.Number, Theme.Light)
	seconds.Name = "Seconds"
	local hint = label(3, 19, Theme.Body, Theme.Light)
	hint.Name = "Hint"
	local call = label(4, 17, Theme.Label, Theme.LightMuted)
	call.Text = if UserInputService.KeyboardEnabled then Texts.Life.CallHint else ""
	local panel = Create("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.2),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
	}, {
		Create("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		title,
		seconds,
		hint,
		call,
	})
	ScreenScale.attach(panel)
	local gui = Create("ScreenGui", {
		Name = "Downed",
		Enabled = false,
		ResetOnSpawn = false,
		Parent = localPlayer:WaitForChild("PlayerGui"),
	}, { panel })
	local correction = Create("ColorCorrectionEffect", { Name = "Downed", Parent = Lighting })

	local function updateState()
		local isDowned = Life.isDowned(localPlayer)
		gui.Enabled = isDowned
		TweenService:Create(correction, FADE, {
			Saturation = if isDowned then SATURATION else 0,
			TintColor = if isDowned then TINT else Color3.new(1, 1, 1),
		}):Play()
		ContextActionService:UnbindAction(ACTION)
		if isDowned then
			-- Quem lia um documento precisa ver que caiu.
			Screen.closeAny()
			ContextActionService:BindAction(ACTION, function(_, inputState: Enum.UserInputState)
				if inputState == Enum.UserInputState.Begin then
					Network.fire("CallForHelp")
				end
				return Enum.ContextActionResult.Pass
			end, true, Enum.KeyCode.H, Enum.KeyCode.DPadDown)
			ContextActionService:SetTitle(ACTION, Texts.Life.CallButton)
		end
	end
	localPlayer:GetAttributeChangedSignal(SessionAttributes.LifeState):Connect(updateState)
	updateState()

	state:GetAttributeChangedSignal(SessionAttributes.MissionPhase):Connect(updateResetButton)
	task.spawn(updateResetButton)

	while true do
		if gui.Enabled then
			seconds.Text = tostring(Life.getBleedLeft(localPlayer))
			hint.Text = getHint()
		end
		task.wait(0.2)
	end
end

return DownedController
