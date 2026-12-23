--!strict
--[[
	Regras do combate, sem tocar no mundo: quando uma arma pode disparar, para onde o disparo vai e o
	que ele acerta. As criaturas são cápsulas em pé, com um ponto fraco.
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

export type Body = {
	-- Eixo do corpo, do chão ao topo.
	Feet: Vector3,
	Height: number,
	Radius: number,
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

-- O que o disparo acerta em um corpo; nil se passa longe ou fora do alcance. direction é unitária.
function CombatRules.trace(origin: Vector3, direction: Vector3, range: number, body: Body): Hit?
	-- Onde o disparo passa mais perto do eixo, que é um segmento vertical.
	local bottom = body.Feet + Vector3.new(0, body.Radius, 0)
	local length = math.max(0, body.Height - body.Radius * 2)
	local offset = origin - bottom
	local flat = 1 - direction.Y * direction.Y
	local along = offset:Dot(direction)
	local travel = 0
	if flat > 1e-4 then
		travel = math.max(0, (direction.Y * offset.Y - along) / flat)
	end
	local height = math.clamp(offset.Y + direction.Y * travel, 0, length)
	-- Presa a altura a uma ponta do eixo, o ponto mais próximo do disparo muda.
	travel = math.max(0, (bottom + Vector3.new(0, height, 0) - origin):Dot(direction))
	height = math.clamp(offset.Y + direction.Y * travel, 0, length)
	local gap = (origin + direction * travel - (bottom + Vector3.new(0, height, 0))).Magnitude
	local weakTravel = (body.WeakSpot - origin):Dot(direction)
	local weakGap = (origin + direction * weakTravel - body.WeakSpot).Magnitude
	-- Por trás, o disparo encontra o corpo antes do ponto fraco.
	local isWeakSpot = weakTravel > 0 and weakTravel <= travel and weakGap <= body.WeakRadius
	if gap > body.Radius and not isWeakSpot then
		return nil
	end
	local distance = if isWeakSpot
		then weakTravel
		else math.max(0, travel - math.sqrt(math.max(0, body.Radius ^ 2 - gap ^ 2)))
	return if distance <= range then { Distance = distance, IsWeakSpot = isWeakSpot } else nil
end

return CombatRules
