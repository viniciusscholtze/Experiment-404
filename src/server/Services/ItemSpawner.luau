--!strict
-- Coloca itens coletáveis no mundo, em workspace.DynamicObjects.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemModels = require(ReplicatedStorage.Modules.ItemModels)
local Sight = require(ReplicatedStorage.Modules.Sight)

local DROP_DISTANCE = 3
-- Distância mantida da parede quando ela está no caminho.
local WALL_GAP = 0.8
local FLOOR_SEARCH = 30

local ItemSpawner = {}

-- O modelo fica apoiado em position. O atributo RestRoll dele diz quanto deitar, em graus.
local function place(model: Model, position: Vector3, yaw: number): Model
	local roll = (model:GetAttribute("RestRoll") :: number?) or 0
	model:PivotTo(CFrame.new(position) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, math.rad(roll)))
	model:PivotTo(model:GetPivot() + Vector3.new(0, position.Y - ItemModels.getBottom(model), 0))
	model.Parent = workspace.DynamicObjects
	return model
end

-- Onde cai algo lançado de origin: no chão, na direção dada, sem atravessar paredes.
local function findLanding(origin: Vector3, direction: Vector3, reach: number): Vector3
	local params = RaycastParams.new()
	local ignored = Sight.getCharacters()
	table.insert(ignored, workspace.DynamicObjects)
	params.FilterDescendantsInstances = ignored

	local wall = workspace:Raycast(origin, direction * reach, params)
	local distance = if wall then math.max(0, wall.Distance - WALL_GAP) else reach
	local above = origin + direction * distance
	local floor = workspace:Raycast(above, Vector3.new(0, -FLOOR_SEARCH, 0), params)
	return if floor then floor.Position else above
end

local function yawOf(direction: Vector3): number
	return math.atan2(-direction.X, -direction.Z)
end

-- charge: o que resta no item; sem ela, vale a de um item novo.
function ItemSpawner.spawn(itemId: string, position: Vector3, yaw: number, charge: number?): Model
	local model = ItemModels.clone(itemId)
	model:SetAttribute("Charge", charge)
	return place(model, position, yaw)
end

-- Larga o item no chão ao redor de um ponto.
function ItemSpawner.drop(itemId: string, origin: Vector3, direction: Vector3, charge: number?): Model
	return ItemSpawner.spawn(itemId, findLanding(origin, direction, DROP_DISTANCE), yawOf(direction), charge)
end

-- Lança um item que já está em uso: fica no mundo, mas ninguém o pega de volta.
function ItemSpawner.throw(itemId: string, origin: Vector3, direction: Vector3, reach: number): Model
	return place(ItemModels.cloneForDisplay(itemId), findLanding(origin, direction, reach), yawOf(direction))
end

return ItemSpawner
