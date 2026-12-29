--!strict
--[[
	Quanto uma criatura aguenta a luz de uma lanterna. Iluminada, ela se encolhe; depois de um tempo
	seguido, foge. Cada fuga a deixa mais teimosa, até passar um tempo no escuro.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ExperimentConfig = require(ReplicatedStorage.Configurations.ExperimentConfig)

type Config = ExperimentConfig.Glare

local GlareRules = {}

export type State = { Exposure: number, Repels: number, LastRepelAt: number }

function GlareRules.new(): State
	return { Exposure = 0, Repels = 0, LastRepelAt = -math.huge }
end

function GlareRules.getTolerance(state: State, config: Config): number
	return math.min(config.MaxSeconds, config.Seconds + config.ExtraSeconds * state.Repels)
end

-- lights: quantas lanternas a alcançam. Duas juntas agem em dobro; mais que isso, não muda. Retorna
-- true no instante em que ela não aguenta mais.
function GlareRules.step(state: State, lights: number, dt: number, now: number, config: Config): boolean
	if state.Repels > 0 and now - state.LastRepelAt > config.ResetSeconds then
		state.Repels = 0
	end
	if lights == 0 then
		state.Exposure = math.max(0, state.Exposure - dt)
		return false
	end
	state.Exposure += math.min(lights, 2) * dt
	if state.Exposure < GlareRules.getTolerance(state, config) then
		return false
	end
	state.Exposure = 0
	state.Repels += 1
	state.LastRepelAt = now
	return true
end

return GlareRules
