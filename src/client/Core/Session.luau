--!strict
-- O que o cliente sabe sobre o servidor em que está.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Log = require(ReplicatedStorage.Modules.Log)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)

local SLOW_START_SECONDS = 15

local log = Log.new("Session")
local state = ReplicatedStorage:WaitForChild("SessionState")

local Session = {}

function Session.waitForServer()
	local function isReady(): boolean
		return state:GetAttribute(SessionAttributes.ServerReady) == true
	end
	local slowWarning = task.delay(SLOW_START_SECONDS, function()
		log.warn("o servidor ainda não terminou de iniciar")
	end)
	while not isReady() do
		state:GetAttributeChangedSignal(SessionAttributes.ServerReady):Wait()
	end
	task.cancel(slowWarning)
end

function Session.getRole(): string
	return state:GetAttribute(SessionAttributes.ServerRole) :: string
end

return Session
