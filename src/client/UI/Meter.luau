--!strict
--[[
	Linha de leitura: nome, barra e número. A parte da barra acima do limite atual fica tingida,
	para mostrar o que a contaminação tirou.
]]
local TweenService = game:GetService("TweenService")

local Create = require(script.Parent.Create)
local Theme = require(script.Parent.Theme)

local TWEEN = TweenInfo.new(0.15, Enum.EasingStyle.Linear)
local BAR_WIDTH = 190

local Meter = {}
Meter.__index = Meter

export type Meter = typeof(setmetatable(
	{} :: { Frame: Frame, _fill: Frame, _blocked: Frame, _number: TextLabel },
	Meter
))

function Meter.new(label: string, color: Color3, layoutOrder: number): Meter
	local fill = Create("Frame", {
		Name = "Fill",
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	})
	local blocked = Create("Frame", {
		Name = "Blocked",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		BackgroundColor3 = Theme.Contamination,
		BackgroundTransparency = 0.65,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1),
	})
	local number = Create("TextLabel", {
		Name = "Number",
		BackgroundTransparency = 1,
		FontFace = Theme.Number,
		TextSize = 20,
		TextColor3 = Theme.Light,
		TextStrokeColor3 = Theme.Ink,
		TextStrokeTransparency = 0.6,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(60, 20),
	})
	local frame = Create("Frame", {
		Name = "Meter",
		BackgroundTransparency = 1,
		LayoutOrder = layoutOrder,
		Size = UDim2.fromOffset(BAR_WIDTH, 30),
	}, {
		Create("TextLabel", {
			Name = "Label",
			BackgroundTransparency = 1,
			FontFace = Theme.Label,
			TextSize = 15,
			Text = label,
			TextColor3 = Theme.Light,
			TextStrokeColor3 = Theme.Ink,
			TextStrokeTransparency = 0.6,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.fromOffset(130, 20),
		}),
		number,
		Create("Frame", {
			Name = "Bar",
			BackgroundColor3 = Theme.Ink,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, 23),
			Size = UDim2.new(1, 0, 0, 5),
		}, { fill, blocked }),
	})
	return setmetatable({ Frame = frame, _fill = fill, _blocked = blocked, _number = number }, Meter)
end

-- limit: o máximo alcançável no momento, se for menor que max.
function Meter.set(self: Meter, value: number, max: number, limit: number?)
	self._number.Text = tostring(value)
	local ratio = math.clamp(value / max, 0, 1)
	TweenService:Create(self._fill, TWEEN, { Size = UDim2.fromScale(ratio, 1) }):Play()
	self._blocked.Size = UDim2.fromScale(1 - math.clamp((limit or max) / max, 0, 1), 1)
end

function Meter.setColor(self: Meter, color: Color3)
	self._fill.BackgroundColor3 = color
end

return Meter
