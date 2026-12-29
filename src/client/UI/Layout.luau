--!strict
-- Textos e colunas das telas.
local Create = require(script.Parent.Create)
local Theme = require(script.Parent.Theme)

local Layout = {}

-- Um parágrafo da largura da coluna, com a altura que o texto pedir.
function Layout.text(content: string, size: number, color: Color3, order: number): TextLabel
	return Create("TextLabel", {
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		FontFace = Theme.Body,
		TextSize = size,
		TextColor3 = color,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = content,
	})
end

function Layout.label(content: string, size: number, color: Color3, order: number): TextLabel
	local line = Layout.text(content, size, color, order)
	line.FontFace = Theme.Label
	return line
end

-- O título de um grupo de informações.
function Layout.heading(content: string, order: number): TextLabel
	return Layout.label(content, 13, Theme.LightMuted, order)
end

function Layout.spacer(height: number, order: number): Frame
	return Create("Frame", { LayoutOrder = order, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height) })
end

-- Uma coluna de cima a baixo do parent, com os filhos empilhados pela LayoutOrder.
function Layout.column(parent: Instance, name: string, x: number, width: UDim, children: { Instance }): Frame
	table.insert(children, Create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }))
	return Create("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.new(width, UDim.new(1, 0)),
		Parent = parent,
	}, children)
end

return Layout
