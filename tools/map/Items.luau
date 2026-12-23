--[[
	Modelos dos itens coletáveis. O nome de cada um é a chave em ItemConfig. A frente é o -Z. A peça
	Muzzle, nas armas, marca de onde sai o disparo.
]]
local roblox = require("@lune/roblox")
local Kit = require("./Kit")

local CFrame, Vector3, Color3, Enum = roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum

local PALE = Color3.fromRGB(226, 232, 230)
local TEAL = Color3.fromRGB(42, 128, 120)
local ACID = Color3.fromRGB(190, 204, 64)
local GUNMETAL = Color3.fromRGB(48, 54, 58)
local STEEL = Color3.fromRGB(112, 122, 126)
local HAZARD = Color3.fromRGB(214, 164, 48)
local CHARGE = Color3.fromRGB(120, 214, 224)
local AMBER = Color3.fromRGB(240, 176, 92)
local NEON = Enum.Material.Neon
local METAL = Enum.Material.Metal
local SPECIMEN = Color3.fromRGB(150, 58, 84)

-- A primeira peça é o corpo: marca o centro do modelo e recebe o aviso de interação.
-- restRoll: quantos graus o item deita ao ficar no chão ou em uma mesa.
local function item(itemId, pieces, restRoll)
	pieces[1].Name = "PromptAnchor"
	local model = Kit.create("Model", {
		Name = itemId,
		Tags = { "Interactable" },
		Attributes = { InteractionType = "Item", ItemId = itemId, RestRoll = restRoll },
	}, pieces)
	model.PrimaryPart = pieces[1]
	return model
end

local function box(size, offset, color, material, extra)
	return Kit.detail("Piece", size, CFrame.new(offset), color, material, extra)
end

-- Cilindro em pé: no Roblox, o eixo do cilindro é o X.
local function cylinder(height, diameter, y, color, material, extra)
	local properties = { Shape = Enum.PartType.Cylinder }
	for key, value in extra or {} do
		properties[key] = value
	end
	return Kit.detail(
		"Piece",
		Vector3.new(height, diameter, diameter),
		CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(90)),
		color,
		material,
		properties
	)
end

-- Cilindro deitado, ao longo do Z: canos e lentes.
local function tube(length, diameter, offset, color, material, extra)
	local properties = { Shape = Enum.PartType.Cylinder }
	for key, value in extra or {} do
		properties[key] = value
	end
	return Kit.detail(
		"Piece",
		Vector3.new(length, diameter, diameter),
		CFrame.new(offset) * CFrame.Angles(0, math.rad(90), 0),
		color,
		material,
		properties
	)
end

local function tilted(size, offset, degrees, color, material)
	return Kit.detail("Piece", size, CFrame.new(offset) * CFrame.Angles(math.rad(degrees), 0, 0), color, material)
end

local function muzzle(offset)
	return Kit.detail("Muzzle", Vector3.new(0.1, 0.1, 0.1), CFrame.new(offset), GUNMETAL, nil, { Transparency = 1 })
end

return function()
	return Kit.create("Folder", { Name = "Items" }, {
		item("MedicalKit", {
			box(Vector3.new(1.5, 1, 0.6), Vector3.zero, PALE),
			box(Vector3.new(0.6, 0.18, 0.62), Vector3.zero, TEAL),
			box(Vector3.new(0.18, 0.6, 0.62), Vector3.zero, TEAL),
			box(Vector3.new(0.6, 0.14, 0.2), Vector3.new(0, 0.57, 0), Kit.Colors.Frame),
		}),
		-- Um desfibrilador: maleta escura, com as duas pás em cima.
		item("RevivalKit", {
			box(Vector3.new(1.5, 0.7, 1), Vector3.zero, GUNMETAL),
			box(Vector3.new(1.54, 0.12, 1.04), Vector3.new(0, 0.1, 0), HAZARD),
			box(Vector3.new(0.5, 0.36, 0.04), Vector3.new(0, -0.14, 0.51), Color3.fromRGB(222, 74, 58), NEON),
			box(Vector3.new(0.5, 0.14, 0.6), Vector3.new(-0.38, 0.41, 0), PALE),
			box(Vector3.new(0.5, 0.14, 0.6), Vector3.new(0.38, 0.41, 0), PALE),
			box(Vector3.new(0.14, 0.16, 0.44), Vector3.new(-0.38, 0.55, 0), STEEL, METAL),
			box(Vector3.new(0.14, 0.16, 0.44), Vector3.new(0.38, 0.55, 0), STEEL, METAL),
		}),
		item("Decontaminant", {
			box(Vector3.new(0.5, 0.9, 0.5), Vector3.zero, PALE, nil, { Transparency = 1 }),
			cylinder(0.9, 0.55, 0, PALE, Enum.Material.Metal),
			cylinder(0.35, 0.58, -0.05, ACID),
			cylinder(0.25, 0.28, 0.55, Kit.Colors.Frame),
			box(Vector3.new(0.12, 0.12, 0.4), Vector3.new(0, 0.62, -0.18), Kit.Colors.Frame),
		}),
		item("ContainmentPistol", {
			box(Vector3.new(0.3, 0.36, 1.3), Vector3.new(0, 0.1, -0.2), GUNMETAL, METAL),
			box(Vector3.new(0.32, 0.12, 1.1), Vector3.new(0, 0.34, -0.2), PALE),
			tilted(Vector3.new(0.26, 0.75, 0.36), Vector3.new(0, -0.35, 0.28), 14, GUNMETAL),
			-- Câmara de carga, visível dos dois lados.
			box(Vector3.new(0.36, 0.16, 0.5), Vector3.new(0, 0.12, -0.15), CHARGE, NEON),
			tube(0.3, 0.26, Vector3.new(0, 0.12, -0.95), STEEL, METAL),
			box(Vector3.new(0.08, 0.1, 0.3), Vector3.new(0, -0.14, -0.05), GUNMETAL),
			muzzle(Vector3.new(0, 0.12, -1.12)),
		}, 90),
		item("ExperimentalRifle", {
			box(Vector3.new(0.34, 0.46, 1.7), Vector3.new(0, 0, 0), GUNMETAL, METAL),
			box(Vector3.new(0.3, 0.42, 0.9), Vector3.new(0, -0.1, 1.15), STEEL),
			box(Vector3.new(0.32, 0.6, 0.16), Vector3.new(0, -0.14, 1.62), GUNMETAL),
			tilted(Vector3.new(0.26, 0.7, 0.34), Vector3.new(0, -0.5, 0.5), 16, GUNMETAL),
			tilted(Vector3.new(0.26, 0.6, 0.4), Vector3.new(0, -0.45, -0.25), -8, HAZARD),
			tube(1.5, 0.2, Vector3.new(0, 0.08, -1.55), STEEL, METAL),
			-- Bobinas em volta do cano.
			tube(0.14, 0.36, Vector3.new(0, 0.08, -1.1), AMBER, NEON),
			tube(0.14, 0.36, Vector3.new(0, 0.08, -1.5), AMBER, NEON),
			tube(0.14, 0.36, Vector3.new(0, 0.08, -1.9), AMBER, NEON),
			box(Vector3.new(0.14, 0.18, 0.7), Vector3.new(0, 0.34, 0), GUNMETAL),
			muzzle(Vector3.new(0, 0.08, -2.32)),
		}, 90),
		item("PistolCell", {
			box(Vector3.new(0.5, 0.7, 0.34), Vector3.zero, GUNMETAL),
			box(Vector3.new(0.12, 0.5, 0.38), Vector3.new(-0.12, 0, 0), CHARGE, NEON),
			box(Vector3.new(0.12, 0.5, 0.38), Vector3.new(0.12, 0, 0), CHARGE, NEON),
			box(Vector3.new(0.3, 0.1, 0.24), Vector3.new(0, 0.4, 0), STEEL, METAL),
		}),
		item("RifleCell", {
			box(Vector3.new(0.5, 0.9, 0.5), Vector3.zero, HAZARD, nil, { Transparency = 1 }),
			cylinder(0.7, 0.42, 0, HAZARD),
			cylinder(0.2, 0.46, 0, AMBER, NEON),
			cylinder(0.12, 0.5, 0.4, STEEL, METAL),
			cylinder(0.12, 0.5, -0.4, STEEL, METAL),
		}),
		item("Flashlight", {
			box(Vector3.new(0.4, 0.4, 1.5), Vector3.zero, GUNMETAL, nil, { Transparency = 1 }),
			tube(1.1, 0.3, Vector3.new(0, 0, 0.2), GUNMETAL, METAL),
			tube(0.36, 0.44, Vector3.new(0, 0, -0.52), GUNMETAL, METAL),
			tube(0.05, 0.36, Vector3.new(0, 0, -0.71), Color3.fromRGB(255, 244, 220), NEON),
			tube(0.12, 0.32, Vector3.new(0, 0, 0.1), HAZARD),
		}),
		item("MotionDetector", {
			box(Vector3.new(0.7, 1.1, 0.22), Vector3.zero, GUNMETAL),
			-- A tela fica voltada para quem o segura.
			box(Vector3.new(0.54, 0.5, 0.04), Vector3.new(0, 0.2, 0.11), Color3.fromRGB(22, 60, 62), NEON),
			box(Vector3.new(0.08, 0.08, 0.05), Vector3.new(0, 0.2, 0.12), Color3.fromRGB(222, 74, 58), NEON),
			box(Vector3.new(0.4, 0.14, 0.05), Vector3.new(0, -0.3, 0.11), STEEL),
			box(Vector3.new(0.12, 0.5, 0.12), Vector3.new(0.24, 0.78, 0), STEEL, METAL),
			box(Vector3.new(0.74, 0.1, 0.26), Vector3.new(0, -0.5, 0), HAZARD),
		}),
		item("PortableShield", {
			box(Vector3.new(1.7, 2.4, 0.12), Vector3.zero, Color3.fromRGB(150, 196, 204), Enum.Material.Glass, { Transparency = 0.55 }),
			box(Vector3.new(1.84, 0.14, 0.2), Vector3.new(0, 1.2, 0), GUNMETAL, METAL),
			box(Vector3.new(1.84, 0.14, 0.2), Vector3.new(0, -1.2, 0), GUNMETAL, METAL),
			box(Vector3.new(0.14, 2.4, 0.2), Vector3.new(-0.86, 0, 0), GUNMETAL, METAL),
			box(Vector3.new(0.14, 2.4, 0.2), Vector3.new(0.86, 0, 0), GUNMETAL, METAL),
			box(Vector3.new(1.6, 0.3, 0.16), Vector3.new(0, -0.7, 0), HAZARD),
			box(Vector3.new(0.6, 0.14, 0.3), Vector3.new(0, 0, 0.22), GUNMETAL),
		}),
		item("NoiseMaker", {
			box(Vector3.new(0.7, 0.4, 0.7), Vector3.zero, HAZARD, nil, { Transparency = 1 }),
			cylinder(0.3, 0.7, -0.05, GUNMETAL),
			cylinder(0.08, 0.72, -0.05, HAZARD),
			cylinder(0.12, 0.3, 0.16, Color3.fromRGB(222, 74, 58), NEON),
		}),
		item("BioSample", {
			box(Vector3.new(0.5, 1, 0.5), Vector3.zero, PALE, nil, { Transparency = 1 }),
			cylinder(0.75, 0.42, 0, Color3.fromRGB(190, 220, 220), Enum.Material.Glass, { Transparency = 0.55 }),
			cylinder(0.45, 0.3, -0.1, SPECIMEN, Enum.Material.Neon),
			cylinder(0.16, 0.5, 0.42, Kit.Colors.Frame, Enum.Material.Metal),
			cylinder(0.16, 0.5, -0.42, Kit.Colors.Frame, Enum.Material.Metal),
		}),
	})
end
