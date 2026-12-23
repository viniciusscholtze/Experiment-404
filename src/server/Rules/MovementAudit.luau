--!strict
--[[
	Detecta deslocamento impossível. No Roblox o cliente controla o próprio personagem, então o
	servidor confere se a distância percorrida cabe na velocidade permitida.

	Funciona como um saldo: o tempo credita distância, e o movimento a gasta. O saldo acumulado
	absorve atrasos da conexão, em que vários passos chegam de uma vez. Só a distância
	horizontal conta, porque quedas são legítimas.

	Cada passo é Normal (cabe na velocidade), Burst (só cabe no saldo acumulado) ou Refused. Depois
	de uma recusa, o personagem deve voltar ao último passo Normal: um salto pode aparecer para o
	servidor como uma sequência de Bursts antes de ser recusado.
]]
local MovementAudit = {}
MovementAudit.__index = MovementAudit

export type Config = {
	read Tolerance: number,
	read BurstSeconds: number,
}

export type Verdict = "Normal" | "Burst" | "Refused"

export type MovementAudit = typeof(setmetatable(
	{} :: {
		_config: Config,
		_x: number,
		_z: number,
		-- Último passo Normal.
		_safeX: number,
		_safeZ: number,
		-- nil: saldo cheio, qualquer que seja a velocidade.
		_budget: number?,
	},
	MovementAudit
))

function MovementAudit.new(config: Config, x: number, z: number): MovementAudit
	return setmetatable({
		_config = config,
		_x = x,
		_z = z,
		_safeX = x,
		_safeZ = z,
		_budget = nil :: number?,
	}, MovementAudit)
end

function MovementAudit.step(self: MovementAudit, x: number, z: number, seconds: number, speed: number): Verdict
	local credit = speed * self._config.Tolerance
	local limit = credit * self._config.BurstSeconds
	local budget = math.min(limit, (self._budget or limit) + credit * seconds)
	local distance = math.sqrt((x - self._x) ^ 2 + (z - self._z) ^ 2)
	-- A comparação invertida também recusa NaN.
	if not (distance <= budget) then
		self._budget = 0
		self._x, self._z = self._safeX, self._safeZ
		return "Refused"
	end
	self._budget = budget - distance
	self._x, self._z = x, z
	if distance > credit * seconds then
		return "Burst"
	end
	self._safeX, self._safeZ = x, z
	return "Normal"
end

-- Para quando o próprio servidor move o personagem.
function MovementAudit.moveTo(self: MovementAudit, x: number, z: number)
	self._x, self._z = x, z
	self._safeX, self._safeZ = x, z
	self._budget = nil
end

return MovementAudit
