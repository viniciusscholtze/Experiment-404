--!strict
--[[
	Posturas do agente que o Roblox não anima: rastejar, sentar-se enquanto é socorrido, ajoelhar-se
	para socorrer e levantar. Só calcula; quem as aplica é o AgentPoseController.

	Uma postura é o giro de cada junta do R15. Ângulos em graus, no eixo X: positivo leva braços e
	coxas para a frente e a cabeça para trás; joelhos dobram com valores negativos.
]]
export type Input = {
	-- Quanto do ciclo de rastejar já foi andado; cada unidade é um braço puxando.
	Phase: number,
	-- 0 parado, 1 rastejando.
	Moving: number,
	Clock: number,
	-- Do chão ao quadril, de pé.
	HipHeight: number,
}
export type Joints = { [string]: CFrame }

local AgentPose = {}

-- A junta fica dentro da segunda parte que ela une.
local PARTS: { [string]: string } = {
	Root = "LowerTorso",
	Waist = "UpperTorso",
	Neck = "Head",
	LeftShoulder = "LeftUpperArm",
	LeftElbow = "LeftLowerArm",
	LeftWrist = "LeftHand",
	RightShoulder = "RightUpperArm",
	RightElbow = "RightLowerArm",
	RightWrist = "RightHand",
	LeftHip = "LeftUpperLeg",
	LeftKnee = "LeftLowerLeg",
	LeftAnkle = "LeftFoot",
	RightHip = "RightUpperLeg",
	RightKnee = "RightLowerLeg",
	RightAnkle = "RightFoot",
}
AgentPose.Parts = PARTS

local function turn(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

-- height: altura do quadril, como parte da altura de pé.
local function root(input: Input, height: number, rotation: CFrame): CFrame
	return CFrame.new(0, input.HipHeight * (height - 1), 0) * rotation
end

local POSES: { [string]: (input: Input) -> Joints } = {
	-- De bruços, apoiado nos cotovelos: os braços puxam alternados, uma perna empurra e a outra arrasta.
	Crawling = function(input)
		local swing = math.sin(input.Phase * math.pi) * input.Moving
		local push = math.max(0, swing)
		local breath = math.sin(input.Clock * 2.4) * 2 * (1 - input.Moving * 0.6)
		return {
			Root = root(input, 0.3, turn(-82, 0, swing * 5)),
			Waist = turn(20 + breath, 0, -swing * 7),
			Neck = turn(42 - breath, swing * 8),
			LeftShoulder = turn(112 + swing * 34, 0, -24),
			LeftElbow = turn(66 - swing * 44),
			LeftWrist = turn(18),
			RightShoulder = turn(112 - swing * 34, 0, 24),
			RightElbow = turn(66 + swing * 44),
			RightWrist = turn(18),
			LeftHip = turn(-6, 0, -9),
			LeftKnee = turn(-4),
			LeftAnkle = turn(-50),
			RightHip = turn(4 + push * 14, 0, 16 + push * 26),
			RightKnee = turn(-14 - push * 40),
			RightAnkle = turn(-38),
		}
	end,
	-- Sentado, apoiado em uma mão, com a outra no ferimento.
	Helped = function(input)
		local breath = math.sin(input.Clock * 3) * 3
		return {
			Root = root(input, 0.26, turn(24)),
			Waist = turn(-14 + breath),
			Neck = turn(-14 - breath),
			LeftShoulder = turn(-42, 0, -16),
			LeftElbow = turn(6),
			LeftWrist = turn(40),
			RightShoulder = turn(28, 0, 6),
			RightElbow = turn(88, 36),
			RightWrist = turn(0),
			LeftHip = turn(66, 0, -10),
			LeftKnee = turn(-4),
			LeftAnkle = turn(0),
			RightHip = turn(100, 0, 10),
			RightKnee = turn(-72),
			RightAnkle = turn(0),
		}
	end,
	-- Um joelho no chão, com as duas mãos em quem está caído.
	Helping = function(input)
		local press = math.sin(input.Clock * 5) * 5
		return {
			Root = root(input, 0.58, turn(-16)),
			Waist = turn(-20 + press * 0.4),
			Neck = turn(-6),
			LeftShoulder = turn(64 + press, 0, 6),
			LeftElbow = turn(24 - press),
			LeftWrist = turn(20),
			RightShoulder = turn(64 + press, 0, -6),
			RightElbow = turn(24 - press),
			RightWrist = turn(20),
			LeftHip = turn(104, 0, -6),
			LeftKnee = turn(-88),
			LeftAnkle = turn(0),
			RightHip = turn(16, 0, 4),
			RightKnee = turn(-94),
			RightAnkle = turn(-30),
		}
	end,
	-- No meio de se levantar: um joelho no chão e a mão empurrando a outra coxa.
	Rising = function(input)
		return {
			Root = root(input, 0.58, turn(-22)),
			Waist = turn(-8),
			Neck = turn(18),
			LeftShoulder = turn(66, 0, 4),
			LeftElbow = turn(44),
			LeftWrist = turn(0),
			RightShoulder = turn(18, 0, 12),
			RightElbow = turn(14),
			RightWrist = turn(0),
			LeftHip = turn(110, 0, -6),
			LeftKnee = turn(-88),
			LeftAnkle = turn(0),
			RightHip = turn(22, 0, 4),
			RightKnee = turn(-94),
			RightAnkle = turn(-30),
		}
	end,
}

function AgentPose.get(name: string, input: Input): Joints
	local pose = POSES[name]
	assert(pose, `postura desconhecida: {name}`)
	return pose(input)
end

return AgentPose
