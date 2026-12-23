--!strict
-- Lado do cliente da comunicação. Só usar depois de Session.waitForServer, que garante que os
-- remotes já existem.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteDefinitions = require(ReplicatedStorage.Shared.RemoteDefinitions)

local Network = {}

local function getRemote(name: string, kind: RemoteDefinitions.Kind): Instance
	local definition = RemoteDefinitions[name]
	assert(definition, `o remote {name} não está em RemoteDefinitions`)
	assert(definition.Kind == kind, `o remote {name} é {definition.Kind}, e não {kind}`)
	return ReplicatedStorage.Remotes:WaitForChild(name)
end

function Network.fire(name: string, ...: any)
	(getRemote(name, "ToServer") :: RemoteEvent):FireServer(...)
end

-- Espera a resposta: `true, ...` ou `false, motivo`.
function Network.request(name: string, ...: any): (boolean, ...any)
	return (getRemote(name, "Request") :: RemoteFunction):InvokeServer(...)
end

function Network.on(name: string, handler: (...any) -> ()): RBXScriptConnection
	return (getRemote(name, "ToClient") :: RemoteEvent).OnClientEvent:Connect(handler)
end

return Network
