--!strict
-- Botão de lista: um nome e, embaixo dele, a situação.
local Button = require(script.Parent.Button)
local Create = require(script.Parent.Create)
local Theme = require(script.Parent.Theme)

export type Options = {
	Text: string,
	Status: string,
	LayoutOrder: number,
	IsSelected: boolean?,
	-- Ainda não é do jogador: o nome fica apagado.
	IsMuted: boolean?,
	-- A situação merece destaque.
	IsActive: boolean?,
	OnActivated: () -> (),
}

local HEIGHT = 56

local function RowButton(options: Options): TextButton
	local button = Button({
		Text = options.Text,
		LayoutOrder = options.LayoutOrder,
		IsSelected = options.IsSelected,
		OnActivated = options.OnActivated,
	})
	button.Size = UDim2.new(1, 0, 0, HEIGHT)
	button.TextYAlignment = Enum.TextYAlignment.Top
	button.TextColor3 = if options.IsMuted then Theme.LightMuted else Theme.Light
	Create("UIPadding", { PaddingTop = UDim.new(0, 8), Parent = button })
	Create("TextLabel", {
		Name = "Status",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -7),
		Size = UDim2.new(1, 0, 0, 16),
		FontFace = Theme.Body,
		TextSize = 14,
		TextColor3 = if options.IsActive then Theme.Energy else Theme.LightMuted,
		Text = options.Status,
		Parent = button,
	})
	return button
end

return RowButton
