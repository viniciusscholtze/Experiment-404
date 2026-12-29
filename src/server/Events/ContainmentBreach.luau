--!strict
-- Contenção violada: o EX-027 escapa da sala de contenção, ou de um duto distante se houver alguém por
-- perto. Vai embora quando a contenção é reativada ou quando o tempo acaba.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DuctRules = require(ServerScriptService.Rules.DuctRules)
local EventConfig = require(ReplicatedStorage.Configurations.EventConfig)
local EventTypes = require(ServerScriptService.Events.EventTypes)
local ExperimentService = require(ServerScriptService.Services.ExperimentService)
local MapIndex = require(ServerScriptService.Services.MapIndex)
local Tags = require(ReplicatedStorage.Shared.Tags)

local KIND = "Crawler"
local CHAMBER = "Containment"

local function getDucts(): { CFrame }
	local ducts = {}
	for _, duct in MapIndex.getTagged(Tags.Duct) do
		if duct:IsA("BasePart") then
			table.insert(ducts, duct.CFrame)
		end
	end
	return ducts
end

local ContainmentBreach: EventTypes.Event = {
	prepare = function(place)
		if #getDucts() == 0 then
			return nil
		end
		for _, entry in MapIndex.getAll() do
			if entry.Name == CHAMBER then
				return { Place = entry.Label, Modules = { entry }, Random = place.random }
			end
		end
		return nil
	end,
	warn = function(plan)
		EventTypes.setAlert(plan.Modules, "Alarm")
	end,
	start = function(plan)
		local ducts, home = getDucts(), nil
		local people = plan.getPeople()
		local nearest = math.huge
		for _, duct in ducts do
			if MapIndex.getAt(duct.Position + duct.LookVector * 2) == plan.Modules[1] then
				home = duct
			end
		end
		for _, person in people do
			nearest = math.min(nearest, if home then (person - home.Position).Magnitude else 0)
		end
		if not home or nearest < EventConfig.BreachDistance then
			local far = DuctRules.chooseFar(ducts, people, EventConfig.BreachDistance, plan.Random:NextNumber()) :: number
			home = ducts[far]
		end
		ExperimentService.spawnFromDuct(KIND, home :: CFrame)
	end,
	stop = function(plan)
		EventTypes.setAlert(plan.Modules, nil)
		ExperimentService.recall(KIND)
	end,
}

return ContainmentBreach
