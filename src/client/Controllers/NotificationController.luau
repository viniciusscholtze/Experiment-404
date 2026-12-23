--!strict
-- Avisos curtos enviados pelo servidor, um por vez, abaixo do centro da tela.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Create = require(script.Parent.Parent.UI.Create)
local Network = require(script.Parent.Parent.Core.Network)
local ScreenScale = require(script.Parent.Parent.UI.ScreenScale)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

local VISIBLE_SECONDS = 3
local FADE = TweenInfo.new(0.25)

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
		Position = UDim2.new(0.5, 0, 0.5, 120),
		Size = UDim2.fromOffset(440, 52),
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
	})
	ScreenScale.attach(label)
	Create("ScreenGui", {
		Name = "Notifications",
		ResetOnSpawn = false,
		DisplayOrder = 3,
		IgnoreGuiInset = true,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	}, { label })

	local function fade(isVisible: boolean)
		TweenService:Create(label, FADE, {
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
		label.Text = if name then string.format(text, name) else text
		fade(true)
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
