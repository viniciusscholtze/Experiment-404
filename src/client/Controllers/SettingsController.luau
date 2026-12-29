--!strict
-- A tela de opções, e o que cada opção de som, imagem e mouse muda. Campo de visão, balanço, corrida e
-- tamanho da interface são lidos por quem os usa.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local AmbienceConfig = require(ReplicatedStorage.Configurations.AmbienceConfig)
local Audio = require(script.Parent.Parent.Core.Audio)
local Button = require(script.Parent.Parent.UI.Button)
local Create = require(script.Parent.Parent.UI.Create)
local Layout = require(script.Parent.Parent.UI.Layout)
local Preferences = require(script.Parent.Parent.Core.Preferences)
local Screen = require(script.Parent.Parent.UI.Screen)
local Session = require(script.Parent.Parent.Core.Session)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local SettingsConfig = require(ReplicatedStorage.Configurations.SettingsConfig)
local Slider = require(script.Parent.Parent.UI.Slider)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

local WIDTH, HEIGHT = 900, 590
local GAP = 44
local TOGGLE_WIDTH = 120
-- O som fica à esquerda; o resto, à direita.
local COLUMNS = { { "Audio" }, { "Image", "Controls" } }

local SettingsController = {}

local screen: Screen.Screen
-- Mostra na tela o valor atual de cada opção.
local refreshers: { [string]: () -> () } = {}

local function applyVolumes()
	local master = Preferences.get("MasterVolume") / 100
	for _, setting in SettingsConfig.List do
		if setting.SoundGroup then
			Audio.setGroupLevel(setting.SoundGroup, master * Preferences.get(setting.Id) / 100)
		end
	end
end

local function applyBrightness()
	local ambience = if Session.getRole() == "Mission" then AmbienceConfig.Mission else AmbienceConfig.Lobby
	-- De -1 a 1, com 0 no meio.
	local shift = (Preferences.get("Brightness") - 50) / 50
	local exposure = ambience.Lighting.ExposureCompensation + shift * SettingsConfig.ExposureReach
	-- Escrever o mesmo valor dispararia o aviso de mudança outra vez.
	if math.abs(Lighting.ExposureCompensation - exposure) > 1e-3 then
		Lighting.ExposureCompensation = exposure
	end
end

local function apply(id: string)
	local setting = SettingsConfig.ById[id]
	if setting.Section == "Audio" then
		applyVolumes()
	elseif id == "Brightness" then
		applyBrightness()
	elseif id == "MouseSensitivity" then
		UserInputService.MouseDeltaSensitivity = Preferences.get(id) / 100
	end
end

local function createSlider(setting: SettingsConfig.Setting, order: number): Frame
	local value: TextLabel = Create("TextLabel", {
		Name = "Value",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 20),
		FontFace = Theme.Number,
		TextSize = 15,
		TextColor3 = Theme.LightMuted,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local slider, show = Slider({
		Min = setting.Min,
		Max = setting.Max,
		Step = setting.Step,
		Value = Preferences.get(setting.Id),
		OnChanged = function(new)
			Preferences.set(setting.Id, new)
		end,
	})
	slider.Position = UDim2.fromOffset(0, 24)
	refreshers[setting.Id] = function()
		local new = Preferences.get(setting.Id)
		show(new)
		value.Text = `{new}{setting.Unit or ""}`
	end
	refreshers[setting.Id]()
	return Create("Frame", {
		Name = setting.Id,
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 52),
	}, { Layout.text(Texts.Settings.Names[setting.Id], 17, Theme.Light, 1), value, slider })
end

local function createToggle(setting: SettingsConfig.Setting, order: number): Frame
	local button = Button({
		Text = Texts.Settings.Off,
		Width = TOGGLE_WIDTH,
		OnActivated = function()
			Preferences.set(setting.Id, 1 - Preferences.get(setting.Id))
		end,
	})
	button.Name = "Toggle"
	button.AnchorPoint = Vector2.new(1, 0)
	button.Position = UDim2.fromScale(1, 0)
	local stroke = button:FindFirstChildOfClass("UIStroke") :: UIStroke
	refreshers[setting.Id] = function()
		local isOn = Preferences.isOn(setting.Id)
		button.Text = if isOn then Texts.Settings.On else Texts.Settings.Off
		button.TextColor3 = if isOn then Theme.Light else Theme.LightMuted
		stroke.Color = if isOn then Theme.Energy else Theme.Light
		stroke.Transparency = if isOn then 0 else 0.85
	end
	refreshers[setting.Id]()
	local name = Layout.text(Texts.Settings.Names[setting.Id], 17, Theme.Light, 1)
	name.Position = UDim2.fromOffset(0, 10)
	name.Size = UDim2.new(1, -TOGGLE_WIDTH - 12, 0, 0)
	return Create("Frame", {
		Name = setting.Id,
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 40),
	}, { name, button })
end

local function build()
	for index, sections in COLUMNS do
		local children: { Instance } = {}
		for sectionIndex, section in sections do
			local order = sectionIndex * 100
			table.insert(children, Layout.heading(Texts.Settings.Sections[section], order))
			for settingIndex, setting in SettingsConfig.List do
				if setting.Section == section then
					local place = order + settingIndex
					table.insert(children, if setting.Kind == "Toggle" then createToggle(setting, place) else createSlider(setting, place))
				end
			end
		end
		if index == 1 then
			table.insert(children, Layout.spacer(6, 900))
			table.insert(
				children,
				Button({ Text = Texts.Settings.Reset, LayoutOrder = 901, OnActivated = Preferences.reset })
			)
		end
		local column = Layout.column(screen.Body, sections[1], 0, UDim.new(0.5, -GAP / 2), children)
		column.Position = UDim2.new(0.5 * (index - 1), if index > 1 then GAP / 2 else 0, 0, 0)
	end
end

function SettingsController.open()
	screen:open()
end

function SettingsController.Init()
	screen = Screen.new("Settings", Texts.Settings.Title, WIDTH, HEIGHT)
	build()
end

function SettingsController.Start()
	Preferences.Changed:connect(function(id: string)
		apply(id)
		refreshers[id]()
	end)
	for _, id in SettingsConfig.Ids do
		apply(id)
	end
	-- Ao trocar de lugar, o servidor manda a luz de lá, sem a escolha deste jogador.
	ReplicatedStorage.SessionState:GetAttributeChangedSignal(SessionAttributes.ServerRole):Connect(applyBrightness)
	Lighting:GetPropertyChangedSignal("ExposureCompensation"):Connect(applyBrightness)
end

return SettingsController
