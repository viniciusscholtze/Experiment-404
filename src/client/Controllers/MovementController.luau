--!strict
--[[
	Pedido de corrida: Shift no teclado, L3 no controle ou botão na tela. Andar é o controle
	padrão do Roblox. Quem decide se o jogador corre de fato é o servidor. Nas opções, a tecla pode alternar
	em vez de ser segurada; a corrida então acaba quando o jogador para.
]]
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Network = require(script.Parent.Parent.Core.Network)
local Preferences = require(script.Parent.Parent.Core.Preferences)
local Texts = require(ReplicatedStorage.Configurations.Texts)

local ACTION = "Sprint"
-- Abaixo do limite de frequência do servidor: um pedido recusado deixaria a corrida presa.
local MIN_SEND_SECONDS = 0.15
local STOP_CHECK_SECONDS = 0.2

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

local function isStanding(): boolean
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid == nil or humanoid.MoveDirection.Magnitude < 0.1
end

-- A tecla de correr foi apertada ou solta.
function MovementController.onSprintKey(isDown: boolean)
	if not Preferences.isOn("SprintToggle") then
		MovementController.setSprintRequested(isDown)
	elseif isDown then
		MovementController.setSprintRequested(not requested and not isStanding())
	end
end

function MovementController.Start()
	ContextActionService:BindAction(ACTION, function(_, inputState: Enum.UserInputState)
		MovementController.onSprintKey(inputState == Enum.UserInputState.Begin)
		return Enum.ContextActionResult.Pass
	end, true, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)
	ContextActionService:SetTitle(ACTION, Texts.Hud.SprintButton)

	-- Ao trocar de janela com a tecla apertada, o aviso de que ela foi solta não chega.
	UserInputService.WindowFocusReleased:Connect(function()
		MovementController.setSprintRequested(false)
	end)

	while true do
		task.wait(STOP_CHECK_SECONDS)
		if requested and Preferences.isOn("SprintToggle") and isStanding() then
			MovementController.setSprintRequested(false)
		end
	end
end

return MovementController
