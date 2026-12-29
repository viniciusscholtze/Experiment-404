--!strict
-- Quanto perigo há em volta, de 0 a 1, e o batimento que ele causa. Contas puras, sem tocar no mundo.
local Tension = {}

export type Threat = { Distance: number, State: string }

-- A partir disto, uma criatura está caçando por perto.
Tension.HUNTED = 0.85

-- Peso de cada estado e até que distância ele assusta.
local STATES: { [string]: { Weight: number, Range: number } } = {
	Chasing = { Weight = 1, Range = 75 },
	Attacking = { Weight = 1, Range = 75 },
	Suspicious = { Weight = 0.65, Range = 60 },
	Investigating = { Weight = 0.5, Range = 50 },
	Searching = { Weight = 0.5, Range = 45 },
	Patrolling = { Weight = 0.4, Range = 40 },
	Returning = { Weight = 0.35, Range = 40 },
	Fleeing = { Weight = 0.3, Range = 40 },
}
-- Dentro desta fração do alcance, o peso é inteiro; daí até o limite, cai a zero.
local FULL = 0.55
local LOW_HEALTH = 30

function Tension.measure(threats: { Threat }): number
	local highest = 0
	for _, threat in threats do
		local config = STATES[threat.State]
		if config then
			local through = (threat.Distance / config.Range - FULL) / (1 - FULL)
			highest = math.max(highest, config.Weight * (1 - math.clamp(through, 0, 1)))
		end
	end
	return highest
end

-- O intervalo entre batidas e o volume delas; nil quando não há motivo para ouvi-las.
function Tension.getHeartbeat(tension: number, health: number): { Seconds: number, Volume: number }?
	local fear = math.clamp((tension - 0.3) / 0.7, 0, 1)
	local pain = if health < LOW_HEALTH then 0.45 + 0.35 * (1 - health / LOW_HEALTH) else 0
	local strength = math.max(fear, pain)
	if strength <= 0.02 then
		return nil
	end
	return { Seconds = 1.15 - 0.62 * strength, Volume = 0.35 + 0.65 * strength }
end

return Tension
