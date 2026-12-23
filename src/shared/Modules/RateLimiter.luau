--!strict
--[[
	Limita a frequência de ações por chave (por exemplo, o UserId).
	Cada chave começa com Max fichas, que se recuperam ao longo de Seconds segundos: permite
	uma rajada curta, mas não um ritmo sustentado acima do limite.
]]
local RateLimiter = {}
RateLimiter.__index = RateLimiter

export type Rate = {
	Max: number,
	Seconds: number,
}

type Bucket = {
	Tokens: number,
	UpdatedAt: number,
}

export type RateLimiter = typeof(setmetatable(
	{} :: {
		_max: number,
		_tokensPerSecond: number,
		_clock: () -> number,
		_buckets: { [any]: Bucket },
	},
	RateLimiter
))

-- O relógio é um parâmetro para que os testes não precisem esperar.
function RateLimiter.new(rate: Rate, clock: (() -> number)?): RateLimiter
	assert(rate.Max >= 1 and rate.Seconds > 0, "limite de frequência inválido")
	return setmetatable({
		_max = rate.Max,
		_tokensPerSecond = rate.Max / rate.Seconds,
		_clock = clock or os.clock,
		_buckets = {},
	}, RateLimiter)
end

function RateLimiter.allow(self: RateLimiter, key: any): boolean
	local now = self._clock()
	local bucket = self._buckets[key]
	if not bucket then
		bucket = { Tokens = self._max, UpdatedAt = now }
		self._buckets[key] = bucket
	end
	local recovered = (now - bucket.UpdatedAt) * self._tokensPerSecond
	bucket.Tokens = math.min(self._max, bucket.Tokens + recovered)
	bucket.UpdatedAt = now
	if bucket.Tokens < 1 then
		return false
	end
	bucket.Tokens -= 1
	return true
end

function RateLimiter.forget(self: RateLimiter, key: any)
	self._buckets[key] = nil
end

return RateLimiter
