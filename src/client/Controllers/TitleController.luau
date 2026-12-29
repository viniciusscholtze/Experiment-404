--!strict
-- A tela inicial, sobre a base, só na chegada ao jogo: quem volta de uma missão cai direto na base.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Button = require(script.Parent.Parent.UI.Button)
local Create = require(script.Parent.Parent.UI.Create)
local GameConfig = require(ReplicatedStorage.Configurations.GameConfig)
local InfoController = require(script.Parent.InfoController)
local Layout = require(script.Parent.Parent.UI.Layout)
local Screen = require(script.Parent.Parent.UI.Screen)
local ScreenScale = require(script.Parent.Parent.UI.ScreenScale)
local Session = require(script.Parent.Parent.Core.Session)
local SettingsController = require(script.Parent.SettingsController)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

local WIDTH = 460
local FADE = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local TitleController = {}

local localPlayer = Players.LocalPlayer
local gui: ScreenGui? = nil

local function setControls(isOn: boolean)
	task.spawn(function()
		local module = localPlayer:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 10)
		if module and (gui ~= nil) ~= isOn then
			local controls = (require(module) :: any):GetControls()
			if isOn then
				controls:Enable()
			else
				controls:Disable()
			end
		end
	end)
end

function TitleController.isOpen(): boolean
	return gui ~= nil
end

function TitleController.close()
	local current = gui
	if not current then
		return
	end
	gui = nil
	Screen.setHeld(false)
	setControls(true)
	local backdrop = current:FindFirstChild("Backdrop") :: TextButton
	-- Solta o mouse para a câmera já; o fundo ainda leva um instante para sumir.
	backdrop.Modal = false
	backdrop.Active = false
	local content = current:FindFirstChild("Content") :: Frame
	content.Visible = false
	TweenService:Create(backdrop, FADE, { BackgroundTransparency = 1 }):Play()
	task.delay(FADE.Time, function()
		current:Destroy()
	end)
end

function TitleController.open()
	if gui then
		return
	end
	local title = Layout.label(Texts.Title.Name, 62, Theme.Light, 1)
	title.TextWrapped = false
	local content: Frame = Create("Frame", {
		Name = "Content",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0.08, 0.5),
		Size = UDim2.fromOffset(WIDTH, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, {
		Create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
		title,
		Layout.label(Texts.Title.Place, 22, Theme.Energy, 2),
		Layout.text(Texts.Title.Line, 18, Theme.LightMuted, 3),
		Layout.spacer(18, 4),
		Button({ Text = Texts.Title.Enter, LayoutOrder = 5, IsPrimary = true, OnActivated = TitleController.close }),
		Button({ Text = Texts.Menu.Settings, LayoutOrder = 6, OnActivated = SettingsController.open }),
		Button({ Text = Texts.Menu.Help, LayoutOrder = 7, OnActivated = InfoController.openHelp }),
		Button({ Text = Texts.Menu.Credits, LayoutOrder = 8, OnActivated = InfoController.openCredits }),
		Layout.spacer(6, 9),
		Layout.text(`{Texts.Title.Version} {GameConfig.Version}`, 14, Theme.LightMuted, 10),
	})
	ScreenScale.attach(content, Vector2.new(WIDTH * 1.2, 520))
	local backdrop: TextButton = Create("TextButton", {
		Name = "Backdrop",
		-- Solta o mouse, que a primeira pessoa prende no centro.
		Modal = true,
		Active = true,
		AutoButtonColor = false,
		Selectable = false,
		BackgroundColor3 = Theme.Ink,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Text = "",
	}, {
		-- Escuro atrás do texto; a base aparece à direita.
		Create("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.02),
				NumberSequenceKeypoint.new(0.45, 0.12),
				NumberSequenceKeypoint.new(1, 0.55),
			}),
		}),
	})
	gui = Create("ScreenGui", {
		Name = "Title",
		ResetOnSpawn = false,
		-- Acima do HUD e abaixo das telas, que se abrem por cima dela.
		DisplayOrder = 8,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = localPlayer:WaitForChild("PlayerGui"),
	}, { backdrop, content })
	Screen.setHeld(true)
	setControls(false)
	task.defer(Screen.selectFirst, content)
end

function TitleController.Start()
	local data: any = TeleportService:GetLocalPlayerTeleportData()
	local isReturning = type(data) == "table" and data.IsReturning == true
	if Session.getRole() ~= "Lobby" or isReturning then
		return
	end
	TitleController.open()
	UserInputService.InputBegan:Connect(function(input)
		if gui and input.KeyCode == Enum.KeyCode.Return and not Screen.isPanelOpen() then
			TitleController.close()
		end
	end)
end

return TitleController
