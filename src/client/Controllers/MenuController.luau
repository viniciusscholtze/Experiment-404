--!strict
-- O menu do jogo: tecla M, Select no controle ou o botão no alto da tela. Na missão, só o que faz sentido lá;
-- o jogo não para enquanto ele está aberto.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AgentController = require(script.Parent.AgentController)
local ArchiveController = require(script.Parent.ArchiveController)
local Button = require(script.Parent.Parent.UI.Button)
local Create = require(script.Parent.Parent.UI.Create)
local InfoController = require(script.Parent.InfoController)
local Layout = require(script.Parent.Parent.UI.Layout)
local Panel = require(script.Parent.Parent.UI.Panel)
local PartyController = require(script.Parent.PartyController)
local Screen = require(script.Parent.Parent.UI.Screen)
local Session = require(script.Parent.Parent.Core.Session)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local SettingsController = require(script.Parent.SettingsController)
local ShopController = require(script.Parent.ShopController)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

local ACTION = "OpenMenu"

type Entry = { Text: string, Open: () -> (), IsLobbyOnly: boolean? }

local ENTRIES: { Entry } = {
	{ Text = Texts.Menu.Missions, Open = PartyController.open, IsLobbyOnly = true },
	{ Text = Texts.Menu.Agent, Open = AgentController.open, IsLobbyOnly = true },
	{ Text = Texts.Menu.Shop, Open = ShopController.open, IsLobbyOnly = true },
	{
		Text = Texts.Menu.Archive,
		Open = function()
			ArchiveController.open()
		end,
	},
	{ Text = Texts.Menu.Settings, Open = SettingsController.open },
	{ Text = Texts.Menu.Help, Open = InfoController.openHelp },
	{ Text = Texts.Menu.Credits, Open = InfoController.openCredits },
}

local MenuController = {}

local state = ReplicatedStorage.SessionState
local screen: Screen.Screen

local function draw()
	screen.Body:ClearAllChildren()
	local isLobby = Session.getRole() == "Lobby"
	local children: { Instance } = {
		Button({
			Text = Texts.Menu.Resume,
			LayoutOrder = 1,
			IsPrimary = true,
			OnActivated = function()
				screen:close()
			end,
		}),
	}
	for index, entry in ENTRIES do
		if isLobby or not entry.IsLobbyOnly then
			table.insert(children, Button({ Text = entry.Text, LayoutOrder = 1 + index, OnActivated = entry.Open }))
		end
	end
	if not isLobby then
		table.insert(children, Layout.text(Texts.Menu.Running, 15, Theme.LightMuted, 50))
	end
	Layout.column(screen.Body, "Entries", 0, UDim.new(1, 0), children)
end

-- Abre o menu, ou fecha o que estiver aberto. O resultado da missão não se fecha por aqui, e a tela inicial
-- tem os próprios botões.
function MenuController.toggle()
	if state:GetAttribute(SessionAttributes.MissionPhase) == "Results" then
		return
	elseif Screen.isAnyOpen() then
		Screen.closeAny()
	else
		screen:open()
		draw()
	end
end

function MenuController.Init()
	screen = Screen.new("Menu", Texts.Menu.Title, 380, 490)
end

function MenuController.Start()
	ContextActionService:BindAction(ACTION, function(_, inputState: Enum.UserInputState)
		if inputState == Enum.UserInputState.Begin then
			MenuController.toggle()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.M, Enum.KeyCode.ButtonSelect)

	local button: TextButton = Create("TextButton", {
		Name = "Open",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(96, 32),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.3,
		FontFace = Theme.Label,
		TextSize = 15,
		TextColor3 = Theme.Light,
		Text = Texts.Menu.Button,
	}, { Panel.corner() })
	button.Activated:Connect(MenuController.toggle)
	Create("ScreenGui", {
		Name = "MenuButton",
		ResetOnSpawn = false,
		-- A parte livre da barra de cima, entre os botões do Roblox.
		ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	}, { button })

	-- Um menu da base não serve na missão, nem o contrário.
	state:GetAttributeChangedSignal(SessionAttributes.ServerRole):Connect(function()
		screen:close()
	end)
end

return MenuController
