--!strict
-- Ajusta os avisos de interação só neste cliente: esconde os que estão atrás de paredes, zerando o
-- alcance, e encurta o tempo de segurar a tecla conforme a classe. O servidor faz a própria conferência.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClassStats = require(ReplicatedStorage.Modules.ClassStats)
local Life = require(script.Parent.Parent.Core.Life)
local Sight = require(ReplicatedStorage.Modules.Sight)
local Tags = require(ReplicatedStorage.Shared.Tags)

local CHECK_SECONDS = 0.1
-- A câmera fica acima do corpo, de onde o Roblox mede a distância.
local CAMERA_MARGIN = 4

local PromptSightController = {}

local localPlayer = Players.LocalPlayer

local function update(eye: Vector3)
	-- Quem foi derrubado não aciona nada, nem o socorro do próprio corpo.
	local isDowned = Life.isDowned(localPlayer)
	for _, target in CollectionService:GetTagged(Tags.Interactable) do
		local anchor = target:FindFirstChild("PromptAnchor")
		local prompt = anchor and anchor:FindFirstChildOfClass("ProximityPrompt")
		if not (prompt and anchor and anchor:IsA("BasePart")) then
			continue
		end
		local reach = prompt:GetAttribute("Reach") :: number
		local isNear = (anchor.Position - eye).Magnitude < reach + CAMERA_MARGIN
		local isHidden = isNear and (isDowned or not Sight.isClear(eye, anchor.Position, target))
		prompt.MaxActivationDistance = if isHidden then 0 else reach
		local holdSeconds = prompt:GetAttribute("HoldSeconds") :: number?
		if isNear and holdSeconds and holdSeconds > 0 then
			prompt.HoldDuration = holdSeconds
				* ClassStats.getHoldFactor(
					localPlayer,
					target:GetAttribute("InteractionType") :: string,
					target:GetAttribute("Kind") :: string?
				)
		end
	end
end

function PromptSightController.Start()
	while true do
		local camera = workspace.CurrentCamera
		if camera then
			update(camera.CFrame.Position)
		end
		task.wait(CHECK_SECONDS)
	end
end

return PromptSightController
