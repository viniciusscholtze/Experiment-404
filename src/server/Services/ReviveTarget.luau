--!strict
-- O aviso de socorro que acompanha quem foi derrubado. A pose do corpo é do DownedPoseController.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tags = require(ReplicatedStorage.Shared.Tags)

local NAME = "ReviveTarget"

local ReviveTarget = {}

function ReviveTarget.add(character: Model): Model
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local target = Instance.new("Model")
	target.Name = NAME
	target:SetAttribute("InteractionType", "Revive")
	local anchor = Instance.new("Part")
	anchor.Name = "PromptAnchor"
	anchor.Size = Vector3.one * 0.4
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Massless = true
	anchor.CFrame = root.CFrame * CFrame.new(0, -1, 0)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = root, anchor
	weld.Parent = anchor
	anchor.Parent = target
	target.Parent = character
	-- Por último: a tag avisa o InteractionService, que precisa do alvo já no mundo.
	target:AddTag(Tags.Interactable)
	return target
end

function ReviveTarget.remove(character: Model)
	local target = character:FindFirstChild(NAME)
	if target then
		target:Destroy()
	end
end

return ReviveTarget
