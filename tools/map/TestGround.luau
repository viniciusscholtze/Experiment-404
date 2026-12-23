--[[
	Campo de testes: um piso aberto com zonas, duas salas e itens em posições fixas. Entra no lugar
	da base só nas variantes de teste das Etapas 01 a 03; nunca no jogo.
]]
local roblox = require("@lune/roblox")
local Kit = require("./Kit")

local CFrame, Vector3, Color3, Enum = roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum

local WALL_HEIGHT = 11
local FRONT_Z, BACK_Z = -44, -62
local DEPTH = FRONT_Z - BACK_Z

local TURN = CFrame.Angles(0, math.rad(90), 0)
-- Vira o texto do piso para quem vem do ponto de surgimento.
local FLOOR_TEXT_TURN = CFrame.Angles(0, math.rad(-90), 0)

local function zone(x, text, color, perSecond)
	local pad = Kit.part(
		"ZonePad",
		Vector3.new(12, 0.2, 12),
		CFrame.new(x, 0.1, -24) * FLOOR_TEXT_TURN,
		color
	)
	Kit.label(Enum.NormalId.Top, text, Kit.Colors.Ink).Parent = pad
	return {
		pad,
		Kit.detail("Zone", Vector3.new(12, 10, 12), CFrame.new(x, 5, -24), color, Enum.Material.ForceField, {
			Transparency = 0.6,
			CastShadow = false,
			Tags = { "ContaminationZone" },
			Attributes = { ContaminationPerSecond = perSecond },
		}),
	}
end

local function sign(x, text)
	local plate = Kit.detail(
		"Sign",
		Vector3.new(5, 0.9, 0.1),
		CFrame.new(x, Kit.DOOR_HEIGHT + 1.6, FRONT_Z + 0.55),
		Kit.Colors.Frame
	)
	Kit.label(Enum.NormalId.Back, text, Color3.fromRGB(222, 232, 230)).Parent = plate
	return plate
end

return function()
	local children = {
		Kit.part("Floor", Vector3.new(160, 2, 160), CFrame.new(0, -1, 0), Kit.Colors.Floor, Enum.Material.Concrete),
		Kit.create("SpawnLocation", {
			Name = "Spawn",
			Anchored = true,
			Size = Vector3.new(12, 1, 12),
			CFrame = CFrame.new(0, 0, 0),
			Color = Color3.fromRGB(51, 107, 115),
			Material = Enum.Material.Metal,
			TopSurface = Enum.SurfaceType.Smooth,
			BottomSurface = Enum.SurfaceType.Smooth,
			Neutral = true,
			Duration = 0,
		}),
		Kit.door(CFrame.new(-12, 0, FRONT_Z), { Label = "Sala de treino 1" }),
		Kit.door(CFrame.new(12, 0, FRONT_Z), { Label = "Sala de treino 2", Locked = true, Channel = "TrainingRoom2" }),
		Kit.button(CFrame.new(17.5, 4, FRONT_Z + 0.5) * CFrame.Angles(0, math.rad(180), 0), {
			Label = "Painel da sala 2",
			Channel = "TrainingRoom2",
			HoldSeconds = 1,
		}),
		-- Do lado de dentro, para ninguém ficar preso.
		Kit.button(CFrame.new(17.5, 4, FRONT_Z - 0.5), { Label = "Painel da sala 2", Channel = "TrainingRoom2" }),
		sign(-12, "SALA 1"),
		sign(12, "SALA 2"),
		Kit.table(CFrame.new(-12, 0, -58), 10, 3, 3),
		Kit.itemSpawn(CFrame.new(-15, 3, -58), "MedicalKit"),
		Kit.itemSpawn(CFrame.new(-12, 3, -58), "MedicalKit"),
		Kit.itemSpawn(CFrame.new(-9, 3, -58), "Decontaminant"),
		Kit.table(CFrame.new(12, 0, -58), 4, 3, 3),
		Kit.itemSpawn(CFrame.new(12, 3, -58), "BioSample"),
	}
	local middleZ = (FRONT_Z + BACK_Z) / 2
	for _, pieces in
		{
			zone(-20, "CONTAMINAÇÃO", Color3.fromRGB(184, 199, 51), 10),
			zone(20, "TRATAMENTO", Color3.fromRGB(115, 204, 209), -20),
			Kit.wall(CFrame.new(0, 0, FRONT_Z), 48, WALL_HEIGHT, { -12, 12 }),
			Kit.wall(CFrame.new(0, 0, BACK_Z), 48, WALL_HEIGHT),
			Kit.wall(CFrame.new(-23.5, 0, middleZ) * TURN, DEPTH - 1, WALL_HEIGHT),
			Kit.wall(CFrame.new(0, 0, middleZ) * TURN, DEPTH - 1, WALL_HEIGHT),
			Kit.wall(CFrame.new(23.5, 0, middleZ) * TURN, DEPTH - 1, WALL_HEIGHT),
		}
	do
		for _, piece in pieces do
			table.insert(children, piece)
		end
	end
	return Kit.create("Folder", { Name = "Lobby" }, children)
end
