--!strict
--[[
	O item na mão, em primeira pessoa: uma cópia do modelo à frente da câmera, que balança ao andar,
	recua ao disparar e desce durante a recarga. Os outros jogadores veem a cópia do HeldItemService.
]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ItemModels = require(ReplicatedStorage.Modules.ItemModels)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)

local BIND_NAME = "ExperimentViewmodel"
local REST = CFrame.new(0.72, -0.62, -1.75)
-- Menor que no mundo: no tamanho real, tão perto da câmera, o item taparia a tela.
local SCALE = 0.5
-- De onde o item sobe ao ser sacado, e para onde desce na recarga.
local LOWERED = CFrame.new(0, -1.3, 0.3) * CFrame.Angles(math.rad(-35), 0, 0)
local RAISE_RESPONSE = 9
local RECOIL_RESPONSE = 11
local SWAY = 0.05

local ViewmodelController = {}

local localPlayer = Players.LocalPlayer
local model: Model? = nil
-- 0 guardado, 1 na mão.
local raised = 0
-- Recuo do último disparo, em graus, voltando a zero.
local kick = 0
local phase = 0

local function damp(response: number, dt: number): number
	return 1 - math.exp(-response * dt)
end

local function show(itemId: string?)
	if model then
		model:Destroy()
		model = nil
	end
	raised = 0
	kick = 0
	if itemId then
		local copy = ItemModels.cloneForDisplay(itemId)
		for _, part in copy:GetDescendants() do
			if part:IsA("BasePart") then
				part.CastShadow = false
			end
		end
		copy:ScaleTo(SCALE)
		copy.Name = "Viewmodel"
		copy.Parent = workspace.CurrentCamera
		model = copy
	end
end

local function step(dt: number)
	local current = model
	if not current then
		return
	end
	local isLowered = localPlayer:GetAttribute(SessionAttributes.IsReloading) == true
	raised += ((if isLowered then 0 else 1) - raised) * damp(RAISE_RESPONSE, dt)
	kick -= kick * damp(RECOIL_RESPONSE, dt)

	local sway = CFrame.identity
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") and not GuiService.ReducedMotionEnabled then
		local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		phase += speed * dt * 0.55
		local strength = math.min(1, speed / 16) * SWAY
		sway = CFrame.new(math.sin(phase) * strength, -math.abs(math.cos(phase)) * strength, 0)
	end
	current:PivotTo(
		workspace.CurrentCamera.CFrame
			* REST
			* sway
			* LOWERED:Lerp(CFrame.identity, raised)
			* CFrame.new(0, 0, kick * 0.06)
			* CFrame.Angles(math.rad(kick * 2.5), 0, 0)
	)
end

function ViewmodelController.kick(degrees: number)
	kick = if GuiService.ReducedMotionEnabled then degrees * 0.3 else degrees
end

-- A ponta do item, de onde sai o disparo; nil se não houver item à mostra.
function ViewmodelController.getMuzzle(): Vector3?
	local muzzle = model and model:FindFirstChild("Muzzle")
	return if muzzle and muzzle:IsA("BasePart") then muzzle.Position else nil
end

function ViewmodelController.Start()
	local function refresh()
		show(if localPlayer.Character then localPlayer:GetAttribute(SessionAttributes.HeldItem) :: string? else nil)
	end
	localPlayer:GetAttributeChangedSignal(SessionAttributes.HeldItem):Connect(refresh)
	localPlayer:GetPropertyChangedSignal("Character"):Connect(refresh)
	refresh()
	-- Depois da câmera, para não atrasar um quadro.
	RunService:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Camera.Value + 2, step)
end

return ViewmodelController
