--!strict
--[[
	O que cada agente recebe no fim de uma missão. O que é da equipe (objetivos e retirada) depende de como
	ele terminou e de quanto tempo esteve presente; o que ele fez com as próprias mãos é dele por inteiro.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyConfig = require(ReplicatedStorage.Configurations.EconomyConfig)
local ProgressionConfig = require(ReplicatedStorage.Configurations.ProgressionConfig)

local RewardRules = {}

-- O que um agente fez, contado pelo servidor.
export type Deeds = {
	Samples: number,
	Documents: number,
	Revives: number,
	Helps: number,
	-- Criaturas que ele viu pela primeira vez.
	Discoveries: { string },
	-- Segundos presente na missão.
	Seconds: number,
}

export type Mission = {
	Size: string,
	Seconds: number,
	IsPrimaryDone: boolean,
	SecondaryDone: number,
	-- De 0 a 1: quanto da equipe foi retirado.
	ExtractedRatio: number,
}

export type Line = { Id: string, Count: number, Credits: number, XP: number, ResearchData: number }

export type Reward = { Lines: { Line }, Credits: number, XP: number, ResearchData: number }

function RewardRules.newDeeds(): Deeds
	return { Samples = 0, Documents = 0, Revives = 0, Helps = 0, Discoveries = {}, Seconds = 0 }
end

-- A parte que cabe a este agente do que é da equipe, de 0 a 1.
function RewardRules.getShare(outcome: string, seconds: number, missionSeconds: number): number
	local needed = missionSeconds * EconomyConfig.FullPresence
	local presence = if needed > 0 then math.clamp(seconds / needed, 0, 1) else 1
	return (EconomyConfig.OutcomeShare[outcome] or 0) * presence
end

-- outcome: Extracted, Eliminated ou LeftBehind. researchGain: o da classe dele.
function RewardRules.compute(deeds: Deeds, outcome: string, mission: Mission, researchGain: number): Reward
	local reward: Reward = { Lines = {}, Credits = 0, XP = 0, ResearchData = 0 }
	local function add(id: string, count: number, factor: number)
		if count <= 0 or factor <= 0 then
			return
		end
		local line: Line = {
			Id = id,
			Count = count,
			Credits = math.round((EconomyConfig.Rewards[id] or 0) * count * factor),
			XP = math.round((ProgressionConfig.Rewards[id] or 0) * count * factor),
			ResearchData = math.round((EconomyConfig.ResearchData[id] or 0) * count * math.min(factor, 1) * researchGain),
		}
		table.insert(reward.Lines, line)
		reward.Credits += line.Credits
		reward.XP += line.XP
		reward.ResearchData += line.ResearchData
	end

	local size = EconomyConfig.SizeFactor[mission.Size] or 1
	local share = RewardRules.getShare(outcome, deeds.Seconds, mission.Seconds)
	add("PrimaryObjective", if mission.IsPrimaryDone then 1 else 0, share * size)
	add("SecondaryObjective", mission.SecondaryDone, share * size)
	add("TeamExtraction", if outcome == "Extracted" then 1 else 0, share * size * mission.ExtractedRatio)
	add("Sample", deeds.Samples, 1)
	add("Document", deeds.Documents, 1)
	add("Revive", deeds.Revives, 1)
	add("Help", math.min(deeds.Helps, EconomyConfig.MaxHelps), 1)
	add("Discovery", #deeds.Discoveries, 1)
	return reward
end

return RewardRules
