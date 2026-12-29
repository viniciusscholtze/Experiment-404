--!strict
--[[
	O corpo do Rastejante em movimento, no mesmo formato do ObserverPose: a partir do estado, da
	velocidade e do tempo, calcula onde fica cada parte. O servidor o usa para os acertos; cada cliente,
	para mover as peças.

	Medido no espaço da criatura: origem no chão, sob o corpo, com a frente em -Z. O quadro de um trecho
	de perna fica na junta de cima, com o -Z ao longo dele.
]]
export type Capsule = { A: Vector3, B: Vector3, Radius: number }
type Posture = { [string]: number }
export type Input = { Pose: string, Elapsed: number, Clock: number, Speed: number }
export type Body = {
	Current: Posture?,
	-- De 0 a 1: em que ponto do passo está.
	Phase: number,
	Speed: number,
	Clock: number,
	Flinch: number,
}
export type Frames = { [string]: CFrame }

local CrawlerPose = {}

local UPPER, LOWER = 1.95, 2.45

-- Quadril no corpo, medido do centro do peito, e pé no chão. Group: as pernas que pisam juntas.
type Leg = { Side: number, Hip: Vector3, Foot: Vector3, Group: number, IsFront: boolean }
local LEGS: { Leg } = {
	{ Side = -1, Hip = Vector3.new(-0.62, 0, -0.75), Foot = Vector3.new(-1.75, 0, -2.7), Group = 0, IsFront = true },
	{ Side = 1, Hip = Vector3.new(0.62, 0, -0.75), Foot = Vector3.new(1.75, 0, -2.7), Group = 1, IsFront = true },
	{ Side = -1, Hip = Vector3.new(-0.7, -0.05, 0.25), Foot = Vector3.new(-2.35, 0, -0.1), Group = 1, IsFront = false },
	{ Side = 1, Hip = Vector3.new(0.7, -0.05, 0.25), Foot = Vector3.new(2.35, 0, -0.1), Group = 0, IsFront = false },
	{ Side = -1, Hip = Vector3.new(-0.5, -0.05, 1.45), Foot = Vector3.new(-1.85, 0, 2.6), Group = 0, IsFront = false },
	{ Side = 1, Hip = Vector3.new(0.5, -0.05, 1.45), Foot = Vector3.new(1.85, 0, 2.6), Group = 1, IsFront = false },
}

--[[
	Height: altura do peito. Pitch: quanto a frente se ergue, em graus. Shift: avanço do corpo sobre os
	pés. Arch: curva do ventre para baixo. Head*: direção da cabeça, sem depender do corpo. Spread: abertura
	das pernas. Front*: pernas da frente erguidas, avançadas e juntas. Curl: pernas recolhidas contra o
	ventre. Roll: corpo virado. Scan e Tilt: quanto a cabeça procura, aos trancos, a cada Beat segundos.
]]
local BASE: Posture = {
	Height = 1.35, Pitch = 4, Shift = 0, Arch = 10,
	HeadPitch = -6, HeadYaw = 0, Jaw = 6,
	Spread = 1, FrontLift = 0, FrontReach = 0, FrontClose = 0, Curl = 0, Roll = 0,
	Step = 1, Bob = 0.07, Scan = 0, Tilt = 0, Beat = 1, Tremble = 0, Breath = 1, Rate = 9,
}

local function posture(changes: Posture): Posture
	local result = table.clone(BASE)
	for name, value in changes do
		assert(result[name], name)
		result[name] = value
	end
	return result
end

local POSTURES: { [string]: Posture } = {
	Sleeping = posture({ Height = 0.78, Pitch = -4, Spread = 0.72, HeadPitch = -30, Jaw = 0, Breath = 1.8, Rate = 3, Step = 0 }),
	-- Imóvel, à escuta: a cabeça gira aos trancos.
	Listening = posture({ Height = 1.15, Scan = 55, Beat = 0.9, Tilt = 24, Jaw = 0 }),
	Walking = posture({ Scan = 14, Beat = 1.3 }),
	Investigating = posture({ Height = 1.15, HeadPitch = -2, Scan = 10, Beat = 0.6, Rate = 11 }),
	-- Ergue a frente, com as patas no ar.
	Suspicious = posture({ Height = 1.6, Pitch = 20, HeadPitch = 6, FrontLift = 1, FrontClose = 0.2, Tilt = 32, Beat = 0.7, Jaw = 12, Rate = 10 }),
	Searching = posture({ Height = 0.98, HeadPitch = -18, Scan = 65, Beat = 0.45, Tilt = 12 }),
	Chasing = posture({ Height = 1.12, Pitch = 1, HeadPitch = 2, Jaw = 30, Bob = 0.12, Rate = 13, Breath = 2.5 }),
	AttackWindup = posture({ Height = 1.65, Pitch = 40, HeadPitch = 12, Jaw = 46, FrontLift = 2.9, FrontReach = 0.5, FrontClose = 0.1, Rate = 15, Step = 0.3 }),
	AttackStrike = posture({ Height = 1.15, Pitch = -4, Shift = -0.9, HeadPitch = 0, Jaw = 54, FrontLift = 0.35, FrontReach = -1.1, FrontClose = 0.55, Rate = 24, Step = 0.3 }),
	-- Sob a luz: recua e cobre a cabeça.
	Dazzled = posture({ Height = 0.95, Pitch = 14, Shift = 0.8, HeadPitch = -42, Jaw = 20, FrontLift = 1.9, FrontReach = 1.1, FrontClose = 0.85, Tremble = 0.7, Rate = 15 }),
	Fleeing = posture({ Height = 0.98, Pitch = -2, HeadPitch = -14, Jaw = 12, Bob = 0.12, Rate = 13 }),
	-- Caído sobre o ventre, com a cabeça jogada para trás: a boca fica à mostra.
	Stunned = posture({ Height = 0.68, Pitch = 2, Spread = 1.12, HeadPitch = 24, Jaw = 40, Tremble = 1, Breath = 3, Rate = 12, Step = 0 }),
	-- De costas, com as patas encolhidas.
	Down = posture({ Height = 0.72, Pitch = 0, Arch = 0, Roll = 180, HeadPitch = 10, Jaw = 34, Curl = 1, Breath = 0, Rate = 7, Step = 0 }),
	-- Dentro de um duto, ou passando pela grade.
	Squeezed = posture({ Height = 0.82, Pitch = 0, Arch = 2, HeadPitch = 0, Spread = 0.5, Jaw = 0, Rate = 10 }),
}

local ALIASES: { [string]: string } = {
	Entering = "Squeezed", Emerging = "Squeezed", Hidden = "Squeezed", Rattling = "Squeezed",
}
local STRIKE_AT = 0.26
local RISE_AT = 0.9
local STILL_SPEED = 1
local ROLL_RATE = 5
local FLOOR_GAP = 0.04

-- Quanto dura passar pela grade, e de onde a onde o corpo vai, à frente da parede.
CrawlerPose.PASS_SECONDS = 0.9
CrawlerPose.DUCT_FRONT = 3.6
local DUCT_BEHIND = -3.4

-- Um sorteio fixo por número, igual no servidor e nos clientes; de -1 a 1.
local function scatter(seed: number): number
	return (math.sin(seed * 12.9898) * 43758.5453) % 1 * 2 - 1
end

-- Muda de repente a cada beat segundos e fica parado até o próximo.
local function jerk(clock: number, beat: number, salt: number): number
	local step = math.floor(clock / beat)
	local blend = math.clamp((clock - step * beat) / 0.12, 0, 1)
	blend = blend * blend * (3 - 2 * blend)
	return scatter(step % 997 + salt - 1) * (1 - blend) + scatter(step % 997 + salt) * blend
end

local function choosePosture(input: Input): Posture
	local pose, elapsed = input.Pose, input.Elapsed
	if pose == "Attacking" then
		return if elapsed < STRIKE_AT then POSTURES.AttackWindup else POSTURES.AttackStrike
	elseif pose == "Rising" then
		return if elapsed < RISE_AT then POSTURES.Down else POSTURES.Stunned
	elseif pose == "Patrolling" or pose == "Returning" then
		return if input.Speed < STILL_SPEED then POSTURES.Listening else POSTURES.Walking
	elseif pose == "Fleeing" and input.Speed < STILL_SPEED then
		return POSTURES.Sleeping
	end
	return POSTURES[ALIASES[pose] or pose] or POSTURES.Walking
end

local function getStride(speed: number): number
	return 2.4 + 0.16 * speed
end

function CrawlerPose.new(): Body
	return { Current = nil, Phase = 0, Speed = 0, Clock = 0, Flinch = 0 }
end

function CrawlerPose.flinch(body: Body)
	body.Flinch = 1
end

function CrawlerPose.step(body: Body, input: Input, dt: number)
	local target = choosePosture(input)
	body.Clock = input.Clock
	local current = body.Current
	if not current then
		body.Current = table.clone(target)
		body.Speed = input.Speed
		return
	end
	local blend = 1 - math.exp(-target.Rate * dt)
	for name, value in target do
		current[name] += (value - current[name]) * blend
	end
	-- Virar o corpo inteiro leva mais tempo que o resto.
	local turned = 1 - math.exp(-math.min(target.Rate, ROLL_RATE) * dt)
	for _, name in { "Roll", "Curl" } do
		current[name] += (target[name] - current[name]) * (turned - blend) / (1 - blend)
	end
	-- O ritmo dos trancos não passa por valores intermediários: a cabeça tremeria.
	current.Beat = target.Beat
	body.Speed += (input.Speed - body.Speed) * (1 - math.exp(-12 * dt))
	body.Phase = (body.Phase + body.Speed * dt / getStride(body.Speed)) % 1
	body.Flinch *= math.exp(-7 * dt)
end

local function turn(pitch: number, yaw: number, roll: number): CFrame
	return CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(pitch), 0, math.rad(roll))
end

-- Onde está o pé em um ponto do passo: para trás com o chão, para a frente no ar.
local function getFootStep(phase: number, speed: number): (number, number)
	local contact = math.clamp(0.6 - 0.01 * speed, 0.38, 0.6)
	local travel = getStride(speed) * contact
	if phase < contact then
		return travel * (phase / contact - 0.5), 0
	end
	local through = (phase - contact) / (1 - contact)
	local smooth = through * through * (3 - 2 * through)
	return travel * (0.5 - smooth), (0.45 + 0.02 * speed) * math.sin(math.pi * through)
end

-- Um quadro em from, com o -Z apontando para to.
local function aim(from: Vector3, to: Vector3): CFrame
	local direction = (to - from).Unit
	local side = if math.abs(direction.Y) > 0.98 then Vector3.new(0, 0, 1) else Vector3.new(0, 1, 0)
	local right = direction:Cross(side).Unit
	return CFrame.fromMatrix(from, right, right:Cross(direction), -direction)
end

-- Direções da coxa e da canela para o pé alcançar goal, com o joelho para o lado de pole.
local function reach(hip: Vector3, goal: Vector3, pole: Vector3): (Vector3, Vector3)
	local offset = goal - hip
	local distance = math.clamp(offset.Magnitude, 0.7, (UPPER + LOWER) * 0.995)
	local along = offset.Unit
	local toward = pole - along * pole:Dot(along)
	toward = if toward.Magnitude > 1e-3 then toward.Unit else Vector3.new(0, 0, 1)
	local x = (UPPER * UPPER - LOWER * LOWER + distance * distance) / (2 * distance)
	local y = math.sqrt(math.max(0, UPPER * UPPER - x * x))
	local upper = (along * x + toward * y).Unit
	return upper, (along * distance - upper * UPPER).Unit
end

-- Levanta a direção de um trecho o bastante para a ponta dele não entrar no chão.
local function keepAbove(from: Vector3, direction: Vector3, length: number): Vector3
	local least = math.clamp((FLOOR_GAP - from.Y) / length, -1, 1)
	local flat = direction * Vector3.new(1, 0, 1)
	if direction.Y >= least or flat.Magnitude < 1e-3 then
		return direction
	end
	return flat.Unit * math.sqrt(1 - least * least) + Vector3.new(0, least, 0)
end

function CrawlerPose.solve(body: Body): Frames
	local p = body.Current or POSTURES.Listening
	local clock, speed = body.Clock, body.Speed
	local walking = math.clamp(speed / 3, 0, 1) * p.Step
	local wave = body.Phase * 2 * math.pi
	local flinch = body.Flinch
	local breath = math.sin(clock * 2.6) * p.Breath
	local frames: Frames = {}

	local bob = p.Bob * walking * math.cos(wave * 2)
	local tremble = p.Tremble * math.sin(clock * 37)
	local sway = 5 * walking * math.sin(wave)
	-- De lado, no meio da volta, o corpo sobe para as pernas caberem.
	local turned = math.abs(math.sin(math.rad(p.Roll)))
	-- E as pernas ficam encolhidas até ele acabar de se virar.
	local curl = math.max(p.Curl, math.min(1, 1.6 * turned ^ 1.5))
	local lift = 1.4 * turned
	local chest = CFrame.new(0, p.Height + bob + lift + flinch * 0.12, p.Shift - 0.4)
		* CFrame.Angles(0, 0, math.rad(p.Roll))
		* turn(p.Pitch - flinch * 14, sway + tremble * 2, 3 * walking * math.sin(wave) + tremble * 3)
	frames.Chest = chest
	-- O corpo serpenteia: cada trecho segue o anterior com atraso. Erguida a frente, o ventre fica baixo.
	local waist = chest * CFrame.new(0, 0, 0.85) * turn(p.Arch * 0.5 - p.Pitch * 0.45, -sway * 1.5, 0)
	frames.Waist = waist
	frames.Abdomen = waist * CFrame.new(0, 0, 0.85) * turn(p.Arch * 0.5 - p.Pitch * 0.4 + breath * 1.2, -sway * 1.7, 0)

	local yaw = p.HeadYaw + p.Scan * jerk(clock, p.Beat, 3) - sway * 0.6
	local roll = p.Tilt * jerk(clock, p.Beat, 57) + tremble * 6 + flinch * 16
	local neck = chest * CFrame.new(0, 0.1, -0.85) * turn((p.HeadPitch - p.Pitch) * 0.45, yaw * 0.4, roll * 0.3)
	frames.Neck = neck
	frames.Head = neck * CFrame.new(0, 0, -0.7) * turn((p.HeadPitch - p.Pitch) * 0.55 + flinch * 20, yaw * 0.6, roll * 0.7)
	local jaw = p.Jaw + breath * 1.5 + flinch * 20
	frames.LeftJaw = frames.Head * CFrame.new(-0.2, -0.14, -0.35) * turn(-jaw * 0.35, jaw, 0)
	frames.RightJaw = frames.Head * CFrame.new(0.2, -0.14, -0.35) * turn(-jaw * 0.35, -jaw, 0)

	for index, leg in LEGS do
		local parent = if index > 4 then waist * CFrame.new(0, 0, -0.85) else chest
		local hip = parent * leg.Hip
		local z, raised = getFootStep((body.Phase + 0.5 * leg.Group) % 1, math.max(speed, 3))
		local foot = Vector3.new(leg.Foot.X * p.Spread, 0.05 + raised * walking, leg.Foot.Z + z * walking)
		if leg.IsFront then
			foot = Vector3.new(
				foot.X * (1 - p.FrontClose),
				foot.Y + p.FrontLift + 0.12 * p.FrontLift * math.sin(clock * 5 + index * 2),
				foot.Z + p.FrontReach
			)
		end
		foot += Vector3.new(tremble * 0.08 * leg.Side, math.abs(tremble) * 0.05, 0)
		-- O joelho fica acima do corpo, como o de uma aranha.
		local upper, lower = reach(hip, foot, Vector3.new(leg.Side * 0.55, 1, 0))
		if curl > 0.001 then
			-- Encolhida contra o ventre: a posição é fixa no corpo, seja qual for o lado para que ele está.
			local along = if leg.IsFront then -0.5 else 0.5
			local twitch = 0.06 * math.sin(clock * 9 + index)
			local tuckedUpper = parent:VectorToWorldSpace(Vector3.new(leg.Side * 0.7, -0.6 + twitch, along))
			local tuckedLower = parent:VectorToWorldSpace(Vector3.new(-leg.Side * 0.62, -0.75, -along * 0.4))
			upper = upper:Lerp(tuckedUpper, curl).Unit
			lower = lower:Lerp(tuckedLower, curl).Unit
		end
		upper = keepAbove(hip, upper, UPPER)
		local knee = hip + upper * UPPER
		lower = keepAbove(knee, lower, LOWER)
		frames[`Leg{index}Upper`] = aim(hip, knee)
		frames[`Leg{index}Lower`] = aim(knee, knee + lower * LOWER)
	end
	return frames
end

-- A boca, que também é por onde ela "vê": o som chega ali.
local MOUTH = Vector3.new(0, -0.1, -0.62)

function CrawlerPose.getEye(frames: Frames): CFrame
	return frames.Head * CFrame.new(MOUTH)
end

function CrawlerPose.getCapsules(frames: Frames): { Capsule }
	return {
		{ A = frames.Chest * Vector3.new(0, 0, -0.5), B = frames.Chest * Vector3.new(0, 0, 0.6), Radius = 0.78 },
		{ A = frames.Waist.Position, B = frames.Abdomen * Vector3.new(0, 0, 0.9), Radius = 0.62 },
		{ A = frames.Head * Vector3.new(0, 0.05, 0.3), B = frames.Head * Vector3.new(0, 0.05, -0.3), Radius = 0.42 },
		{ A = frames.Leg1Upper.Position, B = frames.Leg1Lower.Position, Radius = 0.26 },
		{ A = frames.Leg2Upper.Position, B = frames.Leg2Lower.Position, Radius = 0.26 },
	}
end

-- Onde fica o chão da criatura enquanto passa pela grade de um duto. Só a parte à frente da parede
-- aparece. duct: no chão, junto à parede, com o -Z para dentro da sala.
function CrawlerPose.getDuctFloor(duct: CFrame, pose: string, elapsed: number): CFrame
	local through = math.clamp(elapsed / CrawlerPose.PASS_SECONDS, 0, 1)
	local front, behind = CrawlerPose.DUCT_FRONT, DUCT_BEHIND
	if pose == "Entering" then
		return duct * CFrame.new(0, 0, -(front + (behind - front) * through)) * CFrame.Angles(0, math.pi, 0)
	elseif pose == "Emerging" then
		return duct * CFrame.new(0, 0, -(behind + (front - behind) * through))
	end
	return duct * CFrame.new(0, 0, -behind)
end

CrawlerPose.Postures = POSTURES
CrawlerPose.LegLengths = table.freeze({ UPPER, LOWER })

return CrawlerPose
