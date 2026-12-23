--!strict
--[[
	Confere, no mapa já construído, se se chega a pé da entrada a cada ponto importante. Usa o
	PathfindingService, que enxerga as peças de verdade; portas fechadas contam como passagem.
]]
local PathfindingService = game:GetService("PathfindingService")
local ServerScriptService = game:GetService("ServerScriptService")

local NavigationAgent = require(ServerScriptService.Rules.NavigationAgent)

-- A malha de navegação é calculada em segundo plano depois que as peças surgem.
local READY_TIMEOUT = 20
local RETRY_SECONDS = 0.5

export type Goal = { Name: string, Position: Vector3 }

local NavigationCheck = {}

local function hasPath(from: Vector3, to: Vector3): boolean
	local path = PathfindingService:CreatePath(NavigationAgent :: any)
	local ok = pcall(function()
		path:ComputeAsync(from, to)
	end)
	return ok and path.Status == Enum.PathStatus.Success
end

-- Retorna os nomes dos destinos sem caminho. Espera a malha ficar pronta antes de condenar um.
function NavigationCheck.findUnreachable(from: Vector3, goals: { Goal }): { string }
	local deadline = os.clock() + READY_TIMEOUT
	local pending = goals
	while true do
		local failed: { Goal } = {}
		for _, goal in pending do
			if not hasPath(from, goal.Position) then
				table.insert(failed, goal)
			end
		end
		if #failed == 0 or os.clock() > deadline then
			local names = {}
			for _, goal in failed do
				table.insert(names, goal.Name)
			end
			return names
		end
		pending = failed
		task.wait(RETRY_SECONDS)
	end
end

return NavigationCheck
