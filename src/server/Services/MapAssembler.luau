--!strict
--[[
	Constrói uma planta em workspace.ActiveMission: posiciona os módulos, põe portas nas ligações e
	fecha as aberturas sem vizinho. Recusa uma planta com problemas.
]]
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local EventRules = require(ServerScriptService.Rules.EventRules)
local LayoutRules = require(ServerScriptService.Rules.LayoutRules)
local ModuleCatalog = require(ServerScriptService.Rules.ModuleCatalog)

local CELL = ModuleCatalog.CELL

local MapAssembler = {}

-- Um lado é o norte girado no sentido horário; no Roblox, o ângulo positivo é o contrário.
local function turn(quarters: number): CFrame
	return CFrame.Angles(0, -math.pi / 2 * quarters, 0)
end

local function getCellCenter(x: number, z: number): Vector3
	return Vector3.new(x * CELL, 0, z * CELL)
end

-- Meio da soleira, com a frente para fora do módulo dono da abertura.
local function getOpeningCFrame(opening: LayoutRules.Opening): CFrame
	return CFrame.new(getCellCenter(opening.X, opening.Z)) * turn(opening.Side) * CFrame.new(0, 0, -CELL / 2)
end

local function place(template: Instance, cframe: CFrame, parent: Instance): Model
	local model = template:Clone() :: Model
	model:PivotTo(cframe)
	model.Parent = parent
	return model
end

local function getFitting(name: string): Instance
	local fitting = ServerStorage.MissionAssets:FindFirstChild(name)
	assert(fitting, `peça de encaixe ausente: {name}`)
	return fitting
end

-- O nome da sala a que a porta dá acesso, vista do corredor.
local function getDoorLabel(layout: { LayoutRules.Placement }, link: LayoutRules.Link): string
	local from = ModuleCatalog.Modules[layout[link.From.Placement].Module]
	local to = ModuleCatalog.Modules[layout[link.To.Placement].Module]
	return if to.Category == "Corridor" then from.Label else to.Label
end

-- As ligações a pé entre os módulos, sem a passagem secreta, e as portas pelo número da ligação.
export type Passages = { Links: { EventRules.Link }, Doors: { [number]: Instance } }

--[[
	Retorna os módulos construídos, na ordem da planta, e as passagens entre eles. O nome de cada módulo
	no mundo é o do catálogo com o número da posição, como "Office_13".
]]
function MapAssembler.build(layout: { LayoutRules.Placement }): ({ Model }, Passages)
	local resolved = LayoutRules.resolve(layout)
	assert(#resolved.Problems == 0, `planta inválida: {table.concat(resolved.Problems, "; ")}`)

	local mission = workspace.ActiveMission
	local models = {}
	for index, placement in layout do
		local template = ServerStorage.MapModules:FindFirstChild(placement.Module)
		assert(template, `módulo sem modelo: {placement.Module}`)
		local width, depth = LayoutRules.getFootprint(placement)
		local center = getCellCenter(placement.X + (width - 1) / 2, placement.Z + (depth - 1) / 2)
		local model = place(template, CFrame.new(center) * turn(placement.Rotation), mission)
		model.Name = `{placement.Module}_{index}`
		models[index] = model
	end

	local passages: Passages = { Links = {}, Doors = {} }
	for number, link in resolved.Links do
		if link.Kind ~= "Secret" then
			table.insert(passages.Links, {
				A = link.From.Placement,
				B = link.To.Placement,
				Door = if link.Kind == "Door" then number else nil,
			})
		end
		if link.Kind ~= "Open" then
			local name = if link.Kind == "Secret" then "SecretDoor" else "Door"
			local door = place(getFitting(name), getOpeningCFrame(link.From), mission)
			if link.Kind == "Door" then
				door:SetAttribute("Label", getDoorLabel(layout, link))
				-- Identifica a porta no console da segurança.
				door:SetAttribute("DoorId", number)
				passages.Doors[number] = door
			end
		end
	end
	for _, opening in resolved.Seals do
		place(getFitting("Seal"), getOpeningCFrame(opening), mission)
	end
	return models, passages
end

-- Acrescenta vazamento orgânico a um corredor já construído.
function MapAssembler.contaminate(module: Model)
	place(getFitting("Contamination"), module:GetPivot(), module)
end

return MapAssembler
