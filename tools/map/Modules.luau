--[[
	Conteúdo dos 15 módulos do Complexo Biológico. A casca vem de Shell, a partir do catálogo.

	Coordenadas: centro do módulo no piso, norte em -Z. O interior de uma sala de uma célula vai de
	-11 a 11. Pontos para o gerador do mapa (tags):
	  ResourcePoint   - onde pode haver um item.
	  ObjectivePoint  - onde pode haver um objetivo. Atributo Kind.
	  ExperimentPoint - onde um experimento pode surgir.
	  Duct            - boca de duto, por onde o Rastejante entra e sai.
]]
local roblox = require("@lune/roblox")
local Furniture = require("./Furniture")
local Kit = require("./Kit")
local Shell = require("./Shell")

local CFrame, Vector3, Color3, Enum = roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum
local Styles = Shell.Styles

local AMBER = Color3.fromRGB(232, 178, 104)
local RED = Color3.fromRGB(226, 88, 70)
local GREEN = Color3.fromRGB(150, 216, 150)
local ACID = Color3.fromRGB(142, 156, 54)

-- Frente do móvel voltada para: 0 norte, 90 oeste, 180 sul, -90 leste.
local NORTH, WEST, SOUTH, EAST = 0, 90, 180, -90

local function at(x, z, yaw, y)
	return CFrame.new(x, y or 0, z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
end

local function ceilingLight(x, z, yaw, height, options)
	return Kit.light(at(x, z, yaw, height), options or {})
end

local function roomLight(x, z, options)
	return ceilingLight(x, z, 0, Shell.ROOM_HEIGHT, options)
end

local function resource(x, y, z)
	return Kit.point("ResourcePoint", CFrame.new(x, y + 0.2, z))
end

-- yaw vira o equipamento que será posto ali.
local function objective(kind, x, y, z, yaw)
	return Kit.point("ObjectivePoint", at(x, z, yaw, y + 0.2), { Kind = kind })
end

local function experiment(x, z)
	return Kit.point("ExperimentPoint", CFrame.new(x, 0.2, z))
end

-- Placa por dentro, sobre a porta de um conector.
local function wallSign(x, z, yaw, text, color, y)
	return Kit.sign(at(x, z, yaw, y or 9.4), 6, 0.9, text, color)
end

local Contents = {}

function Contents.CorridorStraight()
	return {
		Furniture.pipes(at(-3.6, 0), 22, Shell.CORRIDOR_HEIGHT),
		ceilingLight(0, -5, 90, Shell.CORRIDOR_HEIGHT),
		ceilingLight(0, 6, 90, Shell.CORRIDOR_HEIGHT, { Mode = "Flicker" }),
		Furniture.duct(at(5, 5, WEST)),
		Furniture.debris(at(3, -3, 30)),
		resource(-3.8, 0, 3),
		experiment(0, 0),
	}
end

function Contents.CorridorCorner()
	return {
		ceilingLight(0, 0, 45, Shell.CORRIDOR_HEIGHT, { Range = 26 }),
		Furniture.barrel(at(-3.4, 3.4)),
		Furniture.barrel(at(-3.5, 1, 40), Color3.fromRGB(96, 108, 110)),
		Furniture.vent(at(0, 4.95, NORTH, 7.4)),
		Furniture.duct(at(-5, -2.8, EAST)),
		resource(-1, 0, 3.8),
		experiment(1, -1),
	}
end

function Contents.CorridorJunction()
	return {
		ceilingLight(0, 0, 0, Shell.CORRIDOR_HEIGHT, { Range = 26 }),
		ceilingLight(0, -9, 0, Shell.CORRIDOR_HEIGHT, { Mode = "Off" }),
		Furniture.pipes(at(-3.6, 0), 22, Shell.CORRIDOR_HEIGHT),
		Kit.sign(at(-4.9, 0, 90, 6), 5, 1.6, "SETOR B\nBIOLÓGICO", AMBER),
		Furniture.crate(at(-3.4, 4, 12), 2),
		Furniture.duct(at(-5, -2.6, EAST)),
		resource(-3.4, 2, 4),
		experiment(1, 0),
	}
end

function Contents.CorridorCross()
	return {
		ceilingLight(0, 0, 45, Shell.CORRIDOR_HEIGHT, { Length = 5, Range = 28, Mode = "Flicker" }),
		Furniture.debris(at(-2.5, 2.5, 70)),
		resource(3.6, 0, 3.6),
		experiment(0, 0),
	}
end

function Contents.Entrance()
	return {
		Kit.create("SpawnLocation", {
			Name = "TeamSpawn",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			Transparency = 1,
			Size = Vector3.new(12, 0.2, 10),
			CFrame = CFrame.new(0, 0.1, 3),
			Neutral = true,
			Duration = 0,
		}),
		Kit.detail("Platform", Vector3.new(16, 0.12, 14), CFrame.new(0, 0.06, 3), Kit.Colors.Frame, Enum.Material.DiamondPlate),
		Kit.sign(at(0, 10.9, SOUTH, 7), 9, 2, "A.R.C.\nCOMPLEXO BIOLÓGICO", Kit.Colors.Access),
		wallSign(0, -10.9, 0, "ACESSO AO COMPLEXO"),
		roomLight(0, 3, { Length = 8, Range = 28, Shadows = true }),
		Furniture.lockers(at(-10, 2, EAST), 4),
		Furniture.crate(at(9, 8, 10), 2.6),
		Furniture.crate(at(9.2, 4.6, -8), 2),
		Furniture.crate(at(9, 8, -14, 2.6), 1.6),
		resource(9.2, 2, 4.6),
	}
end

function Contents.Extraction()
	return {
		Kit.detail("Platform", Vector3.new(14, 0.14, 12), CFrame.new(0, 0.07, -3), Kit.Colors.Frame, Enum.Material.DiamondPlate),
		Kit.detail("StripeNorth", Vector3.new(14, 0.16, 0.6), CFrame.new(0, 0.08, -9), Kit.Colors.Stripe),
		Kit.detail("StripeSouth", Vector3.new(14, 0.16, 0.6), CFrame.new(0, 0.08, 3), Kit.Colors.Stripe),
		Kit.sign(at(0, -10.9, 0, 7.2), 10, 1.8, "EXTRAÇÃO", GREEN),
		-- Mais forte que as outras: é o ponto de chegada, e o verde rende pouca luz.
		roomLight(0, -3, { Length = 8, Range = 34, Brightness = 5, Color = GREEN, Shadows = true }),
		Furniture.lockers(at(10, -3, WEST), 4),
		Furniture.bench(at(-9.5, -3, EAST), 5, false),
		objective("ExtractionPanel", -9.5, Furniture.BENCH_TOP, -4.4, EAST),
		objective("SampleContainer", -9.5, Furniture.BENCH_TOP, -1.6, EAST),
		Furniture.barrel(at(-9, 8)),
		Furniture.barrel(at(-6.8, 9, 30), Color3.fromRGB(96, 108, 110)),
	}
end

function Contents.Office()
	return {
		roomLight(0, 2, { Length = 5, Color = AMBER, Range = 24, Shadows = true }),
		roomLight(-6, -6, { Mode = "Flicker", Brightness = 1 }),
		wallSign(0, 10.9, SOUTH, "ADMINISTRAÇÃO"),
		Furniture.desk(at(-6.5, -3, SOUTH), true),
		Furniture.chair(at(-6.5, -6, SOUTH)),
		Furniture.desk(at(6.5, -3, SOUTH), true),
		Furniture.chair(at(5.4, -6.4, 140)),
		Furniture.cabinet(at(-9.8, 6, EAST)),
		Furniture.cabinet(at(-9.8, 8.4, EAST)),
		Furniture.shelf(at(0, -10, SOUTH), "Files"),
		Furniture.shelf(at(10, 5, WEST), "Files"),
		Furniture.debris(at(1, 1, 15)),
		Furniture.duct(at(11, -9, WEST)),
		resource(6.5, 3.05, -2.4),
		resource(10, Furniture.SHELF_FREE_LEVEL, 5),
		objective("Document", -8.4, 3.05, -2.4),
		experiment(0, -3),
	}
end

function Contents.Storage()
	return {
		roomLight(0, 0, { Length = 5, Shadows = true }),
		wallSign(0, 10.9, SOUTH, "ALMOXARIFADO"),
		Furniture.shelf(at(-10, -5, EAST), "Boxes"),
		Furniture.shelf(at(-10, 5, EAST), "Boxes"),
		Furniture.shelf(at(10, -5, WEST), "Boxes"),
		Furniture.crate(at(8.6, 4, 8), 3),
		Furniture.crate(at(9, 8, -12), 2.4),
		Furniture.crate(at(8.8, 4, 24, 3), 1.8),
		Furniture.barrel(at(5.6, 9.4)),
		Furniture.duct(at(-6.5, 11, NORTH)),
		Furniture.barrel(at(-5.4, -9.4), Color3.fromRGB(96, 108, 110)),
		resource(-10, Furniture.SHELF_FREE_LEVEL, -5),
		resource(-10, Furniture.SHELF_FREE_LEVEL, 5),
		resource(10, Furniture.SHELF_FREE_LEVEL, -5),
		experiment(0, 0),
	}
end

function Contents.Archive()
	return {
		roomLight(0, 7, { Color = AMBER, Range = 20 }),
		roomLight(0, -5, { Color = AMBER, Mode = "Flicker", Range = 20, Shadows = true }),
		wallSign(0, 10.9, SOUTH, "ARQUIVO"),
		Furniture.shelf(at(-6, -1, EAST), "Files"),
		Furniture.shelf(at(-6, -7, EAST), "Files"),
		Furniture.shelf(at(6, -1, WEST), "Files"),
		Furniture.shelf(at(6, -7, WEST), "Files"),
		Furniture.cabinet(at(-9.9, 2, EAST)),
		Furniture.cabinet(at(-9.9, -8, EAST)),
		Furniture.cabinet(at(9.9, 2, WEST)),
		Furniture.desk(at(8, 7.5, NORTH), false),
		Furniture.debris(at(-1, -4, 40)),
		Furniture.duct(at(-7, 11, NORTH)),
		resource(-6, Furniture.SHELF_FREE_LEVEL, -1),
		resource(6, Furniture.SHELF_FREE_LEVEL, -7),
		objective("Document", 7, 3.05, 7.4),
		experiment(0, -7),
	}
end

function Contents.SecurityRoom()
	return {
		roomLight(0, 3, { Brightness = 0.9, Range = 20 }),
		wallSign(0, 10.9, SOUTH, "SEGURANÇA"),
		Furniture.monitorWall(at(0, -10.7, SOUTH)),
		-- Claridade dos monitores.
		Kit.light(CFrame.new(0, 8.2, -9.6), { Length = 1, Color = Color3.fromRGB(70, 150, 146), Brightness = 1.2, Range = 16 }),
		Furniture.bench(at(0, -7.6, SOUTH), 10, false),
		Furniture.chair(at(-2, -4.4, NORTH)),
		Furniture.chair(at(3, -4, 25)),
		Furniture.lockers(at(-10, 1, EAST), 5),
		Furniture.cabinet(at(9.8, 0, WEST)),
		Furniture.crate(at(9, 8, 5), 2.4),
		Furniture.duct(at(-6.5, 11, NORTH)),
		objective("Console", 0, Furniture.BENCH_TOP, -7.6),
		objective("Document", 3.4, Furniture.BENCH_TOP, -7.2),
		resource(-4, Furniture.BENCH_TOP, -7.6),
		resource(9, 2.4, 8),
		experiment(4, 3),
	}
end

function Contents.GeneratorRoom()
	return {
		roomLight(0, 6, { Color = AMBER, Range = 22 }),
		roomLight(-7, -5, { Color = RED, Mode = "Flicker", Range = 18 }),
		wallSign(0, 10.9, SOUTH, "ENERGIA", AMBER),
		Furniture.generator(at(1, -5, 0)),
		objective("Generator", -5, 0, -5),
		objective("Document", -9.6, 5, 5),
		Furniture.pipes(at(8.5, 0), 21, Shell.ROOM_HEIGHT),
		Furniture.barrel(at(9.4, 6)),
		Furniture.barrel(at(9.2, 3.4, 20)),
		Furniture.cabinet(at(-9.8, 5, EAST)),
		Furniture.puddle(at(-6, 3, 30), Color3.fromRGB(26, 28, 30)),
		Furniture.crate(at(8.6, 9.2, 6), 2),
		Furniture.duct(at(-11, 0, EAST)),
		resource(8.6, 2, 9.2),
		experiment(-7, 0),
	}
end

function Contents.Infirmary()
	local children = {
		roomLight(-12, 0, { Length = 5, Shadows = true }),
		roomLight(2, 0, { Mode = "Flicker" }),
		roomLight(14, 0, { Length = 5 }),
		wallSign(-12, 10.9, SOUTH, "ENFERMARIA"),
		Furniture.cabinet(at(-21.8, -3, EAST)),
		Furniture.shelf(at(-21.9, 3.5, EAST), "Flasks"),
		Furniture.bench(at(3, 9.4, NORTH), 9, true),
		Furniture.desk(at(15, 9, NORTH), true),
		Furniture.chair(at(15, 6, SOUTH)),
		Furniture.puddle(at(-5, 3, 10), Color3.fromRGB(58, 74, 60)),
		Furniture.duct(at(-19, 11, NORTH)),
		resource(5.5, Furniture.BENCH_TOP, 9.2),
		resource(-21.9, Furniture.SHELF_FREE_LEVEL, 3.5),
		resource(13.2, 3.05, 8.8),
		objective("Document", 16.8, 3.05, 8.6),
		experiment(8, 0),
	}
	for index = 0, 3 do
		local x = -16 + index * 10
		table.insert(children, Furniture.bed(at(x, -7, SOUTH)))
		table.insert(children, Furniture.dripStand(at(x + 2.6, -9.4)))
		if index < 3 then
			table.insert(children, Furniture.screen(at(x + 5, -7.6, 90)))
		end
	end
	return children
end

function Contents.Laboratory()
	return {
		roomLight(-12, 0, { Length = 6, Shadows = true }),
		roomLight(12, 0, { Length = 6 }),
		roomLight(0, -7, { Mode = "Flicker", Color = GREEN, Brightness = 1 }),
		wallSign(12, 10.9, SOUTH, "LABORATÓRIO 02"),
		Furniture.bench(at(-12, -9.4, SOUTH), 14, true),
		Furniture.bench(at(6, -9.4, SOUTH), 14, true),
		Furniture.bench(at(-4, 1.6, NORTH), 11, true),
		Furniture.bench(at(-4, 4.6, SOUTH), 11, true),
		Furniture.tank(at(19, -7.5), false),
		Furniture.shelf(at(-8, 10, NORTH), "Flasks"),
		Furniture.shelf(at(-15, 10, NORTH), "Flasks"),
		Furniture.cabinet(at(21.8, 4, WEST)),
		Furniture.chair(at(-13, -5.6, 20)),
		Furniture.puddle(at(13, -2, 60), Furniture.Colors.Specimen),
		Furniture.duct(at(19, 11, NORTH)),
		objective("Sample", -6, Furniture.BENCH_TOP, 4.4),
		objective("Sample", 9, Furniture.BENCH_TOP, -9),
		objective("Document", 11.4, Furniture.BENCH_TOP, -9),
		resource(-15, Furniture.BENCH_TOP, -9),
		resource(-8, Furniture.SHELF_FREE_LEVEL, 10),
		resource(-1, Furniture.BENCH_TOP, 1.2),
		experiment(14, 2),
	}
end

function Contents.Containment()
	local children = {
		roomLight(-12, 12, { Length = 6, Range = 26, Shadows = true }),
		roomLight(14, -14, { Length = 6, Range = 26, Mode = "Flicker" }),
		roomLight(0, 0, { Length = 8, Color = ACID, Range = 24, Brightness = 1.4 }),
		roomLight(14, 14, { Mode = "Off" }),
		wallSign(-12, 22.9, SOUTH, "CONTENÇÃO NÍVEL 3", RED),
		Kit.sign(at(0, -22.9, 0, 7), 12, 1.6, "NÃO ENTRE SEM PROTEÇÃO", RED),

		-- Câmara central, de vidro, aberta de um lado.
		Kit.part("ChamberBase", Vector3.new(16, 0.2, 16), CFrame.new(0, 0.1, 0), Kit.Colors.Frame, Enum.Material.DiamondPlate),
		Furniture.growth(at(-2, -3)),
		Furniture.growth(at(4, 2, 120)),
		Kit.detail("Zone", Vector3.new(15, 9, 15), CFrame.new(0, 4.6, 0), ACID, nil, {
			Transparency = 1,
			Tags = { "ContaminationZone" },
			Attributes = { ContaminationPerSecond = 4 },
		}),

		Furniture.tank(at(-18, -18), false),
		Furniture.tank(at(-10, -19), true),
		Furniture.tank(at(19, 3), false),
		Furniture.tank(at(19, 11), true),
		Furniture.bench(at(4, 21.4, NORTH), 12, true),
		Furniture.desk(at(15, 20.6, NORTH), true),
		Furniture.chair(at(15, 17.6, SOUTH)),
		Furniture.cabinet(at(-21.8, 2, EAST)),
		Furniture.lockers(at(-22, 10, EAST), 4),
		Furniture.barrel(at(21, -20)),
		Furniture.barrel(at(18.4, -21, 15)),
		Furniture.puddle(at(-9, -14, 20), Furniture.Colors.Specimen),
		Furniture.puddle(at(14, 9, 80), Furniture.Colors.Specimen),
		Furniture.debris(at(-6, 14, 10)),
		Furniture.duct(at(9, -23, SOUTH)),

		objective("Sample", -4.5, 0.2, 4.5),
		objective("Sample", 7, Furniture.BENCH_TOP, 21),
		objective("Containment", 13, 3.05, 20.2),
		objective("Document", 4, Furniture.BENCH_TOP, 21),
		resource(0, Furniture.BENCH_TOP, 21),
		resource(17, 3.05, 20.2),
		experiment(0, 4),
		experiment(12, -14),
	}
	-- Três lados de vidro e colunas nos cantos.
	local function glass(x, z, yaw)
		return Kit.part("Glass", Vector3.new(15, 7.4, 0.3), at(x, z, yaw, 4.9), Color3.fromRGB(170, 206, 200), Enum.Material.Glass, {
			Transparency = 0.7,
		})
	end
	table.insert(children, glass(0, -7.8, 0))
	table.insert(children, glass(-7.8, 0, 90))
	table.insert(children, glass(7.8, 0, 90))
	for _, x in { -7.8, 7.8 } do
		for _, z in { -7.8, 7.8 } do
			table.insert(children, Kit.part("Column", Vector3.new(0.9, 9, 0.9), CFrame.new(x, 4.7, z), Kit.Colors.Frame, Enum.Material.Metal))
		end
	end
	table.insert(children, Kit.detail("ChamberTop", Vector3.new(16.5, 0.5, 16.5), CFrame.new(0, 9.4, 0), Kit.Colors.Frame, Enum.Material.Metal, { Transparency = 0.35 }))
	return children
end

function Contents.SecretRoom()
	return {
		roomLight(0, 0, { Color = RED, Range = 24, Brightness = 1.3, Shadows = true }),
		Kit.sign(at(0, -10.9, 0, 7), 7, 2.4, "404", RED, Kit.Colors.Ink),
		Furniture.desk(at(0, -6, SOUTH), true),
		Furniture.chair(at(0, -9, SOUTH)),
		Furniture.tank(at(-8, 0), true),
		Furniture.shelf(at(10, -4, WEST), "Files"),
		Furniture.cabinet(at(9.8, 3, WEST)),
		Furniture.debris(at(3, 4, 60)),
		objective("Document", -1.8, 3.05, -5.4),
		objective("Document", 10, Furniture.SHELF_FREE_LEVEL, -4),
		resource(1.8, 3.05, -5.2),
		experiment(0, 2),
	}
end

local ROOM_STYLES = {
	Entrance = Styles.Industrial,
	Extraction = Styles.Industrial,
	Office = Styles.Office,
	Archive = Styles.Office,
	Storage = Styles.Industrial,
	GeneratorRoom = Styles.Industrial,
	SecurityRoom = Styles.Industrial,
	Infirmary = Styles.Clinical,
	Laboratory = Styles.Clinical,
	Containment = Styles.Clinical,
	SecretRoom = Styles.Industrial,
}

local Modules = {}

function Modules.build()
	local folder = Kit.create("Folder", { Name = "MapModules" })
	for name, definition in Shell.Catalog.Modules do
		local shell = if definition.Category == "Corridor"
			then Shell.corridor(definition)
			else Shell.room(definition, ROOM_STYLES[name])
		-- Marca o centro do módulo, por onde ele é posicionado e girado.
		local origin = Kit.detail("Origin", Vector3.new(0.4, 0.4, 0.4), CFrame.identity, Kit.Colors.Ink, nil, { Transparency = 1 })
		local model = Kit.create("Model", { Name = name }, {
			origin,
			Kit.create("Model", { Name = "Shell" }, shell),
			Kit.create("Model", { Name = "Contents" }, Contents[name]()),
		})
		model.PrimaryPart = origin
		model.Parent = folder
	end
	return folder
end

--[[
	Peças que o servidor usa ao encaixar os módulos. A origem é o meio da soleira, na divisa entre
	dois módulos, com o -Z para o lado de fora de um deles.
]]
function Modules.buildFittings()
	local wallStyle = Styles.Corridor.Wall
	local doubleWall = Kit.WALL_THICKNESS * 2

	local function prepare(model, name)
		model.Name = name
		return model
	end

	-- Ocupa o vão só do lado de quem ficou sem vizinho.
	local inset = CFrame.new(0, 0, Kit.WALL_THICKNESS / 2)
	local seal = Kit.create("Model", { Name = "Seal" }, {
		Kit.part(
			"Panel",
			Vector3.new(Kit.DOOR_WIDTH, Kit.DOOR_HEIGHT, 0.8),
			inset * CFrame.new(0, Kit.DOOR_HEIGHT / 2, 0),
			Kit.Colors.Door,
			Enum.Material.CorrodedMetal
		),
		Kit.detail("Bar", Vector3.new(6.6, 0.6, 0.3), inset * CFrame.new(0, 2.6, 0.5), Kit.Colors.Stripe, Enum.Material.Metal),
		Kit.detail("Bar", Vector3.new(6.6, 0.6, 0.3), inset * CFrame.new(0, 5.4, 0.5), Kit.Colors.Stripe, Enum.Material.Metal),
		Kit.sign(inset * CFrame.new(0, 4, 0.5), 3.4, 1, "SELADO", RED, Kit.Colors.Ink),
	})

	local contamination = Kit.create("Model", { Name = "Contamination" }, {
		Furniture.growth(at(-3.6, -2)),
		Furniture.growth(at(3.4, 4, 150)),
		Furniture.puddle(at(0.6, -0.6, 40), ACID),
		Kit.detail("Zone", Vector3.new(10, 8, 14), CFrame.new(0, 4, 0), ACID, nil, {
			Transparency = 1,
			Tags = { "ContaminationZone" },
			Attributes = { ContaminationPerSecond = 3 },
		}),
	})

	-- Vazamento químico. O servidor ajusta a zona ao módulo e só a torna perigosa depois do aviso.
	local function smoke(name, rate, size, speed)
		return Kit.create("ParticleEmitter", {
			Name = name,
			Enabled = false,
			Texture = "rbxasset://textures/particles/smoke_main.dds",
			Color = roblox.ColorSequence.new(ACID),
			LightInfluence = 0.6,
			Rate = rate,
			Lifetime = roblox.NumberRange.new(3, 5),
			Speed = roblox.NumberRange.new(speed * 0.4, speed),
			SpreadAngle = roblox.Vector2.new(180, 180),
			Rotation = roblox.NumberRange.new(0, 360),
			RotSpeed = roblox.NumberRange.new(-12, 12),
			Size = roblox.NumberSequence.new({
				roblox.NumberSequenceKeypoint.new(0, size * 0.4),
				roblox.NumberSequenceKeypoint.new(1, size),
			}),
			Transparency = roblox.NumberSequence.new({
				roblox.NumberSequenceKeypoint.new(0, 1),
				roblox.NumberSequenceKeypoint.new(0.3, 0.55),
				roblox.NumberSequenceKeypoint.new(1, 1),
			}),
		})
	end
	local leak = Kit.create("Model", { Name = "ChemicalLeak" }, {
		Kit.detail("Zone", Vector3.new(22, 9, 22), CFrame.new(0, 4.5, 0), ACID, nil, {
			Transparency = 1,
			Tags = { "ContaminationZone" },
			Attributes = { ContaminationPerSecond = 0 },
		}),
		-- A nuvem fica rente ao chão, onde se lê melhor até onde ela vai.
		Kit.detail("Cloud", Vector3.new(20, 1.5, 20), CFrame.new(0, 0.8, 0), ACID, nil, { Transparency = 1, CastShadow = false }),
		Furniture.puddle(at(1, 1, 25), ACID),
		Furniture.puddle(at(-2.4, -2, 80), ACID),
	})
	smoke("Fog", 26, 8, 1.2).Parent = leak.Cloud
	Kit.create("Attachment", { Name = "Source", CFrame = CFrame.new(0, 3, 0), Parent = leak.Cloud }, {
		smoke("Hiss", 14, 3, 5),
		Kit.create("PointLight", { Name = "Glow", Color = ACID, Range = 20, Brightness = 0.9, Enabled = false }),
	})

	-- Equipamentos que o servidor põe nos pontos de objetivo. A origem é a base do objeto, com a
	-- frente em -Z.
	local PALE, SCREEN = Color3.fromRGB(206, 198, 172), Color3.fromRGB(64, 140, 84)
	local extractionTerminal = Kit.create("Model", { Name = "ExtractionTerminal" }, {
		Kit.detail("Base", Vector3.new(1.8, 0.4, 1.4), CFrame.new(0, 0.2, 0), Kit.Colors.Frame, Enum.Material.Metal),
		Kit.detail(
			"Screen",
			Vector3.new(1.6, 0.9, 0.12),
			CFrame.new(0, 0.9, 0.2) * CFrame.Angles(math.rad(-20), 0, 0),
			SCREEN,
			Enum.Material.Neon
		),
		Kit.detail("Key", Vector3.new(0.5, 0.15, 0.4), CFrame.new(0, 0.45, -0.4), RED, Enum.Material.Neon),
		Kit.promptAnchor(CFrame.new(0, 0.9, -0.5)),
	})
	local sampleCase = Kit.create("Model", { Name = "SampleCase" }, {
		Kit.detail("Case", Vector3.new(2, 0.4, 1.3), CFrame.new(0, 0.2, 0), Kit.Colors.Frame, Enum.Material.Metal),
		Kit.detail("Foam", Vector3.new(1.8, 0.06, 1.1), CFrame.new(0, 0.42, 0), Kit.Colors.Ink, Enum.Material.Fabric),
		Kit.detail(
			"Lid",
			Vector3.new(2, 1.3, 0.12),
			CFrame.new(0, 1, 0.75) * CFrame.Angles(math.rad(-12), 0, 0),
			Kit.Colors.Frame,
			Enum.Material.Metal
		),
		Kit.promptAnchor(CFrame.new(0, 0.7, -0.4)),
	})
	local document = Kit.create("Model", { Name = "Document" }, {
		Kit.detail("Folder", Vector3.new(1.2, 0.08, 1.5), CFrame.new(0, 0.04, 0), Color3.fromRGB(150, 118, 74), Enum.Material.Cardboard),
		Kit.detail("Page", Vector3.new(1, 0.05, 1.3), CFrame.new(0.06, 0.1, 0) * CFrame.Angles(0, math.rad(5), 0), PALE),
		Kit.detail("Stamp", Vector3.new(0.5, 0.02, 0.18), CFrame.new(0.2, 0.13, -0.35) * CFrame.Angles(0, math.rad(12), 0), RED),
		Kit.promptAnchor(CFrame.new(0, 0.4, 0)),
	})

	local fittings = {
		extractionTerminal,
		sampleCase,
		document,
		prepare(Kit.door(CFrame.identity, { Label = "Porta", WallThickness = doubleWall }), "Door"),
		prepare(
			Kit.door(CFrame.identity, {
				Label = "Painel solto",
				WallThickness = doubleWall,
				Style = wallStyle,
				HoldSeconds = 1.5,
				MaxDistance = 5,
			}),
			"SecretDoor"
		),
		seal,
		contamination,
		leak,
	}
	for _, fitting in fittings do
		local origin = Kit.detail("Origin", Vector3.new(0.4, 0.4, 0.4), CFrame.identity, Kit.Colors.Ink, nil, { Transparency = 1 })
		origin.Parent = fitting
		fitting.PrimaryPart = origin
	end
	return Kit.create("Folder", { Name = "MissionAssets" }, fittings)
end

return Modules
