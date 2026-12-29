--!strict
-- Avisos curtos enviados pelo servidor, um por vez, abaixo do centro da tela. Com uma tela aberta, vão para
-- o pé dela, com fundo: uma recusa da loja precisa ser lida sem fechar a loja.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Create = require(script.Parent.Parent.UI.Create)
local InterfaceSound = require(script.Parent.Parent.Core.InterfaceSound)
local Network = require(script.Parent.Parent.Core.Network)
local Panel = require(script.Parent.Parent.UI.Panel)
local Screen = require(script.Parent.Parent.UI.Screen)
local ScreenScale = require(script.Parent.Parent.UI.ScreenScale)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

local VISIBLE_SECONDS = 3
local FADE = TweenInfo.new(0.25)
local CENTER, FOOT = UDim2.new(0.5, 0, 0.5, 120), UDim2.new(0.5, 0, 1, -64)

local NotificationController = {}

local showMessage: (key: string, name: string?) -> () = function() end

-- Mostra um aviso que não veio do servidor: uma chave de Texts.Notifications e, se o texto pedir, um
-- nome.
function NotificationController.show(key: string, name: string?)
	showMessage(key, name)
end

function NotificationController.Start()
	local label: TextLabel = Create("TextLabel", {
		Name = "Message",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = CENTER,
		Size = UDim2.fromOffset(440, 52),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 1,
		FontFace = Theme.Label,
		TextSize = 20,
		TextColor3 = Theme.Light,
		TextStrokeColor3 = Theme.Ink,
		TextTransparency = 1,
		TextStrokeTransparency = 1,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = "",
	}, { Panel.corner() })
	ScreenScale.attach(label)
	Create("ScreenGui", {
		Name = "Notifications",
		ResetOnSpawn = false,
		-- Acima de qualquer tela.
		DisplayOrder = 20,
		IgnoreGuiInset = true,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	}, { label })

	local isOverPanel = false
	local function fade(isVisible: boolean)
		TweenService:Create(label, FADE, {
			BackgroundTransparency = if isVisible and isOverPanel then 0.05 else 1,
			TextTransparency = if isVisible then 0 else 1,
			TextStrokeTransparency = if isVisible then 0.4 else 1,
		}):Play()
	end

	local hideThread: thread? = nil
	showMessage = function(key: string, name: string?)
		if hideThread then
			task.cancel(hideThread)
		end
		local text = Texts.Notifications[key]
		isOverPanel = Screen.isPanelOpen()
		label.Position = if isOverPanel then FOOT else CENTER
		label.TextYAlignment = if isOverPanel then Enum.TextYAlignment.Center else Enum.TextYAlignment.Top
		label.Text = if name then string.format(text, name) else text
		fade(true)
		InterfaceSound.notice()
		hideThread = task.delay(VISIBLE_SECONDS, function()
			hideThread = nil
			fade(false)
		end)
	end
	Network.on("Notify", function(key: string, name: string?)
		showMessage(key, name)
	end)
end

return NotificationController
