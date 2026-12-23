--[[
	Corpos dos experimentos. Cada um é um Model com Humanoid e HumanoidRootPart; as demais peças são
	soldadas à raiz por Welds e não colidem. A origem é o chão, sob os pés.

	O Observador tem 7,4 studs: mais alto que uma pessoa, mas cabe nas portas, que têm 8.
]]
local roblox = require("@lune/roblox")
local Kit = require("./Kit")

local CFrame, Vector3, Color3, Enum = roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum
local Material = Enum.Material

local SKIN = Color3.fromRGB(40, 42, 44)
local BONE = Color3.fromRGB(96, 94, 88)
local EYE = Color3.fromRGB(236, 240, 232)

local HIP_HEIGHT = 2.6

local function limb(name, size, cframe, color, material)
	return Kit.part(name, size, cframe, color or SKIN, material or Material.Slate, {
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Massless = true,
		-- Kit.part ancora tudo; o corpo precisa se mexer.
		Anchored = false,
	})
end

local function observer()
	local root = Kit.part("HumanoidRootPart", Vector3.new(2, 2, 1), CFrame.new(0, HIP_HEIGHT + 1, 0), SKIN, Material.SmoothPlastic, {
		Anchored = false,
		Transparency = 1,
		CanQuery = false,
	})
	local head = limb("Head", Vector3.new(1.3, 1.5, 1.3), CFrame.new(0, 6.65, -0.35))
	local eye = Kit.part("Eye", Vector3.new(0.55, 0.55, 0.55), CFrame.new(0, 6.75, -1.0), EYE, Material.Neon, {
		Shape = Enum.PartType.Ball,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Massless = true,
		-- Kit.part ancora tudo; o corpo precisa se mexer.
		Anchored = false,
	})
	-- O olhar é visível: um facho que mostra para onde ele está olhando.
	Kit.create("SpotLight", {
		Name = "Gaze",
		Face = Enum.NormalId.Front,
		Angle = 38,
		Range = 36,
		Brightness = 2.5,
		Color = EYE,
		Shadows = true,
		Parent = eye,
	})
	local parts = {
		root,
		-- Tronco curvado para a frente.
		limb("Torso", Vector3.new(2.1, 2.6, 1.1), CFrame.new(0, 4.9, -0.15) * CFrame.Angles(math.rad(-12), 0, 0)),
		limb("Pelvis", Vector3.new(1.6, 0.8, 0.9), CFrame.new(0, 3.4, 0)),
		limb("Spine", Vector3.new(0.5, 2.4, 0.4), CFrame.new(0, 5, 0.5) * CFrame.Angles(math.rad(-12), 0, 0), BONE, Material.Plaster),
		limb("Neck", Vector3.new(0.45, 0.8, 0.45), CFrame.new(0, 6.25, -0.3) * CFrame.Angles(math.rad(-25), 0, 0)),
		head,
		eye,
		-- Pernas finas e longas.
		limb("LeftLeg", Vector3.new(0.5, 3.1, 0.5), CFrame.new(-0.55, 1.55, 0.1)),
		limb("RightLeg", Vector3.new(0.5, 3.1, 0.5), CFrame.new(0.55, 1.55, 0.1)),
		-- Braços que descem até perto do chão.
		limb("LeftArm", Vector3.new(0.4, 4.4, 0.4), CFrame.new(-1.35, 3.85, -0.35) * CFrame.Angles(math.rad(8), 0, math.rad(-4))),
		limb("RightArm", Vector3.new(0.4, 4.4, 0.4), CFrame.new(1.35, 3.85, -0.35) * CFrame.Angles(math.rad(8), 0, math.rad(4))),
		limb("LeftHand", Vector3.new(0.5, 0.9, 0.3), CFrame.new(-1.45, 1.35, -0.55), BONE, Material.Plaster),
		limb("RightHand", Vector3.new(0.5, 0.9, 0.3), CFrame.new(1.45, 1.35, -0.55), BONE, Material.Plaster),
	}
	local children = {}
	for _, part in parts do
		table.insert(children, part)
		if part ~= root then
			-- Weld com o encaixe gravado: um WeldConstraint criado fora do Studio não guarda a
			-- posição relativa, e as peças se juntariam no centro ao carregar.
			table.insert(
				children,
				Kit.create("Weld", {
					Name = part.Name .. "Weld",
					Part0 = root,
					Part1 = part,
					C0 = root.CFrame:Inverse() * part.CFrame,
					C1 = CFrame.identity,
				})
			)
		end
	end
	table.insert(
		children,
		Kit.create("Humanoid", {
			Name = "Humanoid",
			HipHeight = HIP_HEIGHT,
			WalkSpeed = 7,
			MaxHealth = 100,
			Health = 100,
			DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None,
			HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff,
			RequiresNeck = false,
			BreakJointsOnDeath = false,
		})
	)
	local model = Kit.create("Model", { Name = "Observer", Tags = { "Experiment" } }, children)
	model.PrimaryPart = root
	return model
end

return function()
	return Kit.create("Folder", { Name = "Experiments" }, { observer() })
end
