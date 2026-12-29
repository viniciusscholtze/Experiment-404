--!strict
--[[
	Conduz uma partida: prepara o mapa e os objetivos, solta os jogadores, mostra os resultados e
	devolve todos à base.

	No jogo publicado, a missão roda em um servidor reservado e termina com o teletransporte. No
	Studio, que não teletransporta, roda neste mesmo servidor: a base sai do mundo durante a partida
	e volta no fim.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local AbilityService = require(ServerScriptService.Services.AbilityService)
local CharacterService = require(ServerScriptService.Services.CharacterService)
local EconomyService = require(ServerScriptService.Services.EconomyService)
local EventService = require(ServerScriptService.Services.EventService)
local ExperimentService = require(ServerScriptService.Services.ExperimentService)
local ExtractionService = require(ServerScriptService.Services.ExtractionService)
local GenerationConfig = require(ReplicatedStorage.Configurations.GenerationConfig)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local LifeService = require(ServerScriptService.Services.LifeService)
local LoadoutService = require(ServerScriptService.Services.LoadoutService)
local Log = require(ReplicatedStorage.Modules.Log)
local MapGenerationService = require(ServerScriptService.Services.MapGenerationService)
local MissionConfig = require(ReplicatedStorage.Configurations.MissionConfig)
local MissionTeleport = require(ServerScriptService.Services.MissionTeleport)
local Network = require(ServerScriptService.Core.Network)
local NoiseService = require(ServerScriptService.Services.NoiseService)
local ObjectiveService = require(ServerScriptService.Services.ObjectiveService)
local PowerService = require(ServerScriptService.Services.PowerService)
local ProfileService = require(ServerScriptService.Services.ProfileService)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local SessionService = require(ServerScriptService.Services.SessionService)
local Signal = require(ReplicatedStorage.Modules.Signal)
local SpawnService = require(ServerScriptService.Services.SpawnService)

local MAX_SEED = 999999
local FIXED_SIZE = "Fixed"

local MissionService = {
	-- A partida local acabou e a base está de volta (só no Studio).
	ReturnedToBase = Signal.new(),
}

local log = Log.new("MissionService")
local state = ReplicatedStorage.SessionState
local isRunning = false
local startedAt = 0
local currentMission = ""
local currentSize = GenerationConfig.DefaultSize
local currentTeamSize: number? = nil
-- Quem já recebeu o equipamento inicial nesta partida, por UserId: sair e voltar não dá outro.
local supplied: { [number]: boolean } = {}
-- A base, enquanto uma partida local a tira do mundo.
local parkedLobby: Instance? = nil

function MissionService.createSeed(): number
	return Random.new():NextInteger(1, MAX_SEED)
end

local function parkLobby()
	local lobby = workspace:FindFirstChild("Lobby")
	if lobby then
		-- Fora do jogo, e não em outra pasta: assim as tags avisam quando a base sai e volta.
		lobby.Parent = nil :: any
		parkedLobby = lobby
	end
end

local function run(data: MissionTeleport.MissionData)
	isRunning = true
	currentMission = data.MissionId
	currentSize = data.Size
	currentTeamSize = data.TeamSize
	supplied = {}
	SpawnService.close()
	ExtractionService.reset()
	LifeService.reset()
	AbilityService.reset()
	LoadoutService.reset()
	state:SetAttribute(SessionAttributes.MissionId, data.MissionId)
	state:SetAttribute(SessionAttributes.PhaseEndsAt, nil)
	state:SetAttribute(SessionAttributes.MissionPhase, "Preparing")
	SessionService.setRole("Mission")
	parkLobby()

	local report = MapGenerationService.prepare(
		data.Seed,
		data.Size,
		ObjectiveService.getNeeds(data.MissionId, data.Seed)
	)
	ObjectiveService.setup(data.MissionId, data.Seed, report.Content)
	PowerService.setPowered(false)
	startedAt = os.clock()
	state:SetAttribute(SessionAttributes.MissionPhase, "InProgress")
	SpawnService.open()
	ExperimentService.spawnForMission(report.Size, MissionConfig.Missions[data.MissionId].Experiments)
	EventService.reset()
	EconomyService.begin()
	log.info(`missão {data.MissionId} iniciada`)
end

-- Como cada um terminou: uma chave de Texts.Mission.Outcomes.
local function getOutcomes(extracted: { Player }): { [Player]: string }
	local outcomes: { [Player]: string } = {}
	for _, player in Players:GetPlayers() do
		outcomes[player] = if table.find(extracted, player)
			then "Extracted"
			elseif LifeService.getState(player) == "Eliminated" then "Eliminated"
			else "LeftBehind"
	end
	return outcomes
end

-- O que o grupo fez, para a tela final.
local function getResults(extracted: { Player }, outcomes: { [Player]: string }): any
	local members, objectives = {}, {}
	for player, outcome in outcomes do
		table.insert(members, {
			Name = player.DisplayName,
			Outcome = outcome,
			Revives = LifeService.getRevives(player),
		})
	end
	for _, objective in ObjectiveService.getStates() do
		table.insert(objectives, table.clone(objective))
	end
	return {
		MissionId = currentMission,
		Seconds = math.floor(os.clock() - startedAt),
		IsSuccess = #extracted > 0,
		Members = members,
		Objectives = objectives,
	}
end

local function returnLocally()
	SpawnService.close()
	EconomyService.clear()
	EventService.clear()
	ExperimentService.clear()
	NoiseService.clear()
	PowerService.clear()
	ObjectiveService.clear()
	MapGenerationService.clear()
	ExtractionService.reset()
	LifeService.reset()
	local lobby = parkedLobby
	if not lobby then
		-- A cópia do laboratório não tem base: começa outra partida.
		run({ MissionId = currentMission, TeamSize = currentTeamSize, Size = currentSize, Seed = MissionService.createSeed() })
		return
	end
	parkedLobby = nil
	for _, name in { "MissionId", "MissionPhase", "PhaseEndsAt", "MapSeed", "MapSize", "IsPowered" } do
		state:SetAttribute((SessionAttributes :: any)[name], nil)
	end
	lobby.Parent = workspace
	SessionService.setRole("Lobby")
	isRunning = false
	SpawnService.open()
	MissionService.ReturnedToBase:fire()
end

-- Com ninguém retirado, a missão fracassou.
local function finish(extracted: { Player })
	-- A retirada pode partir no mesmo instante em que o último jogador cai.
	if not isRunning or state:GetAttribute(SessionAttributes.MissionPhase) == "Results" then
		return
	end
	local outcomes = getOutcomes(extracted)
	local results = getResults(extracted, outcomes)
	-- Antes de esquecer a partida, que guarda quem socorreu quem.
	local payments = EconomyService.settle({
		Size = currentSize,
		Seconds = os.clock() - startedAt,
		IsSuccess = results.IsSuccess,
		Outcomes = outcomes,
	})
	if #extracted == 0 then
		-- Interrompe uma retirada a caminho.
		ExtractionService.reset()
	end
	state:SetAttribute(SessionAttributes.PhaseEndsAt, workspace:GetServerTimeNow() + MissionConfig.ResultsSeconds)
	state:SetAttribute(SessionAttributes.MissionPhase, "Results")
	SpawnService.close()
	LifeService.reset()
	EventService.clear()
	ExperimentService.clear()
	for _, player in Players:GetPlayers() do
		Network.send(player, "MissionResults", results, payments[player])
	end
	task.wait(MissionConfig.ResultsSeconds)
	if RunService:IsStudio() then
		returnLocally()
	elseif not MissionTeleport.sendToBase(Players:GetPlayers()) then
		Network.broadcast("Notify", "ReturnFailed")
	end
end

-- Só no Studio: encerra a partida local na hora e devolve todos à base, como ferramenta de teste.
function MissionService.abortLocally()
	assert(RunService:IsStudio(), "partida local fora do Studio")
	if isRunning then
		returnLocally()
	end
end

-- Só no Studio. Retorna o motivo da recusa, se houver.
function MissionService.runLocally(data: MissionTeleport.MissionData): string?
	assert(RunService:IsStudio(), "partida local fora do Studio")
	if isRunning then
		return "ServerBusy"
	end
	isRunning = true
	task.spawn(run, data)
	return nil
end

-- A missão deste servidor: a que o grupo escolheu ou, no Studio, a dos atributos.
local function getOwnMission(): MissionTeleport.MissionData
	local default: MissionTeleport.MissionData = { MissionId = MissionConfig.Order[1], Size = GenerationConfig.DefaultSize, Seed = MissionService.createSeed() }
	if not RunService:IsStudio() then
		return MissionTeleport.loadMission() or default
	end
	local seed = ServerScriptService:GetAttribute("StudioMapSeed") :: number?
	local size = ServerScriptService:GetAttribute("StudioMapSize") :: string?
	local missionId = ServerScriptService:GetAttribute("StudioMission") :: string?
	return {
		MissionId = if missionId and MissionConfig.Missions[missionId] then missionId else default.MissionId,
		Size = if size == FIXED_SIZE or (size and GenerationConfig.Sizes[size]) then size :: string else default.Size,
		Seed = if seed and seed ~= 0 then seed else default.Seed,
	}
end

local function canSupply(player: Player): boolean
	return state:GetAttribute(SessionAttributes.MissionPhase) ~= nil
		and not supplied[player.UserId]
		and CharacterService.getPosition(player) ~= nil
end

local function supply(player: Player)
	if not canSupply(player) then
		return
	end
	-- No jogo publicado, o progresso pode chegar da base depois do personagem.
	local profile = ProfileService.waitFor(player)
	-- Durante a espera, muita coisa pode ter mudado.
	if not profile or not canSupply(player) then
		return
	end
	supplied[player.UserId] = true
	if (currentTeamSize or #Players:GetPlayers()) == 1 then
		for _, itemId in MissionConfig.SoloItems do
			InventoryService.give(player, itemId)
		end
	end
	-- Depois do kit de quem está só: ele não pode ficar sem espaço.
	LoadoutService.give(player)
end

function MissionService.Init()
	CharacterService.CharacterReady:connect(supply)
	ExtractionService.Departed:connect(finish)
	LifeService.TeamLost:connect(function()
		finish({})
	end)
end

function MissionService.Start()
	if SessionService.getRole() == "Mission" then
		run(getOwnMission())
	else
		SpawnService.open()
	end
end

return MissionService
