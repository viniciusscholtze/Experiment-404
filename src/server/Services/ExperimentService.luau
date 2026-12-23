--!strict
--[[
	Experimentos da partida: faz surgir as criaturas nos pontos escolhidos pelo mapa (tag
	ExperimentSpawn) e as conduz, todas no mesmo laço, com tempo medido.

	No Studio, o atributo StudioExperiments de ServerScriptService desligado deixa a missão sem
	criaturas, para testar outras coisas em paz.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local ExperimentAgent = require(ServerScriptService.AI.ExperimentAgent)
local ExperimentConfig = require(ReplicatedStorage.Configurations.ExperimentConfig)
local Log = require(ReplicatedStorage.Modules.Log)
local Tags = require(ReplicatedStorage.Shared.Tags)

local ExperimentService = {}

local log = Log.new("ExperimentService")
local agents: { ExperimentAgent.Agent } = {}
-- Tempo gasto pelas decisões, para acompanhar o desempenho.
local stats = { Steps = 0, TotalMilliseconds = 0, WorstMilliseconds = 0 }

local function isEnabled(): boolean
	return not RunService:IsStudio() or ServerScriptService:GetAttribute("StudioExperiments") ~= false
end

-- Faz surgir uma criatura em um ponto. Retorna o agente.
function ExperimentService.spawn(kind: string, position: Vector3): ExperimentAgent.Agent
	local profile = ExperimentConfig.Experiments[kind]
	assert(profile, `experimento desconhecido: {kind}`)
	local template = ServerStorage.Experiments:FindFirstChild(profile.Model)
	assert(template and template:IsA("Model"), `modelo ausente: {profile.Model}`)
	local model = template:Clone()
	model:PivotTo(CFrame.new(position))
	model.Parent = workspace.ActiveMission
	local agent = ExperimentAgent.new(model, profile, position, os.clock())
	table.insert(agents, agent)
	return agent
end

function ExperimentService.spawnForMission(sizeName: string)
	if not isEnabled() then
		return
	end
	local points: { Vector3 } = {}
	for _, point in CollectionService:GetTagged(Tags.ExperimentSpawn) do
		if point:IsA("BasePart") and point:IsDescendantOf(workspace.ActiveMission) then
			table.insert(points, point.Position)
		end
	end
	local counts = ExperimentConfig.PerMission[sizeName] or ExperimentConfig.PerMission.Medium
	local kinds = {}
	for kind in counts do
		table.insert(kinds, kind)
	end
	table.sort(kinds)
	for _, kind in kinds do
		for _ = 1, counts[kind] do
			local point = table.remove(points, 1)
			if not point then
				log.warn(`faltam pontos para {kind}`)
				return
			end
			ExperimentService.spawn(kind, point)
		end
	end
end

function ExperimentService.getAgents(): { ExperimentAgent.Agent }
	return agents
end

function ExperimentService.getStats(): { Steps: number, AverageMilliseconds: number, WorstMilliseconds: number }
	return {
		Steps = stats.Steps,
		AverageMilliseconds = if stats.Steps > 0 then stats.TotalMilliseconds / stats.Steps else 0,
		WorstMilliseconds = stats.WorstMilliseconds,
	}
end

function ExperimentService.clear()
	for _, agent in agents do
		agent.Model:Destroy()
	end
	table.clear(agents)
	stats.Steps, stats.TotalMilliseconds, stats.WorstMilliseconds = 0, 0, 0
end

function ExperimentService.Start()
	while true do
		local dt = task.wait(ExperimentConfig.TickSeconds)
		if #agents == 0 then
			continue
		end
		local startedAt = os.clock()
		for _, agent in agents do
			agent:step(dt, startedAt)
		end
		local elapsed = (os.clock() - startedAt) * 1000
		stats.Steps += 1
		stats.TotalMilliseconds += elapsed
		stats.WorstMilliseconds = math.max(stats.WorstMilliseconds, elapsed)
	end
end

return ExperimentService
