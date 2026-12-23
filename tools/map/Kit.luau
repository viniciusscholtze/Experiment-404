--[[
	Peças com que o cenário é montado. Tudo é criado já ancorado, com as tags e os atributos que o
	código do jogo espera. Medidas em studs; a frente de uma porta ou botão é o -Z do seu CFrame.
]]
local roblox = require("@lune/roblox")

local Instance, CFrame, Vector3, Color3 = roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3
local UDim2, Enum = roblox.UDim2, roblox.Enum

local Kit = {}

Kit.DOOR_WIDTH = 6
Kit.DOOR_HEIGHT = 8
Kit.WALL_THICKNESS = 1

Kit.Colors = {
	Floor = Color3.fromRGB(71, 77, 82),
	Wall = Color3.fromRGB(150, 158, 156),
	Frame = Color3.fromRGB(58, 64, 66),
	Door = Color3.fromRGB(104, 114, 116),
	Stripe = Color3.fromRGB(196, 160, 52),
	Access = Color3.fromRGB(96, 190, 196),
	Locked = Color3.fromRGB(222, 74, 58),
	Ink = Color3.fromRGB(14, 18, 18),
}

function Kit.create(className, properties, children)
	local instance = Instance.new(className)
	for name, value in properties do
		if name ~= "Parent" and name ~= "Attributes" and name ~= "Tags" then
			instance[name] = value
		end
	end
	for name, value in properties.Attributes or {} do
		instance:SetAttribute(name, value)
	end
	for _, tag in properties.Tags or {} do
		instance:AddTag(tag)
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	instance.Parent = properties.Parent
	return instance
end

-- Desloca uma peça, ou todas as de um modelo, montadas em torno da origem.
function Kit.move(instance, offset)
	if instance:IsA("BasePart") then
		instance.CFrame = offset * instance.CFrame
	end
	for _, descendant in instance:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.CFrame = offset * descendant.CFrame
		end
	end
end

function Kit.part(name, size, cframe, color, material, extra)
	local properties = {
		Name = name,
		Anchored = true,
		Size = size,
		CFrame = cframe,
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth,
	}
	for key, value in extra or {} do
		properties[key] = value
	end
	return Kit.create("Part", properties)
end

-- Detalhe visual: não bloqueia ninguém nem a linha de visão.
function Kit.detail(name, size, cframe, color, material, extra)
	local properties = { CanCollide = false, CanQuery = false, CanTouch = false }
	for key, value in extra or {} do
		properties[key] = value
	end
	return Kit.part(name, size, cframe, color, material, properties)
end

-- Peça invisível onde aparece o aviso de interação.
function Kit.promptAnchor(cframe)
	return Kit.detail("PromptAnchor", Vector3.new(0.4, 0.4, 0.4), cframe, Kit.Colors.Ink, nil, { Transparency = 1 })
end

function Kit.label(face, text, color)
	return Kit.create("SurfaceGui", {
		Name = "Label",
		Face = face,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 40,
	}, {
		Kit.create("TextLabel", {
			Name = "Text",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			FontFace = roblox.Font.fromEnum(Enum.Font.RobotoMono),
			Text = text,
			TextColor3 = color,
			TextScaled = true,
		}),
	})
end

--[[
	Parede ao longo do X de cframe, que marca o meio da base. openings são as posições, ao longo da
	parede, do centro de cada vão do tamanho de uma porta.
	style: Color e Material da parede; Band, se houver, é a cor da faixa de baixo.
]]
local BAND_HEIGHT = 3.4

function Kit.wall(cframe, length, height, openings, style)
	style = style or { Color = Kit.Colors.Wall, Material = Enum.Material.Concrete }
	local pieces = {}
	local function piece(from, to, bottom, top)
		if to - from < 0.01 or top - bottom < 0.01 then
			return
		end
		local center = cframe * CFrame.new((from + to) / 2, (bottom + top) / 2, 0)
		local size = Vector3.new(to - from, top - bottom, Kit.WALL_THICKNESS)
		table.insert(pieces, Kit.part("Wall", size, center, style.Color, style.Material))
		if style.Band and bottom == 0 then
			table.insert(
				pieces,
				Kit.detail(
					"Band",
					Vector3.new(to - from, BAND_HEIGHT, Kit.WALL_THICKNESS + 0.08),
					cframe * CFrame.new((from + to) / 2, BAND_HEIGHT / 2, 0),
					style.Band,
					Enum.Material.CeramicTiles
				)
			)
		end
	end
	local sorted = table.clone(openings or {})
	table.sort(sorted)
	local from = -length / 2
	for _, offset in sorted do
		piece(from, offset - Kit.DOOR_WIDTH / 2, 0, height)
		piece(offset - Kit.DOOR_WIDTH / 2, offset + Kit.DOOR_WIDTH / 2, Kit.DOOR_HEIGHT, height)
		from = offset + Kit.DOOR_WIDTH / 2
	end
	piece(from, length / 2, 0, height)
	return pieces
end

-- options: Label, Locked, Channel, WallThickness e Style (aparência de parede, para passagens
-- disfarçadas). cframe marca o meio da soleira.
function Kit.door(cframe, options)
	local wallThickness = options.WallThickness or Kit.WALL_THICKNESS
	local style = options.Style
	local halfWidth = Kit.DOOR_WIDTH / 2
	local leafSize = Vector3.new(halfWidth, Kit.DOOR_HEIGHT, 0.5)
	local statusColor = if options.Locked then Kit.Colors.Locked else Kit.Colors.Access
	local children = { Kit.promptAnchor(cframe * CFrame.new(0, 4, 0)) }

	for _, side in { -1, 1 } do
		local center = cframe * CFrame.new(side * halfWidth / 2, Kit.DOOR_HEIGHT / 2, 0)
		-- Disfarçada, a folha ocupa a parede inteira, para não deixar um recuo à vista.
		if style then
			leafSize = Vector3.new(halfWidth, Kit.DOOR_HEIGHT, wallThickness - 0.02)
		end
		local panel = Kit.part(
			"Panel",
			leafSize,
			center,
			if style then style.Color else Kit.Colors.Door,
			if style then style.Material else Enum.Material.Metal
		)
		-- Para a navegação, porta fechada é passagem: quem anda por ela a abre.
		Kit.create("PathfindingModifier", { Label = "Door", PassThrough = true, Parent = panel })
		local finish = if style
			then Kit.detail(
				"Band",
				Vector3.new(halfWidth, BAND_HEIGHT, wallThickness + 0.04),
				center * CFrame.new(0, (BAND_HEIGHT - Kit.DOOR_HEIGHT) / 2, 0),
				style.Band,
				Enum.Material.CeramicTiles
			)
			else Kit.detail(
				"Stripe",
				Vector3.new(0.35, Kit.DOOR_HEIGHT, 0.54),
				center * CFrame.new(-side * (halfWidth / 2 - 0.175), 0, 0),
				Kit.Colors.Stripe,
				Enum.Material.Metal
			)
		local leaf = Kit.create("Model", {
			Name = "Leaf",
			-- Recolhe por inteiro: as criaturas precisam do vão todo para passar.
			Attributes = { SlideOffset = Vector3.new(side * halfWidth, 0, 0) },
		}, { panel, finish })
		leaf.PrimaryPart = panel
		table.insert(children, leaf)

		if style then
			continue
		end
		table.insert(
			children,
			Kit.detail(
				"Status",
				Vector3.new(1.6, 0.25, 0.1),
				cframe * CFrame.new(0, Kit.DOOR_HEIGHT + 0.6, side * (wallThickness / 2 + 0.05)),
				statusColor,
				Enum.Material.Neon
			)
		)
	end
	return Kit.create("Model", {
		Name = "Door",
		Tags = { "Interactable", "Door" },
		Attributes = {
			InteractionType = "Door",
			Label = options.Label,
			Open = false,
			Locked = options.Locked == true,
			Channel = options.Channel,
			HoldSeconds = options.HoldSeconds,
			MaxDistance = options.MaxDistance,
		},
	}, children)
end

-- options: Label, Channel, HoldSeconds. cframe fica na face da parede, com -Z para fora.
function Kit.button(cframe, options)
	return Kit.create("Model", {
		Name = "Button",
		Tags = { "Interactable" },
		Attributes = {
			InteractionType = "Button",
			Label = options.Label,
			Channel = options.Channel,
			HoldSeconds = options.HoldSeconds,
		},
	}, {
		Kit.detail("Base", Vector3.new(1, 1.4, 0.2), cframe * CFrame.new(0, 0, -0.1), Kit.Colors.Frame, Enum.Material.Metal),
		Kit.detail("Light", Vector3.new(0.6, 0.6, 0.1), cframe * CFrame.new(0, 0.2, -0.22), Kit.Colors.Access, Enum.Material.Neon),
		Kit.promptAnchor(cframe * CFrame.new(0, 0.2, -0.4)),
	})
end

--[[
	Luminária de teto. cframe fica na face do teto. options: Length, Mode (Steady, Flicker ou Off),
	Color, Brightness, Range e Shadows. Quem acende e faz piscar é o LightController.
]]
function Kit.light(cframe, options)
	local length, color = options.Length or 4, options.Color or Color3.fromRGB(206, 228, 222)
	local panel = Kit.detail(
		"Panel",
		Vector3.new(length - 0.3, 0.1, 0.8),
		cframe * CFrame.new(0, -0.32, 0),
		color,
		Enum.Material.Neon,
		{ CastShadow = false }
	)
	Kit.create("SurfaceLight", {
		Name = "Light",
		Face = Enum.NormalId.Bottom,
		Angle = 140,
		Color = color,
		Brightness = options.Brightness or 1.6,
		Range = options.Range or 22,
		Shadows = options.Shadows == true,
		Parent = panel,
	})
	return Kit.create("Model", {
		Name = "LightFixture",
		Tags = { "LightFixture" },
		Attributes = { Mode = options.Mode or "Steady", Powered = true },
	}, {
		Kit.detail("Housing", Vector3.new(length, 0.3, 1.1), cframe * CFrame.new(0, -0.15, 0), Kit.Colors.Frame, Enum.Material.Metal, { CastShadow = false }),
		panel,
	})
end

-- Marca invisível para o gerador do mapa. A frente é o -Z do cframe.
function Kit.point(tag, cframe, attributes)
	return Kit.detail(tag, Vector3.new(0.4, 0.4, 0.4), cframe, Kit.Colors.Ink, nil, {
		Transparency = 1,
		Tags = { tag },
		Attributes = attributes,
	})
end

-- Placa com texto nas costas (+Z) de cframe.
function Kit.sign(cframe, width, height, text, color, background)
	local plate = Kit.detail("Sign", Vector3.new(width, height, 0.1), cframe, background or Kit.Colors.Frame)
	Kit.label(Enum.NormalId.Back, text, color or Color3.fromRGB(222, 232, 230)).Parent = plate
	return plate
end

-- Ponto em que nasce um item. cframe marca a superfície de apoio.
function Kit.itemSpawn(cframe, itemId)
	return Kit.detail("ItemSpawn", Vector3.new(0.4, 0.2, 0.4), cframe * CFrame.new(0, -0.1, 0), Kit.Colors.Ink, nil, {
		Transparency = 1,
		Tags = { "ItemSpawn" },
		Attributes = { ItemId = itemId },
	})
end

function Kit.table(cframe, width, depth, height)
	return Kit.create("Model", { Name = "Table" }, {
		Kit.part("Top", Vector3.new(width, 0.3, depth), cframe * CFrame.new(0, height - 0.15, 0), Kit.Colors.Wall, Enum.Material.Metal),
		Kit.part(
			"Base",
			Vector3.new(width - 0.6, height - 0.3, depth - 0.6),
			cframe * CFrame.new(0, (height - 0.3) / 2, 0),
			Kit.Colors.Frame,
			Enum.Material.Metal
		),
	})
end

return Kit
