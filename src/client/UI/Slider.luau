--!strict
-- Controle deslizante: arrastar a barra, ou os botões de menos e mais, que também servem ao controle.
local UserInputService = game:GetService("UserInputService")

local Button = require(script.Parent.Button)
local Create = require(script.Parent.Create)
local Theme = require(script.Parent.Theme)

export type Options = {
	Min: number,
	Max: number,
	Step: number,
	Value: number,
	-- O valor mudou pela mão do jogador.
	OnChanged: (value: number) -> (),
}

local HEIGHT = 26
local BUTTON_WIDTH = 30
local GAP = 12

-- Retorna o controle e a função que mostra outro valor, sem avisar de volta.
local function Slider(options: Options): (Frame, (value: number) -> ())
	local value = options.Value
	local fill: Frame = Create("Frame", { Name = "Fill", BackgroundColor3 = Theme.Energy, BorderSizePixel = 0 })
	local knob: Frame = Create("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(8, 18),
		BackgroundColor3 = Theme.Light,
		BorderSizePixel = 0,
	})
	local track: TextButton = Create("TextButton", {
		Name = "Track",
		AutoButtonColor = false,
		Selectable = false,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(BUTTON_WIDTH + GAP, 0),
		Size = UDim2.new(1, -(BUTTON_WIDTH + GAP) * 2, 1, 0),
		Text = "",
	}, {
		Create("Frame", {
			Name = "Bar",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.new(1, 0, 0, 6),
			BackgroundColor3 = Theme.Surface,
			BorderSizePixel = 0,
		}, { fill }),
		knob,
	})

	local function show(new: number)
		value = new
		local fraction = (new - options.Min) / (options.Max - options.Min)
		fill.Size = UDim2.fromScale(fraction, 1)
		knob.Position = UDim2.fromScale(fraction, 0.5)
	end
	local function change(new: number)
		local stepped = options.Min + math.round((new - options.Min) / options.Step) * options.Step
		stepped = math.clamp(stepped, options.Min, options.Max)
		if stepped ~= value then
			show(stepped)
			options.OnChanged(stepped)
		end
	end
	show(value)

	local function addStep(name: string, text: string, scale: number, direction: number): TextButton
		local button = Button({
			Text = text,
			Width = BUTTON_WIDTH,
			OnActivated = function()
				change(value + options.Step * direction)
			end,
		})
		button.Name = name
		button.Size = UDim2.new(0, BUTTON_WIDTH, 1, 0)
		button.AnchorPoint = Vector2.new(scale, 0)
		button.Position = UDim2.fromScale(scale, 0)
		return button
	end

	local function follow(input: InputObject)
		change(options.Min + (input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X * (options.Max - options.Min))
	end
	track.InputBegan:Connect(function(began)
		local isTouch = began.UserInputType == Enum.UserInputType.Touch
		if not isTouch and began.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		follow(began)
		local moved, ended: RBXScriptConnection?
		moved = UserInputService.InputChanged:Connect(function(input)
			if if isTouch then input == began else input.UserInputType == Enum.UserInputType.MouseMovement then
				follow(input)
			end
		end)
		-- Soltar fora da barra também conta.
		ended = UserInputService.InputEnded:Connect(function(input)
			if input == began or (not isTouch and input.UserInputType == Enum.UserInputType.MouseButton1) then
				for _, connection in { moved, ended } :: { RBXScriptConnection } do
					connection:Disconnect()
				end
			end
		end)
	end)

	return Create("Frame", {
		Name = "Slider",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, HEIGHT),
	}, { addStep("Less", "–", 0, -1), track, addStep("More", "+", 1, 1) }), show
end

return Slider
