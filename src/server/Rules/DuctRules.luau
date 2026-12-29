--!strict
--[[
	Escolhe por quais dutos uma criatura passa. Um duto é um CFrame no chão, junto à parede, com a frente
	para dentro da sala. As distâncias são em linha reta, no plano.
]]
local DuctRules = {}

-- Só vale a pena entrar em um duto se o destino está mais longe que isto.
DuctRules.MIN_TRIP = 45
-- Distância até o duto de entrada, e do de saída até o destino.
DuctRules.REACH = 30
-- Ninguém pode estar a menos disto do duto por onde ela sai.
DuctRules.EXIT_CLEARANCE = 12

local FLAT = Vector3.new(1, 0, 1)

local function flat(a: Vector3, b: Vector3): number
	return ((a - b) * FLAT).Magnitude
end

local function getClearance(position: Vector3, people: { Vector3 }): number
	local nearest = math.huge
	for _, person in people do
		nearest = math.min(nearest, flat(person, position))
	end
	return nearest
end

local function findNearest(ducts: { CFrame }, position: Vector3, reach: number, people: { Vector3 }?): number?
	local best: number?, bestDistance = nil, reach
	for index, duct in ducts do
		local distance = flat(duct.Position, position)
		if distance <= bestDistance and (not people or getClearance(duct.Position, people) >= DuctRules.EXIT_CLEARANCE) then
			best, bestDistance = index, distance
		end
	end
	return best
end

-- Entrada e saída para ir de position a goal; nil se for melhor ir andando.
function DuctRules.chooseRoute(ducts: { CFrame }, position: Vector3, goal: Vector3, people: { Vector3 }): (number?, number?)
	local direct = flat(position, goal)
	if direct < DuctRules.MIN_TRIP then
		return nil, nil
	end
	local entry = findNearest(ducts, position, DuctRules.REACH)
	local exit = findNearest(ducts, goal, DuctRules.REACH, people)
	if not entry or not exit or entry == exit then
		return nil, nil
	end
	local walked = flat(ducts[entry].Position, position) + flat(ducts[exit].Position, goal)
	if walked > direct * 0.6 then
		return nil, nil
	end
	return entry, exit
end

-- O melhor duto para fugir: perto dela e longe de quem a ameaça.
function DuctRules.chooseHideout(ducts: { CFrame }, position: Vector3, people: { Vector3 }): number?
	local best: number?, bestCost = nil, math.huge
	for index, duct in ducts do
		local distance = flat(duct.Position, position)
		-- Um duto atrás de quem a ameaça não é uma fuga.
		if getClearance(duct.Position, people) > distance * 0.7 and distance < bestCost then
			best, bestCost = index, distance
		end
	end
	return best
end

-- Um duto a pelo menos distance de todos, sorteado com roll, de 0 a 1; se não houver, o mais isolado.
function DuctRules.chooseFar(ducts: { CFrame }, people: { Vector3 }, distance: number, roll: number): number?
	local far: { number } = {}
	local best: number?, bestClearance = nil, -1
	for index, duct in ducts do
		local clearance = getClearance(duct.Position, people)
		if clearance >= distance then
			table.insert(far, index)
		end
		if clearance > bestClearance then
			best, bestClearance = index, clearance
		end
	end
	if #far > 0 then
		return far[math.clamp(math.ceil(roll * #far), 1, #far)]
	end
	return best
end

return DuctRules
