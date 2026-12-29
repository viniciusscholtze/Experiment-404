--!strict
-- Telas só de leitura: como jogar e créditos.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Create = require(script.Parent.Parent.UI.Create)
local Layout = require(script.Parent.Parent.UI.Layout)
local Panel = require(script.Parent.Parent.UI.Panel)
local Screen = require(script.Parent.Parent.UI.Screen)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

local KEY_WIDTH = 104
local CONTROLS = 370

local InfoController = {}

local help: Screen.Screen
local credits: Screen.Screen

local function createControl(control: { Key: string, Action: string }, order: number): Frame
	local action = Layout.text(control.Action, 17, Theme.Light, 1)
	action.Position = UDim2.fromOffset(KEY_WIDTH + 14, 3)
	action.Size = UDim2.new(1, -KEY_WIDTH - 14, 0, 0)
	return Create("Frame", {
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 26),
	}, {
		Create("TextLabel", {
			Name = "Key",
			BackgroundColor3 = Theme.Surface,
			Size = UDim2.new(0, KEY_WIDTH, 1, 0),
			FontFace = Theme.Number,
			TextSize = 14,
			TextColor3 = Theme.Light,
			Text = control.Key,
		}, { Panel.corner() }),
		action,
	})
end

local function buildHelp()
	local controls: { Instance } = { Layout.heading(Texts.Help.Controls, 1) }
	for index, control in Texts.Help.Keys do
		table.insert(controls, createControl(control, 1 + index))
	end
	Layout.column(help.Body, "Controls", 0, UDim.new(0, CONTROLS), controls)
	local tips: { Instance } = { Layout.heading(Texts.Help.Survival, 1) }
	for index, tip in Texts.Help.Tips do
		table.insert(tips, Layout.label(tip.Title, 17, Theme.Energy, index * 10))
		table.insert(tips, Layout.text(tip.Text, 17, Theme.Light, index * 10 + 1))
	end
	local x = CONTROLS + 36
	Layout.column(help.Body, "Tips", x, UDim.new(1, -x), tips)
end

local function buildCredits()
	local children: { Instance } = {}
	for index, entry in Texts.Credits.Entries do
		table.insert(children, Layout.heading(entry.Title, index * 10))
		table.insert(children, Layout.text(entry.Text, 17, Theme.Light, index * 10 + 1))
		table.insert(children, Layout.spacer(4, index * 10 + 2))
	end
	Layout.column(credits.Body, "Entries", 0, UDim.new(1, 0), children)
end

function InfoController.openHelp()
	help:open()
end

function InfoController.openCredits()
	credits:open()
end

function InfoController.Init()
	help = Screen.new("Help", Texts.Help.Title, 900, 620)
	credits = Screen.new("Credits", Texts.Credits.Title, 680, 480)
	buildHelp()
	buildCredits()
end

return InfoController
