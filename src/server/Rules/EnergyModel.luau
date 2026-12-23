--!strict
-- Regras da energia: gasto na corrida, pausa, recuperação e exaustão.
local EnergyModel = {}

export type Config = {
	read Max: number,
	read DrainPerSecond: number,
	read RegenPerSecond: number,
	read RegenDelay: number,
	read RecoverThreshold: number,
}

export type State = {
	Value: number,
	IsExhausted: boolean,
	RestSeconds: number,
}

export type Step = {
	Seconds: number,
	WantsSprint: boolean,
	IsMoving: boolean,
	Limit: number,
	DrainMultiplier: number,
	RegenMultiplier: number,
}

function EnergyModel.new(config: Config): State
	return { Value = config.Max, IsExhausted = false, RestSeconds = 0 }
end

-- Avança a simulação e retorna se o jogador está correndo de fato. Parado, não gasta.
function EnergyModel.step(state: State, step: Step, config: Config): boolean
	local isSprinting = step.WantsSprint and step.IsMoving and not state.IsExhausted
	if isSprinting then
		state.RestSeconds = 0
		state.Value -= config.DrainPerSecond * step.DrainMultiplier * step.Seconds
	else
		state.RestSeconds += step.Seconds
		if state.RestSeconds > config.RegenDelay then
			state.Value += config.RegenPerSecond * step.RegenMultiplier * step.Seconds
		end
	end
	state.Value = math.clamp(state.Value, 0, step.Limit)
	if state.Value <= 0 then
		state.IsExhausted = true
	elseif state.Value >= config.RecoverThreshold then
		state.IsExhausted = false
	end
	return isSprinting
end

return EnergyModel
