--!strict
--[[
	O item na mão de cada jogador, visto pelos outros: uma cópia do modelo presa ao personagem, com o
	braço direito erguido até ela. Quem o segura vê a própria cópia, feita pelo ViewmodelController.

	Itens pesados também reduzem a velocidade (HoldSpeed).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CharacterService = require(ServerScriptService.Services.CharacterService)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local ItemModels = require(ReplicatedStorage.Modules.ItemModels)

local MODEL_NAME = "HeldItem"
-- À frente do peito, à direita.
local GRIP = CFrame.new(0.75, 0.55, -1.7)
local MODIFIER = "HeldItem"

local HeldItemService = {}

local function raiseArm(character: Model, target: BasePart, model: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local arm, hand = character:FindFirstChild("RightUpperArm"), character:FindFirstChild("RightHand")
	-- Só o R15 tem as juntas que o IKControl move.
	if not (humanoid and arm and hand) then
		return
	end
	local control = Instance.new("IKControl")
	control.Name = "HoldItem"
	control.Type = Enum.IKControlType.Position
	control.ChainRoot = arm
	control.EndEffector = hand
	control.Target = target
	control.SmoothTime = 0.1
	control.Parent = humanoid
	-- Some junto com o modelo.
	model.Destroying:Once(function()
		control:Destroy()
	end)
end

local function show(player: Player, itemId: string)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not root or not root:IsA("BasePart") then
		return
	end
	local model = ItemModels.cloneForDisplay(itemId)
	model.Name = MODEL_NAME
	local anchor = model.PrimaryPart :: BasePart
	model:PivotTo(root.CFrame * GRIP)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = if part == anchor then root else anchor
			weld.Part1 = part
			weld.Parent = part
		end
	end
	model.Parent = character
	raiseArm(character, anchor, model)
end

local function update(player: Player)
	local character = player.Character
	local current = character and character:FindFirstChild(MODEL_NAME)
	local _, itemId = InventoryService.getSelected(player)
	if current and current:GetAttribute("ItemId") == itemId then
		return
	end
	if current then
		current:Destroy()
	end
	CharacterService.setModifier(player, "Speed", MODIFIER, if itemId then ItemConfig[itemId].HoldSpeed else nil)
	if itemId then
		show(player, itemId)
	end
end

function HeldItemService.Init()
	InventoryService.Changed:connect(update)
end

return HeldItemService
