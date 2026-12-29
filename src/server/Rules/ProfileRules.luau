--!strict
--[[
	O progresso de um agente: criar, conferir, alterar e decidir qual servidor pode gravá-lo.

	O que fica guardado é { Lock, Data }. Lock diz qual servidor está com o progresso: enquanto ele vale,
	nenhum outro grava por cima. O nível não é guardado, porque sai do XP.

	As funções que podem recusar retornam o motivo, que é também uma chave de Texts.Notifications.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ClassConfig = require(ReplicatedStorage.Configurations.ClassConfig)
local DocumentConfig = require(ReplicatedStorage.Configurations.DocumentConfig)
local EconomyConfig = require(ReplicatedStorage.Configurations.EconomyConfig)
local ExperimentConfig = require(ReplicatedStorage.Configurations.ExperimentConfig)
local ProfileConfig = require(ReplicatedStorage.Configurations.ProfileConfig)
local Progression = require(ReplicatedStorage.Modules.Progression)
local Settings = require(ReplicatedStorage.Modules.Settings)
local ShopConfig = require(ReplicatedStorage.Configurations.ShopConfig)
local ShopRules = require(ServerScriptService.Rules.ShopRules)

local ProfileRules = {}

export type Statistics = {
	MissionsPlayed: number,
	MissionsCompleted: number,
	SuccessfulExtractions: number,
	PlayersRevived: number,
	ExperimentsEncountered: number,
}

export type Profile = {
	Version: number,
	XP: number,
	Credits: number,
	ResearchData: number,
	-- Nível de cada classe desbloqueada.
	Classes: { [string]: number },
	SelectedClass: string?,
	-- Os quatro da loja (ver ShopRules).
	UnlockedEquipment: { string },
	Inventory: { [string]: number },
	Loadout: { string },
	Suit: string,
	DiscoveredExperiments: { string },
	-- Documentos já lidos em alguma missão.
	DiscoveredDocuments: { string },
	Statistics: Statistics,
	-- Opções diferentes do padrão.
	Settings: Settings.Values,
	-- Missões já pagas, da mais antiga para a mais nova.
	Claims: { string },
}

export type Lock = { Server: string, At: number }
export type Stored = { Lock: Lock?, Data: Profile? }

-- Occupied: outro servidor está com ele. Newer: gravado por uma versão mais nova do jogo.
export type ClaimStatus = "Claimed" | "Occupied" | "Newer"

-- Nada no jogo chega perto disto; um número maior é um dado estragado.
local MAX_AMOUNT = 1e9

function ProfileRules.create(): Profile
	return {
		Version = ProfileConfig.Version,
		XP = 0,
		Credits = EconomyConfig.InitialCredits,
		ResearchData = 0,
		Classes = {},
		SelectedClass = nil,
		UnlockedEquipment = {},
		Inventory = {},
		Loadout = table.clone(ShopConfig.InitialLoadout),
		Suit = ShopConfig.InitialSuit,
		DiscoveredExperiments = {},
		DiscoveredDocuments = {},
		Statistics = {
			MissionsPlayed = 0,
			MissionsCompleted = 0,
			SuccessfulExtractions = 0,
			PlayersRevived = 0,
			ExperimentsEncountered = 0,
		},
		Settings = {},
		Claims = {},
	}
end

local function toAmount(value: any, default: number): number
	-- Escrito assim para que NaN também fique de fora.
	if type(value) ~= "number" or not (value >= 0 and value <= MAX_AMOUNT) then
		return default
	end
	return math.floor(value)
end

local function toList(value: any, isValid: (string) -> boolean): { string }
	local list: { string } = {}
	if type(value) == "table" then
		for _, entry in value :: { any } do
			if type(entry) == "string" and isValid(entry) and not table.find(list, entry) then
				table.insert(list, entry)
			end
		end
	end
	return list
end

-- Um progresso válido a partir do que foi lido. O que falta ou está estragado volta ao inicial, sem perder
-- o resto.
function ProfileRules.sanitize(raw: any): Profile
	local profile = ProfileRules.create()
	if type(raw) ~= "table" then
		return profile
	end
	profile.XP = toAmount(raw.XP, 0)
	profile.Credits = toAmount(raw.Credits, EconomyConfig.InitialCredits)
	profile.ResearchData = toAmount(raw.ResearchData, 0)
	if type(raw.Classes) == "table" then
		for classId in ClassConfig.Classes do
			local level = math.min(toAmount(raw.Classes[classId], 0), #ClassConfig.Levels)
			profile.Classes[classId] = if level > 0 then level else nil
		end
	end
	if type(raw.SelectedClass) == "string" and profile.Classes[raw.SelectedClass] then
		profile.SelectedClass = raw.SelectedClass
	end
	ShopRules.sanitize(profile, raw)
	profile.Settings = Settings.sanitize(raw.Settings)
	profile.DiscoveredDocuments = toList(raw.DiscoveredDocuments, function(id)
		return DocumentConfig[id] ~= nil
	end)
	profile.DiscoveredExperiments = toList(raw.DiscoveredExperiments, function(id)
		return ExperimentConfig.Experiments[id] ~= nil
	end)
	if type(raw.Statistics) == "table" then
		for name in profile.Statistics :: any do
			(profile.Statistics :: any)[name] = toAmount(raw.Statistics[name], 0)
		end
	end
	profile.Claims = toList(raw.Claims, function()
		return true
	end)
	return profile
end

--[[
	Um servidor quer assumir o progresso. Retorna o que gravar, ou nil para não gravar nada, e o resultado.
	isForced ignora o cadeado de outro servidor, que não o soltou a tempo.
]]
function ProfileRules.claim(raw: any, server: string, now: number, isForced: boolean): (Stored?, ClaimStatus)
	local stored: any = if type(raw) == "table" then raw else {}
	local lock = if type(stored.Lock) == "table" then stored.Lock else nil
	if type(stored.Data) == "table" and toAmount(stored.Data.Version, 1) > ProfileConfig.Version then
		return nil, "Newer"
	elseif
		lock
		and lock.Server ~= server
		and now - toAmount(lock.At, 0) < ProfileConfig.LockSeconds
		and not isForced
	then
		return nil, "Occupied"
	end
	return { Lock = { Server = server, At = now }, Data = ProfileRules.sanitize(stored.Data) }, "Claimed"
end

-- Grava o progresso, se este servidor ainda estiver com ele; nil se outro o assumiu. isReleasing o solta.
function ProfileRules.commit(raw: any, profile: Profile, server: string, now: number, isReleasing: boolean): Stored?
	local lock = if type(raw) == "table" and type(raw.Lock) == "table" then raw.Lock else nil
	if not lock or lock.Server ~= server then
		return nil
	end
	return { Lock = if isReleasing then nil else { Server = server, At = now }, Data = profile }
end

-- O que custa o próximo nível de uma classe, ou nil se ela já está no último.
function ProfileRules.getNextLevel(profile: Profile, classId: string): ClassConfig.Level?
	return ClassConfig.Levels[(profile.Classes[classId] or 0) + 1]
end

-- Desbloqueia a classe ou sobe o nível dela. A primeira já fica escolhida.
function ProfileRules.upgradeClass(profile: Profile, classId: string): string?
	local cost = ProfileRules.getNextLevel(profile, classId)
	if not cost then
		return "ClassMaxed"
	elseif Progression.getLevel(profile.XP) < cost.AgentLevel then
		return "AgentLevelTooLow"
	elseif profile.Credits < cost.Credits then
		return "NotEnoughCredits"
	elseif profile.ResearchData < cost.ResearchData then
		return "NotEnoughData"
	end
	profile.Credits -= cost.Credits
	profile.ResearchData -= cost.ResearchData
	profile.Classes[classId] = (profile.Classes[classId] or 0) + 1
	if not profile.SelectedClass then
		profile.SelectedClass = classId
	end
	return nil
end

function ProfileRules.selectClass(profile: Profile, classId: string): string?
	if not profile.Classes[classId] then
		return "ClassLocked"
	end
	profile.SelectedClass = classId
	return nil
end

export type Gains = {
	Credits: number,
	XP: number,
	ResearchData: number,
	-- Criaturas e documentos novos.
	Discoveries: { string },
	Documents: { string }?,
	Statistics: { [string]: number },
}

local function addNew(list: { string }, ids: { string })
	for _, id in ids do
		if not table.find(list, id) then
			table.insert(list, id)
		end
	end
end

-- Paga uma missão. Retorna false se ela já tinha sido paga.
function ProfileRules.claimReward(profile: Profile, claimId: string, gains: Gains): boolean
	if table.find(profile.Claims, claimId) then
		return false
	end
	table.insert(profile.Claims, claimId)
	while #profile.Claims > ProfileConfig.RememberedClaims do
		table.remove(profile.Claims, 1)
	end
	profile.Credits = math.min(profile.Credits + gains.Credits, MAX_AMOUNT)
	profile.XP = math.min(profile.XP + gains.XP, MAX_AMOUNT)
	profile.ResearchData = math.min(profile.ResearchData + gains.ResearchData, MAX_AMOUNT)
	addNew(profile.DiscoveredExperiments, gains.Discoveries)
	addNew(profile.DiscoveredDocuments, gains.Documents or {})
	for name, amount in gains.Statistics do
		(profile.Statistics :: any)[name] += amount
	end
	return true
end

return ProfileRules
