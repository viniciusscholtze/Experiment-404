--!strict
--[[
	Verificações para dados que chegam do cliente. Cada construtor retorna uma função que
	recebe um valor e responde se ele é aceito.
]]
local Validate = {}

export type Check = (value: any) -> boolean
export type Packed = { n: number, [number]: any }

function Validate.boolean(): Check
	return function(value)
		return type(value) == "boolean"
	end
end

-- Os limites são obrigatórios; com eles, NaN e infinito também ficam de fora.
function Validate.number(min: number, max: number): Check
	return function(value)
		return type(value) == "number" and value >= min and value <= max
	end
end

function Validate.integer(min: number, max: number): Check
	return function(value)
		return type(value) == "number" and value >= min and value <= max and value % 1 == 0
	end
end

-- O tamanho é em bytes: uma letra acentuada conta como dois.
function Validate.string(maxBytes: number): Check
	return function(value)
		return type(value) == "string" and #value <= maxBytes and utf8.len(value) ~= nil
	end
end

function Validate.oneOf(options: { string }): Check
	return function(value)
		return type(value) == "string" and table.find(options, value) ~= nil
	end
end

function Validate.optional(check: Check): Check
	return function(value)
		return value == nil or check(value)
	end
end

-- Vetor de tamanho 1. NaN e infinito ficam de fora.
function Validate.direction(): Check
	return function(value)
		return typeof(value) == "Vector3" and value.Magnitude > 0.99 and value.Magnitude < 1.01
	end
end

-- Confere uma lista de argumentos inteira. Argumentos a mais também são recusados.
function Validate.arguments(checks: { Check }, arguments: Packed): boolean
	if arguments.n > #checks then
		return false
	end
	for index, check in checks do
		if not check(arguments[index]) then
			return false
		end
	end
	return true
end

return Validate
