--[[
	Base da A.R.C.: recepção, sala de comando, preparação e treinamento.

	Usa a mesma casca dos módulos do laboratório, em salas de 24 studs por célula. Ao norte da
	recepção fica o comando; a oeste, a preparação; a leste, o treinamento.
]]
local roblox = require("@lune/roblox")
local Furniture = require("./Furniture")
local Kit = require("./Kit")
local Shell = require("./Shell")

local CFrame, Vector3, Color3, Enum = roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum
local Material = Enum.Material
local Sides = Shell.Catalog.Sides

local STYLE = {
	Wall = { Color = Color3.fromRGB(126, 136, 138), Material = Material.Plaster, Band = Color3.fromRGB(44, 62, 66) },
	Floor = { Color = Color3.fromRGB(78, 88, 90), Material = Material.CeramicTiles },
}
local WHITE = Color3.fromRGB(222, 238, 236)
local DARK = Color3.fromRGB(34, 42, 44)
local ACCENT = Kit.Colors.Access
local NORTH, WEST, SOUTH, EAST = 0, 90, 180, -90

local HALL = { Width = 3, Depth = 2, Connectors = {
	{ X = 1, Z = 0, Side = Sides.North },
	{ X = 0, Z = 0, Side = Sides.West },
	{ X = 2, Z = 0, Side = Sides.East },
} }
local COMMAND = { Width = 3, Depth = 1, Connectors = { { X = 1, Z = 0, Side = Sides.South } } }
local PREPARATION = { Width = 1, Depth = 2, Connectors = { { X = 0, Z = 0, Side = Sides.East } } }
local TRAINING = { Width = 2, Depth = 2, Connectors = { { X = 0, Z = 0, Side = Sides.West } } }

local function at(x, z, yaw, y)
	return CFrame.new(x, y or 0, z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
end

local function light(x, z, length)
	return Kit.light(at(x, z, 0, Shell.ROOM_HEIGHT), {
		Length = length or 6,
		Color = WHITE,
		Brightness = 2,
		Range = 30,
	})
end

-- Mesa de missões: a tela inclinada é o que o jogador aciona.
local function terminal(cframe)
	local function piece(size, position, color, material, tilt)
		return Kit.part("Piece", size, cframe * CFrame.new(position) * CFrame.Angles(math.rad(tilt or 0), 0, 0), color, material)
	end
	local screen = Kit.detail(
		"Screen",
		Vector3.new(3.6, 0.08, 1.7),
		cframe * CFrame.new(0, 3.75, 0) * CFrame.Angles(math.rad(-25), 0, 0),
		Color3.fromRGB(38, 92, 90),
		Material.Neon
	)
	return Kit.create("Model", {
		Name = "Terminal",
		Tags = { "Interactable" },
		Attributes = { InteractionType = "Terminal", Label = "Painel de missões" },
	}, {
		piece(Vector3.new(3.4, 3, 1.6), Vector3.new(0, 1.5, 0), DARK, Material.Metal),
		piece(Vector3.new(4, 0.3, 2.1), Vector3.new(0, 3.6, 0), Kit.Colors.Frame, Material.Metal, -25),
		screen,
		Kit.promptAnchor(cframe * CFrame.new(0, 4.4, -0.6)),
	})
end

-- Uma tela em pé, para não ser confundida com a mesa de missões.
local function standingTerminal(cframe, interactionType, label, screenColor)
	return Kit.create("Model", {
		Name = interactionType,
		Tags = { "Interactable" },
		Attributes = { InteractionType = interactionType, Label = label },
	}, {
		Kit.part("Base", Vector3.new(2.6, 0.3, 1.6), cframe * CFrame.new(0, 0.15, 0), DARK, Material.Metal),
		Kit.part("Column", Vector3.new(0.5, 3, 0.5), cframe * CFrame.new(0, 1.8, 0), Kit.Colors.Frame, Material.Metal),
		Kit.part("Case", Vector3.new(3, 3.4, 0.4), cframe * CFrame.new(0, 4.6, 0), DARK, Material.Metal),
		Kit.detail("Screen", Vector3.new(2.6, 3, 0.08), cframe * CFrame.new(0, 4.6, -0.24), screenColor, Material.Neon),
		Kit.promptAnchor(cframe * CFrame.new(0, 4.6, -0.6)),
	})
end

local function agentTerminal(cframe)
	return standingTerminal(cframe, "AgentTerminal", "Terminal do agente", Color3.fromRGB(92, 78, 40))
end

local function shopTerminal(cframe)
	return standingTerminal(cframe, "ShopTerminal", "Balcão de equipamentos", Color3.fromRGB(44, 88, 56))
end

local function bench(cframe)
	return Kit.create("Model", { Name = "Bench" }, {
		Kit.part("Seat", Vector3.new(7, 0.4, 2), cframe * CFrame.new(0, 1.7, 0), DARK, Material.Fabric),
		Kit.part("Leg", Vector3.new(0.4, 1.5, 1.8), cframe * CFrame.new(-2.8, 0.75, 0), Kit.Colors.Frame, Material.Metal),
		Kit.part("Leg", Vector3.new(0.4, 1.5, 1.8), cframe * CFrame.new(2.8, 0.75, 0), Kit.Colors.Frame, Material.Metal),
	})
end

local function zone(x, z, text, color, perSecond)
	local pad = Kit.part("ZonePad", Vector3.new(12, 0.2, 10), CFrame.new(x, 0.1, z) * CFrame.Angles(0, math.rad(180), 0), color)
	Kit.label(Enum.NormalId.Top, text, Kit.Colors.Ink).Parent = pad
	return pad,
		Kit.detail("Zone", Vector3.new(12, 9, 10), CFrame.new(x, 4.6, z), color, Material.ForceField, {
			Transparency = 0.75,
			CastShadow = false,
			Tags = { "ContaminationZone" },
			Attributes = { ContaminationPerSecond = perSecond },
		})
end

local function addRoom(children, module, x, z, contents)
	local offset = CFrame.new(x, 0, z)
	local pieces = Shell.room(module, STYLE)
	for _, item in contents do
		table.insert(pieces, item)
	end
	for _, item in pieces do
		Kit.move(item, offset)
		table.insert(children, item)
	end
end

return function()
	local children = {}

	addRoom(children, HALL, 0, 0, {
		Kit.create("SpawnLocation", {
			Name = "Spawn",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			Size = Vector3.new(14, 0.2, 10),
			CFrame = CFrame.new(0, 0.05, 12),
			Color = Color3.fromRGB(44, 62, 66),
			Material = Material.DiamondPlate,
			TopSurface = Enum.SurfaceType.Smooth,
			BottomSurface = Enum.SurfaceType.Smooth,
			Neutral = true,
			Duration = 0,
		}),
		light(-22, -10),
		light(0, -10),
		light(22, -10),
		light(-22, 12),
		light(0, 12),
		light(22, 12),
		Kit.sign(at(0, 22.9, SOUTH, 7.4), 18, 3.4, "A.R.C.", ACCENT, DARK),
		Kit.sign(at(0, 22.9, SOUTH, 5), 18, 0.9, "AGÊNCIA DE RESPOSTA E CONTENÇÃO", WHITE, DARK),
		Kit.sign(at(0, -22.9, NORTH, 9.6), 6, 0.9, "COMANDO", WHITE, DARK),
		Kit.sign(at(-34.9, -12, WEST, 9.6), 6, 0.9, "PREPARAÇÃO", WHITE, DARK),
		Kit.sign(at(34.9, -12, EAST, 9.6), 6, 0.9, "TREINAMENTO", WHITE, DARK),
		terminal(at(0, -6, SOUTH)),
		agentTerminal(at(-8, -6, SOUTH)),
		shopTerminal(at(8, -6, SOUTH)),
		-- Recepção.
		Furniture.bench(at(-24, 12, EAST), 12, false),
		Furniture.desk(at(-31, 12, EAST), true),
		Furniture.chair(at(-28, 12, WEST)),
		Furniture.cabinet(at(-33.8, 19, EAST)),
		bench(at(24, 18, NORTH)),
		bench(at(24, 8, SOUTH)),
		bench(at(12, 19.5, NORTH)),
		Kit.sign(at(34.9, 12, EAST, 6), 12, 3, "NINGUÉM ENTRA SOZINHO.\nNINGUÉM SAI SEM CONFERIR.", Color3.fromRGB(232, 178, 104), DARK),
	})

	addRoom(children, COMMAND, 0, -36, {
		light(-22, 0),
		light(0, 0),
		light(22, 0),
		terminal(at(0, 1, SOUTH)),
		Furniture.monitorWall(at(0, -10.7, SOUTH)),
		Furniture.monitorWall(at(-14, -10.7, SOUTH)),
		Furniture.monitorWall(at(14, -10.7, SOUTH)),
		Furniture.desk(at(-16, -2, SOUTH), true),
		Furniture.chair(at(-16, 1.4, NORTH)),
		Furniture.desk(at(16, -2, SOUTH), true),
		Furniture.chair(at(16, 1.4, NORTH)),
		Furniture.cabinet(at(-33.8, -4, EAST)),
		Furniture.cabinet(at(-33.8, -1.6, EAST)),
		Furniture.shelf(at(34, -3, WEST), "Files"),
		Furniture.shelf(at(34, 4, WEST), "Files"),
	})

	addRoom(children, PREPARATION, -48, 0, {
		light(0, -12),
		light(0, 10),
		Furniture.lockers(at(-10, 4, EAST), 6),
		Furniture.lockers(at(10, 10, WEST), 6),
		bench(at(0, 8, EAST)),
		Furniture.bench(at(0, -21, SOUTH), 14, false),
		Furniture.shelf(at(-10, -12, EAST), "Boxes"),
		agentTerminal(at(-4, -4, SOUTH)),
		shopTerminal(at(4, -4, SOUTH)),
		Furniture.crate(at(8.6, 20.6, 8), 2.8),
		Furniture.crate(at(5.2, 21, -10), 2),
		Kit.sign(at(0, 22.9, SOUTH, 8), 8, 1.2, "CONFIRA O EQUIPAMENTO", WHITE, DARK),
	})

	local contaminationPad, contaminationZone =
		zone(-12, 14, "CONTAMINAÇÃO", Color3.fromRGB(184, 199, 51), 10)
	local treatmentPad, treatmentZone = zone(8, 14, "TRATAMENTO", Color3.fromRGB(115, 204, 209), -20)
	local training = {
		light(-12, -10),
		light(12, -14),
		light(-12, 12),
		light(12, 12),
		contaminationPad,
		contaminationZone,
		treatmentPad,
		treatmentZone,
		Kit.table(at(-10, -20.6), 10, 2.6, 3),
		Kit.itemSpawn(CFrame.new(-13, 3, -20.6), "MedicalKit"),
		Kit.itemSpawn(CFrame.new(-10, 3, -20.6), "MedicalKit"),
		Kit.itemSpawn(CFrame.new(-7, 3, -20.6), "Decontaminant"),
		-- Sala trancada, aberta pelo painel.
		Kit.door(CFrame.new(12, 0, -7.5), { Label = "Sala trancada", Locked = true, Channel = "TrainingVault" }),
		Kit.button(CFrame.new(17.5, 4, -7) * CFrame.Angles(0, math.rad(180), 0), {
			Label = "Painel de acesso",
			Channel = "TrainingVault",
			HoldSeconds = 1,
		}),
		Kit.button(CFrame.new(17.5, 4, -8), { Label = "Painel de acesso", Channel = "TrainingVault" }),
		Kit.table(at(12, -20.6), 4, 2.6, 3),
		Kit.itemSpawn(CFrame.new(12, 3, -20.6), "BioSample"),
	}
	for _, pieces in
		{
			Kit.wall(CFrame.new(12, 0, -7.5), 22, Shell.ROOM_HEIGHT, { 0 }, STYLE.Wall),
			Kit.wall(CFrame.new(1.5, 0, -15.5) * CFrame.Angles(0, math.rad(90), 0), 15, Shell.ROOM_HEIGHT, nil, STYLE.Wall),
		}
	do
		for _, piece in pieces do
			table.insert(training, piece)
		end
	end
	addRoom(children, TRAINING, 60, 0, training)

	local doubleWall = Kit.WALL_THICKNESS * 2
	for _, door in
		{
			Kit.door(at(0, -24), { Label = "Comando", WallThickness = doubleWall }),
			Kit.door(at(-36, -12, WEST), { Label = "Preparação", WallThickness = doubleWall }),
			Kit.door(at(36, -12, WEST), { Label = "Treinamento", WallThickness = doubleWall }),
		}
	do
		table.insert(children, door)
	end
	return Kit.create("Folder", { Name = "Lobby" }, children)
end
