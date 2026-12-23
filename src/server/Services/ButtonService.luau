--!strict
--[[
	Botões e painéis. Cada um tem o atributo Channel; ao ser acionado, dispara Activated com o
	nome do canal, e quem cuida do mecanismo reage. O botão não sabe o que controla.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local InteractionConfig = require(ReplicatedStorage.Configurations.InteractionConfig)
local InteractionService = require(ServerScriptService.Services.InteractionService)
local Signal = require(ReplicatedStorage.Modules.Signal)
local Texts = require(ReplicatedStorage.Configurations.Texts)

local ButtonService = {
	-- (channel: string, player: Player)
	Activated = Signal.new(),
}

local function press(player: Player, button: Instance)
	InteractionService.setEnabled(button, false)
	local light = button:FindFirstChild("Light")
	if light and light:IsA("BasePart") then
		light.Material = Enum.Material.SmoothPlastic
	end
	ButtonService.Activated:fire(button:GetAttribute("Channel"), player)

	task.delay(InteractionConfig.ButtonCooldownSeconds, function()
		if light and light:IsA("BasePart") then
			light.Material = Enum.Material.Neon
		end
		InteractionService.setEnabled(button, true)
	end)
end

function ButtonService.Init()
	InteractionService.registerHandler("Button", {
		getActionText = function()
			return Texts.Actions.Activate
		end,
		getObjectText = function(button)
			return button:GetAttribute("Label") :: string
		end,
		interact = press,
	})
end

return ButtonService
