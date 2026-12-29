--!strict
-- Alarme falso: a sirene de uma sala vazia chama as criaturas do mapa para lá.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EventConfig = require(ReplicatedStorage.Configurations.EventConfig)
local EventTypes = require(ServerScriptService.Events.EventTypes)
local NoiseService = require(ServerScriptService.Services.NoiseService)

local FalseAlarm: EventTypes.Event = {
	prepare = function(place)
		return { Place = place.Label, Modules = { place.Center }, NextNoise = 0 }
	end,
	warn = function(plan)
		EventTypes.setAlert(plan.Modules, "Failing")
	end,
	start = function(plan)
		EventTypes.setAlert(plan.Modules, "Alarm")
	end,
	tick = function(plan)
		if os.clock() >= plan.NextNoise then
			plan.NextNoise = os.clock() + EventConfig.AlarmRepeatSeconds
			NoiseService.emit(plan.Modules[1].Model:GetPivot().Position + Vector3.new(0, 3, 0), "FalseAlarm")
		end
	end,
	stop = function(plan)
		EventTypes.setAlert(plan.Modules, nil)
	end,
}

return FalseAlarm
