--!strict
-- Cópias dos modelos dos itens, para o mundo, a mão do jogador e as miniaturas do HUD.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tags = require(ReplicatedStorage.Shared.Tags)

local ItemModels = {}

function ItemModels.clone(itemId: string): Model
	local template = ReplicatedStorage.Assets.Items:FindFirstChild(itemId)
	assert(template and template:IsA("Model"), `item sem modelo: {itemId}`)
	return template:Clone()
end

-- Uma cópia que ninguém pode pegar.
function ItemModels.cloneForDisplay(itemId: string): Model
	local model = ItemModels.clone(itemId)
	model:RemoveTag(Tags.Interactable)
	return model
end

-- A altura do ponto mais baixo do modelo, seja qual for a posição em que ele está deitado.
function ItemModels.getBottom(model: Model): number
	local bottom = math.huge
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local frame, half = part.CFrame, part.Size / 2
			local reach = math.abs(frame.RightVector.Y) * half.X
				+ math.abs(frame.UpVector.Y) * half.Y
				+ math.abs(frame.LookVector.Y) * half.Z
			bottom = math.min(bottom, frame.Position.Y - reach)
		end
	end
	return bottom
end

return ItemModels
