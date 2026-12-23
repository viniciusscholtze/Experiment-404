--!strict
-- Decide se um pedido do cliente pode chegar ao serviço: frequência primeiro, depois os
-- parâmetros. Pedidos inválidos também gastam o limite.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RateLimiter = require(ReplicatedStorage.Modules.RateLimiter)
local RemoteDefinitions = require(ReplicatedStorage.Shared.RemoteDefinitions)
local Validate = require(ReplicatedStorage.Modules.Validate)

local RemoteGuard = {}
RemoteGuard.__index = RemoteGuard

export type Refusal = "RateLimited" | "InvalidArguments"

type Entry = {
	Args: { Validate.Check },
	Limiter: RateLimiter.RateLimiter,
}

export type RemoteGuard = typeof(setmetatable({} :: { _entries: { [string]: Entry } }, RemoteGuard))

function RemoteGuard.new(
	definitions: { [string]: RemoteDefinitions.Definition },
	clock: (() -> number)?
): RemoteGuard
	local entries: { [string]: Entry } = {}
	for name, definition in definitions do
		if definition.Kind ~= "ToClient" then
			local args, rate = definition.Args, definition.Rate
			assert(args and rate, `o remote {name} recebe dados do cliente e precisa de Args e Rate`)
			entries[name] = { Args = args, Limiter = RateLimiter.new(rate, clock) }
		end
	end
	return setmetatable({ _entries = entries }, RemoteGuard)
end

-- Retorna nil quando o pedido é aceito, ou o motivo da recusa.
function RemoteGuard.check(
	self: RemoteGuard,
	userId: number,
	name: string,
	arguments: Validate.Packed
): Refusal?
	local entry = self._entries[name]
	if not entry.Limiter:allow(userId) then
		return "RateLimited"
	end
	if not Validate.arguments(entry.Args, arguments) then
		return "InvalidArguments"
	end
	return nil
end

function RemoteGuard.forget(self: RemoteGuard, userId: number)
	for _, entry in self._entries do
		entry.Limiter:forget(userId)
	end
end

return RemoteGuard
