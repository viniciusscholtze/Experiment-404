--!strict
-- Sinalizar para a equipe o que está na mira: tecla T, botão do meio do mouse ou direita no direcional.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Life = require(script.Parent.Parent.Core.Life)
local Network = require(script.Parent.Parent.Core.Network)
local Screen = require(script.Parent.Parent.UI.Screen)
local Session = require(script.Parent.Parent.Core.Session)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Texts = require(ReplicatedStorage.Configurations.Texts)

local ACTION = "Ping"

local PingController = {}

local localPlayer = Players.LocalPlayer

function PingController.ping()
	if Session.getRole() == "Mission" and not Screen.isAnyOpen() and Life.getRoot(localPlayer) then
		Network.fire("Ping", workspace.CurrentCamera.CFrame.LookVector)
	end
end

function PingController.Start()
	local function bind()
		ContextActionService:UnbindAction(ACTION)
		-- Na base não há o que sinalizar, nem botão de toque.
		if Session.getRole() ~= "Mission" then
			return
		end
		ContextActionService:BindAction(ACTION, function(_, inputState: Enum.UserInputState)
			if inputState == Enum.UserInputState.Begin then
				PingController.ping()
			end
			return Enum.ContextActionResult.Pass
		end, true, Enum.KeyCode.T, Enum.UserInputType.MouseButton3, Enum.KeyCode.DPadRight)
		ContextActionService:SetTitle(ACTION, Texts.Ping.Button)
	end
	ReplicatedStorage.SessionState:GetAttributeChangedSignal(SessionAttributes.ServerRole):Connect(bind)
	bind()
end

return PingController
