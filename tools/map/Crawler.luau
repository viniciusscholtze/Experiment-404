--[[
	Peças visíveis do Rastejante. O CFrame de cada uma é o lugar dela no osso do atributo Bone (ver
	CrawlerPose); cada cliente as copia e as põe no mundo, ancoradas, a cada quadro. Glow marca as fendas
	que mudam de cor com o estado.
]]
local roblox = require("@lune/roblox")
local Kit = require("./Kit")

local CFrame, Vector3, Color3, Enum = roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum
local V = Vector3.new

local SKIN = Color3.fromRGB(116, 98, 92)
local SKIN_DARK = Color3.fromRGB(78, 58, 55)
local SHELL = Color3.fromRGB(52, 38, 36)
local CLAW = Color3.fromRGB(24, 20, 20)
local GLOW = Color3.fromRGB(120, 200, 150)

local UPPER, LOWER = 1.95, 2.45

local function piece(bone, size, cframe, color, options)
	options = options or {}
	return Kit.detail(options.Name or "Flesh", size, cframe, color, options.Material or Enum.Material.Leather, {
		Reflectance = options.Reflectance or 0,
		CastShadow = options.CastShadow == true,
		Attributes = { Bone = bone, Glow = options.Glow },
	})
end

-- Uma forma arredondada, de extremos afilados.
local function blob(bone, size, cframe, color, options)
	local part = piece(bone, size, cframe, color, options)
	Kit.create("SpecialMesh", { MeshType = Enum.MeshType.Sphere, Parent = part })
	return part
end

local function tilt(x, y, z, pitch, yaw, roll)
	return CFrame.new(x, y, z) * CFrame.Angles(math.rad(pitch or 0), math.rad(yaw or 0), math.rad(roll or 0))
end

local function glow(bone, size, cframe)
	return blob(bone, size, cframe, GLOW, { Name = "Glow", Material = Enum.Material.Neon, Glow = true })
end

return function()
	local shadow = { CastShadow = true }
	local pieces = {
		blob("Chest", V(1.7, 1.2, 2.3), CFrame.new(0, 0, 0), SKIN, shadow),
		blob("Waist", V(1.2, 0.95, 1.9), CFrame.new(0, 0, 0.2), SKIN_DARK, shadow),
		blob("Abdomen", V(1.45, 1.15, 2.5), CFrame.new(0, 0.05, 0.75), SKIN, shadow),
		blob("Abdomen", V(0.6, 0.5, 1.5), tilt(0, 0.05, 2, -14), SKIN_DARK),
		blob("Neck", V(0.72, 0.66, 1.3), CFrame.new(0, 0, -0.3), SKIN_DARK),
		-- Crânio liso, sem olhos, com uma placa por cima.
		blob("Head", V(0.92, 0.78, 1.5), CFrame.new(0, 0.05, -0.05), SKIN, shadow),
		blob("Head", V(0.8, 0.5, 1.4), tilt(0, 0.24, 0.06, 6), SHELL, { Reflectance = 0.06 }),
		blob("Head", V(0.5, 0.34, 0.5), CFrame.new(0, -0.12, -0.5), CLAW),
		glow("Head", V(0.26, 0.2, 0.3), CFrame.new(0, -0.1, -0.62)),
	}
	-- Placas nas costas, que se sobrepõem, e costelas à mostra dos lados.
	for index = 0, 3 do
		local z = -0.75 + index * 0.52
		table.insert(pieces, blob("Chest", V(1.15 - index * 0.06, 0.4, 0.8), tilt(0, 0.5 - index * 0.02, z, 14), SHELL, { Reflectance = 0.06 }))
	end
	for index = 0, 2 do
		local z = 0.2 + index * 0.6
		table.insert(pieces, blob("Abdomen", V(1.05 - index * 0.16, 0.36, 0.82), tilt(0, 0.5 - index * 0.06, z, 12), SHELL, { Reflectance = 0.06 }))
	end
	for _, side in { -1, 1 } do
		for index = 0, 2 do
			local z = -0.35 + index * 0.4
			table.insert(pieces, blob("Chest", V(0.16, 0.95, 0.15), tilt(side * 0.8, -0.05, z, 0, 0, side * 14), SKIN_DARK))
			table.insert(pieces, glow("Chest", V(0.1, 0.42, 0.09), tilt(side * 0.79, 0.1, z + 0.2, 0, 0, side * 16)))
		end
		table.insert(pieces, glow("Abdomen", V(0.1, 0.4, 0.09), tilt(side * 0.68, 0.12, 0.7, 0, 0, side * 14)))
		local jaw = if side < 0 then "LeftJaw" else "RightJaw"
		table.insert(pieces, blob(jaw, V(0.16, 0.2, 0.9), tilt(0, 0, -0.4, 0, -side * 6), CLAW))
		table.insert(pieces, blob(jaw, V(0.09, 0.09, 0.45), tilt(-side * 0.1, -0.02, -0.85, 0, side * 34), SKIN))
	end
	for index = 1, 6 do
		local upper, lower = `Leg{index}Upper`, `Leg{index}Lower`
		local thick = if index <= 2 then 1.12 else 1
		table.insert(pieces, blob(upper, V(0.38 * thick, 0.44 * thick, UPPER + 0.3), CFrame.new(0, 0, -UPPER / 2), SKIN, shadow))
		-- Tendões à mostra: quebram a forma lisa da perna.
		table.insert(pieces, blob(upper, V(0.12, 0.14, UPPER * 0.8), CFrame.new(0, 0.17 * thick, -UPPER * 0.55), SKIN_DARK))
		table.insert(pieces, blob(lower, V(0.27, 0.27, 0.5), CFrame.new(0, 0, -0.02), SKIN_DARK))
		table.insert(pieces, blob(lower, V(0.2 * thick, 0.24 * thick, LOWER), CFrame.new(0, 0, -LOWER / 2 + 0.1), SKIN_DARK, shadow))
		table.insert(pieces, blob(lower, V(0.13, 0.13, 0.95), CFrame.new(0, 0, -LOWER + 0.35), CLAW))
	end
	return Kit.create("Model", { Name = "Crawler" }, pieces)
end
