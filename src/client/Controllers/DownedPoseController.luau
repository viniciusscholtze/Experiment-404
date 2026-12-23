--!strict
--[[
	Deita o corpo de quem foi derrubado. Cada cliente inclina a junta da raiz por cima da animação, a
	cada quadro: é o modo indicado pelo Roblox, que recalcula as juntas e não replica esta mudança.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Life = require(script.Parent.Parent.Core.Life)

-- Do chão até o quadril de quem está deitado.
local LYING_HEIGHT = 0.6
local LYING_ANGLE = math.rad(-85)

local DownedPoseController = {}

-- A junta entre a raiz e o quadril. Os avatares atuais usam AnimationConstraint; os antigos, Motor6D.
local function getRootJoint(character: Model): any
	local torso = character:FindFirstChild("LowerTorso")
	if torso then
		for _, child in torso:GetChildren() do
			if child:IsA("AnimationConstraint") or child:IsA("Motor6D") then
				return child
			end
		end
	end
	return nil
end

local function lay(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local joint = getRootJoint(character)
	if not humanoid or not joint then
		return
	end
	local animator = humanoid:FindFirstChildOfClass("Animator") :: any
	-- Longe da câmera, o Roblox pula quadros da animação e a junta ainda guarda a pose anterior.
	if animator and animator.EvaluationThrottled then
		return
	end
	joint.Transform = CFrame.new(0, LYING_HEIGHT - humanoid.HipHeight, 0)
		* CFrame.Angles(LYING_ANGLE, 0, 0)
		* joint.Transform
end

function DownedPoseController.Start()
	RunService.PreSimulation:Connect(function()
		for _, player in Players:GetPlayers() do
			local character = player.Character
			if character and Life.isDowned(player) then
				lay(character)
			end
		end
	end)
end

return DownedPoseController
