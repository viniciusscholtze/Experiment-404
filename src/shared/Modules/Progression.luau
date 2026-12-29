--!strict
-- Nível do agente a partir do XP total.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProgressionConfig = require(ReplicatedStorage.Configurations.ProgressionConfig)

local Progression = {}

local milestones = ProgressionConfig.LevelMilestones

Progression.MaxLevel = milestones[#milestones].Level

-- XP total para alcançar um nível.
function Progression.getRequired(level: number): number
	for index = #milestones, 1, -1 do
		local from, to = milestones[index], milestones[index + 1]
		if level >= from.Level then
			if not to then
				return from.XP
			end
			local step = (to.XP - from.XP) / (to.Level - from.Level)
			return math.round(from.XP + step * (level - from.Level))
		end
	end
	return 0
end

function Progression.getLevel(xp: number): number
	local level = 1
	while level < Progression.MaxLevel and xp >= Progression.getRequired(level + 1) do
		level += 1
	end
	return level
end

-- Quanto falta do nível atual: o XP dentro dele e o total dele. No nível máximo, os dois são iguais.
function Progression.getStep(xp: number): (number, number)
	local level = Progression.getLevel(xp)
	if level >= Progression.MaxLevel then
		return 1, 1
	end
	local from = Progression.getRequired(level)
	return xp - from, Progression.getRequired(level + 1) - from
end

return Progression
