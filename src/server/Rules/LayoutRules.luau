--!strict
--[[
	Encaixe dos módulos em uma grade. Uma planta é uma lista de módulos com posição e rotação; aqui
	se descobre quem se liga a quem e se a planta é válida. Só geometria: nada é construído.

	Rotation conta quartos de volta no sentido horário, vistos de cima.
]]
local ServerScriptService = game:GetService("ServerScriptService")

local ModuleCatalog = require(ServerScriptService.Rules.ModuleCatalog)

local LayoutRules = {}

export type Placement = {
	Module: string,
	-- Célula de menor X e Z ocupada, já com a rotação.
	X: number,
	Z: number,
	Rotation: number,
}

-- Uma abertura da planta, em células, com o lado já girado.
export type Opening = { Placement: number, X: number, Z: number, Side: number }

export type LinkKind = "Open" | "Door" | "Secret"
export type Link = { From: Opening, To: Opening, Kind: LinkKind }

export type Resolved = {
	Links: { Link },
	-- Aberturas sem ninguém do outro lado, que precisam ser fechadas.
	Seals: { Opening },
	Problems: { string },
}

-- Deslocamento em X e Z para cada lado: norte, leste, sul, oeste.
local STEPS: { [number]: { number } } = { [0] = { 0, -1 }, [1] = { 1, 0 }, [2] = { 0, 1 }, [3] = { -1, 0 } }

LayoutRules.Steps = STEPS

local function getModule(placement: Placement): ModuleCatalog.Module
	local module = ModuleCatalog.Modules[placement.Module]
	assert(module, `módulo desconhecido: {placement.Module}`)
	return module
end

-- Gira uma célula dentro de um módulo de width por depth.
local function rotateCell(x: number, z: number, width: number, depth: number, rotation: number): (number, number)
	for _ = 1, rotation do
		x, z = depth - 1 - z, x
		width, depth = depth, width
	end
	return x, z
end

-- Largura e profundidade ocupadas, já com a rotação.
function LayoutRules.getFootprint(placement: Placement): (number, number)
	local module = getModule(placement)
	if placement.Rotation % 2 == 1 then
		return module.Depth, module.Width
	end
	return module.Width, module.Depth
end

function LayoutRules.getOpenings(placement: Placement, index: number): { Opening }
	local module = getModule(placement)
	local openings = {}
	for _, connector in module.Connectors do
		local x, z = rotateCell(connector.X, connector.Z, module.Width, module.Depth, placement.Rotation)
		table.insert(openings, {
			Placement = index,
			X = placement.X + x,
			Z = placement.Z + z,
			Side = (connector.Side + placement.Rotation) % 4,
		})
	end
	return openings
end

local function getLinkKind(first: ModuleCatalog.Module, second: ModuleCatalog.Module): LinkKind
	if first.Category == "Secret" or second.Category == "Secret" then
		return "Secret"
	elseif first.Category == "Corridor" and second.Category == "Corridor" then
		return "Open"
	end
	return "Door"
end

-- Quantos módulos separam cada um do primeiro. Quem não é alcançado fica de fora.
function LayoutRules.getDistances(total: number, links: { Link }): { [number]: number }
	local neighbors: { { number } } = {}
	for index = 1, total do
		neighbors[index] = {}
	end
	for _, link in links do
		table.insert(neighbors[link.From.Placement], link.To.Placement)
		table.insert(neighbors[link.To.Placement], link.From.Placement)
	end
	local distances: { [number]: number } = { [1] = 0 }
	local queue, head = { 1 }, 1
	while queue[head] do
		local current = queue[head]
		head += 1
		for _, neighbor in neighbors[current] do
			if not distances[neighbor] then
				distances[neighbor] = distances[current] + 1
				table.insert(queue, neighbor)
			end
		end
	end
	return distances
end

function LayoutRules.resolve(layout: { Placement }): Resolved
	local problems: { string } = {}
	local occupied: { [string]: number } = {}
	local byPosition: { [string]: Opening } = {}
	local openings: { Opening } = {}
	local counts: { [string]: number } = { Start = 0, Extraction = 0 }

	for index, placement in layout do
		local category = getModule(placement).Category
		if counts[category] then
			counts[category] += 1
		end
		local width, depth = LayoutRules.getFootprint(placement)
		for x = placement.X, placement.X + width - 1 do
			for z = placement.Z, placement.Z + depth - 1 do
				local key = `{x},{z}`
				local other = occupied[key]
				if other then
					table.insert(problems, `{placement.Module} e {layout[other].Module} se sobrepõem em {key}`)
				end
				occupied[key] = index
			end
		end
		for _, opening in LayoutRules.getOpenings(placement, index) do
			byPosition[`{opening.X},{opening.Z},{opening.Side}`] = opening
			table.insert(openings, opening)
		end
	end

	local links: { Link } = {}
	local seals: { Opening } = {}
	for _, opening in openings do
		local step = STEPS[opening.Side]
		local oppositeSide = (opening.Side + 2) % 4
		local other = byPosition[`{opening.X + step[1]},{opening.Z + step[2]},{oppositeSide}`]
		if not other then
			table.insert(seals, opening)
		elseif opening.Placement < other.Placement then
			table.insert(links, {
				From = opening,
				To = other,
				Kind = getLinkKind(getModule(layout[opening.Placement]), getModule(layout[other.Placement])),
			})
		end
	end

	for category, count in counts do
		if count ~= 1 then
			table.insert(problems, `a planta tem {count} módulos {category}, e deveria ter 1`)
		end
	end
	local isolated = #layout
	for _ in LayoutRules.getDistances(#layout, links) do
		isolated -= 1
	end
	if isolated > 0 then
		table.insert(problems, `{isolated} módulos sem ligação com o primeiro`)
	end
	return { Links = links, Seals = seals, Problems = problems }
end

return LayoutRules
