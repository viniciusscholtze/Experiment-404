--!strict
--[[
	Recompensas: anota o que cada agente faz na missão e, no fim, paga o que RewardRules calcula. O registro é
	por UserId, e não por Player: sair e voltar não perde nem repete nada.
]]
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AbilityService = require(ServerScriptService.Services.AbilityService)
local CharacterService = require(ServerScriptService.Services.CharacterService)
local ClassStats = require(ReplicatedStorage.Modules.ClassStats)
local EconomyConfig = require(ReplicatedStorage.Configurations.EconomyConfig)
local ExperimentConfig = require(ReplicatedStorage.Configurations.ExperimentConfig)
local ExperimentService = require(ServerScriptService.Services.ExperimentService)
local LifeService = require(ServerScriptService.Services.LifeService)
local Network = require(ServerScriptService.Core.Network)
local ObjectiveService = require(ServerScriptService.Services.ObjectiveService)
local Perception = require(ServerScriptService.Rules.Perception)
local ProfileRules = require(ServerScriptService.Rules.ProfileRules)
local ProfileService = require(ServerScriptService.Services.ProfileService)
local Progression = require(ReplicatedStorage.Modules.Progression)
local RewardRules = require(ServerScriptService.Rules.RewardRules)
local Sight = require(ReplicatedStorage.Modules.Sight)

local TICK_SECONDS = 0.5
-- O que cabe na tela de quem olha, em graus.
local VIEW_ANGLE = 80

-- Seen: as criaturas que ele viu nesta missão, novas ou não. Read: os documentos que leu.
type Record = { Deeds: RewardRules.Deeds, Seen: { [string]: boolean }, Read: { string } }

-- O que um jogador recebeu, para a tela de resultados.
export type Payment = { Reward: RewardRules.Reward, XPBefore: number, XPAfter: number }

local EconomyService = {}

local records: { [number]: Record } = {}
-- A missão em andamento; nil quando não há o que anotar.
local claimId: string? = nil

local function getRecord(player: Player): Record
	local record = records[player.UserId]
	if not record then
		record = { Deeds = RewardRules.newDeeds(), Seen = {}, Read = {} }
		records[player.UserId] = record
	end
	return record
end

local function note(player: Player, name: string, count: number)
	if claimId then
		(getRecord(player).Deeds :: any)[name] += count
	end
end

local function canSee(player: Player, target: Vector3, model: Instance): boolean
	local eye, root = CharacterService.getEyePosition(player), CharacterService.getCFrame(player)
	if not eye or not root then
		return false
	end
	local offset, look = target - eye, root.LookVector
	return offset.Magnitude <= EconomyConfig.DiscoveryRange
		and Perception.isInFieldOfView(look.X, look.Z, offset.X, offset.Z, VIEW_ANGLE)
		and Sight.isClear(eye, target, model)
end

-- Ver uma criatura a registra.
local function watch(player: Player)
	if CharacterService.isDowned(player) then
		return
	end
	local record = getRecord(player)
	for _, agent in ExperimentService.getAgents() do
		for kind, profile in ExperimentConfig.Experiments do
			if
				agent.Profile == profile
				and not record.Seen[kind]
				and not agent:isHidden()
				and canSee(player, agent:getPosition(), agent.Model)
			then
				record.Seen[kind] = true
				local own = ProfileService.get(player)
				if own and not table.find(own.DiscoveredExperiments, kind) then
					table.insert(record.Deeds.Discoveries, kind)
					Network.send(player, "Notify", "CreatureDiscovered", `{profile.Code}, {profile.Name}`)
				end
			end
		end
	end
end

-- Uma missão começou. O servidor reservado identifica a missão no jogo publicado: mesmo que ele reinicie,
-- ninguém a recebe duas vezes.
function EconomyService.begin()
	records = {}
	claimId = if game.PrivateServerId ~= "" then game.PrivateServerId else HttpService:GenerateGUID(false)
end

function EconomyService.clear()
	claimId = nil
end

export type Ending = {
	Size: string,
	Seconds: number,
	IsSuccess: boolean,
	-- Como cada um terminou: Extracted, Eliminated ou LeftBehind.
	Outcomes: { [Player]: string },
}

-- Paga a missão a quem está no servidor. Retorna o que cada um recebeu.
function EconomyService.settle(ending: Ending): { [Player]: Payment }
	local currentClaim = claimId
	claimId = nil
	local payments: { [Player]: Payment } = {}
	if not currentClaim then
		return payments
	end
	local secondaryDone, extracted, total = 0, 0, 0
	for _, state in ObjectiveService.getStates() do
		if not state.IsPrimary and state.Progress >= state.Goal then
			secondaryDone += 1
		end
	end
	for _, outcome in ending.Outcomes do
		total += 1
		extracted += if outcome == "Extracted" then 1 else 0
	end
	local mission: RewardRules.Mission = {
		Size = ending.Size,
		Seconds = ending.Seconds,
		IsPrimaryDone = ObjectiveService.arePrimaryDone(),
		SecondaryDone = secondaryDone,
		ExtractedRatio = if total > 0 then extracted / total else 0,
	}
	for player, outcome in ending.Outcomes do
		local record = getRecord(player)
		local deeds = record.Deeds
		deeds.Revives = LifeService.getRevives(player)
		local seen = 0
		for _ in record.Seen do
			seen += 1
		end
		local reward = RewardRules.compute(deeds, outcome, mission, ClassStats.get(player, "ResearchGain"))
		ProfileService.change(player, function(profile)
			local before = profile.XP
			local isPaid = ProfileRules.claimReward(profile, currentClaim, {
				Credits = reward.Credits,
				XP = reward.XP,
				ResearchData = reward.ResearchData,
				Discoveries = deeds.Discoveries,
				Documents = record.Read,
				Statistics = {
					MissionsPlayed = 1,
					MissionsCompleted = if ending.IsSuccess then 1 else 0,
					SuccessfulExtractions = if outcome == "Extracted" then 1 else 0,
					PlayersRevived = deeds.Revives,
					ExperimentsEncountered = seen,
				},
			})
			if isPaid then
				payments[player] = { Reward = reward, XPBefore = before, XPAfter = profile.XP }
			end
			return nil
		end)
		-- Antes da viagem de volta: a base já encontra o progresso novo.
		task.spawn(ProfileService.save, player)
	end
	return payments
end

-- Soma direto ao progresso, sem missão. Só para os comandos de teste do Studio.
function EconomyService.grant(player: Player, credits: number, xp: number, researchData: number): string?
	assert(game:GetService("RunService"):IsStudio(), "concessão direta fora do Studio")
	return ProfileService.change(player, function(profile)
		profile.Credits += credits
		profile.XP = math.min(profile.XP + xp, Progression.getRequired(Progression.MaxLevel))
		profile.ResearchData += researchData
		return nil
	end)
end

function EconomyService.Init()
	ObjectiveService.Contributed:connect(function(player: Player, what: string)
		note(player, if what == "Sample" then "Samples" else "Documents", 1)
	end)
	-- Ler vale para o arquivo de quem leu, mesmo que um colega já tenha contado o documento.
	ObjectiveService.DocumentRead:connect(function(player: Player, id: string)
		local read = getRecord(player).Read
		if claimId and not table.find(read, id) then
			table.insert(read, id)
		end
	end)
	AbilityService.Helped:connect(function(player: Player, count: number)
		note(player, "Helps", count)
	end)
end

function EconomyService.Start()
	while true do
		local seconds = task.wait(TICK_SECONDS)
		if claimId then
			for _, player in Players:GetPlayers() do
				note(player, "Seconds", seconds)
				watch(player)
			end
		end
	end
end

return EconomyService
