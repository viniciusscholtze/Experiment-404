--!strict
-- Botão de texto das telas.
local Create = require(script.Parent.Create)
local InterfaceSound = require(script.Parent.Parent.Core.InterfaceSound)
local Panel = require(script.Parent.Panel)
local Theme = require(script.Parent.Theme)

export type Options = {
	Text: string,
	LayoutOrder: number?,
	Width: number?,
	-- Destaque para a ação principal da tela.
	IsPrimary: boolean?,
	IsSelected: boolean?,
	IsDisabled: boolean?,
	OnActivated: () -> (),
}

local HEIGHT = 40

local function Button(options: Options): TextButton
	local isFilled = options.IsPrimary and not options.IsDisabled
	local button = Create("TextButton", {
		Name = options.Text,
		LayoutOrder = options.LayoutOrder or 0,
		Size = if options.Width then UDim2.fromOffset(options.Width, HEIGHT) else UDim2.new(1, 0, 0, HEIGHT),
		AutoButtonColor = not options.IsDisabled,
		Active = not options.IsDisabled,
		BackgroundColor3 = if isFilled then Theme.Energy else Theme.Surface,
		FontFace = Theme.Label,
		TextSize = 17,
		TextColor3 = if isFilled then Theme.Ink elseif options.IsDisabled then Theme.LightMuted else Theme.Light,
		Text = options.Text,
	}, {
		Panel.corner(),
		Panel.stroke(
			if options.IsSelected then Theme.Energy else Theme.Light,
			if options.IsSelected then 0 else 0.85
		),
	})
	if not options.IsDisabled then
		button.Activated:Connect(function()
			InterfaceSound.click()
			options.OnActivated()
		end)
	end
	return button
end

return Button
