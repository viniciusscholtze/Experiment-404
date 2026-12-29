--!strict
--[[
	Acabamento da câmera em primeira pessoa: balanço ao andar e campo de visão na corrida.
	A câmera em si é a padrão do Roblox, travada por StarterPlayer.CameraMode.
]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CameraConfig = require(ReplicatedStorage.Configurations.CameraConfig)
local Life = require(script.Parent.Parent.Core.Life)
local Preferences = require(script.Parent.Parent.Core.Preferences)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)

-- A câmera de quem foi derrubado fica rente ao chão.
local DOWNED_OFFSET = Vector3.new(0, -2.6, 0)

local CameraController = {}

local BIND_NAME = "ExperimentCamera"

local localPlayer = Players.LocalPlayer
local bobPhase = 0

-- Suavização exponencial, igual em qualquer taxa de quadros.
local function damp(response: number, dt: number): number
	return 1 - math.exp(-response * dt)
end

local function getBobOffset(humanoid: Humanoid, root: BasePart, dt: number): Vector3
	if GuiService.ReducedMotionEnabled or not Preferences.isOn("HeadBob") or humanoid.FloorMaterial == Enum.Material.Air then
		return Vector3.zero
	end
	local velocity = root.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	if speed < 0.5 then
		return Vector3.zero
	end
	local bob = CameraConfig.HeadBob
	bobPhase = (bobPhase + speed * bob.CyclesPerStud * dt) % 1
	local angle = bobPhase * 2 * math.pi
	return Vector3.new(math.sin(angle) * bob.Horizontal, math.sin(angle * 2) * bob.Vertical, 0)
end

local function step(dt: number)
	local camera = workspace.CurrentCamera
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (camera and humanoid and root and root:IsA("BasePart")) then
		return
	end

	local offset = getBobOffset(humanoid, root, dt)
	if Life.isDowned(localPlayer) then
		offset += DOWNED_OFFSET
	end
	humanoid.CameraOffset = humanoid.CameraOffset:Lerp(offset, damp(CameraConfig.HeadBob.Response, dt))

	local isSprinting = localPlayer:GetAttribute(SessionAttributes.IsSprinting) == true
		and not GuiService.ReducedMotionEnabled
	local targetFov = Preferences.get("FieldOfView") + if isSprinting then CameraConfig.SprintExtraView else 0
	camera.FieldOfView += (targetFov - camera.FieldOfView) * damp(CameraConfig.FieldOfViewResponse, dt)
end

-- O Roblox esconde o próprio corpo em primeira pessoa, mas não os textos presos a ele: o número das
-- costas apareceria na tela de quem cai.
local function hideOwnLabels(character: Model)
	local function hide(descendant: Instance)
		if descendant:IsA("SurfaceGui") then
			descendant.Enabled = false
		end
	end
	character.DescendantAdded:Connect(hide)
	for _, descendant in character:GetDescendants() do
		hide(descendant)
	end
end

function CameraController.Start()
	localPlayer.CharacterAdded:Connect(hideOwnLabels)
	if localPlayer.Character then
		hideOwnLabels(localPlayer.Character)
	end
	-- Antes da câmera padrão, que lê CameraOffset no mesmo quadro.
	RunService:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Camera.Value - 1, step)
end

return CameraController
