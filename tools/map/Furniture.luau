-- Móveis e objetos dos laboratórios. Cada função recebe o CFrame do chão, com a frente em -Z.
local roblox = require("@lune/roblox")
local Kit = require("./Kit")

local CFrame, Vector3, Color3, Enum = roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum
local Material = Enum.Material

local Furniture = {}

local PALE = Color3.fromRGB(196, 204, 200)
local STEEL = Color3.fromRGB(128, 138, 140)
local DARK = Color3.fromRGB(46, 52, 54)
local WOOD = Color3.fromRGB(94, 78, 62)
local PAPER = Color3.fromRGB(206, 198, 172)
local RUST = Color3.fromRGB(112, 72, 50)
local FABRIC = Color3.fromRGB(96, 124, 128)
local SCREEN = Color3.fromRGB(38, 92, 90)
local SPECIMEN = Color3.fromRGB(118, 168, 120)
local HAZARD = Color3.fromRGB(196, 160, 52)

Furniture.Colors = { Specimen = SPECIMEN, Screen = SCREEN }

-- Monta um modelo com peças posicionadas a partir do chão.
local function build(name, origin, pieces)
	local children = {}
	for _, piece in pieces do
		local size, position, color = piece[1], piece[2], piece[3]
		local extra = {}
		for key, value in piece.Extra or {} do
			extra[key] = value
		end
		local cframe = origin * CFrame.new(position)
		if piece.Cylinder then
			extra.Shape = Enum.PartType.Cylinder
			-- O eixo do cilindro é o X; "Y" o deixa em pé e "Z" deitado para a frente.
			if piece.Cylinder == "Y" then
				cframe *= CFrame.Angles(0, 0, math.rad(90))
				size = Vector3.new(size.Y, size.X, size.Z)
			elseif piece.Cylinder == "Z" then
				cframe *= CFrame.Angles(0, math.rad(90), 0)
				size = Vector3.new(size.Z, size.Y, size.X)
			end
		elseif piece.Ball then
			extra.Shape = Enum.PartType.Ball
		end
		if piece.Turn then
			cframe *= CFrame.Angles(0, math.rad(piece.Turn), 0)
		end
		local make = if piece.Solid then Kit.part else Kit.detail
		table.insert(children, make(piece.Name or "Piece", size, cframe, color, piece.Material, extra))
	end
	return Kit.create("Model", { Name = name }, children)
end

local V = Vector3.new

function Furniture.desk(origin, hasMonitor)
	local pieces = {
		{ V(6, 0.25, 2.8), V(0, 2.9, 0), WOOD, Material = Material.Wood, Solid = true },
		{ V(0.25, 2.8, 2.6), V(-2.8, 1.4, 0), STEEL, Material = Material.Metal, Solid = true },
		{ V(0.25, 2.8, 2.6), V(2.8, 1.4, 0), STEEL, Material = Material.Metal, Solid = true },
		{ V(5.4, 2, 0.15), V(0, 1.8, -1.1), STEEL, Material = Material.Metal, Solid = true },
		{ V(0.9, 0.05, 1.2), V(-1.9, 3.05, 0.2), PAPER, Turn = 12 },
		{ V(0.9, 0.05, 1.2), V(-1.6, 3.08, 0.1), PAPER, Turn = -8 },
	}
	if hasMonitor then
		table.insert(pieces, { V(1.9, 1.3, 0.15), V(0.6, 4.1, -0.5), DARK })
		table.insert(pieces, { V(1.7, 1.1, 0.05), V(0.6, 4.1, -0.4), SCREEN, Material = Material.Neon, Name = "Screen" })
		table.insert(pieces, { V(0.2, 0.5, 0.2), V(0.6, 3.25, -0.5), DARK })
		table.insert(pieces, { V(1.5, 0.08, 0.5), V(0.6, 3.06, 0.5), DARK })
	end
	return build("Desk", origin, pieces)
end

function Furniture.chair(origin)
	return build("Chair", origin, {
		{ V(1.7, 0.3, 1.7), V(0, 1.8, 0), DARK, Material = Material.Fabric, Solid = true },
		{ V(1.6, 1.8, 0.25), V(0, 3, 0.75), DARK, Material = Material.Fabric },
		{ V(0.25, 1.5, 0.25), V(0, 0.9, 0), STEEL, Material = Material.Metal },
		{ V(1.6, 0.15, 0.3), V(0, 0.1, 0), STEEL, Material = Material.Metal },
		{ V(0.3, 0.15, 1.6), V(0, 0.1, 0), STEEL, Material = Material.Metal },
	})
end

function Furniture.cabinet(origin)
	local pieces = { { V(2.2, 5, 2), V(0, 2.5, 0), STEEL, Material = Material.Metal, Solid = true } }
	for drawer = 0, 3 do
		local y = 0.75 + drawer * 1.2
		table.insert(pieces, { V(2, 1.08, 0.08), V(0, y, -1.03), PALE, Material = Material.Metal })
		table.insert(pieces, { V(0.7, 0.1, 0.1), V(0, y + 0.2, -1.1), DARK })
	end
	return build("Cabinet", origin, pieces)
end

-- contents: "Boxes", "Files" ou "Flasks". O terceiro nível fica livre, para itens.
function Furniture.shelf(origin, contents)
	local pieces = {
		{ V(0.2, 7, 1.8), V(-2.9, 3.5, 0), STEEL, Material = Material.Metal, Solid = true },
		{ V(0.2, 7, 1.8), V(2.9, 3.5, 0), STEEL, Material = Material.Metal, Solid = true },
		{ V(5.8, 7, 0.1), V(0, 3.5, 0.85), DARK, Material = Material.Metal, Solid = true },
	}
	for level = 0, 4 do
		table.insert(pieces, { V(5.6, 0.15, 1.7), V(0, 0.3 + level * 1.65, 0), STEEL, Material = Material.Metal, Solid = true })
	end
	for _, level in { 0, 1, 3 } do
		local base = 0.375 + level * 1.65
		if contents == "Files" then
			for index = 0, 6 do
				local height = 1 + (index * 7 + level * 3) % 4 * 0.1
				local color = if (index + level) % 3 == 0 then RUST elseif (index + level) % 3 == 1 then PAPER else FABRIC
				table.insert(pieces, { V(0.55, height, 1.1), V(-2.3 + index * 0.72, base + height / 2, 0), color })
			end
		elseif contents == "Flasks" then
			for index = 0, 3 do
				local color = if (index + level) % 2 == 0 then SPECIMEN else PALE
				table.insert(pieces, {
					V(0.6, 1, 0.6),
					V(-2 + index * 1.35, base + 0.5, 0),
					color,
					Cylinder = "Y",
					Material = Material.Glass,
					Extra = { Transparency = 0.35 },
				})
			end
		else
			table.insert(pieces, { V(1.5, 1.1, 1.2), V(-1.7, base + 0.55, 0), RUST, Material = Material.Cardboard, Turn = 4 })
			table.insert(pieces, { V(1.2, 0.9, 1.2), V(0.4 + level * 0.3, base + 0.45, 0), PAPER, Material = Material.Cardboard, Turn = -6 })
		end
	end
	return build("Shelf", origin, pieces)
end
-- Altura do nível livre da estante.
Furniture.SHELF_FREE_LEVEL = 0.375 + 2 * 1.65

function Furniture.bed(origin)
	return build("Bed", origin, {
		{ V(3.2, 0.4, 7), V(0, 1.5, 0), STEEL, Material = Material.Metal, Solid = true },
		{ V(3, 0.6, 6.8), V(0, 2, 0), PALE, Material = Material.Fabric, Solid = true },
		{ V(2.4, 0.4, 1.2), V(0, 2.5, 2.5), PALE, Material = Material.Fabric },
		{ V(3.1, 0.15, 3.6), V(0, 2.35, -1.2), FABRIC, Material = Material.Fabric },
		{ V(3.2, 1.6, 0.2), V(0, 2.6, 3.5), STEEL, Material = Material.Metal, Solid = true },
		{ V(0.25, 1.3, 0.25), V(-1.4, 0.65, -3.2), DARK },
		{ V(0.25, 1.3, 0.25), V(1.4, 0.65, -3.2), DARK },
		{ V(0.25, 1.3, 0.25), V(-1.4, 0.65, 3.2), DARK },
		{ V(0.25, 1.3, 0.25), V(1.4, 0.65, 3.2), DARK },
	})
end

function Furniture.dripStand(origin)
	return build("DripStand", origin, {
		{ V(0.15, 6, 0.15), V(0, 3, 0), STEEL, Material = Material.Metal },
		{ V(1.4, 0.1, 0.2), V(0, 0.1, 0), STEEL },
		{ V(0.2, 0.1, 1.4), V(0, 0.1, 0), STEEL },
		{ V(1, 0.1, 0.1), V(0, 5.9, 0), STEEL },
		{ V(0.5, 0.9, 0.2), V(0.45, 5.3, 0), SPECIMEN, Material = Material.Glass, Extra = { Transparency = 0.35 } },
	})
end

-- Biombo de enfermaria.
function Furniture.screen(origin)
	return build("Screen", origin, {
		{ V(5, 5.4, 0.12), V(0, 3.3, 0), FABRIC, Material = Material.Fabric, Solid = true },
		{ V(0.15, 6.2, 0.3), V(-2.5, 3.1, 0), STEEL, Material = Material.Metal },
		{ V(0.15, 6.2, 0.3), V(2.5, 3.1, 0), STEEL, Material = Material.Metal },
		{ V(5, 0.12, 0.2), V(0, 6.1, 0), STEEL, Material = Material.Metal },
	})
end

-- Bancada de laboratório, com microscópio e frascos se equipped.
function Furniture.bench(origin, length, equipped)
	local pieces = {
		{ V(length, 0.3, 3), V(0, 3.15, 0), DARK, Solid = true },
		{ V(length - 0.4, 3, 2.6), V(0, 1.5, 0), PALE, Material = Material.Metal, Solid = true },
	}
	for index = 0, math.floor(length / 2.5) - 1 do
		local x = -length / 2 + 1.4 + index * 2.5
		table.insert(pieces, { V(2.1, 2.4, 0.08), V(x, 1.5, -1.33), STEEL, Material = Material.Metal })
	end
	if equipped then
		local x = -length / 2 + 1.5
		table.insert(pieces, { V(0.9, 0.15, 1.1), V(x, 3.38, 0), STEEL, Material = Material.Metal })
		table.insert(pieces, { V(0.3, 1.2, 0.3), V(x, 3.9, 0.35), STEEL, Material = Material.Metal })
		table.insert(pieces, { V(0.3, 0.3, 1), V(x, 4.4, 0), PALE, Material = Material.Metal })
		table.insert(pieces, { V(0.35, 0.7, 0.35), V(x, 4.1, -0.35), DARK, Cylinder = "Y" })
		for index = 0, 2 do
			table.insert(pieces, {
				V(0.45, 0.8, 0.45),
				V(x + 1.6 + index * 0.7, 3.7, 0.5),
				if index == 1 then SPECIMEN else PALE,
				Cylinder = "Y",
				Material = Material.Glass,
				Extra = { Transparency = 0.35 },
			})
		end
	end
	return build("Bench", origin, pieces)
end
Furniture.BENCH_TOP = 3.3

-- Cilindro de espécime. broken: vidro quebrado e vazio.
function Furniture.tank(origin, broken)
	local pieces = {
		{ V(4.4, 1.2, 4.4), V(0, 0.6, 0), DARK, Cylinder = "Y", Material = Material.Metal, Solid = true },
		{ V(4.4, 1.2, 4.4), V(0, 8.6, 0), DARK, Cylinder = "Y", Material = Material.Metal, Solid = true },
		{ V(4.5, 0.25, 4.5), V(0, 1.15, 0), HAZARD, Cylinder = "Y", Material = Material.Metal },
		{ V(0.7, 2.8, 0.7), V(0, 10.4, 0), STEEL, Cylinder = "Y", Material = Material.Metal },
	}
	if broken then
		for index = 0, 4 do
			local angle = index * 1.3
			local height = 1 + (index * 3) % 4 * 0.5
			table.insert(pieces, {
				V(1, height, 0.1),
				V(math.sin(angle) * 1.9, 1.2 + height / 2, math.cos(angle) * 1.9),
				PALE,
				Material = Material.Glass,
				Extra = { Transparency = 0.5 },
				Turn = math.deg(angle),
			})
		end
	else
		table.insert(pieces, {
			V(4, 6.8, 4),
			V(0, 4.6, 0),
			SPECIMEN,
			Cylinder = "Y",
			Material = Material.Glass,
			Solid = true,
			Name = "Glass",
			Extra = { Transparency = 0.55 },
		})
		table.insert(pieces, { V(1.6, 1.6, 1.6), V(0, 4.8, 0), DARK, Ball = true, Material = Material.Slate })
		table.insert(pieces, { V(1, 1, 1), V(0.2, 6, 0.1), DARK, Ball = true, Material = Material.Slate })
		table.insert(pieces, { V(0.35, 2.4, 0.35), V(-0.3, 3.1, 0), DARK, Cylinder = "Y", Material = Material.Slate })
	end
	return build("Tank", origin, pieces)
end

function Furniture.generator(origin)
	local pieces = {
		{ V(9, 0.6, 5), V(0, 0.3, 0), DARK, Material = Material.DiamondPlate, Solid = true },
		-- O corpo é um cilindro deitado ao longo do X.
		{ V(6, 4.4, 4.4), V(0.3, 2.9, 0), RUST, Cylinder = "X", Material = Material.CorrodedMetal, Solid = true },
		{ V(1.6, 4.6, 3.4), V(-3.7, 2.9, 0), STEEL, Material = Material.Metal, Solid = true },
		{ V(0.1, 1.2, 1.8), V(-4.55, 3.9, 0), DARK },
		{ V(0.06, 0.25, 0.25), V(-4.63, 4.2, -0.5), Color3.fromRGB(222, 74, 58), Material = Material.Neon, Name = "Indicator" },
		{ V(0.06, 0.25, 0.25), V(-4.63, 4.2, 0), DARK },
		{ V(0.8, 6, 0.8), V(3, 7.5, 0), STEEL, Cylinder = "Y", Material = Material.Metal },
	}
	for index = 0, 2 do
		table.insert(pieces, {
			V(0.3, 4.7, 4.7),
			V(-1.6 + index * 1.9, 2.9, 0),
			DARK,
			Cylinder = "X",
			Material = Material.Metal,
		})
	end
	return build("Generator", origin, pieces)
end

function Furniture.barrel(origin, color)
	return build("Barrel", origin, {
		{ V(2, 3, 2), V(0, 1.5, 0), color or HAZARD, Cylinder = "Y", Material = Material.Metal, Solid = true },
		{ V(2.1, 0.2, 2.1), V(0, 1, 0), DARK, Cylinder = "Y" },
		{ V(2.1, 0.2, 2.1), V(0, 2, 0), DARK, Cylinder = "Y" },
	})
end

function Furniture.crate(origin, size)
	return build("Crate", origin, {
		{ V(size, size, size), V(0, size / 2, 0), WOOD, Material = Material.WoodPlanks, Solid = true },
		{ V(size + 0.1, 0.3, size + 0.1), V(0, 0.2, 0), DARK, Material = Material.Metal },
		{ V(size + 0.1, 0.3, size + 0.1), V(0, size - 0.2, 0), DARK, Material = Material.Metal },
	})
end

function Furniture.lockers(origin, count)
	local pieces = {}
	for index = 0, count - 1 do
		local x = (index - (count - 1) / 2) * 1.8
		table.insert(pieces, { V(1.75, 6.4, 1.6), V(x, 3.2, 0), FABRIC, Material = Material.Metal, Solid = true })
		table.insert(pieces, { V(1.5, 6, 0.08), V(x, 3.2, -0.83), STEEL, Material = Material.Metal })
		table.insert(pieces, { V(0.12, 0.6, 0.12), V(x + 0.5, 3.2, -0.92), DARK })
		table.insert(pieces, { V(0.9, 0.08, 0.05), V(x, 5.4, -0.88), DARK })
	end
	return build("Lockers", origin, pieces)
end

-- Parede de monitores da sala de segurança: alguns ligados, outros mortos.
function Furniture.monitorWall(origin)
	local pieces = { { V(10.6, 5.2, 0.3), V(0, 5.6, 0), DARK, Material = Material.Metal } }
	for row = 0, 1 do
		for column = 0, 3 do
			local isOn = (row * 4 + column) % 3 ~= 1
			table.insert(pieces, {
				V(2.4, 2.2, 0.1),
				V(-3.9 + column * 2.6, 4.4 + row * 2.45, -0.2),
				if isOn then SCREEN else Color3.fromRGB(20, 24, 26),
				Material = if isOn then Material.Neon else Material.Glass,
				Name = "Screen",
			})
		end
	end
	return build("MonitorWall", origin, pieces)
end

-- Tubulação presa ao teto, ao longo do Z.
function Furniture.pipes(origin, length, height)
	return build("Pipes", origin, {
		{ V(0.7, 0.7, length), V(0, height - 0.6, 0), STEEL, Cylinder = "Z", Material = Material.Metal },
		{ V(0.4, 0.4, length), V(0.8, height - 0.5, 0), RUST, Cylinder = "Z", Material = Material.CorrodedMetal },
		{ V(1.8, 0.2, 0.3), V(0.3, height - 1, -length / 4), DARK, Material = Material.Metal },
		{ V(1.8, 0.2, 0.3), V(0.3, height - 1, length / 4), DARK, Material = Material.Metal },
	})
end

-- Grade de ventilação para uma parede: cframe na altura da grade.
function Furniture.vent(origin)
	local pieces = { { V(2.6, 1.8, 0.1), V(0, 0, -0.05), DARK, Material = Material.Metal } }
	for index = 0, 4 do
		table.insert(pieces, { V(2.3, 0.12, 0.12), V(0, -0.6 + index * 0.3, -0.12), STEEL, Material = Material.Metal })
	end
	return build("Vent", origin, pieces)
end

-- Boca de duto rente ao chão, por onde o Rastejante passa. origin fica na face da parede, com o -Z para
-- dentro da sala; a peça Mouth, com a tag Duct, marca o lugar para o servidor. A grade é solta: o
-- CreatureController a sacode e a derruba.
function Furniture.duct(origin)
	local width, height = 3.4, 2.5
	local model = build("Duct", origin, {
		{ V(width, height, 0.08), V(0, height / 2 + 0.1, -0.02), Color3.fromRGB(6, 8, 8), Material = Material.SmoothPlastic },
		{ V(width + 0.5, 0.25, 0.25), V(0, height + 0.2, -0.1), DARK, Material = Material.Metal },
		{ V(0.25, height + 0.1, 0.25), V(-width / 2 - 0.12, height / 2 + 0.05, -0.1), DARK, Material = Material.Metal },
		{ V(0.25, height + 0.1, 0.25), V(width / 2 + 0.12, height / 2 + 0.05, -0.1), DARK, Material = Material.Metal },
	})
	local bars = {}
	for index = 0, 5 do
		table.insert(bars, { V(width - 0.1, 0.16, 0.1), V(0, 0.3 + index * (height - 0.35) / 5, -0.16), STEEL, Material = Material.CorrodedMetal })
	end
	for _, x in { -width / 2 + 0.1, width / 2 - 0.1 } do
		table.insert(bars, { V(0.16, height, 0.12), V(x, height / 2 + 0.08, -0.18), STEEL, Material = Material.CorrodedMetal })
	end
	build("Grate", origin, bars).Parent = model
	local mouth = Kit.point("Duct", origin, {})
	Kit.create("ParticleEmitter", {
		Name = "Dust",
		Enabled = false,
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = roblox.ColorSequence.new(Color3.fromRGB(132, 126, 114)),
		LightInfluence = 1,
		EmissionDirection = Enum.NormalId.Front,
		Lifetime = roblox.NumberRange.new(0.8, 1.5),
		Speed = roblox.NumberRange.new(1.5, 4),
		SpreadAngle = roblox.Vector2.new(50, 50),
		Drag = 2,
		Rotation = roblox.NumberRange.new(0, 360),
		Size = roblox.NumberSequence.new({ roblox.NumberSequenceKeypoint.new(0, 0.5), roblox.NumberSequenceKeypoint.new(1, 2.4) }),
		Transparency = roblox.NumberSequence.new({ roblox.NumberSequenceKeypoint.new(0, 0.5), roblox.NumberSequenceKeypoint.new(1, 1) }),
		Parent = mouth,
	})
	mouth.Parent = model
	return model
end

function Furniture.debris(origin)
	return build("Debris", origin, {
		{ V(1.4, 0.15, 1), V(0, 0.08, 0), PALE, Material = Material.Plaster, Turn = 20 },
		{ V(0.8, 0.2, 0.7), V(1, 0.1, 0.6), PALE, Material = Material.Plaster, Turn = -35 },
		{ V(0.9, 0.04, 1.2), V(-1.1, 0.03, 0.7), PAPER, Turn = 50 },
		{ V(0.9, 0.04, 1.2), V(-0.6, 0.04, -0.9), PAPER, Turn = -15 },
	})
end

function Furniture.puddle(origin, color)
	return build("Puddle", origin, {
		{ V(3.6, 0.05, 3.6), V(0, 0.03, 0), color, Cylinder = "Y", Extra = { Transparency = 0.25, Reflectance = 0.15 } },
		{ V(2, 0.05, 2), V(1.6, 0.035, 0.9), color, Cylinder = "Y", Extra = { Transparency = 0.25, Reflectance = 0.15 } },
	})
end

-- Massa orgânica que cresce do chão e das paredes.
function Furniture.growth(origin)
	local MASS, VEIN = Color3.fromRGB(74, 58, 62), Color3.fromRGB(150, 168, 62)
	return build("Growth", origin, {
		{ V(3, 3, 3), V(0, 0.6, 0), MASS, Ball = true, Material = Material.Slate },
		{ V(2, 2, 2), V(1.6, 0.3, 0.6), MASS, Ball = true, Material = Material.Slate },
		{ V(1.6, 1.6, 1.6), V(-1.4, 0.4, 0.8), MASS, Ball = true, Material = Material.Slate },
		{ V(0.5, 0.5, 0.5), V(0.5, 1.95, -0.5), VEIN, Ball = true, Material = Material.Neon },
		{ V(0.35, 0.35, 0.35), V(1.9, 1.15, 0), VEIN, Ball = true, Material = Material.Neon },
		{ V(0.3, 0.3, 0.3), V(-1.3, 1.1, 0.4), VEIN, Ball = true, Material = Material.Neon },
	})
end

return Furniture
