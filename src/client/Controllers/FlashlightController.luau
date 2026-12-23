--!strict
--[[
	Lanternas acesas. A do próprio jogador acompanha a câmera; as dos outros saem da cabeça de cada
	um. Quem está com ela ligada vem do atributo IsFlashlightOn; ligar e desligar passa pelo servidor.
]]
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Create = require(script.Parent.Parent.UI.Create)
local InventoryController = require(script.Parent.InventoryController)
local Network = require(script.Parent.Parent.Core.Network)
local Screen = require(script.Parent.Parent.UI.Screen)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Texts = require(ReplicatedStorage.Configurations.Texts)

local ACTION = "Flashlight"
local BIND_NAME = "ExperimentFlashlight"
-- O facho persegue o olhar com um leve atraso, como uma lanterna na mão.
local RESPONSE = 14
local OFFSET = CFrame.new(0.5, -0.4, 0)

local FlashlightController = {}

local localPlayer = Players.LocalPlayer
local beams: { [Player]: Part } = {}

local function createBeam(isOwn: boolean): Part
	return Create("Part", {
		Name = "FlashlightBeam",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Transparency = 1,
		Size = Vector3.one * 0.2,
		Parent = workspace.CurrentCamera,
	}, {
		Create("SpotLight", {
			Face = Enum.NormalId.Front,
			Angle = 55,
			Range = 58,
			Brightness = 3.2,
			Color = Color3.fromRGB(255, 244, 220),
			-- Sombras só na própria: as de seis lanternas pesariam demais.
			Shadows = isOwn,
		}),
	})
end

local function getSource(player: Player): CFrame?
	if player == localPlayer then
		return workspace.CurrentCamera.CFrame * OFFSET
	end
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if head and root and head:IsA("BasePart") and root:IsA("BasePart") then
		return CFrame.lookAlong(head.Position + root.CFrame.LookVector * 0.8, root.CFrame.LookVector)
	end
	return nil
end

local function step(dt: number)
	for _, player in Players:GetPlayers() do
		local source = if player:GetAttribute(SessionAttributes.IsFlashlightOn) == true then getSource(player) else nil
		local beam = beams[player]
		if not source then
			if beam then
				beam:Destroy()
				beams[player] = nil
			end
		elseif not beam then
			local created = createBeam(player == localPlayer)
			created.CFrame = source
			beams[player] = created
		else
			local rotation = beam.CFrame.Rotation:Lerp(source.Rotation, 1 - math.exp(-RESPONSE * dt))
			beam.CFrame = rotation + source.Position
		end
	end
end

local function toggle()
	local index = InventoryController.findSlot("Flashlight")
	if index and not Screen.isAnyOpen() then
		Network.fire("UseItem", index)
	end
end

function FlashlightController.Start()
	Players.PlayerRemoving:Connect(function(player)
		local beam = beams[player]
		if beam then
			beam:Destroy()
			beams[player] = nil
		end
	end)
	RunService:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Camera.Value + 2, step)

	-- O botão de toque só existe para quem tem uma lanterna.
	local isBound = false
	local function updateAction()
		local hasFlashlight = InventoryController.findSlot("Flashlight") ~= nil
		if hasFlashlight == isBound then
			return
		end
		isBound = hasFlashlight
		if not hasFlashlight then
			ContextActionService:UnbindAction(ACTION)
			return
		end
		ContextActionService:BindAction(ACTION, function(_, inputState: Enum.UserInputState)
			if inputState == Enum.UserInputState.Begin then
				toggle()
			end
			return Enum.ContextActionResult.Pass
		end, true, Enum.KeyCode.F, Enum.KeyCode.DPadUp)
		ContextActionService:SetTitle(ACTION, Texts.Hud.LightButton)
	end
	InventoryController.SelectionChanged:connect(updateAction)
	updateAction()
end

return FlashlightController
