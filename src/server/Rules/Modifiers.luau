--!strict
--[[
	Multiplicadores temporários, identificados por quem os aplicou. Duas fontes se acumulam, e
	retirar uma não desfaz a outra.
]]
local Modifiers = {}
Modifiers.__index = Modifiers

export type Stat = "Speed" | "EnergyDrain" | "EnergyRegen"

export type Modifiers = typeof(setmetatable({} :: { _stats: { [Stat]: { [string]: number } } }, Modifiers))

function Modifiers.new(): Modifiers
	return setmetatable({ _stats = {} }, Modifiers)
end

-- Um multiplicador nil retira o efeito.
function Modifiers.set(self: Modifiers, stat: Stat, source: string, multiplier: number?)
	local sources = self._stats[stat] or {}
	self._stats[stat] = sources
	sources[source] = multiplier :: any
end

function Modifiers.get(self: Modifiers, stat: Stat): number
	local product = 1
	for _, multiplier in self._stats[stat] or {} do
		product *= multiplier
	end
	return product
end

return Modifiers
