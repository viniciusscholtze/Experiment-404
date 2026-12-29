--!strict
-- Bloqueio de segurança: tranca algumas portas, sem nunca prender alguém nem fechar o caminho até a
-- saída e os equipamentos. Quem garante isso são as regras, consultadas de novo antes de cada porta.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DoorService = require(ServerScriptService.Services.DoorService)
local EventTypes = require(ServerScriptService.Events.EventTypes)
local Texts = require(ReplicatedStorage.Configurations.Texts)

-- Quem estava na passagem a mantém aberta: tenta de novo a cada passo, até fechar.
local function lock(plan: EventTypes.Plan)
	local pending = {}
	for _, door in plan.Doors do
		if not door:GetAttribute("Lockdown") then
			table.insert(pending, door)
		end
	end
	if #pending == 0 then
		return
	end
	local allowed = plan.filterDoors(plan.Doors)
	for _, door in pending do
		if table.find(allowed, door) then
			DoorService.setLockdown(door, true)
		end
	end
end

local Lockdown: EventTypes.Event = {
	prepare = function(place)
		if #place.LockableDoors == 0 then
			return nil
		end
		local count = #place.LockableDoors
		return {
			Place = if count == 1 then Texts.Events.OneDoor else string.format(Texts.Events.Doors, count),
			Modules = {},
			Doors = place.LockableDoors,
			filterDoors = place.filterDoors,
		}
	end,
	warn = function(plan)
		for _, door in plan.Doors do
			DoorService.setAlert(door, true)
		end
	end,
	start = lock,
	tick = lock,
	stop = function(plan)
		for _, door in plan.Doors do
			DoorService.setAlert(door, false)
			DoorService.setLockdown(door, false)
		end
	end,
}

return Lockdown
