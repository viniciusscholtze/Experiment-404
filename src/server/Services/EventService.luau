--!strict
--[[
	Conduz os acontecimentos aleatórios da missão: escolhe quando e quais (Rules/EventRules), avisa,
	aplica e desfaz. O que cada um faz está em ServerScriptService.Events.

	Os ativos são publicados em ReplicatedStorage.Events, um Configuration por acontecimento, com os
	atributos Phase (Warning ou Active), EndsAt e Place.

	No Studio, o atributo StudioEvents de ServerScriptService desligado deixa a missão sem eles.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local CharacterService = require(ServerScriptService.Services.CharacterService)
local EventConfig = require(ReplicatedStorage.Configurations.EventConfig)
local EventRules = require(ServerScriptService.Rules.EventRules)
local EventTypes = require(ServerScriptService.Events.EventTypes)
local ExperimentService = require(ServerScriptService.Services.ExperimentService)
local Log = require(ReplicatedStorage.Modules.Log)
local MapGenerationService = require(ServerScriptService.Services.MapGenerationService)
local MapIndex = require(ServerScriptService.Services.MapIndex)
local Network = require(ServerScriptService.Core.Network)
local ObjectiveService = require(ServerScriptService.Services.ObjectiveService)
local PowerService = require(ServerScriptService.Services.PowerService)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Texts = require(ReplicatedStorage.Configurations.Texts)

local TICK_SECONDS = 0.5
-- Entrada e extração nunca são afetadas, e o gerador é onde se responde ao apagão.
local SAFE_MODULES = { Entrance = true, Extraction = true, GeneratorRoom = true, SecretRoom = true }
-- As demais salas podem ficar trancadas por um tempo, se vazias.
local ESSENTIAL_ROOMS = { GeneratorRoom = true, SecurityRoom = true, Containment = true }
-- O lugar escolhido fica a até tantos módulos de um jogador.
local NEAR_MODULES = 7

type Active = {
	Kind: string,
	Phase: string,
	PhaseEndsAt: number,
	Plan: EventTypes.Plan,
	Entry: Configuration,
}

local EventService = {}

local log = Log.new("EventService")
local state = ReplicatedStorage.SessionState
local folder = ReplicatedStorage.Events
local random = Random.new()
local active: { Active } = {}
local counts: { [string]: number } = {}
local last: string? = nil
local isContained = false
-- Quando tentar o próximo, em os.clock(); nil fora de uma missão.
local nextAt: number? = nil
local events: { [string]: EventTypes.Event } = {}

local function isEnabled(): boolean
	return not RunService:IsStudio() or ServerScriptService:GetAttribute("StudioEvents") ~= false
end

local function pickBetween(range: { number }): number
	return random:NextNumber(range[1], range[2])
end

-- Quem está de pé e ainda não embarcou, e quantos estão derrubados.
local function getPeople(): ({ Vector3 }, number)
	local people, downed = {}, 0
	for _, player in Players:GetPlayers() do
		local position = CharacterService.getPosition(player)
		if CharacterService.isDowned(player) then
			downed += 1
		elseif position and not player:GetAttribute(SessionAttributes.IsExtracted) then
			table.insert(people, position)
		end
	end
	return people, downed
end

-- Módulos que nunca perdem o caminho: os corredores, os de equipamentos e onde há alguém.
local function getEssential(): { [number]: boolean }
	local essential: { [number]: boolean } = {}
	for index, entry in MapIndex.getAll() do
		essential[index] = entry.Category ~= "Room" or ESSENTIAL_ROOMS[entry.Name] == true
	end
	for _, player in Players:GetPlayers() do
		local position = CharacterService.getPosition(player)
		local entry = if position then MapIndex.getAt(position) else nil
		if entry then
			essential[entry.Index] = true
		end
	end
	return essential
end

-- Das portas dadas, ou de todas, as que podem ficar trancadas juntas agora.
local function getLockableDoors(among: { Instance }?): { Instance }
	local links, doors = MapGenerationService.getLinks()
	local preference: { number } = {}
	for number, door in doors do
		if not among or table.find(among, door) then
			table.insert(preference, number)
		end
	end
	table.sort(preference)
	if not among then
		random:Shuffle(preference)
	end
	local chosen = {}
	for _, number in EventRules.chooseLockedDoors(links, preference, EventConfig.MaxLockedDoors, getEssential()) do
		table.insert(chosen, doors[number])
	end
	return chosen
end

local function getContext(lockableDoors: number): EventRules.Context
	local people, downed = getPeople()
	local kinds = {}
	for _, event in active do
		table.insert(kinds, event.Kind)
	end
	return {
		IsInProgress = state:GetAttribute(SessionAttributes.MissionPhase) == "InProgress",
		IsPowered = PowerService.isPowered(),
		IsContained = isContained,
		IsCrawlerLoose = ExperimentService.has("Crawler"),
		LockableDoors = lockableDoors,
		PlayersStanding = #people,
		PlayersDowned = downed,
		Active = kinds,
		Counts = counts,
		Last = last,
	}
end

-- O nome de um lugar para os avisos. Há muitos corredores: o deles diz de que sala estão perto.
local function describe(entry: MapIndex.Entry, links: { EventRules.Link }): string
	if entry.Category == "Corridor" then
		for _, index in EventRules.getRegion(links, entry.Index, math.huge, {}) do
			local near = MapIndex.get(index)
			if near and near.Category ~= "Corridor" then
				return string.format(Texts.Events.CorridorNear, near.Label)
			end
		end
	end
	return entry.Label
end

-- Um lugar perto de um jogador, sorteado. nil se não houver ninguém no mapa.
local function choosePlace(lockableDoors: { Instance }): EventTypes.Place?
	local people = getPeople()
	local here = if #people > 0 then MapIndex.getAt(people[random:NextInteger(1, #people)]) else nil
	if not here then
		return nil
	end
	local safe: { [number]: boolean } = {}
	for index, entry in MapIndex.getAll() do
		safe[index] = SAFE_MODULES[entry.Name] == true
	end
	local links = MapGenerationService.getLinks()
	local near = EventRules.getRegion(links, here.Index, NEAR_MODULES, safe)
	if #near == 0 then
		return nil
	end
	local center = near[random:NextInteger(1, #near)]
	local region = {}
	for _, index in EventRules.getRegion(links, center, EventConfig.BlackoutModules, safe) do
		table.insert(region, MapIndex.get(index) :: MapIndex.Entry)
	end
	local entry = MapIndex.get(center) :: MapIndex.Entry
	return {
		Center = entry,
		Label = describe(entry, links),
		Region = region,
		People = people,
		LockableDoors = lockableDoors,
		filterDoors = getLockableDoors,
		random = random,
	}
end

local function setPhase(event: Active, phase: string, seconds: number)
	event.Phase = phase
	event.PhaseEndsAt = os.clock() + seconds
	event.Entry:SetAttribute("EndsAt", workspace:GetServerTimeNow() + seconds)
	event.Entry:SetAttribute("Phase", phase)
end

local function finish(event: Active)
	local index = table.find(active, event)
	if not index then
		return
	end
	table.remove(active, index)
	events[event.Kind].stop(event.Plan)
	event.Entry:Destroy()
	if event.Kind == "Blackout" then
		ObjectiveService.setKindEnabled("Generator", false)
	end
	log.info(`{event.Kind} acabou`)
end

local function begin(kind: string, lockableDoors: { Instance }): boolean
	local place = choosePlace(lockableDoors)
	local plan = if place then events[kind].prepare(place) else nil
	if not plan then
		return false
	end
	plan.getPeople = getPeople
	local entry = Instance.new("Configuration")
	entry.Name = kind
	entry:SetAttribute("Place", plan.Place)
	-- De onde vem o som, para os que têm um lugar só.
	if #plan.Modules == 1 then
		entry:SetAttribute("Position", plan.Modules[1].Model:GetPivot().Position + Vector3.new(0, 4, 0))
	end
	local event: Active = { Kind = kind, Phase = "", PhaseEndsAt = 0, Plan = plan, Entry = entry }
	table.insert(active, event)
	counts[kind] = (counts[kind] or 0) + 1
	last = kind
	events[kind].warn(plan)
	setPhase(event, "Warning", EventConfig.Events[kind].WarningSeconds)
	entry.Parent = folder
	log.info(`{kind} em {plan.Place}`)
	return true
end

local function step()
	local now = os.clock()
	for _, event in table.clone(active) do
		local config = EventConfig.Events[event.Kind]
		if event.Phase == "Warning" and now >= event.PhaseEndsAt then
			events[event.Kind].start(event.Plan)
			setPhase(event, "Active", config.Seconds)
			if event.Kind == "Blackout" then
				-- O gerador volta a aceitar ser religado.
				ObjectiveService.setKindEnabled("Generator", true)
			end
		elseif event.Phase == "Active" then
			if now >= event.PhaseEndsAt then
				finish(event)
			elseif events[event.Kind].tick then
				(events[event.Kind].tick :: any)(event.Plan)
			end
		end
	end
	if not nextAt or now < nextAt or not isEnabled() then
		return
	end
	local doors = getLockableDoors()
	local kind = EventRules.pick(getContext(#doors), random:NextNumber())
	if kind and begin(kind, doors) then
		nextAt = now + pickBetween(EventConfig.Interval)
	else
		nextAt = now + EventConfig.RetrySeconds
	end
end

-- Encerra os que esta ação resolve. Retorna quantos foram.
local function resolve(kind: string): number
	local count = 0
	for _, event in table.clone(active) do
		if EventConfig.Events[event.Kind].EndedBy == kind then
			finish(event)
			count += 1
		end
	end
	return count
end

local function onEquipmentUsed(kind: string)
	if kind == "Containment" then
		isContained = true
		-- Também recolhe o que a própria missão soltou.
		if ExperimentService.has("Crawler") then
			ExperimentService.recall("Crawler")
			Network.broadcast("Notify", "CrawlerRecalled")
		end
		resolve(kind)
	elseif resolve(kind) > 0 then
		Network.broadcast("Notify", if kind == "Generator" then "BlackoutOver" else "SecurityReset")
	end
end

function EventService.getActive(): { [string]: string }
	local phases = {}
	for _, event in active do
		phases[event.Kind] = event.Phase
	end
	return phases
end

-- Começa um acontecimento agora, se as regras permitirem. Retorna o motivo da recusa, se houver.
-- isForced ignora só os sorteios e limites por missão, para testes no Studio.
function EventService.start(kind: string, isForced: boolean?): string?
	assert(EventConfig.Events[kind], `acontecimento desconhecido: {kind}`)
	local doors = getLockableDoors()
	local context = getContext(#doors)
	if isForced then
		context.Counts = {}
	end
	local refusal = EventRules.getRefusal(kind, context)
	if refusal then
		return refusal
	end
	return if begin(kind, doors) then nil else "NoPlace"
end

-- Pula para a fase seguinte dos que estão ativos: do aviso ao efeito, e do efeito ao fim. Para testes.
function EventService.skipPhase()
	for _, event in active do
		event.PhaseEndsAt = 0
	end
end

-- Encerra todos os que estão ativos.
function EventService.stopAll()
	for _, event in table.clone(active) do
		finish(event)
	end
end

-- Prepara uma missão nova. Chamar depois de o mapa estar pronto.
function EventService.reset()
	EventService.stopAll()
	table.clear(counts)
	last = nil
	isContained = false
	nextAt = os.clock() + pickBetween(EventConfig.FirstDelay)
end

-- A missão acabou: encerra tudo e não começa mais nada. Chamar antes de desmontar o mapa.
function EventService.clear()
	EventService.stopAll()
	nextAt = nil
end

function EventService.Init()
	for kind in EventConfig.Events do
		local module = ServerScriptService.Events:FindFirstChild(kind)
		assert(module and module:IsA("ModuleScript"), `acontecimento sem módulo: {kind}`)
		events[kind] = (require :: any)(module)
	end
	ObjectiveService.EquipmentUsed:connect(onEquipmentUsed)
	state:GetAttributeChangedSignal(SessionAttributes.MissionPhase):Connect(function()
		if state:GetAttribute(SessionAttributes.MissionPhase) == "Extracting" then
			for _, event in table.clone(active) do
				if EventConfig.Events[event.Kind].EndsOnExtraction then
					finish(event)
				end
			end
		end
	end)
end

function EventService.Start()
	while true do
		task.wait(TICK_SECONDS)
		step()
	end
end

return EventService
