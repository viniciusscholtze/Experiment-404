--!strict
-- Quem usa cada número de agente. Puro: testado fora do Studio.
export type Numbers = {
	-- Número de cada UserId presente.
	Taken: { [number]: number },
	-- O último de cada um, para quem sai e volta.
	Last: { [number]: number },
}

local AgentNumbers = {}

function AgentNumbers.new(): Numbers
	return { Taken = {}, Last = {} }
end

local function isFree(numbers: Numbers, wanted: number): boolean
	for _, number in numbers.Taken do
		if number == wanted then
			return false
		end
	end
	return true
end

-- O número que a pessoa já tinha, se ninguém o pegou, ou o menor livre.
function AgentNumbers.take(numbers: Numbers, userId: number): number
	local current = numbers.Taken[userId]
	if current then
		return current
	end
	local number = numbers.Last[userId]
	if not number or not isFree(numbers, number) then
		number = 1
		while not isFree(numbers, number) do
			number += 1
		end
	end
	numbers.Taken[userId] = number
	numbers.Last[userId] = number
	return number
end

function AgentNumbers.release(numbers: Numbers, userId: number)
	numbers.Taken[userId] = nil
end

return AgentNumbers
