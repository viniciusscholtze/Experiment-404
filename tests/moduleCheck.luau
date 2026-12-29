--[[
	Verificador de módulos do mapa. Recebe um módulo e sua definição no catálogo e retorna a lista
	de problemas; vazia quando o módulo pode ser usado pelo gerador.

	A circulação é conferida em uma grade de 1 stud, com um corpo cilíndrico do tamanho de um
	personagem. Vale também para módulos feitos à mão no Studio.
]]
local CELL = 24
local BODY_RADIUS = 1
-- Alturas em que o corpo é testado.
local BODY_HEIGHTS = { 1.3, 2.6, 4.2 }
local DOOR_HALF = 3
local DOOR_HEIGHT = 8
local REACH = 5.5
local MAX_PARTS = 230
local MAX_LIGHTS = 5
local BOUNDS_TOLERANCE = 0.15

local SIDES = { [0] = { 0, -1 }, [1] = { 1, 0 }, [2] = { 0, 1 }, [3] = { -1, 0 } }

local function getParts(model)
	local parts = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			local cframe, size = descendant.CFrame, descendant.Size
			local halfX, halfY, halfZ = size.X / 2, size.Y / 2, size.Z / 2
			local right, up, look = cframe.RightVector, cframe.UpVector, cframe.LookVector
			table.insert(parts, {
				Instance = descendant,
				IsSolid = descendant.CanCollide,
				X = cframe.X,
				Y = cframe.Y,
				Z = cframe.Z,
				Half = { halfX, halfY, halfZ },
				Axes = { { right.X, right.Y, right.Z }, { up.X, up.Y, up.Z }, { look.X, look.Y, look.Z } },
				-- Meia extensão em cada eixo do mundo.
				ExtentX = math.abs(right.X) * halfX + math.abs(up.X) * halfY + math.abs(look.X) * halfZ,
				ExtentY = math.abs(right.Y) * halfX + math.abs(up.Y) * halfY + math.abs(look.Y) * halfZ,
				ExtentZ = math.abs(right.Z) * halfX + math.abs(up.Z) * halfY + math.abs(look.Z) * halfZ,
			})
		end
	end
	return parts
end

-- Distância de um ponto até a peça; 0 se estiver dentro.
local function distanceTo(part, x, y, z)
	local dx, dy, dz = x - part.X, y - part.Y, z - part.Z
	local sum = 0
	for axis = 1, 3 do
		local direction = part.Axes[axis]
		local along = math.abs(dx * direction[1] + dy * direction[2] + dz * direction[3])
		local outside = math.max(0, along - part.Half[axis])
		sum += outside * outside
	end
	return math.sqrt(sum)
end

local function isBlocked(solids, x, z, radius)
	for _, part in solids do
		if math.abs(x - part.X) < part.ExtentX + radius and math.abs(z - part.Z) < part.ExtentZ + radius then
			for _, height in BODY_HEIGHTS do
				if distanceTo(part, x, height, z) < radius then
					return true
				end
			end
		end
	end
	return false
end

local function isInsideSolid(solids, x, y, z, radius)
	for _, part in solids do
		if distanceTo(part, x, y, z) <= radius then
			return true
		end
	end
	return false
end

-- O vão de uma porta, até 4 studs para dentro do módulo.
local function isPassageFree(solids, x, z, side)
	for depth = 0, 4, 0.5 do
		for across = -DOOR_HALF + 0.3, DOOR_HALF - 0.3, 0.6 do
			for height = 0.5, DOOR_HEIGHT - 0.3, 1.2 do
				local px = x - side[1] * depth + side[2] * across
				local pz = z - side[2] * depth + side[1] * across
				if isInsideSolid(solids, px, height, pz, 0) then
					return false
				end
			end
		end
	end
	return true
end

local function getTagged(model, tag)
	local found = {}
	for _, descendant in model:GetDescendants() do
		if descendant:HasTag(tag) then
			table.insert(found, descendant)
		end
	end
	return found
end

return function(model, definition)
	local problems = {}
	local function report(text)
		table.insert(problems, text)
	end

	local halfWidth, halfDepth = definition.Width * CELL / 2, definition.Depth * CELL / 2
	local parts, solids = getParts(model), {}
	for _, part in parts do
		if part.IsSolid then
			table.insert(solids, part)
		end
		local name = part.Instance:GetFullName()
		if not part.Instance.Anchored then
			report(`{name} não está ancorada`)
		end
		if
			math.abs(part.X) + part.ExtentX > halfWidth + BOUNDS_TOLERANCE
			or math.abs(part.Z) + part.ExtentZ > halfDepth + BOUNDS_TOLERANCE
			or part.Y - part.ExtentY < -1 - BOUNDS_TOLERANCE
			or part.Y + part.ExtentY > 13 + BOUNDS_TOLERANCE
		then
			report(`{name} passa dos limites do módulo`)
		end
	end
	if #parts > MAX_PARTS then
		report(`{#parts} peças; o limite é {MAX_PARTS}`)
	end

	-- Conectores: meio da borda de uma célula, com o vão livre.
	local connectors = {}
	for index, connector in definition.Connectors do
		local side = SIDES[connector.Side]
		local x = (connector.X - (definition.Width - 1) / 2) * CELL + side[1] * CELL / 2
		local z = (connector.Z - (definition.Depth - 1) / 2) * CELL + side[2] * CELL / 2
		if math.abs(math.abs(side[1]) * (math.abs(x) - halfWidth) + math.abs(side[2]) * (math.abs(z) - halfDepth)) > 0.01 then
			report(`conector {index} não fica na borda`)
		end
		table.insert(connectors, { X = x, Z = z, Side = side })
		if not isPassageFree(solids, x, z, side) then
			report(`conector {index} está obstruído`)
		end
	end

	-- Circulação a partir do primeiro conector.
	local reached, queue = {}, {}
	local function key(x, z)
		return x * 1000 + z
	end
	local function visit(x, z)
		if reached[key(x, z)] == nil then
			local isOutside = math.abs(x) > halfWidth or math.abs(z) > halfDepth
			if isBlocked(solids, x, z, BODY_RADIUS) then
				reached[key(x, z)] = false
			elseif isOutside then
				reached[key(x, z)] = false
				for _, connector in connectors do
					if math.abs(x - connector.X) <= DOOR_HALF + 1 and math.abs(z - connector.Z) <= DOOR_HALF + 1 then
						return
					end
				end
				report(`dá para sair do módulo fora dos conectores, perto de ({x}, {z})`)
			else
				reached[key(x, z)] = true
				table.insert(queue, { x, z })
			end
		end
	end
	local function inward(connector)
		return math.round(connector.X - connector.Side[1] * 2.5), math.round(connector.Z - connector.Side[2] * 2.5)
	end
	visit(inward(connectors[1]))
	while #queue > 0 do
		local current = table.remove(queue)
		for _, step in SIDES do
			visit(current[1] + step[1], current[2] + step[2])
		end
	end
	for index, connector in connectors do
		if not reached[key(inward(connector))] then
			report(`não se chega ao conector {index} a pé`)
		end
	end

	local missingFloor, missingCeiling = 0, 0
	for code, isReached in reached do
		if isReached then
			local x = math.round(code / 1000)
			local z = code - x * 1000
			missingFloor += if isInsideSolid(solids, x, -0.5, z, 0) then 0 else 1
			missingCeiling += if isInsideSolid(solids, x, 10.5, z, 0) or isInsideSolid(solids, x, 12.5, z, 0) then 0 else 1
		end
	end
	if missingFloor > 0 then
		report(`{missingFloor} pontos de circulação sem piso`)
	end
	if missingCeiling > 0 then
		report(`{missingCeiling} pontos de circulação sem teto`)
	end

	local function isNearWalkable(x, z, reach)
		for dx = -reach, reach do
			for dz = -reach, reach do
				if dx * dx + dz * dz <= reach * reach and reached[key(math.round(x) + dx, math.round(z) + dz)] then
					return true
				end
			end
		end
		return false
	end

	-- Pontos de itens e objetivos: apoiados, livres e ao alcance da mão.
	for _, tag in { "ResourcePoint", "ObjectivePoint" } do
		for _, point in getTagged(model, tag) do
			local p = point.CFrame.Position
			local where = `{tag} em ({p.X}, {p.Y}, {p.Z})`
			if isInsideSolid(solids, p.X, p.Y, p.Z, 0) then
				report(`{where} está dentro de uma peça`)
			elseif not isInsideSolid(solids, p.X, p.Y - 0.25, p.Z, 0.05) then
				report(`{where} não tem apoio`)
			end
			if p.Y > 6 or not isNearWalkable(p.X, p.Z, math.floor(REACH)) then
				report(`{where} está fora de alcance`)
			end
			if tag == "ObjectivePoint" and not point:GetAttribute("Kind") then
				report(`{where} não tem Kind`)
			end
		end
	end
	local experimentPoints = getTagged(model, "ExperimentPoint")
	for _, point in experimentPoints do
		local p = point.CFrame.Position
		-- Espaço para uma criatura: o ponto e todos os vizinhos precisam estar livres.
		local isFree = true
		for dx = -1, 1 do
			for dz = -1, 1 do
				isFree = isFree and reached[key(math.round(p.X) + dx, math.round(p.Z) + dz)] == true
			end
		end
		if not isFree then
			report(`ExperimentPoint em ({p.X}, {p.Z}) sem espaço ou isolado`)
		end
	end

	-- Bocas de duto: junto a uma parede, com espaço à frente para o Rastejante sair inteiro.
	for _, duct in getTagged(model, "Duct") do
		local p = duct.CFrame.Position
		local look = duct.CFrame.LookVector
		local where = `Duct em ({p.X}, {p.Z})`
		if not isInsideSolid(solids, p.X - look.X * 0.5, 1, p.Z - look.Z * 0.5, 0.1) then
			report(`{where} não está em uma parede`)
		end
		for _, across in { -1, 0, 1 } do
			for _, distance in { 2, 3, 4 } do
				local x, z = p.X + look.X * distance - look.Z * across, p.Z + look.Z * distance + look.X * across
				if isBlocked(solids, x, z, 0.8) or not isInsideSolid(solids, x, -0.5, z, 0) then
					report(`{where} sem espaço à frente, em ({x}, {z})`)
				end
			end
		end
	end

	local lights, working = getTagged(model, "LightFixture"), 0
	for _, fixture in lights do
		local mode = fixture:GetAttribute("Mode")
		if mode ~= "Steady" and mode ~= "Flicker" and mode ~= "Off" then
			report(`luminária com Mode "{mode}"`)
		end
		working += if mode == "Off" then 0 else 1
		local panel = fixture:FindFirstChild("Panel")
		if not panel or not panel:FindFirstChildWhichIsA("Light") then
			report("luminária sem Panel com luz")
		end
	end
	if working == 0 or #lights > MAX_LIGHTS then
		report(`{#lights} luminárias, {working} acesas`)
	end

	local category = definition.Category
	if category == "Start" then
		if not model:FindFirstChildWhichIsA("SpawnLocation", true) then
			report("entrada sem SpawnLocation")
		end
	elseif category == "Extraction" then
		if #getTagged(model, "ObjectivePoint") == 0 then
			report("extração sem ObjectivePoint")
		end
	else
		if #getTagged(model, "ResourcePoint") == 0 then
			report("sem ResourcePoint")
		end
		if #experimentPoints == 0 then
			report("sem ExperimentPoint")
		end
	end
	return problems, { Parts = #parts, Lights = #lights }
end
