--!strict
--[[
	Ruídos que as criaturas ouvem. Quem faz barulho chama emit; as criaturas perguntam o que ouvem com
	hear. Um ruído vale por NoiseConfig.LifetimeSeconds.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NoiseConfig = require(ReplicatedStorage.Configurations.NoiseConfig)

-- Source: quem fez o barulho, que não o ouve como algo a investigar.
type Noise = { Position: Vector3, Radius: number, At: number, Source: Instance? }

local NoiseService = {}

local noises: { Noise } = {}

-- kind é uma chave de NoiseConfig.Radius. factor multiplica o alcance, para quem faz menos barulho.
function NoiseService.emit(position: Vector3, kind: string, source: Instance?, factor: number?)
	local radius = (NoiseConfig.Radius :: any)[kind]
	assert(radius, `ruído desconhecido: {kind}`)
	table.insert(noises, { Position = position, Radius = radius * (factor or 1), At = os.clock(), Source = source })
end

-- Ruídos que chegam a quem está em position, com a distância de cada um, fora os do próprio listener.
-- factor multiplica o alcance, para quem ouve melhor que os outros.
function NoiseService.hear(position: Vector3, listener: Instance?, factor: number?): { { Position: Vector3, Distance: number } }
	local now = os.clock()
	local heard = {}
	for index = #noises, 1, -1 do
		local noise = noises[index]
		if now - noise.At > NoiseConfig.LifetimeSeconds then
			table.remove(noises, index)
		else
			local distance = (noise.Position - position).Magnitude
			if distance <= noise.Radius * (factor or 1) and (listener == nil or noise.Source ~= listener) then
				table.insert(heard, { Position = noise.Position, Distance = distance })
			end
		end
	end
	return heard
end

function NoiseService.clear()
	table.clear(noises)
end

return NoiseService
