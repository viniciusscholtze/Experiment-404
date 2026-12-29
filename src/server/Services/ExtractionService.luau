--!strict
--[[
	Retirada da equipe. Chamada no painel, com os objetivos principais completos: toca o alarme,
	espera a chegada e embarca quem estiver na sala de extração. Se ninguém embarcar, pode ser
	chamada de novo.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CharacterService = require(ServerScriptService.Services.CharacterService)
local MissionConfig = require(ReplicatedStorage.Configurations.MissionConfig)
local Network = require(ServerScriptService.Core.Network)
local NoiseConfig = require(ReplicatedStorage.Configurations.NoiseConfig)
local NoiseService = require(ServerScriptService.Services.NoiseService)
local ObjectiveService = require(ServerScriptService.Services.ObjectiveService)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Signal = require(ReplicatedStorage.Modules.Signal)
local SpawnService = require(ServerScriptService.Services.SpawnService)
local Texts = require(ReplicatedStorage.Configurations.Texts)

local CHECK_SECONDS = 0.25
-- Do centro da sala até as paredes.
local ROOM_REACH = 11.5

local ExtractionService = {
	-- Ao menos um jogador embarcou e a retirada partiu. (extracted: { Player })
	Departed = Signal.new(),
	-- Um jogador vai embarcar; ainda tem o personagem e o inventário. (player: Player)
	Boarding = Signal.new(),
}

local state = ReplicatedStorage.SessionState
-- Muda a cada partida; uma contagem antiga percebe que não vale mais.
local session = 0

local function setPhase(phase: string, seconds: number?)
	state:SetAttribute(
		SessionAttributes.PhaseEndsAt,
		if seconds then workspace:GetServerTimeNow() + seconds else nil
	)
	state:SetAttribute(SessionAttributes.MissionPhase, phase)
end

local function isInside(player: Player, room: Model): boolean
	local position = CharacterService.getPosition(player)
	if not position then
		return false
	end
	local offset = position - room:GetPivot().Position
	return math.abs(offset.X) < ROOM_REACH and math.abs(offset.Z) < ROOM_REACH
end

local function board(room: Model, extracted: { Player })
	for _, player in Players:GetPlayers() do
		if not player:GetAttribute(SessionAttributes.IsExtracted) and isInside(player, room) then
			player:SetAttribute(SessionAttributes.IsExtracted, true)
			table.insert(extracted, player)
			ExtractionService.Boarding:fire(player)
			SpawnService.remove(player)
		end
	end
end

-- Eliminados não são esperados.
local function isEveryoneAboard(): boolean
	for _, player in Players:GetPlayers() do
		if
			not player:GetAttribute(SessionAttributes.IsExtracted)
			and player:GetAttribute(SessionAttributes.LifeState) ~= "Eliminated"
		then
			return false
		end
	end
	return true
end

local function run(room: Model)
	local current = session
	setPhase("Extracting", MissionConfig.ExtractionSeconds)
	Network.broadcast("Notify", "ExtractionCalled")
	-- O alarme chama todas as criaturas do mapa para a sala de extração.
	local arrival = os.clock() + MissionConfig.ExtractionSeconds
	while os.clock() < arrival do
		NoiseService.emit(room:GetPivot().Position, "Alarm")
		task.wait(math.min(NoiseConfig.AlarmRepeatSeconds, arrival - os.clock()))
		if session ~= current then
			return
		end
	end

	setPhase("Boarding", MissionConfig.BoardingSeconds)
	local extracted: { Player } = {}
	local deadline = os.clock() + MissionConfig.BoardingSeconds
	repeat
		board(room, extracted)
		if #extracted > 0 and isEveryoneAboard() then
			break
		end
		task.wait(CHECK_SECONDS)
		if session ~= current then
			return
		end
	until os.clock() > deadline
	-- A partida pode ter sido encerrada durante a última espera.
	if session ~= current then
		return
	end

	if #extracted == 0 then
		setPhase("InProgress")
		Network.broadcast("Notify", "ExtractionMissed")
	else
		ExtractionService.Departed:fire(extracted)
	end
end

-- Encerra qualquer contagem em andamento e prepara os jogadores para uma nova partida.
function ExtractionService.reset()
	session += 1
	for _, player in Players:GetPlayers() do
		player:SetAttribute(SessionAttributes.IsExtracted, nil)
	end
end

function ExtractionService.Init()
	ObjectiveService.registerKind("ExtractionPanel", {
		actionText = Texts.Actions.CallExtraction,
		interact = function(player, target)
			if state:GetAttribute(SessionAttributes.MissionPhase) ~= "InProgress" then
				return
			elseif not ObjectiveService.arePrimaryDone() then
				Network.send(player, "Notify", "ObjectivesPending")
				return
			end
			-- O painel fica em Contents, dentro do módulo da extração.
			local contents = target.Parent :: Instance
			task.spawn(run, contents.Parent :: Model)
		end,
	})
end

return ExtractionService
