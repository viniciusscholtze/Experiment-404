--!strict
--[[
	Sorteio reproduzível: a mesma semente dá sempre a mesma sequência, dentro e fora do Roblox, o
	que o Random do Roblox não garante. Algoritmo mulberry32.

	Não use com tabelas percorridas por chave (for k in dicionário), cuja ordem não é garantida.
]]
local SeededRandom = {}
SeededRandom.__index = SeededRandom

export type SeededRandom = typeof(setmetatable({} :: { _state: number }, SeededRandom))

-- Multiplicação de 32 bits sem perder precisão.
local function multiply(a: number, b: number): number
	local high, low = bit32.rshift(a, 16), bit32.band(a, 0xFFFF)
	return bit32.band(bit32.lshift(bit32.band(high * b, 0xFFFF), 16) + low * b, 0xFFFFFFFF)
end

function SeededRandom.new(seed: number): SeededRandom
	return setmetatable({ _state = seed % 2 ^ 32 }, SeededRandom)
end

-- De 0 (incluso) a 1 (excluso).
function SeededRandom.number(self: SeededRandom): number
	self._state = (self._state + 0x6D2B79F5) % 2 ^ 32
	local t = self._state
	t = multiply(bit32.bxor(t, bit32.rshift(t, 15)), bit32.bor(t, 1))
	t = bit32.bxor(t, (t + multiply(bit32.bxor(t, bit32.rshift(t, 7)), bit32.bor(t, 61))) % 2 ^ 32)
	return bit32.bxor(t, bit32.rshift(t, 14)) / 2 ^ 32
end

-- Inteiro de min a max, inclusive.
function SeededRandom.integer(self: SeededRandom, min: number, max: number): number
	return min + math.floor(self:number() * (max - min + 1))
end

function SeededRandom.pick<T>(self: SeededRandom, list: { T }): T
	return list[self:integer(1, #list)]
end

-- Posição sorteada em uma lista de pesos.
function SeededRandom.weighted(self: SeededRandom, weights: { number }): number
	local total = 0
	for _, weight in weights do
		total += weight
	end
	local target = self:number() * total
	for index, weight in weights do
		target -= weight
		if target < 0 then
			return index
		end
	end
	return #weights
end

-- Embaralha a própria lista e a retorna.
function SeededRandom.shuffle<T>(self: SeededRandom, list: { T }): { T }
	for index = #list, 2, -1 do
		local other = self:integer(1, index)
		list[index], list[other] = list[other], list[index]
	end
	return list
end

return SeededRandom
