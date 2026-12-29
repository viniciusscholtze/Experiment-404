--!strict
-- Apagão: os módulos em volta do escolhido perdem a energia, inclusive os corredores.
local ServerScriptService = game:GetService("ServerScriptService")

local EventTypes = require(ServerScriptService.Events.EventTypes)
local PowerService = require(ServerScriptService.Services.PowerService)

local Blackout: EventTypes.Event = {
	prepare = function(place)
		return { Place = place.Label, Modules = place.Region }
	end,
	warn = function(plan)
		EventTypes.setAlert(plan.Modules, "Failing")
	end,
	start = function(plan)
		EventTypes.setAlert(plan.Modules, nil)
		PowerService.setBlackout(EventTypes.getModels(plan.Modules), true)
	end,
	stop = function(plan)
		EventTypes.setAlert(plan.Modules, nil)
		PowerService.setBlackout(EventTypes.getModels(plan.Modules), false)
	end,
}

return Blackout
