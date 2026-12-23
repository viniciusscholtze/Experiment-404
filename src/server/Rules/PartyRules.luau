--!strict
--[[
	Grupos da base. Só o estado e as regras; quem fala com os jogadores é o PartyService.
	O líder é sempre o primeiro membro: se ele sai, o próximo assume.

	As funções retornam nil quando dão certo, ou o motivo da recusa, que é também uma chave de
	Texts.Notifications.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Configurations.GameConfig)
local GenerationConfig = require(ReplicatedStorage.Configurations.GenerationConfig)
local MissionConfig = require(ReplicatedStorage.Configurations.MissionConfig)

local PartyRules = {}

export type Party = {
	Id: number,
	Members: { number },
	Ready: { [number]: boolean },
	MissionId: string,
	Size: string,
	IsStarting: boolean,
}

export type State = {
	NextId: number,
	Parties: { [number]: Party },
}

function PartyRules.new(): State
	return { NextId = 1, Parties = {} }
end

function PartyRules.getPartyOf(state: State, userId: number): Party?
	for _, party in state.Parties do
		if table.find(party.Members, userId) then
			return party
		end
	end
	return nil
end

function PartyRules.isLeader(party: Party, userId: number): boolean
	return party.Members[1] == userId
end

function PartyRules.create(state: State, userId: number): string?
	if PartyRules.getPartyOf(state, userId) then
		return "AlreadyInParty"
	end
	local id = state.NextId
	state.NextId += 1
	state.Parties[id] = {
		Id = id,
		Members = { userId },
		Ready = {},
		MissionId = MissionConfig.Order[1],
		Size = GenerationConfig.DefaultSize,
		IsStarting = false,
	}
	return nil
end

function PartyRules.join(state: State, userId: number, partyId: number): string?
	if PartyRules.getPartyOf(state, userId) then
		return "AlreadyInParty"
	end
	local party = state.Parties[partyId]
	if not party then
		return "PartyGone"
	elseif party.IsStarting then
		return "PartyStarting"
	elseif #party.Members >= GameConfig.MaxPlayersPerMission then
		return "PartyFull"
	end
	table.insert(party.Members, userId)
	return nil
end

-- Sair sempre funciona, mesmo durante a partida do grupo: o jogador pode ter se desconectado.
function PartyRules.leave(state: State, userId: number)
	local party = PartyRules.getPartyOf(state, userId)
	if party then
		table.remove(party.Members, table.find(party.Members, userId) :: number)
		party.Ready[userId] = nil
		if #party.Members == 0 then
			state.Parties[party.Id] = nil
		end
	end
end

function PartyRules.setReady(state: State, userId: number, isReady: boolean): string?
	local party = PartyRules.getPartyOf(state, userId)
	if not party then
		return "NoParty"
	elseif party.IsStarting then
		return "PartyStarting"
	end
	party.Ready[userId] = if isReady then true else nil
	return nil
end

-- Mudar a missão desfaz a confirmação de todos: ninguém é levado para algo que não aceitou.
function PartyRules.select(state: State, userId: number, missionId: string, size: string): string?
	local party = PartyRules.getPartyOf(state, userId)
	if not party then
		return "NoParty"
	elseif not PartyRules.isLeader(party, userId) then
		return "NotLeader"
	elseif party.IsStarting then
		return "PartyStarting"
	end
	if party.MissionId ~= missionId or party.Size ~= size then
		party.MissionId, party.Size = missionId, size
		table.clear(party.Ready)
	end
	return nil
end

-- O líder confirma ao iniciar; os outros precisam estar prontos.
function PartyRules.start(state: State, userId: number): string?
	local party = PartyRules.getPartyOf(state, userId)
	if not party then
		return "NoParty"
	elseif not PartyRules.isLeader(party, userId) then
		return "NotLeader"
	elseif party.IsStarting then
		return "PartyStarting"
	end
	for index, member in party.Members do
		if index > 1 and not party.Ready[member] then
			return "NotEveryoneReady"
		end
	end
	party.IsStarting = true
	return nil
end

-- A partida não começou: o grupo continua junto e precisa confirmar de novo.
function PartyRules.cancelStart(state: State, partyId: number)
	local party = state.Parties[partyId]
	if party then
		party.IsStarting = false
		table.clear(party.Ready)
	end
end

return PartyRules
