--!strict
-- Estados de vida de um jogador na missão: de pé, derrubado e eliminado.
local LifeRules = {}

export type State = "Alive" | "Downed" | "Eliminated"

export type Life = {
	State: State,
	-- Quantas vezes já caiu nesta missão.
	Downs: number,
	-- Segundos até ser eliminado, enquanto derrubado.
	BleedLeft: number,
	-- Quantos colegas socorreu.
	Revives: number,
}

export type Config = { read BleedSeconds: { read number } }

-- O que conta para saber se ainda há quem continue a missão.
export type Member = { State: State, HasKit: boolean }

function LifeRules.new(): Life
	return { State = "Alive", Downs = 0, BleedLeft = 0, Revives = 0 }
end

-- Um golpe fatal. Retorna false se o jogador não pode mais ser derrubado e deve morrer.
function LifeRules.knockDown(life: Life, config: Config): boolean
	local seconds = config.BleedSeconds[life.Downs + 1]
	if life.State ~= "Alive" or not seconds then
		return false
	end
	life.State = "Downed"
	life.Downs += 1
	life.BleedLeft = seconds
	return true
end

-- O tempo para enquanto alguém presta socorro. Retorna true quando ele se esgota.
function LifeRules.bleed(life: Life, seconds: number, isHelped: boolean): boolean
	if life.State ~= "Downed" or isHelped then
		return false
	end
	life.BleedLeft = math.max(0, life.BleedLeft - seconds)
	return life.BleedLeft <= 0
end

-- Retorna false se ele não estava derrubado.
function LifeRules.revive(life: Life): boolean
	if life.State ~= "Downed" then
		return false
	end
	life.State = "Alive"
	life.BleedLeft = 0
	return true
end

function LifeRules.eliminate(life: Life)
	life.State = "Eliminated"
	life.BleedLeft = 0
end

--[[
	Ninguém mais pode concluir a missão? Um derrubado ainda conta se tiver com que se levantar ou,
	com a retirada a caminho (canCrawlOut), se puder rastejar até ela.
]]
function LifeRules.isTeamLost(members: { Member }, canCrawlOut: boolean): boolean
	for _, member in members do
		if member.State == "Alive" or (member.State == "Downed" and (member.HasKit or canCrawlOut)) then
			return false
		end
	end
	return #members > 0
end

return LifeRules
