--!strict
-- Cientista: mostra as criaturas, que se atualizam enquanto o scanner dura, e as amostras por perto.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AbilityTypes = require(ServerScriptService.Abilities.AbilityTypes)
local CharacterService = require(ServerScriptService.Services.CharacterService)
local ClassConfig = require(ReplicatedStorage.Configurations.ClassConfig)
local ExperimentService = require(ServerScriptService.Services.ExperimentService)
local Network = require(ServerScriptService.Core.Network)
local Reveals = require(ServerScriptService.Abilities.Reveals)

local SAMPLE_ITEM = "BioSample"
-- Um pouco mais que o intervalo, para as marcas não piscarem entre duas leituras.
local OVERLAP_SECONDS = 0.4

local function scan(origin: Vector3, range: number): { Reveals.Mark }
	local marks = Reveals.findItems(origin, range, SAMPLE_ITEM)
	for _, agent in ExperimentService.getAgents() do
		local position = agent:getPosition()
		if (position - origin).Magnitude <= range then
			table.insert(marks, { Position = position, Kind = "Creature", Label = `{agent.Profile.Code}  {agent.Profile.Name}` })
		end
	end
	return marks
end

local use: AbilityTypes.Use = function(player, ability, level)
	local range = (ability.Range :: ClassConfig.Values)[level]
	-- No último nível, a equipe inteira vê.
	local isShared = level >= #ClassConfig.Levels
	local endsAt = os.clock() + ability.Seconds[level]
	local isFirst = true
	task.spawn(function()
		while os.clock() < endsAt do
			local origin = CharacterService.getPosition(player)
			if not origin then
				return
			end
			local marks = scan(origin, range)
			if isFirst and #marks == 0 then
				Network.send(player, "Notify", "ScanEmpty")
			end
			isFirst = false
			for _, viewer in if isShared then Players:GetPlayers() else { player } do
				Network.send(viewer, "Reveal", "BioScan", marks, ClassConfig.ScanRefreshSeconds + OVERLAP_SECONDS)
			end
			task.wait(ClassConfig.ScanRefreshSeconds)
		end
	end)
	return {}
end

return use
