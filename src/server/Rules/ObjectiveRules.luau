--!strict
-- Objetivos de uma partida: quais são e quanto falta em cada um.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MissionConfig = require(ReplicatedStorage.Configurations.MissionConfig)
local SeededRandom = require(ReplicatedStorage.Modules.SeededRandom)

local ObjectiveRules = {}

export type State = {
	Id: string,
	IsPrimary: boolean,
	Goal: number,
	Progress: number,
}

-- A mesma missão e a mesma semente dão sempre os mesmos objetivos.
function ObjectiveRules.create(missionId: string, seed: number): { State }
	local mission = MissionConfig.Missions[missionId]
	assert(mission, `missão desconhecida: {missionId}`)
	local states: { State } = {}
	local function add(id: string, isPrimary: boolean)
		table.insert(states, {
			Id = id,
			IsPrimary = isPrimary,
			Goal = MissionConfig.Objectives[id].Goal,
			Progress = 0,
		})
	end
	for _, id in mission.Primary do
		add(id, true)
	end
	local pool: { string } = {}
	for _, id in MissionConfig.SecondaryPool do
		if not table.find(mission.Primary, id) then
			table.insert(pool, id)
		end
	end
	SeededRandom.new(seed + 2):shuffle(pool)
	for index = 1, math.min(MissionConfig.SecondaryCount, #pool) do
		add(pool[index], false)
	end
	return states
end

function ObjectiveRules.find(states: { State }, id: string): State?
	for _, state in states do
		if state.Id == id then
			return state
		end
	end
	return nil
end

-- Retorna se o progresso mudou: objetivos ausentes ou já completos não mudam.
function ObjectiveRules.advance(states: { State }, id: string): boolean
	local state = ObjectiveRules.find(states, id)
	if not state or state.Progress >= state.Goal then
		return false
	end
	state.Progress += 1
	return true
end

function ObjectiveRules.isDone(state: State): boolean
	return state.Progress >= state.Goal
end

function ObjectiveRules.arePrimaryDone(states: { State }): boolean
	for _, state in states do
		if state.IsPrimary and not ObjectiveRules.isDone(state) then
			return false
		end
	end
	return #states > 0
end

return ObjectiveRules
