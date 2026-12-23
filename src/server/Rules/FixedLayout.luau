--!strict
--[[
	Planta fixa do Complexo Biológico, com todos os módulos. Serve para conhecer e testar as salas
	até a geração procedural (Etapa 05).

	          x -1         0            1           2          3           4
	  z 0                                         Archive    Office
	  z 1  Extraction  Containment ----------  Cross      Corner
	  z 2              ----------------------  Junction   Laboratory ----------
	  z 3              Corner       Secret      Straight               Security
	  z 4              Generator    Storage     Cross      Infirmary
	  z 5                                       Entrance   ---------
]]
local ServerScriptService = game:GetService("ServerScriptService")

local LayoutRules = require(ServerScriptService.Rules.LayoutRules)

export type FixedPlacement = LayoutRules.Placement & {
	-- Itens colocados nos pontos de recurso do módulo, em ordem.
	Items: { string }?,
	IsContaminated: boolean?,
}

local FixedLayout: { FixedPlacement } = {
	{ Module = "Entrance", X = 2, Z = 5, Rotation = 0 },
	{ Module = "CorridorCross", X = 2, Z = 4, Rotation = 0 },
	{ Module = "Storage", X = 1, Z = 4, Rotation = 1, Items = { "Decontaminant" } },
	{ Module = "GeneratorRoom", X = 0, Z = 4, Rotation = 3 },
	{ Module = "Infirmary", X = 3, Z = 4, Rotation = 1, Items = { "MedicalKit", "MedicalKit" } },
	{ Module = "CorridorStraight", X = 2, Z = 3, Rotation = 0, IsContaminated = true },
	{ Module = "CorridorJunction", X = 2, Z = 2, Rotation = 0 },
	{ Module = "Laboratory", X = 3, Z = 2, Rotation = 0, Items = { "MedicalKit", "Decontaminant" } },
	{ Module = "SecurityRoom", X = 4, Z = 3, Rotation = 2 },
	{ Module = "CorridorCross", X = 2, Z = 1, Rotation = 0 },
	{ Module = "Archive", X = 2, Z = 0, Rotation = 0 },
	{ Module = "CorridorCorner", X = 3, Z = 1, Rotation = 3 },
	{ Module = "Office", X = 3, Z = 0, Rotation = 0 },
	{ Module = "Containment", X = 0, Z = 1, Rotation = 0, Items = { "Decontaminant" } },
	{ Module = "CorridorCorner", X = 0, Z = 3, Rotation = 0 },
	{ Module = "SecretRoom", X = 1, Z = 3, Rotation = 1, Items = { "MedicalKit" } },
	{ Module = "Extraction", X = -1, Z = 1, Rotation = 3 },
}

return FixedLayout
