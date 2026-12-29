--!strict
--[[
	Geração dos mapas. Os tamanhos são metas: corredores sem saída são retirados no fim.
	MinExitDistance conta os módulos entre a entrada e a extração.
	MinLoops é quantas voltas o mapa tem, para que sempre haja por onde despistar uma criatura.
]]
export type Size = {
	read Corridors: number,
	read Rooms: number,
	read MinExitDistance: number,
	read MinLoops: number,
	read Experiments: number,
	read ContaminatedCorridors: number,
}

local Sizes: { [string]: Size } = {
	Small = { Corridors = 9, Rooms = 7, MinExitDistance = 4, MinLoops = 1, Experiments = 2, ContaminatedCorridors = 1 },
	Medium = { Corridors = 14, Rooms = 9, MinExitDistance = 5, MinLoops = 1, Experiments = 3, ContaminatedCorridors = 2 },
	Large = { Corridors = 20, Rooms = 12, MinExitDistance = 7, MinLoops = 2, Experiments = 4, ContaminatedCorridors = 3 },
}

export type ItemBudget = { read ItemId: string, read Min: number, read Max: number }

local Items: { ItemBudget } = {
	{ ItemId = "MedicalKit", Min = 2, Max = 4 },
	{ ItemId = "RevivalKit", Min = 1, Max = 2 },
	{ ItemId = "Decontaminant", Min = 2, Max = 3 },
	{ ItemId = "ContainmentPistol", Min = 1, Max = 1 },
	{ ItemId = "PistolCell", Min = 1, Max = 2 },
	{ ItemId = "ExperimentalRifle", Min = 0, Max = 1 },
	{ ItemId = "RifleCell", Min = 0, Max = 1 },
	{ ItemId = "MotionDetector", Min = 0, Max = 1 },
	{ ItemId = "PortableShield", Min = 0, Max = 1 },
	{ ItemId = "NoiseMaker", Min = 1, Max = 2 },
}

return table.freeze({
	Sizes = Sizes,
	DefaultSize = "Medium",
	-- Plantas sorteadas antes de desistir da semente.
	MaxAttempts = 300,

	Items = Items,
	MaxItemsPerModule = 2,
	-- Módulos de distância entre a entrada e a criatura mais próxima.
	MinExperimentDistance = 3,
	MinContaminationDistance = 2,

	-- Chance de um corredor ter as lâmpadas queimadas, ou todas falhando. Os vizinhos da entrada, não.
	DeadCorridorChance = 0.24,
	FailingCorridorChance = 0.3,
	MinDeadDistance = 2,
})
