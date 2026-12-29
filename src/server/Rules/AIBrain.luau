--!strict
--[[
	Máquina de estados de um experimento. Recebe o que ele percebe e decide o que fazer; quem anda,
	calcula caminhos e causa dano é o agente (ServerScriptService.AI).

	Estados: Sleeping, Patrolling, Investigating, Suspicious, Chasing, Attacking, Searching,
	Returning, Fleeing e Stunned.

	O Observador só enxerga quem se mexe: alguém parado na frente dele faz a desconfiança cair, a menos
	que esteja muito perto (CloseSense). O Rastejante segue o som (HuntsBySound) e foge da luz (repel).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ExperimentConfig = require(ReplicatedStorage.Configurations.ExperimentConfig)
local Perception = require(ServerScriptService.Rules.Perception)

local AIBrain = {}

export type State =
	"Sleeping"
	| "Patrolling"
	| "Investigating"
	| "Suspicious"
	| "Chasing"
	| "Attacking"
	| "Searching"
	| "Returning"
	| "Fleeing"
	| "Stunned"

export type Target = {
	Id: number,
	Position: Vector3,
	Distance: number,
	-- Dentro do cone de visão, do alcance e sem parede no meio.
	IsVisible: boolean,
	IsMoving: boolean,
}

export type Noise = { Position: Vector3, Distance: number }

export type Senses = {
	Now: number,
	Position: Vector3,
	Targets: { Target },
	Noises: { Noise },
	-- Ponto de patrulha atual, escolhido pelo agente.
	PatrolPoint: Vector3,
	Home: Vector3,
}

export type Memory = {
	State: State,
	StateSince: number,
	Suspicion: { [number]: number },
	TargetId: number?,
	-- Onde o alvo foi visto se mexendo pela última vez.
	LastSeen: Vector3?,
	LastMovedAt: number,
	LastVisibleAt: number,
	InvestigatePoint: Vector3?,
	WakeAt: number,
	StunnedUntil: number,
	-- Atordoamentos seguidos, que duram cada vez menos.
	StunCount: number,
	AttackReadyAt: number,
	-- Até quando fica lento, depois de um golpe.
	RecoveringUntil: number,
	-- Para onde foge, até quando, e até quando ignora ruídos depois disso.
	FleePoint: Vector3?,
	FleeUntil: number,
	CalmUntil: number,
}

export type Decision = {
	-- Para onde andar, e a que velocidade; nil fica parado.
	MoveTo: Vector3?,
	Speed: number,
	-- Para onde olhar.
	FaceTo: Vector3?,
	-- Quem atingir neste instante.
	HitTargetId: number?,
}

local ARRIVE_DISTANCE = 3
-- Um ruído a menos disto do alvo é dele.
local TARGET_NOISE_DISTANCE = 10
-- Depois de uma fuga, por quanto tempo nenhum ruído a traz de volta.
local CALM_SECONDS = 4

function AIBrain.new(now: number, profile: ExperimentConfig.Profile): Memory
	return {
		State = "Sleeping",
		StateSince = now,
		Suspicion = {},
		TargetId = nil,
		LastSeen = nil,
		LastMovedAt = now,
		LastVisibleAt = now,
		InvestigatePoint = nil,
		WakeAt = now + profile.SleepSeconds,
		StunnedUntil = 0,
		StunCount = 0,
		AttackReadyAt = 0,
		RecoveringUntil = 0,
		FleePoint = nil,
		FleeUntil = 0,
		CalmUntil = 0,
	}
end

local function enter(memory: Memory, state: State, now: number)
	if memory.State ~= state then
		memory.State = state
		memory.StateSince = now
	end
end

local function flatDistance(a: Vector3, b: Vector3): number
	return ((a - b) * Vector3.new(1, 0, 1)).Magnitude
end

local function findTarget(senses: Senses, id: number?): Target?
	for _, target in senses.Targets do
		if target.Id == id then
			return target
		end
	end
	return nil
end

-- Atualiza a desconfiança de cada um e retorna o mais suspeito.
local function updateSuspicion(memory: Memory, senses: Senses, dt: number, profile: ExperimentConfig.Profile): Target?
	local best: Target? = nil
	local bestValue = 0
	local present: { [number]: boolean } = {}
	for _, target in senses.Targets do
		present[target.Id] = true
		local value = memory.Suspicion[target.Id] or 0
		local isNoticed = target.IsVisible and (target.IsMoving or target.Distance <= profile.CloseSense)
		if isNoticed then
			value += profile.SuspicionGain * Perception.getProximityFactor(target.Distance, profile.VisionRange) * dt
		else
			value -= profile.SuspicionDecay * dt
		end
		value = math.clamp(value, 0, profile.ChaseAt)
		memory.Suspicion[target.Id] = value
		if value > bestValue then
			best, bestValue = target, value
		end
	end
	for id in table.clone(memory.Suspicion) do
		if not present[id] then
			memory.Suspicion[id] = nil
		end
	end
	return best
end

local function nearestNoise(senses: Senses): Noise?
	local best: Noise? = nil
	for _, noise in senses.Noises do
		if not best or noise.Distance < best.Distance then
			best = noise
		end
	end
	return best
end

local function hearsNear(senses: Senses, position: Vector3): boolean
	for _, noise in senses.Noises do
		if flatDistance(noise.Position, position) <= TARGET_NOISE_DISTANCE then
			return true
		end
	end
	return false
end

local function loseTrack(memory: Memory)
	memory.Suspicion = {}
	memory.TargetId = nil
	memory.InvestigatePoint = nil
end

local function incapacitate(memory: Memory, now: number, seconds: number)
	memory.StunnedUntil = math.max(memory.StunnedUntil, now + seconds)
	-- Ao voltar a si, ela perdeu o rastro de todos: é a chance de fugir.
	loseTrack(memory)
	enter(memory, "Stunned", now)
end

-- Atordoa por alguns segundos; repetido em seguida, dura cada vez menos.
function AIBrain.stun(memory: Memory, now: number, seconds: number)
	if now - memory.StunnedUntil > ExperimentConfig.StunFalloffResetSeconds then
		memory.StunCount = 0
	end
	incapacitate(memory, now, seconds * ExperimentConfig.StunFalloff ^ memory.StunCount)
	memory.StunCount += 1
end

-- Derruba por um tempo fixo, sem contar como atordoamento.
function AIBrain.knockDown(memory: Memory, now: number, seconds: number)
	incapacitate(memory, now, seconds)
end

-- Faz fugir para point e ficar lá, sem atacar nem perseguir ninguém, por alguns segundos.
function AIBrain.repel(memory: Memory, now: number, point: Vector3, seconds: number)
	if memory.State == "Stunned" then
		return
	end
	loseTrack(memory)
	memory.FleePoint = point
	memory.FleeUntil = now + seconds
	memory.CalmUntil = memory.FleeUntil + CALM_SECONDS
	enter(memory, "Fleeing", now)
end

-- Algo a atingiu, vindo de from: ela vai até lá, agora ou quando se recuperar.
function AIBrain.alert(memory: Memory, now: number, from: Vector3)
	if memory.State == "Chasing" or memory.State == "Attacking" or memory.State == "Fleeing" then
		return
	end
	memory.InvestigatePoint = from
	if memory.State ~= "Stunned" then
		enter(memory, "Investigating", now)
	end
end

function AIBrain.step(memory: Memory, senses: Senses, dt: number, profile: ExperimentConfig.Profile): Decision
	local now = senses.Now
	local stay: Decision = { MoveTo = nil, Speed = 0, FaceTo = nil, HitTargetId = nil }

	if memory.State == "Stunned" then
		if now < memory.StunnedUntil then
			return stay
		end
		enter(memory, "Searching", now)
	end

	if memory.State == "Fleeing" then
		if now < memory.FleeUntil then
			local point = memory.FleePoint
			if point and flatDistance(senses.Position, point) > ARRIVE_DISTANCE then
				return { MoveTo = point, Speed = profile.ChaseSpeed, FaceTo = point, HitTargetId = nil }
			end
			return stay
		end
		enter(memory, "Patrolling", now)
	end

	local suspect = updateSuspicion(memory, senses, dt, profile)
	local suspicion = if suspect then memory.Suspicion[suspect.Id] else 0
	local noise = if now < memory.CalmUntil then nil else nearestNoise(senses)

	if memory.State == "Sleeping" then
		local isDisturbed = noise ~= nil or suspicion >= profile.SuspiciousAt
		if now < memory.WakeAt and not isDisturbed then
			return stay
		end
		enter(memory, "Patrolling", now)
	end

	-- Perseguição e ataque têm prioridade sobre tudo.
	if memory.State == "Chasing" or memory.State == "Attacking" then
		local target = findTarget(senses, memory.TargetId)
		if target and target.IsVisible and (target.IsMoving or target.Distance <= profile.CloseSense) then
			memory.LastSeen = target.Position
			memory.LastMovedAt = now
		end
		if target and target.IsVisible then
			memory.LastVisibleAt = now
		elseif target and profile.HuntsBySound and hearsNear(senses, target.Position) then
			-- Não o vê, mas ouve os passos: vai atrás.
			memory.LastSeen = target.Position
			memory.LastMovedAt = now
			memory.LastVisibleAt = now
		elseif target and now - memory.LastVisibleAt <= profile.TrackSeconds then
			-- Acabou de dobrar uma esquina: ele percebe para onde a pessoa foi.
			memory.LastSeen = target.Position
			memory.LastMovedAt = now
		end
		local isForgotten: boolean
		if not target then
			isForgotten = true
		elseif target.IsVisible then
			isForgotten = now - memory.LastMovedAt > profile.FreezeForgetSeconds
		else
			-- Vai até onde o viu pela última vez antes de desistir.
			isForgotten = now - memory.LastVisibleAt > profile.LoseSeconds
				or flatDistance(senses.Position, memory.LastSeen or senses.Position) < ARRIVE_DISTANCE
		end

		if memory.State == "Attacking" then
			if now - memory.StateSince < profile.AttackWindup then
				-- Prepara o golpe avançando: parado, quem apenas anda já teria saído do alcance.
				local goal = if target and target.IsVisible then target.Position else nil
				return { MoveTo = goal, Speed = profile.LungeSpeed, FaceTo = goal, HitTargetId = nil }
			end
			memory.AttackReadyAt = now + profile.AttackCooldown
			memory.RecoveringUntil = now + profile.RecoverSeconds
			enter(memory, "Chasing", now)
			local isInReach = target ~= nil and target.Distance <= profile.AttackRange + 1.5
			return {
				MoveTo = nil,
				Speed = 0,
				FaceTo = if target then target.Position else nil,
				HitTargetId = if isInReach then memory.TargetId else nil,
			}
		end

		if isForgotten then
			memory.Suspicion[memory.TargetId or 0] = 0
			-- Os outros, se houver, são avaliados na próxima decisão.
			suspect, suspicion = nil, 0
			memory.TargetId = nil
			memory.InvestigatePoint = memory.LastSeen
			enter(memory, "Searching", now)
		elseif target and target.Distance <= profile.AttackRange and now >= memory.AttackReadyAt then
			enter(memory, "Attacking", now)
			return { MoveTo = target.Position, Speed = profile.LungeSpeed, FaceTo = target.Position, HitTargetId = nil }
		else
			local goal = if target and target.IsVisible then target.Position else memory.LastSeen
			local isClose = target ~= nil and target.Distance < profile.AttackRange * 2
			local speed = if isClose then profile.LungeSpeed else profile.ChaseSpeed
			return {
				MoveTo = goal,
				Speed = if now < memory.RecoveringUntil then profile.PatrolSpeed else speed,
				FaceTo = goal,
				HitTargetId = nil,
			}
		end
	end

	if suspect and suspicion >= profile.ChaseAt then
		memory.TargetId = suspect.Id
		memory.LastSeen = suspect.Position
		memory.LastMovedAt = now
		memory.LastVisibleAt = now
		enter(memory, "Chasing", now)
		return { MoveTo = suspect.Position, Speed = profile.ChaseSpeed, FaceTo = suspect.Position, HitTargetId = nil }
	end

	-- Desconfiado: chega perto devagar, encarando, à espera de um movimento.
	if suspect and suspicion >= profile.SuspiciousAt then
		enter(memory, "Suspicious", now)
		-- Onde o viu; se a pessoa se escondeu, é lá que ele vai procurar.
		memory.InvestigatePoint = suspect.Position
		if suspect.IsVisible and suspect.Distance > profile.InspectDistance then
			return { MoveTo = suspect.Position, Speed = profile.PatrolSpeed, FaceTo = suspect.Position, HitTargetId = nil }
		end
		return { MoveTo = nil, Speed = 0, FaceTo = suspect.Position, HitTargetId = nil }
	end
	if memory.State == "Suspicious" then
		-- Não se mexeu até ele perder o interesse: vai embora, sem esbarrar em quem ficou parado.
		if suspect == nil or suspect.IsVisible then
			memory.InvestigatePoint = nil
		end
		enter(memory, "Searching", now)
	end

	if noise then
		memory.InvestigatePoint = noise.Position
		enter(memory, "Investigating", now)
	end

	if memory.State == "Investigating" then
		local point = memory.InvestigatePoint
		if point and flatDistance(senses.Position, point) > ARRIVE_DISTANCE then
			return { MoveTo = point, Speed = profile.InvestigateSpeed, FaceTo = point, HitTargetId = nil }
		end
		enter(memory, "Searching", now)
	end

	if memory.State == "Searching" then
		local point = memory.InvestigatePoint
		if point and flatDistance(senses.Position, point) > ARRIVE_DISTANCE then
			return { MoveTo = point, Speed = profile.InvestigateSpeed, FaceTo = point, HitTargetId = nil }
		end
		memory.InvestigatePoint = nil
		if now - memory.StateSince < profile.SearchSeconds then
			-- Gira devagar, olhando em volta.
			local angle = (now - memory.StateSince) * 1.2
			local look = senses.Position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 10
			return { MoveTo = nil, Speed = 0, FaceTo = look, HitTargetId = nil }
		end
		enter(memory, "Returning", now)
	end

	if memory.State == "Returning" then
		if flatDistance(senses.Position, senses.Home) > ARRIVE_DISTANCE * 2 then
			return { MoveTo = senses.Home, Speed = profile.PatrolSpeed, FaceTo = senses.Home, HitTargetId = nil }
		end
		enter(memory, "Patrolling", now)
	end

	enter(memory, "Patrolling", now)
	return { MoveTo = senses.PatrolPoint, Speed = profile.PatrolSpeed, FaceTo = senses.PatrolPoint, HitTargetId = nil }
end

return AIBrain
