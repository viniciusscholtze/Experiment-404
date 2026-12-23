--!strict
--[[
	Lado do servidor da comunicação. Cria os remotes de RemoteDefinitions e só entrega aos
	serviços os pedidos que passam pelo RemoteGuard.

	Os serviços registram seus tratadores no Init, com onEvent ou onRequest.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Log = require(ReplicatedStorage.Modules.Log)
local RateLimiter = require(ReplicatedStorage.Modules.RateLimiter)
local RemoteDefinitions = require(ReplicatedStorage.Shared.RemoteDefinitions)
local RemoteGuard = require(script.Parent.RemoteGuard)

local log = Log.new("Network")

local guard = RemoteGuard.new(RemoteDefinitions)
local remotes: { [string]: Instance } = {}
local handled: { [string]: boolean } = {}

-- Um cliente mal-intencionado não pode encher o log do servidor.
local refusalLog = RateLimiter.new({ Max = 3, Seconds = 30 })

local Network = {}

local function getRemote(name: string, kind: RemoteDefinitions.Kind): Instance
	local definition = RemoteDefinitions[name]
	assert(definition, `o remote {name} não está em RemoteDefinitions`)
	assert(definition.Kind == kind, `o remote {name} é {definition.Kind}, e não {kind}`)
	return remotes[name]
end

local function claim(name: string)
	assert(not handled[name], `o remote {name} já tem um tratador`)
	handled[name] = true
end

local function refuse(player: Player, name: string, arguments: any): RemoteGuard.Refusal?
	local refusal = guard:check(player.UserId, name, arguments)
	if refusal and refusalLog:allow(player.UserId) then
		log.warn(`{name} de {player.Name} recusado: {refusal}`)
	end
	return refusal
end

function Network.Init()
	local folder = ReplicatedStorage.Remotes
	for name, definition in RemoteDefinitions do
		local className = if definition.Kind == "Request" then "RemoteFunction" else "RemoteEvent"
		local remote = Instance.new(className)
		remote.Name = name
		remote.Parent = folder
		remotes[name] = remote
	end
	Players.PlayerRemoving:Connect(function(player)
		guard:forget(player.UserId)
		refusalLog:forget(player.UserId)
	end)
end

function Network.Start()
	for name, definition in RemoteDefinitions do
		if definition.Kind ~= "ToClient" and not handled[name] then
			log.warn(`o remote {name} não tem tratador`)
		end
	end
end

function Network.onEvent(name: string, handler: (player: Player, ...any) -> ())
	local remote = getRemote(name, "ToServer") :: RemoteEvent
	claim(name)
	remote.OnServerEvent:Connect(function(player, ...)
		if not refuse(player, name, table.pack(...)) then
			handler(player, ...)
		end
	end)
end

-- O cliente recebe `true, ...` com o que o tratador retornar, ou `false, motivo`.
function Network.onRequest(name: string, handler: (player: Player, ...any) -> ...any)
	local remote = getRemote(name, "Request") :: RemoteFunction
	claim(name)
	remote.OnServerInvoke = function(player: Player, ...: any): ...any
		local refusal = refuse(player, name, table.pack(...))
		if refusal then
			return false, refusal
		end
		local results = table.pack(pcall(handler, player, ...))
		if not results[1] then
			log.warn(`{name} falhou: {results[2]}`)
			-- O texto do erro fica no servidor.
			return false, "ServerError"
		end
		return table.unpack(results, 1, results.n)
	end
end

function Network.send(player: Player, name: string, ...: any)
	(getRemote(name, "ToClient") :: RemoteEvent):FireClient(player, ...)
end

function Network.broadcast(name: string, ...: any)
	(getRemote(name, "ToClient") :: RemoteEvent):FireAllClients(...)
end

return Network
