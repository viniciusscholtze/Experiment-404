--!strict
--[[
	Tela com um painel no centro, que libera o mouse. Só uma fica aberta por vez. Fecha pelo botão,
	por E ou por B no controle.
]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Button = require(script.Parent.Button)
local Create = require(script.Parent.Create)
local Panel = require(script.Parent.Panel)
local ScreenScale = require(script.Parent.ScreenScale)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Theme)

-- A tecla que abriu a tela não pode fechá-la no mesmo toque.
local KEY_DELAY = 0.25
local PADDING = 24
local HEADER = 48

local Screen = {}
Screen.__index = Screen

export type Screen = typeof(setmetatable(
	{} :: { Body: Frame, _gui: ScreenGui, _title: TextLabel, _openedAt: number },
	Screen
))

local current: Screen? = nil
-- A tela inicial está à frente do jogo: vale como uma tela aberta, mas outras abrem por cima dela.
local isHeld = false

function Screen.new(name: string, title: string, width: number, height: number): Screen
	local onClose: () -> ()
	local body: Frame = Create("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(PADDING, HEADER + PADDING),
		Size = UDim2.new(1, -PADDING * 2, 1, -HEADER - PADDING * 2),
	})
	local titleLabel: TextLabel = Create("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(PADDING, 0),
		Size = UDim2.new(1, -PADDING * 2 - 110, 0, HEADER + 8),
		FontFace = Theme.Label,
		TextSize = 22,
		TextColor3 = Theme.Light,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = title,
	})
	local closeButton = Button({
		Text = Texts.Close,
		Width = 100,
		OnActivated = function()
			onClose()
		end,
	})
	closeButton.AnchorPoint = Vector2.new(1, 0)
	closeButton.Position = UDim2.new(1, -PADDING, 0, 10)

	local frame = Create("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.06,
		BorderSizePixel = 0,
	}, { Panel.corner(), Panel.stroke(Theme.Light, 0.85), titleLabel, closeButton, body })
	ScreenScale.attach(frame, Vector2.new(width, height))

	local gui: ScreenGui = Create("ScreenGui", {
		Name = name,
		Enabled = false,
		ResetOnSpawn = false,
		DisplayOrder = 10,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	}, {
		-- Modal solta o mouse, que a primeira pessoa prende no centro.
		Create("TextButton", {
			Name = "Backdrop",
			Modal = true,
			Active = true,
			AutoButtonColor = false,
			BackgroundColor3 = Theme.Ink,
			BackgroundTransparency = 0.45,
			Size = UDim2.fromScale(1, 1),
			Text = "",
		}),
		frame,
	})
	local self: Screen = setmetatable({ Body = body, _gui = gui, _title = titleLabel, _openedAt = 0 }, Screen)
	onClose = function()
		self:close()
	end
	return self
end

function Screen.isAnyOpen(): boolean
	return current ~= nil or isHeld
end

-- Só os painéis, sem contar a tela inicial.
function Screen.isPanelOpen(): boolean
	return current ~= nil
end

function Screen.setHeld(isOn: boolean)
	isHeld = isOn
	ProximityPromptService.Enabled = not Screen.isAnyOpen()
end

-- No controle não há ponteiro: a seleção começa no primeiro botão do painel.
function Screen.selectFirst(root: Instance)
	if UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1 then
		GuiService:Select(root)
	end
end

function Screen.setTitle(self: Screen, title: string)
	self._title.Text = title
end

function Screen.isOpen(self: Screen): boolean
	return current == self
end

function Screen.close(self: Screen)
	if current == self then
		current = nil
		self._gui.Enabled = false
		ProximityPromptService.Enabled = not isHeld
	end
end

-- Fecha a que estiver aberta, seja qual for.
function Screen.closeAny()
	if current then
		current:close()
	end
end

function Screen.open(self: Screen)
	if current ~= self then
		Screen.closeAny()
	end
	current = self
	self._openedAt = os.clock()
	self._gui.Enabled = true
	ProximityPromptService.Enabled = false
	-- Depois de a tela se desenhar.
	task.defer(Screen.selectFirst, self.Body)
end

UserInputService.InputBegan:Connect(function(input, isHandled)
	local isCloseKey = input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonB
	if current and isCloseKey and not isHandled and os.clock() - current._openedAt > KEY_DELAY then
		current:close()
	end
end)

return Screen
