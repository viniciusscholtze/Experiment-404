--!strict
--[[
	Aparência dos avisos de interação. O Roblox escolhe qual mostrar e trata tecla e controle;
	aqui ficam o visual e o acionamento por toque. Quem executa é o servidor.
]]
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Create = require(script.Parent.Parent.UI.Create)
local Panel = require(script.Parent.Parent.UI.Panel)
local ScreenScale = require(script.Parent.Parent.UI.ScreenScale)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

local InteractionController = {}

local currentPrompt: ProximityPrompt? = nil
local connections: { RBXScriptConnection } = {}

local function getKeyText(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType): string
	if inputType == Enum.ProximityPromptInputType.Touch then
		return Texts.Hud.TouchPrompt
	elseif inputType == Enum.ProximityPromptInputType.Gamepad then
		return (prompt.GamepadKeyCode.Name:gsub("^Button", ""))
	end
	local name = UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode)
	return if name ~= "" then name else prompt.KeyboardKeyCode.Name
end

function InteractionController.Start()
	local key: TextLabel = Create("TextLabel", {
		LayoutOrder = 1,
		Size = UDim2.fromOffset(32, 32),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Theme.Light,
		FontFace = Theme.Number,
		TextSize = 19,
		TextColor3 = Theme.Ink,
		Text = "",
	}, {
		Panel.corner(),
		Create("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
	})
	local action = Panel.line("", 20, Theme.Light)
	local object = Panel.line("", 15, Theme.LightMuted)
	action.LayoutOrder, object.LayoutOrder = 1, 2

	-- Cresce na base do painel enquanto a tecla é segurada.
	local holdBar: Frame = Create("Frame", {
		Name = "Hold",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(0, 0, 0, 3),
		BackgroundColor3 = Theme.Energy,
		BorderSizePixel = 0,
	})
	local content = Create("Frame", {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundTransparency = 1,
	}, {
		Create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 16) }),
		Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		key,
		Create("Frame", {
			LayoutOrder = 2,
			Size = UDim2.fromOffset(0, 41),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
		}, {
			Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
			action,
			object,
		}),
	})
	local panel: TextButton = Create("TextButton", {
		Name = "Prompt",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, 48),
		Size = UDim2.fromOffset(0, 54),
		AutomaticSize = Enum.AutomaticSize.X,
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.25,
		Text = "",
		Visible = false,
	}, { Panel.corner(), content, holdBar })
	ScreenScale.attach(panel)
	Create("ScreenGui", {
		Name = "Interaction",
		ResetOnSpawn = false,
		DisplayOrder = 2,
		IgnoreGuiInset = true,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	}, { panel })

	panel.InputBegan:Connect(function(input)
		if currentPrompt and input.UserInputType == Enum.UserInputType.Touch then
			currentPrompt:InputHoldBegin()
		end
	end)
	panel.InputEnded:Connect(function(input)
		if currentPrompt and input.UserInputType == Enum.UserInputType.Touch then
			currentPrompt:InputHoldEnd()
		end
	end)

	local holdTween: Tween? = nil
	local function resetHold()
		if holdTween then
			holdTween:Cancel()
			holdTween = nil
		end
		holdBar.Size = UDim2.new(0, 0, 0, 3)
	end

	local function hide()
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		currentPrompt = nil
		panel.Visible = false
		resetHold()
	end

	local function show(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType)
		hide()
		currentPrompt = prompt
		key.Text = getKeyText(prompt, inputType)
		local function updateText()
			action.Text, object.Text = prompt.ActionText, prompt.ObjectText
		end
		updateText()
		table.insert(connections, prompt:GetPropertyChangedSignal("ActionText"):Connect(updateText))
		table.insert(connections, prompt:GetPropertyChangedSignal("ObjectText"):Connect(updateText))
		if prompt.HoldDuration > 0 then
			table.insert(connections, prompt.PromptButtonHoldBegan:Connect(function()
				local info = TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear)
				local tween = TweenService:Create(holdBar, info, { Size = UDim2.new(1, 0, 0, 3) })
				holdTween = tween
				tween:Play()
			end))
			table.insert(connections, prompt.PromptButtonHoldEnded:Connect(resetHold))
		end
		panel.Active = inputType == Enum.ProximityPromptInputType.Touch
		panel.Visible = true
	end

	ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
		if prompt.Style == Enum.ProximityPromptStyle.Custom then
			show(prompt, inputType)
		end
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt)
		if prompt == currentPrompt then
			hide()
		end
	end)
end

return InteractionController
