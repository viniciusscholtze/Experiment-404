--!strict
--[[
	Diz em que módulo do mapa fica cada posição. Um módulo é identificado pelo número dele na planta, o
	mesmo do fim do nome no mundo ("Office_13").
]]
local CollectionService = game:GetService("CollectionService")
local ServerScriptService = game:GetService("ServerScriptService")

local ModuleCatalog = require(ServerScriptService.Rules.ModuleCatalog)

export type Entry = { Index: number, Model: Model, Name: string, Label: string, Category: ModuleCatalog.Category }

local MapIndex = {}

local CELL = ModuleCatalog.CELL
local entries: { [number]: Entry } = {}
local byCell: { [string]: Entry } = {}
local isStale = true

local function getKey(position: Vector3): string
	return `{math.round(position.X / CELL)},{math.round(position.Z / CELL)}`
end

local function rebuild()
	isStale = false
	table.clear(entries)
	table.clear(byCell)
	for _, child in workspace.ActiveMission:GetChildren() do
		local name, number = string.match(child.Name, "^(%a+)_(%d+)$")
		local module = name and ModuleCatalog.Modules[name]
		if not (child:IsA("Model") and module and number) then
			continue
		end
		local index = tonumber(number) :: number
		local entry: Entry = { Index = index, Model = child, Name = name :: string, Label = module.Label, Category = module.Category }
		entries[index] = entry
		for x = 0, module.Width - 1 do
			for z = 0, module.Depth - 1 do
				local offset = Vector3.new((x - (module.Width - 1) / 2) * CELL, 0, (z - (module.Depth - 1) / 2) * CELL)
				byCell[getKey(child:GetPivot() * offset)] = entry
			end
		end
	end
end

local function refresh()
	if isStale then
		rebuild()
	end
end

function MapIndex.getAt(position: Vector3): Entry?
	refresh()
	return byCell[getKey(position)]
end

function MapIndex.get(index: number): Entry?
	refresh()
	return entries[index]
end

function MapIndex.getAll(): { [number]: Entry }
	refresh()
	return entries
end

-- Os objetos com a tag que estão no mapa da partida, e não em modelos guardados.
function MapIndex.getTagged(tag: string): { Instance }
	local found = {}
	for _, instance in CollectionService:GetTagged(tag) do
		if instance:IsDescendantOf(workspace.ActiveMission) then
			table.insert(found, instance)
		end
	end
	return found
end

function MapIndex.Init()
	local function markStale()
		isStale = true
	end
	workspace.ActiveMission.ChildAdded:Connect(markStale)
	workspace.ActiveMission.ChildRemoved:Connect(markStale)
end

return MapIndex
