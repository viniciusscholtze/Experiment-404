--!strict
-- Moldura escura padrão dos avisos e espaços do HUD.
local Create = require(script.Parent.Create)
local Theme = require(script.Parent.Theme)

local Panel = {}

function Panel.corner(): UICorner
	return Create("UICorner", { CornerRadius = UDim.new(0, 3) })
end

function Panel.stroke(color: Color3, transparency: number): UIStroke
	return Create("UIStroke", {
		Color = color,
		Transparency = transparency,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function Panel.line(text: string, size: number, color: Color3): TextLabel
	return Create("TextLabel", {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, size + 3),
		FontFace = Theme.Label,
		TextSize = size,
		TextColor3 = color,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
	})
end

return Panel
