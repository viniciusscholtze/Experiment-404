--!strict
--[[
	Sorteia a planta de um mapa a partir de uma semente.

	1. Corredores crescem a partir da entrada, um encaixado no outro.
	2. A extração vai para a abertura mais distante; depois entram as salas obrigatórias, das
	   maiores para as menores, e por fim as demais.
	3. Corredores sem saída são retirados, e os outros trocados pelo formato exato das ligações que
	   têm, para não sobrarem portas seladas.
	4. A planta é conferida. Se não servir, outra é sorteada a partir da mesma semente.

	Só decide onde cada módulo fica. O que há dentro deles é de ContentRules.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GenerationConfig = require(ReplicatedStorage.Configurations.GenerationConfig)
local LayoutRules = require(ServerScriptService.Rules.LayoutRules)
local ModuleCatalog = require(ServerScriptService.Rules.ModuleCatalog)
local SeededRandom = require(ReplicatedStorage.Modules.SeededRandom)

local LayoutGenerator = {}

export type Result = {
	Layout: { LayoutRules.Placement },
	Resolved: LayoutRules.Resolved,
	Distances: { [number]: number },
	Attempts: number,
}

-- Um módulo em uma das quatro rotações, com as aberturas relativas à célula de menor X e Z.
type Variant = {
	Module: string,
	Rotation: number,
	Width: number,
	Depth: number,
	Openings: { LayoutRules.Opening },
}

type Draft = {
	Placements: { LayoutRules.Placement },
	Cells: { [string]: number },
	Openings: { [string]: LayoutRules.Opening },
	OpeningList: { LayoutRules.Opening },
}

-- Entre as aberturas mais distantes, para a extração não ficar sempre no mesmo tipo de lugar.
local EXIT_CHOICES = 3
-- Preferência por encaixes que fecham uma volta, e aversão aos que tapam aberturas.
local LOOP_BONUS = 4
local BLOCK_PENALTY = 0.35

local variants: { [string]: { Variant } } = {}
-- Em ordem fixa: percorrer o catálogo por chave daria um mapa diferente a cada servidor.
local moduleNames: { string } = {}
for name in ModuleCatalog.Modules do
	table.insert(moduleNames, name)
end
table.sort(moduleNames)
for _, name in moduleNames do
	variants[name] = {}
	for rotation = 0, 3 do
		local placement = { Module = name, X = 0, Z = 0, Rotation = rotation }
		local width, depth = LayoutRules.getFootprint(placement)
		table.insert(variants[name], {
			Module = name,
			Rotation = rotation,
			Width = width,
			Depth = depth,
			Openings = LayoutRules.getOpenings(placement, 0),
		})
	end
end

local function cellKey(x: number, z: number): string
	return `{x},{z}`
end

local function openingKey(x: number, z: number, side: number): string
	return `{x},{z},{side}`
end

local function place(draft: Draft, module: string, x: number, z: number, rotation: number)
	local placement = { Module = module, X = x, Z = z, Rotation = rotation }
	table.insert(draft.Placements, placement)
	local index = #draft.Placements
	local width, depth = LayoutRules.getFootprint(placement)
	for cellX = x, x + width - 1 do
		for cellZ = z, z + depth - 1 do
			draft.Cells[cellKey(cellX, cellZ)] = index
		end
	end
	for _, opening in LayoutRules.getOpenings(placement, index) do
		draft.Openings[openingKey(opening.X, opening.Z, opening.Side)] = opening
		table.insert(draft.OpeningList, opening)
	end
end

-- Aberturas de corredores (e da entrada) que dão para uma célula vazia.
local function getFrontier(draft: Draft): { LayoutRules.Opening }
	local frontier = {}
	for _, opening in draft.OpeningList do
		local category = ModuleCatalog.Modules[draft.Placements[opening.Placement].Module].Category
		local step = LayoutRules.Steps[opening.Side]
		if
			(category == "Corridor" or category == "Start")
			and not draft.Cells[cellKey(opening.X + step[1], opening.Z + step[2])]
		then
			table.insert(frontier, opening)
		end
	end
	return frontier
end

type Candidate = { Variant: Variant, X: number, Z: number, Weight: number }

-- Todos os jeitos de encaixar o módulo naquela abertura.
local function getCandidates(draft: Draft, module: string, target: LayoutRules.Opening): { Candidate }
	local candidates = {}
	local step = LayoutRules.Steps[target.Side]
	local targetX, targetZ, wantedSide = target.X + step[1], target.Z + step[2], (target.Side + 2) % 4
	for _, variant in variants[module] do
		for _, connector in variant.Openings do
			if connector.Side ~= wantedSide then
				continue
			end
			local originX, originZ = targetX - connector.X, targetZ - connector.Z
			local isFree = true
			for x = originX, originX + variant.Width - 1 do
				for z = originZ, originZ + variant.Depth - 1 do
					isFree = isFree and draft.Cells[cellKey(x, z)] == nil
				end
			end
			if not isFree then
				continue
			end
			local weight = 1
			for _, opening in variant.Openings do
				local x, z = originX + opening.X, originZ + opening.Z
				local toward = LayoutRules.Steps[opening.Side]
				local neighborX, neighborZ = x + toward[1], z + toward[2]
				if draft.Cells[cellKey(neighborX, neighborZ)] and opening ~= connector then
					local isMatched = draft.Openings[openingKey(neighborX, neighborZ, (opening.Side + 2) % 4)] ~= nil
					weight *= if isMatched then LOOP_BONUS else BLOCK_PENALTY
				end
			end
			table.insert(candidates, { Variant = variant, X = originX, Z = originZ, Weight = weight })
		end
	end
	return candidates
end

-- Sorteia um dos encaixes possíveis dos módulos dados naquela abertura.
local function attach(
	draft: Draft,
	random: SeededRandom.SeededRandom,
	modules: { string },
	target: LayoutRules.Opening
): boolean
	local all: { Candidate } = {}
	local weights: { number } = {}
	for _, module in modules do
		local moduleWeight = ModuleCatalog.Modules[module].Weight or 1
		for _, candidate in getCandidates(draft, module, target) do
			table.insert(all, candidate)
			table.insert(weights, candidate.Weight * moduleWeight)
		end
	end
	if #all == 0 then
		return false
	end
	local chosen = all[random:weighted(weights)]
	place(draft, chosen.Variant.Module, chosen.X, chosen.Z, chosen.Variant.Rotation)
	return true
end

local function listByCategory(category: ModuleCatalog.Category): { string }
	local names = {}
	for _, name in moduleNames do
		if ModuleCatalog.Modules[name].Category == category then
			table.insert(names, name)
		end
	end
	return names
end

local CORRIDORS = listByCategory("Corridor")
local EXTRACTION = listByCategory("Extraction")[1]
local START = listByCategory("Start")[1]

-- As obrigatórias, das maiores para as menores, e depois um sorteio até completar a quantidade.
local function chooseRooms(random: SeededRandom.SeededRandom, total: number): { string }
	local required: { string }, pool: { string }, weights: { number } = {}, {}, {}
	for _, name in moduleNames do
		local module = ModuleCatalog.Modules[name]
		if module.Category ~= "Room" and module.Category ~= "Secret" then
			continue
		end
		if module.IsRequired then
			table.insert(required, name)
		end
		for _ = if module.IsRequired then 2 else 1, module.Max or 1 do
			table.insert(pool, name)
			table.insert(weights, module.Weight or 1)
		end
	end
	random:shuffle(required)
	table.sort(required, function(a, b)
		local first, second = ModuleCatalog.Modules[a], ModuleCatalog.Modules[b]
		local firstArea, secondArea = first.Width * first.Depth, second.Width * second.Depth
		-- O nome desempata: a ordenação do Luau não preserva a ordem dos iguais.
		return if firstArea ~= secondArea then firstArea > secondArea else a < b
	end)
	local rooms = required
	while #rooms < total and #pool > 0 do
		local index = random:weighted(weights)
		table.insert(rooms, pool[index])
		table.remove(pool, index)
		table.remove(weights, index)
	end
	return rooms
end

-- Tenta as aberturas em ordem aleatória até o módulo caber em uma.
local function attachAnywhere(draft: Draft, random: SeededRandom.SeededRandom, module: string): boolean
	for _, opening in random:shuffle(getFrontier(draft)) do
		-- A entrada só se liga a corredor, para ninguém surgir ao lado de uma sala.
		local category = ModuleCatalog.Modules[draft.Placements[opening.Placement].Module].Category
		if category == "Corridor" and attach(draft, random, { module }, opening) then
			return true
		end
	end
	return false
end

type ExitChoice = { Opening: LayoutRules.Opening, Position: number }

local function attachExtraction(draft: Draft, random: SeededRandom.SeededRandom, minDistance: number): boolean
	local resolved = LayoutRules.resolve(draft.Placements)
	local distances = LayoutRules.getDistances(#draft.Placements, resolved.Links)
	local frontier: { ExitChoice } = {}
	for position, opening in getFrontier(draft) do
		if (distances[opening.Placement] or 0) + 1 >= minDistance then
			table.insert(frontier, { Opening = opening, Position = position })
		end
	end
	table.sort(frontier, function(a: ExitChoice, b: ExitChoice)
		local first, second = distances[a.Opening.Placement], distances[b.Opening.Placement]
		return if first ~= second then first > second else a.Position < b.Position
	end)
	while #frontier > 0 do
		local index = random:integer(1, math.min(EXIT_CHOICES, #frontier))
		if attach(draft, random, { EXTRACTION }, frontier[index].Opening) then
			return true
		end
		table.remove(frontier, index)
	end
	return false
end

-- Retira corredores que não levam a lugar nenhum e dá aos outros o formato das suas ligações.
local function trim(placements: { LayoutRules.Placement }): { LayoutRules.Placement }
	while true do
		local sides: { { [number]: boolean } } = {}
		local counts: { number } = {}
		for index = 1, #placements do
			sides[index], counts[index] = {}, 0
		end
		for _, link in LayoutRules.resolve(placements).Links do
			for _, opening in { link.From, link.To } do
				sides[opening.Placement][opening.Side] = true
				counts[opening.Placement] += 1
			end
		end

		local kept: { LayoutRules.Placement } = {}
		for index, placement in placements do
			if ModuleCatalog.Modules[placement.Module].Category ~= "Corridor" then
				table.insert(kept, placement)
			elseif counts[index] >= 2 then
				for _, name in CORRIDORS do
					for _, variant in variants[name] do
						local matches = #variant.Openings == counts[index]
						for _, opening in variant.Openings do
							matches = matches and sides[index][opening.Side] == true
						end
						if matches then
							placement = { Module = name, X = placement.X, Z = placement.Z, Rotation = variant.Rotation }
						end
					end
				end
				table.insert(kept, placement)
			end
		end
		if #kept == #placements then
			return kept
		end
		placements = kept
	end
end

-- Uma planta, ou nil se o sorteio não deu certo.
local function attempt(random: SeededRandom.SeededRandom, size: GenerationConfig.Size): Result?
	local draft: Draft = { Placements = {}, Cells = {}, Openings = {}, OpeningList = {} }
	place(draft, START, 0, 0, 0)
	for _ = 1, size.Corridors do
		local frontier = getFrontier(draft)
		if #frontier == 0 or not attach(draft, random, CORRIDORS, random:pick(frontier)) then
			return nil
		end
	end
	if not attachExtraction(draft, random, size.MinExitDistance) then
		return nil
	end
	for _, room in chooseRooms(random, size.Rooms) do
		if not attachAnywhere(draft, random, room) then
			return nil
		end
	end

	local layout = trim(draft.Placements)
	local resolved = LayoutRules.resolve(layout)
	local distances = LayoutRules.getDistances(#layout, resolved.Links)
	local exitDistance = 0
	for index, placement in layout do
		if placement.Module == EXTRACTION then
			exitDistance = distances[index] or 0
		end
	end
	local loops = #resolved.Links - #layout + 1
	if #resolved.Problems > 0 or exitDistance < size.MinExitDistance or loops < size.MinLoops then
		return nil
	end
	return { Layout = layout, Resolved = resolved, Distances = distances, Attempts = 1 }
end

-- A mesma semente e o mesmo tamanho dão sempre a mesma planta. Retorna nil se a semente não servir.
function LayoutGenerator.generate(seed: number, sizeName: string): Result?
	local size = GenerationConfig.Sizes[sizeName]
	assert(size, `tamanho de mapa desconhecido: {sizeName}`)
	local random = SeededRandom.new(seed)
	for attempts = 1, GenerationConfig.MaxAttempts do
		local result = attempt(random, size)
		if result then
			result.Attempts = attempts
			return result
		end
	end
	return nil
end

return LayoutGenerator
