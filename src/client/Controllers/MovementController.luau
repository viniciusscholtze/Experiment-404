--!strict
--[[
	Pedido de corrida: Shift no teclado, L3 no controle ou botão na tela. Andar é o controle
	padrão do Roblox. Quem decide se o jogador corre de fato é o servidor.
]]
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Network = require(script.Parent.Parent.Core.Network)
local Texts = require(ReplicatedStorage.Configurations.Texts)

local ACTION = "Sprint"
-- Abaixo do limite de frequência do servidor: um pedido recusado deixaria a corrida presa.
local MIN_SEND_SECONDS = 0.15

local MovementController = {}

local requested, sent = false, false
local lastSentAt = 0
local isScheduled = false

local function send()
	isScheduled = false
	if requested ~= sent then
		sent = requested
		lastSentAt = os.clock()
		Network.fire("SetSprinting", sent)
	end
end

function MovementController.setSprintRequested(isRequested: boolean)
	requested = isRequested
	if isScheduled then
		return
	end
	local remaining = MIN_SEND_SECONDS - (os.clock() - lastSentAt)
	if remaining <= 0 then
		send()
	else
		isScheduled = true
		task.delay(remaining, send)
	end
end

function MovementController.Start()
	ContextActionService:BindAction(ACTION, function(_, inputState: Enum.UserInputState)
		MovementController.setSprintRequested(inputState == Enum.UserInputState.Begin)
		return Enum.ContextActionResult.Pass
	end, true, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)
	ContextActionService:SetTitle(ACTION, Texts.Hud.SprintButton)

	-- Ao trocar de janela com a tecla apertada, o aviso de que ela foi solta não chega.
	UserInputService.WindowFocusReleased:Connect(function()
		MovementController.setSprintRequested(false)
	end)
end

return MovementController
