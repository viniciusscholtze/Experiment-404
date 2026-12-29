--!strict
-- Contas de percepção das criaturas, sem acesso ao mundo: quem fornece raios e posições é o serviço.
local Perception = {}

-- O alvo está dentro do cone de visão? lookX/lookZ é a direção do olhar, no plano.
function Perception.isInFieldOfView(
	lookX: number,
	lookZ: number,
	toX: number,
	toZ: number,
	fieldOfView: number
): boolean
	local lookLength = math.sqrt(lookX * lookX + lookZ * lookZ)
	local toLength = math.sqrt(toX * toX + toZ * toZ)
	if toLength < 1e-6 then
		return true
	end
	if lookLength < 1e-6 then
		return false
	end
	local cosine = (lookX * toX + lookZ * toZ) / (lookLength * toLength)
	return cosine >= math.cos(math.rad(fieldOfView / 2))
end

-- Fator da desconfiança pela distância: 1 até 10 studs, caindo até 0,65 no limite da visão.
function Perception.getProximityFactor(distance: number, range: number): number
	if distance <= 10 then
		return 1
	end
	local t = math.clamp((distance - 10) / math.max(range - 10, 1), 0, 1)
	return 1 - 0.35 * t
end

return Perception
