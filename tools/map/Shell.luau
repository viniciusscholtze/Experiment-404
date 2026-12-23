--[[
	Casca dos módulos: piso, teto e paredes com vãos nos conectores do catálogo.
	A origem é o centro do módulo, no piso; o norte é o -Z.
]]
local luau = require("@lune/luau")
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Kit = require("./Kit")

local CFrame, Vector3, Color3, Enum = roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum
local Material = Enum.Material

-- O catálogo não depende de nada do jogo, então pode ser carregado aqui.
local ModuleCatalog = luau.load(fs.readFile("src/server/Rules/ModuleCatalog.luau"), { debugName = "ModuleCatalog" })()
local CELL = ModuleCatalog.CELL

local Shell = {}

Shell.CORRIDOR_HEIGHT = 10
Shell.ROOM_HEIGHT = 12
local CORRIDOR_HALF = 5
local THICKNESS = Kit.WALL_THICKNESS

local BAND_TEAL = Color3.fromRGB(70, 104, 102)
Shell.Styles = {
	Corridor = {
		Wall = { Color = Color3.fromRGB(150, 160, 156), Material = Material.Plaster, Band = BAND_TEAL },
		Floor = { Color = Color3.fromRGB(104, 112, 110), Material = Material.CeramicTiles },
	},
	Clinical = {
		Wall = { Color = Color3.fromRGB(170, 180, 176), Material = Material.Plaster, Band = BAND_TEAL },
		Floor = { Color = Color3.fromRGB(128, 138, 134), Material = Material.CeramicTiles },
	},
	Office = {
		Wall = { Color = Color3.fromRGB(146, 142, 128), Material = Material.Plaster, Band = Color3.fromRGB(84, 76, 62) },
		Floor = { Color = Color3.fromRGB(70, 78, 76), Material = Material.Carpet },
	},
	Industrial = {
		Wall = { Color = Color3.fromRGB(112, 116, 114), Material = Material.Concrete, Band = Color3.fromRGB(78, 80, 76) },
		Floor = { Color = Color3.fromRGB(84, 88, 88), Material = Material.Concrete },
	},
}
local CEILING = Color3.fromRGB(62, 68, 68)

local function rotated(side)
	-- Um lado é o norte girado no sentido horário.
	return CFrame.Angles(0, math.rad(-90 * side), 0)
end

-- CFrame de um conector: no piso, na borda do módulo, com a frente (-Z) para fora.
function Shell.getConnector(module, connector)
	local center = CFrame.new(
		(connector.X - (module.Width - 1) / 2) * CELL,
		0,
		(connector.Z - (module.Depth - 1) / 2) * CELL
	)
	return center * rotated(connector.Side) * CFrame.new(0, 0, -CELL / 2)
end

local function slab(name, width, depth, cframe, color, material)
	return Kit.part(name, Vector3.new(width, 1, depth), cframe, color, material)
end

local function append(list, items)
	for _, item in items do
		table.insert(list, item)
	end
end

-- Corredor de uma célula: um quadrado central e um braço até cada conector.
function Shell.corridor(module)
	local style, height = Shell.Styles.Corridor, Shell.CORRIDOR_HEIGHT
	local pieces = {}
	local isOpen = {}
	for _, connector in module.Connectors do
		isOpen[connector.Side] = true
	end

	local core = (CORRIDOR_HALF + THICKNESS) * 2
	local function floorAndCeiling(width, depth, cframe)
		table.insert(pieces, slab("Floor", width, depth, cframe * CFrame.new(0, -0.5, 0), style.Floor.Color, style.Floor.Material))
		table.insert(pieces, slab("Ceiling", width, depth, cframe * CFrame.new(0, height + 0.5, 0), CEILING, Material.Concrete))
	end
	floorAndCeiling(core, core, CFrame.identity)

	local armLength = CELL / 2 - CORRIDOR_HALF - THICKNESS
	for side = 0, 3 do
		local turn = rotated(side)
		local isNorthSouth = side % 2 == 0
		if isOpen[side] then
			floorAndCeiling(core, armLength, turn * CFrame.new(0, 0, -(CORRIDOR_HALF + THICKNESS + armLength / 2)))
			-- As paredes dos braços norte e sul avançam até o quadrado central; as de leste e oeste
			-- param antes, para não ocuparem o mesmo canto.
			local near = if isNorthSouth then CORRIDOR_HALF else CORRIDOR_HALF + THICKNESS
			local far = CELL / 2 - THICKNESS
			for _, hand in { -1, 1 } do
				append(
					pieces,
					Kit.wall(
						turn
							* CFrame.new(hand * (CORRIDOR_HALF + THICKNESS / 2), 0, -(near + far) / 2)
							* CFrame.Angles(0, math.rad(90), 0),
						far - near,
						height,
						nil,
						style.Wall
					)
				)
			end
			append(
				pieces,
				Kit.wall(turn * CFrame.new(0, 0, -(CELL - THICKNESS) / 2), core, height, { 0 }, style.Wall)
			)
		else
			append(
				pieces,
				Kit.wall(
					turn * CFrame.new(0, 0, -(CORRIDOR_HALF + THICKNESS / 2)),
					if isNorthSouth then core else CORRIDOR_HALF * 2,
					height,
					nil,
					style.Wall
				)
			)
		end
	end
	return pieces
end

-- Sala retangular que ocupa todas as suas células.
function Shell.room(module, style)
	local height = Shell.ROOM_HEIGHT
	local width, depth = module.Width * CELL, module.Depth * CELL
	local pieces = {
		slab("Floor", width, depth, CFrame.new(0, -0.5, 0), style.Floor.Color, style.Floor.Material),
		slab("Ceiling", width, depth, CFrame.new(0, height + 0.5, 0), CEILING, Material.Concrete),
	}
	for side = 0, 3 do
		local isNorthSouth = side % 2 == 0
		local span, reach = if isNorthSouth then width else depth, if isNorthSouth then depth else width
		local wall = rotated(side) * CFrame.new(0, 0, -(reach - THICKNESS) / 2)
		local openings = {}
		for _, connector in module.Connectors do
			if connector.Side == side then
				table.insert(openings, wall:PointToObjectSpace(Shell.getConnector(module, connector).Position).X)
			end
		end
		-- As paredes norte e sul fecham os cantos.
		local length = if isNorthSouth then span else span - THICKNESS * 2
		append(pieces, Kit.wall(wall, length, height, openings, style.Wall))
	end
	return pieces
end

Shell.Catalog = ModuleCatalog

return Shell
