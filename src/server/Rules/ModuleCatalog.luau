--!strict
--[[
	Módulos do Complexo Biológico. Usado pelo gerador dos modelos (tools/map) e pelo servidor, que
	os encaixa.

	Medidas em células de CELL studs. Um conector é a abertura no meio da borda de uma célula:
	{ X, Z, lado }, com X e Z a partir de 0 e os lados abaixo.

	Category:
	  Start      - onde a equipe entra. Um por mapa.
	  Extraction - por onde a equipe sai. Um por mapa.
	  Corridor   - liga salas; dois corredores se encontram sem porta.
	  Room       - sala comum.
	  Secret     - sala ligada por uma passagem disfarçada.

	Para a geração: Max é quantas vezes o módulo pode aparecer; IsRequired, se não pode faltar; e
	Weight, a chance relativa.
]]
local ModuleCatalog = {}

ModuleCatalog.CELL = 24

local NORTH, EAST, SOUTH, WEST = 0, 1, 2, 3
ModuleCatalog.Sides = table.freeze({ North = NORTH, East = EAST, South = SOUTH, West = WEST })

export type Category = "Start" | "Extraction" | "Corridor" | "Room" | "Secret"

export type Connector = { read X: number, read Z: number, read Side: number }

export type Module = {
	-- Nome da sala, mostrado na porta.
	read Label: string,
	read Category: Category,
	read Width: number,
	read Depth: number,
	read Connectors: { Connector },
	read Max: number?,
	read IsRequired: boolean?,
	read Weight: number?,
}

local function at(x: number, z: number, side: number): Connector
	return { X = x, Z = z, Side = side }
end

local Modules: { [string]: Module } = {
	Entrance = {
		Label = "Entrada",
		Category = "Start",
		Width = 1,
		Depth = 1,
		Connectors = { at(0, 0, NORTH) },
	},
	Extraction = {
		Label = "Extração",
		Category = "Extraction",
		Width = 1,
		Depth = 1,
		Connectors = { at(0, 0, SOUTH) },
	},
	CorridorStraight = {
		Label = "Corredor",
		Category = "Corridor",
		Width = 1,
		Depth = 1,
		Connectors = { at(0, 0, NORTH), at(0, 0, SOUTH) },
		Weight = 3,
	},
	CorridorCorner = {
		Label = "Corredor",
		Category = "Corridor",
		Width = 1,
		Depth = 1,
		Connectors = { at(0, 0, NORTH), at(0, 0, EAST) },
		Weight = 2,
	},
	CorridorJunction = {
		Label = "Corredor",
		Category = "Corridor",
		Width = 1,
		Depth = 1,
		Connectors = { at(0, 0, NORTH), at(0, 0, EAST), at(0, 0, SOUTH) },
		Weight = 3,
	},
	CorridorCross = {
		Label = "Corredor",
		Category = "Corridor",
		Width = 1,
		Depth = 1,
		Connectors = { at(0, 0, NORTH), at(0, 0, EAST), at(0, 0, SOUTH), at(0, 0, WEST) },
		Weight = 1.5,
	},
	Office = {
		Label = "Administração",
		Category = "Room",
		Width = 1,
		Depth = 1,
		Connectors = { at(0, 0, SOUTH) },
		Max = 2,
		Weight = 2,
	},
	Storage = {
		Label = "Almoxarifado",
		Category = "Room",
		Width = 1,
		Depth = 1,
		Connectors = { at(0, 0, SOUTH), at(0, 0, NORTH) },
		Max = 2,
		Weight = 2,
	},
	Archive = {
		Label = "Arquivo",
		Category = "Room",
		Width = 1,
		Depth = 1,
		Connectors = { at(0, 0, SOUTH) },
		Max = 1,
		Weight = 2,
	},
	SecurityRoom = {
		Label = "Segurança",
		Category = "Room",
		Width = 1,
		Depth = 1,
		Connectors = { at(0, 0, SOUTH) },
		Max = 1,
		IsRequired = true,
	},
	GeneratorRoom = {
		Label = "Energia",
		Category = "Room",
		Width = 1,
		Depth = 1,
		Connectors = { at(0, 0, SOUTH) },
		Max = 1,
		IsRequired = true,
	},
	Infirmary = {
		Label = "Enfermaria",
		Category = "Room",
		Width = 2,
		Depth = 1,
		Connectors = { at(0, 0, SOUTH), at(1, 0, EAST) },
		Max = 1,
		Weight = 2,
	},
	Laboratory = {
		Label = "Laboratório",
		Category = "Room",
		Width = 2,
		Depth = 1,
		Connectors = { at(0, 0, WEST), at(1, 0, SOUTH) },
		Max = 2,
		IsRequired = true,
		Weight = 1,
	},
	Containment = {
		Label = "Contenção",
		Category = "Room",
		Width = 2,
		Depth = 2,
		Connectors = { at(0, 1, SOUTH), at(1, 0, EAST), at(0, 0, WEST) },
		Max = 1,
		IsRequired = true,
	},
	SecretRoom = {
		Label = "Sala 404",
		Category = "Secret",
		Width = 1,
		Depth = 1,
		Connectors = { at(0, 0, SOUTH) },
		Max = 1,
		IsRequired = true,
	},
}

ModuleCatalog.Modules = Modules

return ModuleCatalog
