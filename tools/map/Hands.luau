--[[
	Mãos enluvadas da primeira pessoa. Grip é a mão fechada em volta de uma barra: a barra segue o Y e
	passa pela origem, os dedos dobram pela frente (-Z) e o pulso fica atrás. Sleeve é o antebraço, do
	pulso (origem) para +Z; a peça Band recebe a cor do agente. Mesma escala dos itens.
]]
local roblox = require("@lune/roblox")
local Kit = require("./Kit")

local CFrame, Vector3, Color3, Enum = roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum

local GLOVE = Color3.fromRGB(58, 64, 66)
local PAD = Color3.fromRGB(84, 92, 94)
local SUIT = Color3.fromRGB(112, 122, 118)
local SMOOTH = Enum.Material.SmoothPlastic

local FINGER = 0.17

local function ball(at, diameter, color, material)
	return Kit.detail("Piece", Vector3.new(diameter, diameter, diameter), CFrame.new(at), color, material, { Shape = Enum.PartType.Ball })
end

-- Cilindro de um ponto ao outro.
local function rod(from, to, diameter, color, material)
	local along = to - from
	local up = if math.abs(along.Unit.Y) > 0.9 then Vector3.new(1, 0, 0) else Vector3.new(0, 1, 0)
	return Kit.detail(
		"Piece",
		Vector3.new(along.Magnitude, diameter, diameter),
		CFrame.lookAt((from + to) / 2, to, up) * CFrame.Angles(0, math.rad(90), 0),
		color,
		material,
		{ Shape = Enum.PartType.Cylinder }
	)
end

-- side: 1 é a mão direita, com a palma em +X; -1, a esquerda, espelhada.
local function grip(name, side)
	local function at(x, y, z)
		return Vector3.new(x * side, y, z)
	end
	local root = Kit.detail("Root", Vector3.new(0.1, 0.1, 0.1), CFrame.identity, GLOVE, nil, { Transparency = 1 })
	local pieces = {
		root,
		-- Palma, dorso, nós dos dedos e pulso.
		Kit.detail("Piece", Vector3.new(0.2, 0.68, 0.46), CFrame.new(at(0.25, -0.02, 0.06)), GLOVE, SMOOTH),
		Kit.detail("Piece", Vector3.new(0.3, 0.62, 0.2), CFrame.new(at(0.16, -0.04, 0.29)), GLOVE, SMOOTH),
		rod(at(0.31, 0.34, -0.2), at(0.31, -0.34, -0.2), 0.2, PAD, SMOOTH),
		ball(at(0.2, -0.1, 0.36), 0.42, GLOVE, SMOOTH),
	}
	-- Cada peça a mais custa em todo quadro: são movidas com a câmera.
	for finger = 0, 3 do
		local y = 0.255 - finger * FINGER
		-- O indicador e o mínimo são mais curtos.
		local reach = if finger == 0 or finger == 3 then 0 else -0.03
		local knuckle, bend, tip = at(0.3, y, -0.24), at(-0.16, y, -0.28 + reach), at(-0.2, y - 0.01, -0.02)
		table.insert(pieces, rod(knuckle, bend, FINGER, GLOVE, SMOOTH))
		table.insert(pieces, rod(bend, tip, FINGER * 0.94, GLOVE, SMOOTH))
		table.insert(pieces, ball(bend, FINGER, GLOVE, SMOOTH))
	end
	local base, middle, tip = at(0.16, 0.28, 0.24), at(-0.1, 0.4, 0.1), at(-0.2, 0.39, -0.16)
	table.insert(pieces, rod(base, middle, 0.2, GLOVE, SMOOTH))
	table.insert(pieces, rod(middle, tip, 0.18, GLOVE, SMOOTH))
	table.insert(pieces, ball(middle, 0.2, PAD, SMOOTH))
	local model = Kit.create("Model", { Name = name }, pieces)
	model.PrimaryPart = root
	return model
end

local function sleeve()
	local root = Kit.detail("Root", Vector3.new(0.1, 0.1, 0.1), CFrame.identity, SUIT, nil, { Transparency = 1 })
	local function ring(from, to, diameter, color, material)
		return rod(Vector3.new(0, 0, from), Vector3.new(0, 0, to), diameter, color, material)
	end
	local band = ring(0.52, 0.66, 0.6, Color3.fromRGB(236, 118, 36), SMOOTH)
	band.Name = "Band"
	local model = Kit.create("Model", { Name = "Sleeve" }, {
		root,
		ring(-0.05, 0.3, 0.42, GLOVE, SMOOTH),
		ring(0.22, 0.34, 0.6, PAD, SMOOTH),
		ring(0.3, 3.4, 0.56, SUIT, SMOOTH),
		band,
	})
	model.PrimaryPart = root
	return model
end

return function()
	return Kit.create("Folder", { Name = "Hands" }, { grip("Right", 1), grip("Left", -1), sleeve() })
end
