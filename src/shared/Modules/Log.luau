--!strict
-- Mensagens com a origem indicada. As informativas só aparecem no Studio.
local RunService = game:GetService("RunService")

local Log = {}

export type Logger = {
	info: (message: string) -> (),
	warn: (message: string) -> (),
}

function Log.new(scope: string): Logger
	return {
		info = function(message: string)
			if RunService:IsStudio() then
				print(`[{scope}] {message}`)
			end
		end,
		warn = function(message: string)
			warn(`[{scope}] {message}`)
		end,
	}
end

return Log
