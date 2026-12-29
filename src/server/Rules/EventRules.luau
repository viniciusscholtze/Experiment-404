--!strict
--[[
	Decide quais acontecimentos podem começar e onde, sem tocar no mundo. As regras garantem que nunca
	surja uma situação sem saída: há um limite de dificuldade, pares proibidos, e nenhuma porta trancada
	prende alguém nem corta o caminho até um lugar essencial.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventConfig = require(ReplicatedStorage.Configurations.EventConfig)

local EventRules = {}

export type Context = {
	-- Só durante a missão em andamento; com a retirada chamada, nada novo começa.
	IsInProgress: boolean,
	IsPowered: boolean,
	-- A contenção foi reativada: nada mais escapa.
	IsContained: boolean,
	-- Já há um EX-027 solto.
	IsCrawlerLoose: boolean,
	-- Portas que podem ser trancadas sem fechar nenhum caminho.
	LockableDoors: number,
	PlayersStanding: number,
	PlayersDowned: number,
	Active: { string },
	-- Quantas vezes cada um já aconteceu nesta missão.
	Counts: { [string]: number },
	Last: string?,
}

function EventRules.areCompatible(first: string, second: string): boolean
	local a, b = EventConfig.Events[first], EventConfig.Events[second]
	return first ~= second
		and table.find(a.Incompatible, second) == nil
		and table.find(b.Incompatible, first) == nil
end

-- O motivo de um acontecimento não poder começar agora; nil se puder.
function EventRules.getRefusal(kind: string, context: Context): string?
	local event = EventConfig.Events[kind]
	if not context.IsInProgress then
		return "NotInProgress"
	elseif context.PlayersStanding == 0 then
		return "NobodyStanding"
	elseif (context.Counts[kind] or 0) >= event.MaxPerMission then
		return "TooMany"
	elseif #context.Active >= EventConfig.MaxActive then
		return "TooManyActive"
	elseif event.NeedsPower and not context.IsPowered then
		return "NoPower"
	elseif kind == "ContainmentBreach" and (context.IsContained or context.IsCrawlerLoose) then
		return "NothingToEscape"
	elseif kind == "Lockdown" and context.LockableDoors == 0 then
		return "NoDoors"
	end
	-- Um EX-027 solto por outro motivo conta como a própria fuga.
	local isBreached = table.find(context.Active, "ContainmentBreach") ~= nil
	local active = table.clone(context.Active)
	if context.IsCrawlerLoose and not isBreached then
		table.insert(active, "ContainmentBreach")
	end
	local threat = event.Threat
	for _, other in active do
		if not EventRules.areCompatible(kind, other) then
			return "Incompatible"
		end
		threat += EventConfig.Events[other].Threat
	end
	local isAlone = context.PlayersStanding + context.PlayersDowned == 1
	if threat > (if isAlone then EventConfig.MaxThreatAlone else EventConfig.MaxThreat) then
		return "TooHard"
	elseif context.PlayersDowned > 0 and event.Threat > EventConfig.MaxThreatWhileDowned then
		return "SomeoneDowned"
	end
	return nil
end

-- Sorteia o próximo entre os possíveis; roll vai de 0 a 1. O último só se repete se for o único.
function EventRules.pick(context: Context, roll: number): string?
	local possible: { string } = {}
	for kind in EventConfig.Events do
		if not EventRules.getRefusal(kind, context) then
			table.insert(possible, kind)
		end
	end
	table.sort(possible)
	local last = context.Last and table.find(possible, context.Last)
	if last and #possible > 1 then
		table.remove(possible, last)
	end
	local total = 0
	for _, kind in possible do
		total += EventConfig.Events[kind].Weight
	end
	local left = roll * total
	for _, kind in possible do
		left -= EventConfig.Events[kind].Weight
		if left <= 0 then
			return kind
		end
	end
	return possible[#possible]
end

-- Uma ligação a pé entre dois módulos. Door é o número da porta; sem ela, a passagem é livre.
export type Link = { A: number, B: number, Door: number? }

-- O grupo de cada módulo: os do mesmo grupo se alcançam sem passar pelas portas trancadas.
local function getGroups(links: { Link }, locked: { [number]: boolean }): { [number]: number }
	local parent: { [number]: number } = {}
	local function find(node: number): number
		parent[node] = parent[node] or node
		while parent[node] ~= node do
			node = parent[node]
		end
		return node
	end
	for _, link in links do
		local a, b = find(link.A), find(link.B)
		if not (link.Door and locked[link.Door]) then
			parent[a] = b
		end
	end
	local groups = {}
	for node in table.clone(parent) do
		groups[node] = find(node)
	end
	return groups
end

--[[
	Até max portas que podem ficar trancadas juntas, na ordem de preferência dada. Os módulos essenciais
	(corredores, saída, equipamentos e onde há alguém) continuam todos ligados entre si; uma sala comum
	vazia pode ficar fechada até o bloqueio acabar.
]]
function EventRules.chooseLockedDoors(
	links: { Link },
	preference: { number },
	max: number,
	essential: { [number]: boolean }
): { number }
	local chosen: { number }, locked: { [number]: boolean } = {}, {}
	local function countGroups(): number
		local seen, count = {}, 0
		for module, group in getGroups(links, locked) do
			if essential[module] and not seen[group] then
				seen[group] = true
				count += 1
			end
		end
		return count
	end
	local before = countGroups()
	for _, door in preference do
		if #chosen >= max then
			break
		end
		locked[door] = true
		if countGroups() == before then
			table.insert(chosen, door)
		else
			locked[door] = nil
		end
	end
	return chosen
end

-- Os módulos mais próximos de start pelo mapa, a pé, até count, contando com ele. Pula os de excluded.
function EventRules.getRegion(links: { Link }, start: number, count: number, excluded: { [number]: boolean }): { number }
	local neighbors: { [number]: { number } } = {}
	for _, link in links do
		neighbors[link.A] = neighbors[link.A] or {}
		neighbors[link.B] = neighbors[link.B] or {}
		table.insert(neighbors[link.A], link.B)
		table.insert(neighbors[link.B], link.A)
	end
	local region: { number }, queue, seen = {}, { start }, { [start] = true }
	local head = 1
	while queue[head] and #region < count do
		local current = queue[head]
		head += 1
		if not excluded[current] then
			table.insert(region, current)
		end
		for _, neighbor in neighbors[current] or {} do
			if not seen[neighbor] then
				seen[neighbor] = true
				table.insert(queue, neighbor)
			end
		end
	end
	return region
end

return EventRules
