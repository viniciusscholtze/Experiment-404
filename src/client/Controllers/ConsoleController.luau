--!strict
-- Tela do console da segurança: as portas do complexo, para abrir e fechar à distância.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Button = require(script.Parent.Parent.UI.Button)
local Create = require(script.Parent.Parent.UI.Create)
local Network = require(script.Parent.Parent.Core.Network)
local Screen = require(script.Parent.Parent.UI.Screen)
local Texts = require(ReplicatedStorage.Configurations.Texts)

type DoorEntry = { Id: number, Label: string, IsOpen: boolean }

local ConsoleController = {}

function ConsoleController.Start()
	local screen = Screen.new("Console", Texts.Mission.ConsoleTitle, 640, 480)
	local list: ScrollingFrame = Create("ScrollingFrame", {
		Name = "Doors",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		Parent = screen.Body,
	}, {
		Create("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2) }),
		Create("UIGridLayout", {
			CellSize = UDim2.new(0.5, -12, 0, 44),
			CellPadding = UDim2.fromOffset(10, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	local function draw(doors: { DoorEntry })
		for _, child in list:GetChildren() do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
		for _, door in doors do
			local status = if door.IsOpen then Texts.Mission.Open else Texts.Mission.Closed
			local button = Button({
				Text = `{door.Label}   ·   {status}`,
				LayoutOrder = door.Id,
				IsSelected = door.IsOpen,
				OnActivated = function()
					local ok, updated = Network.request("SetConsoleDoor", door.Id, not door.IsOpen)
					if ok then
						draw(updated)
					end
				end,
			})
			button.Parent = list
		end
	end

	Network.on("OpenConsole", function(doors: { DoorEntry })
		draw(doors)
		screen:open()
	end)
end

return ConsoleController
