--!strict
-- Leitor dos documentos encontrados nas instalações.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Create = require(script.Parent.Parent.UI.Create)
local DocumentConfig = require(ReplicatedStorage.Configurations.DocumentConfig)
local Network = require(script.Parent.Parent.Core.Network)
local Screen = require(script.Parent.Parent.UI.Screen)
local Theme = require(script.Parent.Parent.UI.Theme)

local DocumentController = {}

function DocumentController.Start()
	local screen = Screen.new("Document", "", 620, 440)
	local function text(size: number, color: Color3, y: number, height: UDim): TextLabel
		return Create("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.new(UDim.new(1, 0), height),
			FontFace = Theme.Body,
			TextSize = size,
			TextColor3 = color,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			LineHeight = 1.25,
			Parent = screen.Body,
		})
	end
	local source = text(15, Theme.LightMuted, 0, UDim.new(0, 24))
	local body = text(19, Theme.Light, 40, UDim.new(1, -40))

	Network.on("ShowDocument", function(id: string)
		local document = DocumentConfig[id]
		screen:setTitle(document.Title)
		source.Text = document.Source
		body.Text = document.Body
		screen:open()
	end)
end

return DocumentController
