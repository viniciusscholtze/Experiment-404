--!strict
-- Um espaço do inventário no HUD: número, tipo e a miniatura do item.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Create = require(script.Parent.Create)
local ItemModels = require(ReplicatedStorage.Modules.ItemModels)
local Panel = require(script.Parent.Panel)
local Theme = require(script.Parent.Theme)

local SIZE = 66
local FRONT_VIEW = CFrame.Angles(math.rad(-20), math.rad(30), 0)
local SIDE_VIEW = CFrame.Angles(math.rad(-10), math.rad(75), 0)

local ItemSlot = {}
ItemSlot.__index = ItemSlot

export type ItemSlot = typeof(setmetatable(
	{} :: { Button: TextButton, _category: TextLabel, _viewport: ViewportFrame, _stroke: UIStroke, _charge: TextLabel, _itemId: string? },
	ItemSlot
))

function ItemSlot.new(index: number, category: string): ItemSlot
	local categoryLabel = Create("TextLabel", {
		Name = "Category",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		FontFace = Theme.Label,
		TextSize = 12,
		TextColor3 = Theme.LightMuted,
		Text = category,
	})
	local viewport = Create("ViewportFrame", {
		Name = "Item",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Ambient = Color3.fromRGB(170, 180, 180),
		LightDirection = Vector3.new(-1, -1.5, -1),
	})
	local stroke = Panel.stroke(Theme.Light, 0.8)
	local chargeLabel = Create("TextLabel", {
		Name = "Charge",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -5, 1, -3),
		Size = UDim2.fromOffset(40, 14),
		BackgroundTransparency = 1,
		FontFace = Theme.Number,
		TextSize = 14,
		TextColor3 = Theme.Light,
		TextStrokeColor3 = Theme.Ink,
		TextStrokeTransparency = 0.3,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "",
	})
	local button = Create("TextButton", {
		Name = `Slot{index}`,
		LayoutOrder = index,
		Size = UDim2.fromOffset(SIZE, SIZE),
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.4,
		Text = "",
	}, {
		Panel.corner(),
		stroke,
		categoryLabel,
		viewport,
		Create("TextLabel", {
			Name = "Key",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(6, 4),
			Size = UDim2.fromOffset(12, 14),
			FontFace = Theme.Number,
			TextSize = 13,
			TextColor3 = Theme.LightMuted,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = tostring(index),
		}),
		chargeLabel,
	})
	return setmetatable({
		Button = button,
		_category = categoryLabel,
		_viewport = viewport,
		_stroke = stroke,
		_charge = chargeLabel,
		_itemId = nil :: string?,
	}, ItemSlot)
end

function ItemSlot.setItem(self: ItemSlot, itemId: string?)
	if self._itemId == itemId then
		return
	end
	self._itemId = itemId
	self._viewport:ClearAllChildren()
	self._category.Visible = itemId == nil
	if not itemId then
		return
	end
	local model = ItemModels.clone(itemId)
	local center, size = model:GetBoundingBox()
	model.Parent = self._viewport
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	-- Um item comprido, como uma arma, é visto de lado.
	local angle = if size.Z > size.X * 1.5 then SIDE_VIEW else FRONT_VIEW
	camera.CFrame = center * angle:Inverse() * CFrame.new(0, 0, size.Magnitude * 2)
	camera.Parent = self._viewport
	self._viewport.CurrentCamera = camera
end

-- A carga em texto; vazio, nada aparece.
function ItemSlot.setCharge(self: ItemSlot, text: string, isEmpty: boolean)
	self._charge.Text = text
	self._charge.TextColor3 = if isEmpty then Theme.Danger else Theme.Light
end

function ItemSlot.setSelected(self: ItemSlot, isSelected: boolean)
	self._stroke.Color = if isSelected then Theme.Energy else Theme.Light
	self._stroke.Transparency = if isSelected then 0 else 0.8
	self._stroke.Thickness = if isSelected then 2 else 1
end

return ItemSlot
