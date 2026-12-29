--!strict
--[[
	O corpo do Observador em movimento. A partir do estado, da velocidade e do tempo, calcula onde fica
	cada osso. O servidor usa o mesmo cálculo para saber onde estão o olho e o corpo que os disparos
	acertam, e cada cliente, para mover a malha.

	Tudo é medido no espaço da criatura: origem no chão, entre os pés, com a frente em -Z. O quadro de
	um osso guarda onde a junta está e quanto ela girou desde a pose original, de braços abertos.
]]
export type Capsule = { A: Vector3, B: Vector3, Radius: number }

-- Os números que definem uma postura. Ângulos em graus; inclinar para a frente é positivo.
type Posture = { [string]: number }

export type Input = {
	-- Um dos nomes de POSTURES.
	Pose: string,
	-- Há quanto tempo está nela.
	Elapsed: number,
	-- Relógio comum ao servidor e aos clientes, em segundos.
	Clock: number,
	-- Velocidade no chão, em studs por segundo.
	Speed: number,
}

export type Body = {
	Current: Posture?,
	-- De 0 a 1: em que ponto do passo ele está.
	Phase: number,
	Speed: number,
	Clock: number,
	Flinch: number,
}

export type Frames = { [string]: CFrame }

local ObserverPose = {}

-- Nome, osso de que depende e posição da junta na pose original. Vem do modelo: tools/model/build_observer.py.
local BONES: { { any } } = {
	{ "Pelvis", nil, Vector3.new(0, 3.355, 0) },
	{ "Spine1", "Pelvis", Vector3.new(0, 4.018, 0.059) },
	{ "Spine2", "Spine1", Vector3.new(0, 4.341, 0.09) },
	{ "Spine3", "Spine2", Vector3.new(0, 4.664, 0.08) },
	{ "Spine4", "Spine3", Vector3.new(0, 4.987, 0.063) },
	{ "Chest", "Spine4", Vector3.new(0, 5.309, 0.021) },
	{ "Neck1", "Chest", Vector3.new(0, 6.644, 0.176) },
	{ "Neck2", "Neck1", Vector3.new(0, 6.956, 0.058) },
	{ "Neck3", "Neck2", Vector3.new(0, 7.239, -0.082) },
	{ "Neck4", "Neck3", Vector3.new(0, 7.516, -0.231) },
	{ "Head", "Neck4", Vector3.new(0, 7.789, -0.391) },
	{ "Jaw", "Head", Vector3.new(0, 7.789, -0.391) },
}
-- Os dois lados são simétricos: aqui, o direito.
local SIDE_BONES: { { any } } = {
	{ "Shoulder", "Chest", Vector3.new(0.177, 6.182, 0.319) },
	{ "UpperArm", "Shoulder", Vector3.new(0.965, 6.119, 0.066) },
	{ "Elbow", "UpperArm", Vector3.new(2.4, 6.089, 0.049) },
	{ "ForeArm", "Elbow", Vector3.new(2.539, 6.089, 0.049) },
	{ "Hand", "ForeArm", Vector3.new(4.195, 6.06, 0.013) },
	{ "Index1", "Hand", Vector3.new(4.568, 6.047, -0.103) },
	{ "Index2", "Index1", Vector3.new(4.854, 6.04, -0.135) },
	{ "Middle1", "Hand", Vector3.new(4.558, 6.06, -0.019) },
	{ "Middle2", "Middle1", Vector3.new(4.937, 6.055, -0.019) },
	{ "Ring1", "Hand", Vector3.new(4.549, 6.05, 0.074) },
	{ "Ring2", "Ring1", Vector3.new(4.851, 6.043, 0.082) },
	{ "Pinky1", "Hand", Vector3.new(4.528, 6.025, 0.151) },
	{ "Pinky2", "Pinky1", Vector3.new(4.814, 6.021, 0.184) },
	{ "Thumb1", "Hand", Vector3.new(4.387, 6.018, -0.128) },
	{ "Thumb2", "Thumb1", Vector3.new(4.573, 5.928, -0.335) },
	{ "Thigh", "Pelvis", Vector3.new(0.332, 3.532, 0.002) },
	{ "Knee", "Thigh", Vector3.new(0.332, 1.924, 0.05) },
	{ "Shin", "Knee", Vector3.new(0.332, 1.731, 0.1) },
	{ "Foot", "Shin", Vector3.new(0.332, 0.253, 0.112) },
	{ "Toes", "Foot", Vector3.new(0.344, 0.074, -0.519) },
}
local SIDES = { { Name = "Left", Sign = -1 }, { Name = "Right", Sign = 1 } }
local FINGERS = { "Index", "Middle", "Ring", "Pinky" }
local FINGER_SPREAD = { 9, 2, -5, -12 }

local REST: { [string]: Vector3 } = {}
for _, bone in BONES do
	REST[bone[1]] = bone[3]
end
for _, side in SIDES do
	for _, bone in SIDE_BONES do
		REST[side.Name .. bone[1]] = bone[3] * Vector3.new(side.Sign, 1, 1)
	end
end

-- O centro do olho, medido da junta da cabeça.
local EYE_OFFSET = Vector3.new(0, 0.306, -0.64)
local SOLE_HEIGHT = REST.RightFoot.Y

--[[
	Pelvis*: altura, avanço e inclinação do quadril. Bend: curva das costas. Crane: pescoço esticado para
	a frente. Head*: direção do rosto, sem depender do tronco. Hand*: onde ficam os pulsos (X para fora),
	com L e R somados a cada lado. Elbow*: para onde o cotovelo aponta. Flat: mão
	espalmada no chão. Foot*: pés parados; Split separa
	um do outro. Step: 0 em quem não anda. Swing: balanço dos braços ao andar. Scan e Tilt: quanto a cabeça procura e se inclina
	aos trancos, a cada Beat segundos. Rate: rapidez com que chega à postura.
]]
local STAND: Posture = {
	PelvisY = 2.95, PelvisZ = 0.95, PelvisPitch = 6, PelvisRoll = 0,
	Bend = 38, Twist = 0, Crane = 22,
	HeadPitch = 4, HeadYaw = 0, HeadRoll = 0, Jaw = 0,
	HandX = 1.15, HandY = 1.55, HandZ = -0.35, LeftY = 0, RightY = 0, LeftZ = 0, RightZ = 0,
	Wrist = 12, Curl = 24, Shrug = 0, Flat = 0,
	ElbowX = 0.7, ElbowY = 0, ElbowZ = 1,
	FootX = 0.42, FootY = 0, FootZ = 0.35, FootPitch = 0, Split = 0.25,
	Step = 1, Swing = 0.55, Bob = 0.09, Scan = 0, Tilt = 0, Beat = 2, Shake = 0, Breath = 1, Rate = 7,
}

local function posture(changes: Posture): Posture
	local result = table.clone(STAND)
	for name, value in changes do
		assert(result[name], name)
		result[name] = value
	end
	return result
end

local POSTURES: { [string]: Posture } = {
	-- Agachado, com as mãos no chão e a cabeça baixa.
	Sleeping = posture({
		PelvisY = 1.25, PelvisZ = 1.55, PelvisPitch = 22, Bend = 62, Crane = 8, HeadPitch = 52,
		HandX = 0.95, HandY = 0.16, HandZ = -0.85, LeftZ = 0.45, Flat = 1, Step = 0, Curl = -4,
		ElbowX = 1, ElbowZ = 0.6, FootX = 0.55, FootZ = 1.0, Split = 0.2, Breath = 1.6, Rate = 3,
	}),
	Watching = posture({ Scan = 48, Beat = 1.9, Tilt = 6 }),
	Walking = posture({ PelvisY = 2.82, PelvisPitch = 9, Scan = 16, Beat = 1.4 }),
	Investigating = posture({
		PelvisY = 2.72, PelvisZ = 1.1, PelvisPitch = 12, Bend = 44, Crane = 30, HeadPitch = 8, Swing = 0.75,
		HandZ = -0.7, HandY = 1.7, Scan = 10, Beat = 0.9,
	}),
	-- Endireita o corpo, encara e inclina a cabeça, imóvel.
	Suspicious = posture({
		PelvisY = 3.12, PelvisZ = 0.7, PelvisPitch = 2, Bend = 20, Crane = 26, HeadPitch = 10, HandX = 1.05, HandY = 2.0,
		HandZ = -0.05, Curl = 34, Tilt = 30, Beat = 1.3, Swing = 0.2, Breath = 0.3, Rate = 9,
	}),
	Searching = posture({ PelvisY = 2.6, PelvisZ = 1.25, PelvisPitch = 10, Bend = 48, Crane = 34, Scan = 58, Beat = 0.8, Tilt = 14, Swing = 0.7 }),
	-- Tronco à frente, boca aberta e os braços já esticados para o alvo.
	Chasing = posture({
		PelvisY = 2.72, PelvisZ = 1.3, PelvisPitch = 20, Bend = 36, Crane = 24, HeadPitch = 2, Jaw = 24,
		HandX = 1.05, HandY = 3.9, HandZ = -2.7, LeftY = 0.5, RightY = -0.3, Wrist = -28, Curl = 20,
		ElbowX = 1, ElbowY = -0.5, ElbowZ = 0.3, Swing = 0.75, Bob = 0.16, Rate = 10, Breath = 2.5,
	}),
	AttackWindup = posture({
		PelvisY = 2.9, PelvisZ = 0.7, PelvisPitch = -4, Bend = 8, Crane = 18, HeadPitch = 14, Jaw = 34,
		HandX = 1.5, HandY = 7.3, HandZ = -1.5, Wrist = -40, Curl = 30, Shrug = 28,
		ElbowX = 1, ElbowY = -0.4, ElbowZ = 0.4, Split = 0.7, Swing = 0, Rate = 13,
	}),
	AttackStrike = posture({
		PelvisY = 2.5, PelvisZ = 0.95, PelvisPitch = 22, Bend = 48, Crane = 12, HeadPitch = 6, Jaw = 38,
		HandX = 0.65, HandY = 2.7, HandZ = -3.2, Wrist = 20, Curl = 48,
		ElbowX = 1, ElbowY = 0.2, ElbowZ = 0, Split = 0.9, Swing = 0, Rate = 24,
	}),
	-- Curvado, com as mãos na cabeça.
	Stunned = posture({
		PelvisY = 2.45, PelvisZ = 1.5, PelvisPitch = 14, Bend = 58, Crane = 6, HeadPitch = 46, Jaw = 20,
		HandX = 0.8, HandY = 4.55, HandZ = -1.5, Wrist = -10, Curl = 40,
		ElbowX = 1, ElbowY = -0.7, ElbowZ = -0.2, FootX = 0.55, Split = 0.5, Shake = 1, Breath = 3, Rate = 12,
	}),
	-- De joelhos, a caminho do chão ou de volta.
	Kneeling = posture({
		PelvisY = 1.95, PelvisZ = 0.9, PelvisPitch = 16, Bend = 60, Crane = 0, HeadPitch = 60,
		HandX = 1.1, HandY = 0.16, HandZ = -1.5, Flat = 1, Step = 0, Curl = 0, ElbowX = 1, ElbowZ = 0.4,
		FootZ = 2.5, FootY = 0.4, FootPitch = 120, Split = 0, Rate = 8,
	}),
	Down = posture({
		PelvisY = 0.62, PelvisZ = 1.4, PelvisPitch = 88, Bend = 0, Crane = 0, HeadPitch = 58, HeadRoll = 30, HeadYaw = 30,
		HandX = 1.7, HandY = 0.16, HandZ = -2.4, LeftZ = 2.6, Flat = 1, Step = 0, Curl = 4,
		ElbowX = 1, ElbowY = 0.15, ElbowZ = 0, FootZ = 4.55, FootY = 0.05, FootPitch = 150, FootX = 0.5, Split = -0.2,
		Breath = 0, Rate = 7,
	}),
}

-- Quando o golpe sai, contado do início do ataque.
local STRIKE_AT = 0.26
-- Quando os joelhos cedem e o corpo vai ao chão; e, ao levantar, quando sai do chão.
local COLLAPSE_AT = 0.45
local RISE_AT = 1.1
-- Abaixo disto, em studs por segundo, ele está parado.
local STILL_SPEED = 1
local TURNS = 2 * math.pi

-- Um sorteio fixo por número, igual no servidor e nos clientes; de -1 a 1.
local function scatter(seed: number): number
	return (math.sin(seed * 12.9898) * 43758.5453) % 1 * 2 - 1
end

-- Muda de valor de repente a cada beat segundos e fica parado até o próximo: movimento de ave.
local function jerk(clock: number, beat: number, salt: number): number
	local step = math.floor(clock / beat)
	local into = (clock - step * beat) / 0.16
	local blend = math.clamp(into, 0, 1)
	blend = blend * blend * (3 - 2 * blend)
	return scatter(step % 997 + salt - 1) * (1 - blend) + scatter(step % 997 + salt) * blend
end

local function choosePosture(input: Input): Posture
	local pose, elapsed = input.Pose, input.Elapsed
	if pose == "Attacking" then
		return if elapsed < STRIKE_AT then POSTURES.AttackWindup else POSTURES.AttackStrike
	elseif pose == "Down" then
		return if elapsed < COLLAPSE_AT then POSTURES.Kneeling else POSTURES.Down
	elseif pose == "Rising" then
		return if elapsed < RISE_AT then POSTURES.Kneeling else POSTURES.Searching
	elseif pose == "Patrolling" or pose == "Returning" then
		return if input.Speed < STILL_SPEED then POSTURES.Watching else POSTURES.Walking
	end
	return POSTURES[pose] or POSTURES.Walking
end

-- Quanto ele avança em um ciclo de dois passos.
local function getStride(speed: number): number
	return 2.9 + 0.34 * speed
end

function ObserverPose.new(): Body
	return { Current = nil, Phase = 0, Speed = 0, Clock = 0, Flinch = 0 }
end

function ObserverPose.flinch(body: Body)
	body.Flinch = 1
end

-- Avança o corpo dt segundos em direção à postura do estado.
function ObserverPose.step(body: Body, input: Input, dt: number)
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
	-- O ritmo dos trancos não passa por valores intermediários: a cabeça tremeria.
	current.Beat = target.Beat
	body.Speed += (input.Speed - body.Speed) * (1 - math.exp(-12 * dt))
	body.Phase = (body.Phase + body.Speed * dt / getStride(body.Speed)) % 1
	body.Flinch *= math.exp(-7 * dt)
end

local function turn(pitch: number, yaw: number, roll: number): CFrame
	return CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(-pitch), 0, math.rad(roll))
end

local function basis(direction: Vector3, hinge: Vector3): CFrame
	local x = direction.Unit
	local z = (hinge - x * hinge:Dot(x)).Unit
	return CFrame.fromMatrix(Vector3.zero, x, z:Cross(x), z)
end

-- Um membro de três segmentos, com a dobra dividida entre as duas juntas do meio.
type Limb = { Bones: { string }, Lengths: { number }, Rests: { CFrame }, Reach: number }

local function defineLimb(names: { string }, hinge: Vector3): Limb
	local lengths, rests = {}, {}
	for index = 1, 3 do
		local along = REST[names[index + 1]] - REST[names[index]]
		lengths[index] = along.Magnitude
		rests[index] = basis(along, hinge):Inverse()
	end
	return { Bones = names, Lengths = lengths, Rests = rests, Reach = lengths[1] + lengths[2] + lengths[3] }
end

local LIMBS: { [string]: Limb } = {}
for _, side in SIDES do
	local name = side.Name
	LIMBS[name .. "Arm"] = defineLimb(
		{ name .. "UpperArm", name .. "Elbow", name .. "ForeArm", name .. "Hand" },
		Vector3.new(0, side.Sign, 0)
	)
	LIMBS[name .. "Leg"] = defineLimb(
		{ name .. "Thigh", name .. "Knee", name .. "Shin", name .. "Foot" },
		Vector3.new(-1, 0, 0)
	)
end

-- Leva a ponta do membro até goal, com a dobra apontando para pole. Retorna o giro do último osso.
local function reach(frames: Frames, limb: Limb, start: Vector3, goal: Vector3, pole: Vector3): CFrame
	local offset = goal - start
	local distance = math.clamp(offset.Magnitude, 0.6, limb.Reach * 0.998)
	local along = offset.Unit
	local toward = (pole - along * pole:Dot(along)).Unit
	local a, b, c = limb.Lengths[1], limb.Lengths[2], limb.Lengths[3]
	local low, high = 0, math.rad(165)
	local x, y = 0, 0
	for _ = 1, 14 do
		local bend = (low + high) / 2
		x = a + b * math.cos(bend / 2) + c * math.cos(bend)
		y = b * math.sin(bend / 2) + c * math.sin(bend)
		if x * x + y * y > distance * distance then
			low = bend
		else
			high = bend
		end
	end
	local bend = (low + high) / 2
	local lift = math.atan2(y, x)
	local hinge = toward:Cross(along)
	local position = start
	local rotation = CFrame.identity
	for index = 1, 3 do
		local angle = lift - bend * (index - 1) / 2
		local direction = along * math.cos(angle) + toward * math.sin(angle)
		rotation = basis(direction, hinge) * limb.Rests[index]
		frames[limb.Bones[index]] = CFrame.new(position) * rotation
		position += direction * limb.Lengths[index]
	end
	frames[limb.Bones[4]] = CFrame.new(position) * rotation
	return rotation
end

local function attach(parent: CFrame, from: string, to: string): CFrame
	return parent * CFrame.new(REST[to] - REST[from])
end

-- Onde está o pé em um ponto do passo: para trás com o chão, para a frente no ar.
local function getFootStep(phase: number, speed: number): (number, number, number)
	local contact = math.clamp(0.6 - 0.022 * (speed - 9), 0.34, 0.66)
	local travel = getStride(speed) * contact
	if phase < contact then
		local through = phase / contact
		local heel = math.clamp((through - 0.6) / 0.4, 0, 1)
		return travel * (through - 0.5), 0.34 * heel * heel, 38 * heel * heel
	end
	local through = (phase - contact) / (1 - contact)
	local smooth = through * through * (3 - 2 * through)
	local lift = 0.35 + 0.03 * speed
	return travel * (0.5 - smooth),
		0.34 * (1 - through) + lift * math.sin(math.pi * through),
		38 * (1 - through) + 25 * math.sin(math.pi * through) * (1 - through) - 14 * through * math.sin(math.pi * through)
end

-- Onde cada osso está agora. Sem withFingers, deixa de fora os dedos, que não contam para acertos.
function ObserverPose.solve(body: Body, withFingers: boolean?): Frames
	local p = body.Current or POSTURES.Watching
	local clock, speed, phase = body.Clock, body.Speed, body.Phase
	local walking = math.clamp(speed / 3, 0, 1) * p.Step
	local wave = phase * TURNS
	local frames: Frames = {}

	local breath = math.sin(clock * 1.9) * p.Breath
	local shake = math.sin(clock * 31) * p.Shake
	local flinch = body.Flinch
	-- O corpo cai um pouco mais em um dos passos: ele manca.
	local bob = -p.Bob * walking * (math.cos(wave * 2 - 0.9) + 0.5 * math.cos(wave))
	local yaw = p.Twist + 9 * walking * math.sin(wave)
	local pelvis = CFrame.new(0.1 * walking * math.sin(wave), p.PelvisY + bob, p.PelvisZ)
		* turn(p.PelvisPitch - flinch * 10, yaw, p.PelvisRoll + 4 * walking * math.sin(wave))
	frames.Pelvis = pelvis

	-- As costas dividem a curva entre as cinco juntas e giram contra o quadril.
	local bend = turn((p.Bend + breath * 0.9 - flinch * 32) / 5, -yaw * 0.42 + flinch * 5, -0.8 * walking * math.sin(wave))
	local previous, frame = "Pelvis", pelvis
	for _, name in { "Spine1", "Spine2", "Spine3", "Spine4", "Chest" } do
		frame = attach(frame, previous, name) * bend
		frames[name] = frame
		previous = name
	end
	local chest = frame

	-- O pescoço vai da inclinação do tronco à do rosto; o rosto não acompanha o balanço do corpo.
	local torsoPitch = p.PelvisPitch + p.Bend - flinch * 42
	local headPitch = p.HeadPitch - flinch * 22
	local headYaw = p.HeadYaw + p.Scan * jerk(clock, p.Beat, 3) + shake * 9
	local headRoll = p.HeadRoll + p.Tilt * jerk(clock, p.Beat, 57) + shake * 4 + flinch * 14
	local shares, cranes = { 0.12, 0.36, 0.62, 0.86 }, { 0.8, 1, 0.6, 0.2 }
	for index = 1, 4 do
		local name = "Neck" .. index
		local share = shares[index]
		local place = attach(frame, previous, name).Position
		frame = CFrame.new(place)
			* turn(torsoPitch + (headPitch - torsoPitch) * share + p.Crane * cranes[index], headYaw * share, headRoll * share)
		frames[name] = frame
		previous = name
	end
	local head = CFrame.new(attach(frame, "Neck4", "Head").Position) * turn(headPitch, headYaw, headRoll)
	frames.Head = head
	frames.Jaw = head * turn(p.Jaw + breath * 0.8 + flinch * 25, 0, 0)

	for _, side in SIDES do
		local name, sign = side.Name, side.Sign
		-- Pernas: parado, o pé fica no lugar; andando, segue o passo, com um lado meio ciclo atrás.
		local z, lift, pitch = getFootStep((phase + (if sign > 0 then 0 else 0.5)) % 1, math.max(speed, 3))
		-- O passo acontece sob o peso do corpo, entre o quadril e a cabeça.
		z = (p.FootZ + sign * p.Split) * (1 - walking) + (z + p.PelvisZ * 0.55) * walking
		lift = p.FootY * (1 - walking) + lift * walking
		pitch = p.FootPitch * (1 - walking) + pitch * walking
		local width = p.FootX * (1 - walking * 0.35)
		local hip = attach(pelvis, "Pelvis", name .. "Thigh").Position
		-- Deitado, os joelhos apontam para o chão; em pé, para a frente.
		local kneePole = pelvis:VectorToWorldSpace(Vector3.new(sign * 0.18, 0, -1))
		reach(frames, LIMBS[name .. "Leg"], hip, Vector3.new(sign * width, SOLE_HEIGHT + lift, z), kneePole)
		local foot = CFrame.new(frames[name .. "Foot"].Position) * turn(pitch, -sign * 6, 0)
		frames[name .. "Foot"] = foot
		-- Os dedos ficam no chão enquanto o calcanhar sobe.
		frames[name .. "Toes"] = attach(foot, name .. "Foot", name .. "Toes") * turn(-math.clamp(pitch, 0, 40) * 0.8, 0, 0)

		-- Braços: balançam contra a perna do mesmo lado.
		local swing = p.Swing * walking * math.sin(wave + (if sign > 0 then 0 else math.pi))
		local shoulder = attach(chest, "Chest", name .. "Shoulder") * CFrame.Angles(0, 0, math.rad(sign * p.Shrug))
		frames[name .. "Shoulder"] = shoulder
		local hand = Vector3.new(
			sign * p.HandX,
			p.HandY + p[name .. "Y"] + bob * 0.6 + math.abs(swing) * 0.25 + breath * 0.02,
			p.HandZ + p[name .. "Z"] - swing + flinch * 0.6
		)
		local elbowPole = Vector3.new(sign * p.ElbowX, p.ElbowY, p.ElbowZ)
		reach(frames, LIMBS[name .. "Arm"], attach(shoulder, name .. "Shoulder", name .. "UpperArm").Position, hand, elbowPole)
		-- O pulso dobra para o lado da palma; o eixo é o mesmo do cotovelo, deitado.
		local wrist = frames[name .. "Hand"] * CFrame.Angles(0, 0, math.rad(-sign * p.Wrist))
		local flat = CFrame.new(wrist.Position) * CFrame.Angles(0, math.rad(sign * 80), 0)
		wrist = wrist:Lerp(flat, p.Flat)
		frames[name .. "Hand"] = wrist
		if withFingers then
			for index, finger in FINGERS do
				local curl = p.Curl + 7 * math.sin(clock * 1.3 + index * 1.7 + sign)
				local first = attach(wrist, name .. "Hand", name .. finger .. "1")
					* CFrame.Angles(0, math.rad(sign * FINGER_SPREAD[index]), 0)
					* CFrame.Angles(0, 0, math.rad(-sign * curl))
				frames[name .. finger .. "1"] = first
				frames[name .. finger .. "2"] = attach(first, name .. finger .. "1", name .. finger .. "2")
					* CFrame.Angles(0, 0, math.rad(-sign * curl * 1.3))
			end
			local thumb = attach(wrist, name .. "Hand", name .. "Thumb1") * CFrame.Angles(0, 0, math.rad(-sign * p.Curl * 0.5))
			frames[name .. "Thumb1"] = thumb
			frames[name .. "Thumb2"] = attach(thumb, name .. "Thumb1", name .. "Thumb2")
		end
	end
	return frames
end

-- Onde está o olho, e para onde aponta.
function ObserverPose.getEye(frames: Frames): CFrame
	return frames.Head * CFrame.new(EYE_OFFSET)
end

-- O corpo que os disparos acertam: um cilindro de pontas redondas por parte do corpo.
function ObserverPose.getCapsules(frames: Frames): { Capsule }
	local capsules: { Capsule } = {
		{ A = frames.Pelvis.Position, B = frames.Spine4.Position, Radius = 0.6 },
		{ A = frames.Chest.Position, B = frames.Neck1.Position, Radius = 0.85 },
		{ A = frames.Neck1.Position, B = frames.Neck4.Position, Radius = 0.42 },
		{ A = frames.Head * Vector3.new(0, 0.38, -0.12), B = frames.Head * Vector3.new(0, -0.2, -0.36), Radius = 0.52 },
	}
	for _, side in SIDES do
		local name = side.Name
		for _, bones in
			{ { "Thigh", "Knee", 0.4 }, { "Knee", "Foot", 0.34 }, { "UpperArm", "Elbow", 0.32 }, { "Elbow", "Hand", 0.3 } } :: { { any } }
		do
			table.insert(capsules, { A = frames[name .. bones[1]].Position, B = frames[name .. bones[2]].Position, Radius = bones[3] })
		end
	end
	return capsules
end

ObserverPose.Rest = REST
ObserverPose.EyeOffset = EYE_OFFSET
ObserverPose.Postures = POSTURES

return ObserverPose
