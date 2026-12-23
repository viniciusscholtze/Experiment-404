--[[
	Monta um mapa dentro do arquivo do jogo, para ser visto no modo de edição do Studio, de cima e
	sem teto. É só uma amostra: ao jogar, o servidor a apaga e constrói o mapa de verdade.
]]
local roblox = require("@lune/roblox")
local load = require("../../tests/loader")

local LayoutGenerator = load("src/server/Rules/LayoutGenerator.luau")
local LayoutRules = load("src/server/Rules/LayoutRules.luau")
local ModuleCatalog = load("src/server/Rules/ModuleCatalog.luau")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local CELL = ModuleCatalog.CELL

local function turn(quarters)
	return CFrame.Angles(0, -math.pi / 2 * quarters, 0)
end

-- Os modelos são criados em torno da origem, então basta deslocar cada peça.
local function place(template, cframe, parent)
	local model = template:Clone()
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			if descendant.Name == "Ceiling" then
				descendant:Destroy()
			else
				descendant.CFrame = cframe * descendant.CFrame
			end
		end
	end
	model.Parent = parent
end

local function getOpeningCFrame(opening)
	return CFrame.new(opening.X * CELL, 0, opening.Z * CELL) * turn(opening.Side) * CFrame.new(0, 0, -CELL / 2)
end

return function(game, seed, size)
	local workspace, storage = game:GetService("Workspace"), game:GetService("ServerStorage")
	local mission = workspace:FindFirstChild("ActiveMission")
	local modules, fittings = storage:FindFirstChild("MapModules"), storage:FindFirstChild("MissionAssets")
	local result = LayoutGenerator.generate(seed, size)

	local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
	for _, placement in result.Layout do
		local width, depth = LayoutRules.getFootprint(placement)
		local center = Vector3.new((placement.X + (width - 1) / 2) * CELL, 0, (placement.Z + (depth - 1) / 2) * CELL)
		place(modules:FindFirstChild(placement.Module), CFrame.new(center) * turn(placement.Rotation), mission)
		minX, maxX = math.min(minX, placement.X), math.max(maxX, placement.X + width)
		minZ, maxZ = math.min(minZ, placement.Z), math.max(maxZ, placement.Z + depth)
	end
	for _, link in result.Resolved.Links do
		if link.Kind ~= "Open" then
			local name = if link.Kind == "Secret" then "SecretDoor" else "Door"
			place(fittings:FindFirstChild(name), getOpeningCFrame(link.From), mission)
		end
	end
	for _, opening in result.Resolved.Seals do
		place(fittings:FindFirstChild("Seal"), getOpeningCFrame(opening), mission)
	end
	workspace:FindFirstChild("Lobby"):Destroy()

	-- A câmera do editor enquadra o mapa inteiro, um pouco inclinada.
	local target = Vector3.new((minX + maxX - 1) / 2 * CELL, 0, (minZ + maxZ - 1) / 2 * CELL)
	local span = math.max(maxX - minX, maxZ - minZ) * CELL
	local camera = workspace:FindFirstChildOfClass("Camera") or roblox.Instance.new("Camera")
	camera.Name = "Camera"
	local height, back = span * 0.85, span * 0.45
	-- Sem CFrame.lookAt, que no Lune deixa a câmera inclinada para o lado.
	camera.CFrame = CFrame.new(target + Vector3.new(0, height, back)) * CFrame.Angles(-math.atan2(height, back), 0, 0)
	camera.Focus = CFrame.new(target)
	camera.Parent = workspace
	workspace.CurrentCamera = camera
end
