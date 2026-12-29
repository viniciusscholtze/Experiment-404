--!strict
--[[
	Decide o que cada módulo de uma planta recebe: itens, amostras, pontos de surgimento de
	experimentos e contaminação. Recebe só quantos pontos cada módulo tem, e responde com a posição
	do módulo na planta e o número do ponto.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GenerationConfig = require(ReplicatedStorage.Configurations.GenerationConfig)
local SeededRandom = require(ReplicatedStorage.Modules.SeededRandom)

local ContentRules = {}

export type ModuleSummary = {
	Category: string,
	-- Módulos de distância da entrada.
	Distance: number,
	ResourcePoints: number,
	SamplePoints: number,
	DocumentPoints: number,
	ExperimentPoints: number,
}

export type Spot = { Module: number, Point: number }
export type ItemSpot = Spot & { ItemId: string }

-- Quantos objetos de cada objetivo a missão precisa.
export type Needs = { Samples: number, Documents: number }

export type Plan = {
	Items: { ItemSpot },
	Samples: { Spot },
	-- Documentos comuns, e os da sala secreta, que sempre existem.
	Documents: { Spot },
	SecretDocuments: { Spot },
	Experiments: { Spot },
	ContaminatedModules: { number },
	-- Corredores com as lâmpadas queimadas ("Off") ou falhando ("Flicker"), pelo número do módulo.
	Lamps: { [number]: string },
}

-- Todos os pontos dos módulos que passam no filtro, embaralhados.
local function listSpots(
	modules: { ModuleSummary },
	random: SeededRandom.SeededRandom,
	getCount: (ModuleSummary) -> number
): { Spot }
	local spots: { Spot } = {}
	for index, module in modules do
		for point = 1, getCount(module) do
			table.insert(spots, { Module = index, Point = point })
		end
	end
	return random:shuffle(spots)
end

-- Retira da lista o primeiro ponto cujo módulo ainda não atingiu o limite.
local function take(spots: { Spot }, used: { [number]: number }, maxPerModule: number): Spot?
	for index, spot in spots do
		local count = used[spot.Module] or 0
		if count < maxPerModule then
			used[spot.Module] = count + 1
			table.remove(spots, index)
			return spot
		end
	end
	return nil
end

function ContentRules.plan(
	modules: { ModuleSummary },
	seed: number,
	size: GenerationConfig.Size,
	needs: Needs
): Plan
	-- Um sorteio próprio: mudar a planta não altera a sequência daqui, e vice-versa.
	local random = SeededRandom.new(seed + 1)
	local plan: Plan = {
		Items = {},
		Samples = {},
		Documents = {},
		SecretDocuments = {},
		Experiments = {},
		ContaminatedModules = {},
		Lamps = {},
	}

	local resources = listSpots(modules, random, function(module)
		return module.ResourcePoints
	end)
	local itemsPerModule: { [number]: number } = {}
	for _, budget in GenerationConfig.Items do
		for _ = 1, random:integer(budget.Min, budget.Max) do
			local spot = take(resources, itemsPerModule, GenerationConfig.MaxItemsPerModule)
			assert(spot, "faltam pontos de recurso para os itens")
			table.insert(plan.Items, { Module = spot.Module, Point = spot.Point, ItemId = budget.ItemId })
		end
	end

	local samples = listSpots(modules, random, function(module)
		return module.SamplePoints
	end)
	for _ = 1, needs.Samples do
		local spot = take(samples, {}, 1)
		assert(spot, "faltam pontos de amostra")
		table.insert(plan.Samples, spot)
	end

	-- A missão nunca depende de alguém achar a sala secreta.
	local documents = listSpots(modules, random, function(module)
		return if module.Category ~= "Secret" then module.DocumentPoints else 0
	end)
	for _ = 1, needs.Documents do
		local spot = take(documents, {}, 1)
		assert(spot, "faltam pontos de documento")
		table.insert(plan.Documents, spot)
	end
	plan.SecretDocuments = listSpots(modules, random, function(module)
		return if module.Category == "Secret" then module.DocumentPoints else 0
	end)

	-- Um experimento por módulo, longe da entrada.
	local lairs = listSpots(modules, random, function(module)
		return if module.Distance >= GenerationConfig.MinExperimentDistance then module.ExperimentPoints else 0
	end)
	local lairsUsed: { [number]: number } = {}
	for _ = 1, size.Experiments do
		local spot = take(lairs, lairsUsed, 1)
		assert(spot, "faltam pontos de surgimento de experimentos")
		table.insert(plan.Experiments, spot)
	end

	local corridors = {}
	for index, module in modules do
		if module.Category == "Corridor" and module.Distance >= GenerationConfig.MinContaminationDistance then
			table.insert(corridors, index)
		end
	end
	random:shuffle(corridors)
	for index = 1, math.min(size.ContaminatedCorridors, #corridors) do
		table.insert(plan.ContaminatedModules, corridors[index])
	end

	-- Também com sorteio próprio, para não mudar o resto do conteúdo de cada semente.
	local lamps = SeededRandom.new(seed + 5)
	for index, module in modules do
		if module.Category == "Corridor" then
			local roll = lamps:integer(1, 1000) / 1000
			local dead = if module.Distance >= GenerationConfig.MinDeadDistance then GenerationConfig.DeadCorridorChance else 0
			if roll <= dead then
				plan.Lamps[index] = "Off"
			elseif roll <= dead + GenerationConfig.FailingCorridorChance then
				plan.Lamps[index] = "Flicker"
			end
		end
	end
	return plan
end

return ContentRules
