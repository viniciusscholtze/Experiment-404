--!strict
-- Efeitos da contaminação sobre a energia.
local ContaminationRules = {}

export type Config = {
	read Max: number,
	read EnergyLimitPenalty: number,
	read EnergyRegenPenalty: number,
}

-- Retorna duas frações, de 0 a 1: a da energia máxima e a da velocidade de recuperação.
function ContaminationRules.getEnergyFactors(contamination: number, config: Config): (number, number)
	local severity = contamination / config.Max
	return 1 - config.EnergyLimitPenalty * severity, 1 - config.EnergyRegenPenalty * severity
end

return ContaminationRules
