--[[
	Corpos dos experimentos. Cada um é um Model com Humanoid e HumanoidRootPart; as demais peças são
	soldadas à raiz por Welds e não colidem. A origem é o chão, sob os pés.

	A malha vem de assets/models, com os ossos dentro; quem os mexe é o CreatureController, em cada
	cliente. Uma solda com o atributo Bone, como a do olho, segue um osso: o encaixe C1 é fixo e o C0 é
	onde o osso está. Aqui, o olho fica na postura de vigia.
]]
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Kit = require("./Kit")
local ObserverPose = require("../../tests/loader")("src/shared/Modules/ObserverPose.luau")

local CFrame, Vector3, Color3, Enum = roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum
local Material = Enum.Material
local ColorSequence, NumberRange = roblox.ColorSequence, roblox.NumberRange
local NumberSequence, NumberSequenceKeypoint, Vector2 = roblox.NumberSequence, roblox.NumberSequenceKeypoint, roblox.Vector2

-- Vem com o Roblox.
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local EYE = Color3.fromRGB(236, 240, 232)

local HIP_HEIGHT = 2.6

local LOOSE = {
	CanCollide = false,
	CanQuery = false,
	CanTouch = false,
	Massless = true,
	-- Kit.part ancora tudo; o corpo precisa se mexer.
	Anchored = false,
}

-- Pó que sai do corpo atingido e poeira que os pés levantam ao correr.
local function dust(name, position, color, size, speed)
	return Kit.create("Attachment", { Name = name .. "Origin", CFrame = CFrame.new(position) }, {
		Kit.create("ParticleEmitter", {
			Name = name,
			Enabled = false,
			Texture = SMOKE,
			Color = ColorSequence.new(color),
			LightInfluence = 1,
			Lifetime = NumberRange.new(0.5, 1.1),
			Speed = NumberRange.new(speed * 0.5, speed),
			Drag = 3,
			SpreadAngle = Vector2.new(75, 75),
			Rotation = NumberRange.new(0, 360),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.3), NumberSequenceKeypoint.new(1, size) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }),
		}),
	})
end

local function humanoid(hipHeight)
	return Kit.create("Humanoid", {
		Name = "Humanoid",
		HipHeight = hipHeight,
		WalkSpeed = 7,
		MaxHealth = 100,
		Health = 100,
		DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None,
		HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff,
		RequiresNeck = false,
		BreakJointsOnDeath = false,
	})
end

-- O chão, entre os pés, no quadro da malha. O importador centraliza a malha e a vira de frente para +Z,
-- então a posição sai dos próprios ossos; todos precisam bater com os da postura.
local function getMeshFloor(mesh)
	local positions = {}
	local function visit(parent, frame)
		for _, bone in parent:GetChildren() do
			if bone.ClassName == "Bone" then
				local inMesh = frame * bone.CFrame
				positions[bone.Name] = inMesh.Position
				visit(bone, inMesh)
			end
		end
	end
	visit(mesh, CFrame.identity)
	local turn = CFrame.Angles(0, math.pi, 0)
	local floor = CFrame.new(positions.Pelvis - turn * ObserverPose.Rest.Pelvis) * turn
	for name, rest in ObserverPose.Rest do
		local position = assert(positions[name], `a malha não tem o osso {name}`)
		assert((floor * rest - position).Magnitude < 0.01, `o osso {name} da malha está fora do lugar`)
	end
	return floor
end

local function observer()
	local body = ObserverPose.new()
	ObserverPose.step(body, { Pose = "Patrolling", Elapsed = 0, Clock = 0, Speed = 0 }, 0)
	local frames = ObserverPose.solve(body)
	local floor = CFrame.new(0, -(HIP_HEIGHT + 1), 0)

	local root = Kit.part("HumanoidRootPart", Vector3.new(2, 2, 1), floor:Inverse(), EYE, Material.SmoothPlastic, {
		Anchored = false,
		Transparency = 1,
		CanQuery = false,
	})
	local children = { root }
	-- Prende uma peça a um osso; offset vai da junta ao centro da peça.
	local function follow(part, bone, offset)
		local socket = floor * frames[bone]
		part.CFrame = root.CFrame * socket * offset
		table.insert(children, part)
		table.insert(
			children,
			Kit.create("Weld", {
				Name = part.Name .. "Weld",
				Part0 = root,
				Part1 = part,
				C0 = socket,
				C1 = offset:Inverse(),
				Attributes = { Bone = bone },
			})
		)
	end

	local mesh = roblox.deserializeModel(fs.readFile("assets/models/Observer.rbxm"))[1]
	mesh.Name = "Body"
	for property, value in LOOSE do
		mesh[property] = value
	end
	local meshFloor = getMeshFloor(mesh)
	mesh.CFrame = root.CFrame * floor * meshFloor:Inverse()
	table.insert(children, mesh)
	table.insert(
		children,
		Kit.create("Weld", { Name = "BodyWeld", Part0 = root, Part1 = mesh, C0 = floor, C1 = meshFloor })
	)

	-- O globo ocular é da malha; esta peça é a pupila acesa, que passa um pouco à frente dele.
	local eye = Kit.part("Eye", Vector3.new(0.28, 0.28, 0.28), CFrame.identity, EYE, Material.Neon, LOOSE)
	eye.Shape = Enum.PartType.Ball
	eye.CastShadow = false
	-- O olhar é visível: um facho que mostra para onde ele está olhando. Sai da frente do olho, para a
	-- cabeça não fazer sombra nele.
	Kit.create("Attachment", { Name = "GazeOrigin", CFrame = CFrame.new(0, 0, -0.3), Parent = eye }, {
		Kit.create("SpotLight", {
			Name = "Gaze",
			Face = Enum.NormalId.Front,
			Angle = 38,
			Range = 36,
			Brightness = 2.5,
			Color = EYE,
			Shadows = true,
		}),
	})
	follow(eye, "Head", CFrame.new(ObserverPose.EyeOffset + Vector3.new(0, 0, -0.04)))
	-- Hálito frio, da boca, logo abaixo do olho. O CreatureController o solta no ritmo do estado.
	Kit.create("Attachment", { Name = "Mouth", CFrame = CFrame.new(0, -0.5, 0.08), Parent = eye }, {
		Kit.create("ParticleEmitter", {
			Name = "Breath",
			Enabled = false,
			Texture = SMOKE,
			Color = ColorSequence.new(Color3.fromRGB(196, 214, 212)),
			LightInfluence = 1,
			Lifetime = NumberRange.new(1.1, 1.8),
			Speed = NumberRange.new(1.2, 2.2),
			Drag = 1.6,
			Acceleration = Vector3.new(0, 0.5, 0),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(14, 14),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-30, 30),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(1, 1.1) }),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.15, 0.72),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})
	dust("Footfall", Vector3.new(0, -(HIP_HEIGHT + 0.9), 0), Color3.fromRGB(120, 116, 106), 1.6, 3).Parent = root
	dust("Impact", Vector3.new(0, 1.2, -0.4), Color3.fromRGB(96, 88, 74), 1.3, 7).Parent = root
	table.insert(children, humanoid(HIP_HEIGHT))
	local model = Kit.create("Model", { Name = "Observer", Tags = { "Experiment" } }, children)
	model.PrimaryPart = root
	return model
end

-- Do Rastejante, o servidor só tem a raiz: o corpo visível é montado em cada cliente, a partir de
-- ReplicatedStorage.Assets.Creatures (tools/map/Crawler.luau).
local function crawler()
	local size, hipHeight = Vector3.new(2, 1.4, 2.4), 0.9
	local center = hipHeight + size.Y / 2
	local root = Kit.part("HumanoidRootPart", size, CFrame.new(0, center, 0), EYE, Material.SmoothPlastic, {
		Anchored = false,
		Transparency = 1,
		CanQuery = false,
	})
	dust("Footfall", Vector3.new(0, 0.2 - center, 0), Color3.fromRGB(120, 116, 106), 1.4, 3).Parent = root
	dust("Impact", Vector3.new(0, 0, -0.6), Color3.fromRGB(96, 88, 74), 1.3, 7).Parent = root
	local model = Kit.create("Model", { Name = "Crawler", Tags = { "Experiment" } }, { root, humanoid(hipHeight) })
	model.PrimaryPart = root
	return model
end

return function()
	return Kit.create("Folder", { Name = "Experiments" }, { observer(), crawler() })
end
