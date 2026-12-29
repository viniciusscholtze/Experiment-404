--!strict
--[[
	Regras do combate, sem tocar no mundo: quando uma arma pode disparar, para onde o disparo vai e o
	que ele acerta. O corpo de uma criatura é um conjunto de cápsulas, uma por parte, com um ponto fraco.
]]
local CombatRules = {}

export type FireContext = {
	IsAlive: boolean,
	HasWeapon: boolean,
	IsReloading: boolean,
	-- Quanto falta para a arma poder disparar de novo; negativo se já pode.
	SecondsUntilReady: number,
	Charges: number,
}

export type FireRefusal = "Dead" | "Unarmed" | "Reloading" | "TooSoon" | "Empty"

-- Um cilindro de pontas redondas, de A a B.
export type Capsule = { A: Vector3, B: Vector3, Radius: number }

export type Body = {
	Capsules: { Capsule },
	WeakSpot: Vector3,
	WeakRadius: number,
}

export type Hit = {
	-- Ao longo do disparo, até a superfície do corpo.
	Distance: number,
	IsWeakSpot: boolean,
}

-- Dois disparos no ritmo certo podem chegar um pouco mais juntos, por causa da conexão.
local RHYTHM_TOLERANCE = 0.08

function CombatRules.getFireRefusal(context: FireContext): FireRefusal?
	if not context.IsAlive then
		return "Dead"
	elseif not context.HasWeapon then
		return "Unarmed"
	elseif context.IsReloading then
		return "Reloading"
	elseif context.SecondsUntilReady > RHYTHM_TOLERANCE then
		return "TooSoon"
	elseif context.Charges < 1 then
		return "Empty"
	end
	return nil
end

-- Desvia a direção em até maxDegrees. a e b são sorteios entre 0 e 1.
function CombatRules.applySpread(direction: Vector3, maxDegrees: number, a: number, b: number): Vector3
	local side = if math.abs(direction.Y) > 0.95 then Vector3.new(1, 0, 0) else Vector3.new(0, 1, 0)
	local right = direction:Cross(side).Unit
	local up = right:Cross(direction)
	local angle = math.rad(maxDegrees) * math.sqrt(a)
	local roll = b * 2 * math.pi
	return (direction * math.cos(angle) + (right * math.cos(roll) + up * math.sin(roll)) * math.sin(angle)).Unit
end

-- Onde um raio entra em uma esfera; nil se não entra. De dentro dela, zero.
local function enterSphere(offset: Vector3, direction: Vector3, radius: number): number?
	local along = offset:Dot(direction)
	local outside = offset:Dot(offset) - radius * radius
	if outside <= 0 then
		return 0
	end
	local root = along * along - outside
	return if along < 0 and root >= 0 then -along - math.sqrt(root) else nil
end

-- O mesmo para uma cápsula: o lado do cilindro ou uma das pontas, o que vier antes.
local function enterCapsule(origin: Vector3, direction: Vector3, capsule: Capsule): number?
	local axis = capsule.B - capsule.A
	local offset = origin - capsule.A
	local length = axis:Dot(axis)
	local best = enterSphere(offset, direction, capsule.Radius)
	local far = enterSphere(origin - capsule.B, direction, capsule.Radius)
	if far and (not best or far < best) then
		best = far
	end
	if length < 1e-6 then
		return best
	end
	local slope = axis:Dot(direction)
	local start = axis:Dot(offset)
	local a = length - slope * slope
	local b = length * offset:Dot(direction) - start * slope
	local c = length * offset:Dot(offset) - start * start - capsule.Radius * capsule.Radius * length
	if c <= 0 and start >= 0 and start <= length then
		return 0
	end
	local root = b * b - a * c
	if a > 1e-6 and root >= 0 then
		local travel = (-b - math.sqrt(root)) / a
		local height = start + travel * slope
		if travel >= 0 and height >= 0 and height <= length and (not best or travel < best) then
			best = travel
		end
	end
	return best
end

-- O que o disparo acerta em um corpo; nil se passa longe ou fora do alcance. direction é unitária.
function CombatRules.trace(origin: Vector3, direction: Vector3, range: number, body: Body): Hit?
	local distance: number? = nil
	for _, capsule in body.Capsules do
		local travel = enterCapsule(origin, direction, capsule)
		if travel and (not distance or travel < distance) then
			distance = travel
		end
	end
	-- Por trás, ou com uma mão na frente, o disparo encontra o corpo antes do ponto fraco.
	local weakTravel = enterSphere(origin - body.WeakSpot, direction, body.WeakRadius)
	local isWeakSpot = weakTravel ~= nil and (distance == nil or weakTravel <= distance)
	if isWeakSpot then
		distance = weakTravel
	end
	return if distance and distance <= range then { Distance = distance, IsWeakSpot = isWeakSpot } else nil
end

return CombatRules
