-- Aprova cada módulo do mapa e confere a planta fixa. Uso: lune run tests/modules
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local checkModule = require("./moduleCheck")
local load = require("./loader")
local Report = require("./report")
local test, equal = Report.test, Report.equal

local ModuleCatalog = load("src/server/Rules/ModuleCatalog.luau")
local LayoutRules = load("src/server/Rules/LayoutRules.luau")
local FixedLayout = load("src/server/Rules/FixedLayout.luau")
local ItemConfig = load("src/shared/Configurations/ItemConfig.luau")

local game = roblox.deserializePlace(fs.readFile("build/Experiment404.rbxl"))
local folder = game:GetService("ServerStorage").MapModules
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

local names = {}
for name in ModuleCatalog.Modules do
	table.insert(names, name)
end
table.sort(names)

test("há de 12 a 15 módulos, e cada um tem modelo e definição", function()
	assert(#names >= 12 and #names <= 15, `{#names} módulos`)
	equal(#folder:GetChildren(), #names)
end)

for _, name in names do
	local model = folder:FindFirstChild(name)
	test(`módulo {name}`, function()
		assert(model and model.PrimaryPart, "sem modelo ou sem PrimaryPart")
		local problems, stats = checkModule(model, ModuleCatalog.Modules[name])
		assert(#problems == 0, "\n      - " .. table.concat(problems, "\n      - "))
		print(`        {stats.Parts} peças, {stats.Lights} luminárias`)
	end)
end

-- O verificador precisa reprovar módulos estragados de propósito.
local function expectProblem(name, fragment, damage)
	local copy = folder:FindFirstChild(name):Clone()
	damage(copy)
	local problems = checkModule(copy, ModuleCatalog.Modules[name])
	for _, problem in problems do
		if string.find(problem, fragment, 1, true) then
			return
		end
	end
	error(`não percebeu "{fragment}"; achou: {table.concat(problems, "; ")}`, 2)
end

local function addBlock(model, size, position)
	local block = roblox.Instance.new("Part")
	block.Name = "Block"
	block.Anchored = true
	block.Size = size
	block.CFrame = CFrame.new(position)
	block.Parent = model
end

test("o verificador percebe cada tipo de defeito", function()
	expectProblem("CorridorStraight", "conector 1 está obstruído", function(model)
		addBlock(model, Vector3.new(2, 4, 1), Vector3.new(0, 2, -10))
	end)
	expectProblem("CorridorStraight", "não se chega ao conector 2", function(model)
		addBlock(model, Vector3.new(10, 10, 1), Vector3.new(0, 5, 2))
	end)
	expectProblem("Office", "dá para sair do módulo", function(model)
		for _, wall in model.Shell:GetChildren() do
			if wall.Name == "Wall" and wall.CFrame.X < -11 then
				wall:Destroy()
			end
		end
	end)
	expectProblem("Office", "sem piso", function(model)
		model.Shell.Floor:Destroy()
	end)
	expectProblem("Office", "sem teto", function(model)
		model.Shell.Ceiling:Destroy()
	end)
	expectProblem("Office", "passa dos limites", function(model)
		addBlock(model, Vector3.new(4, 4, 4), Vector3.new(12, 2, 0))
	end)
	expectProblem("Storage", "está dentro de uma peça", function(model)
		addBlock(model, Vector3.new(2, 2, 2), Vector3.new(-10, 4, -5))
	end)
	expectProblem("CorridorCross", "ExperimentPoint", function(model)
		addBlock(model, Vector3.new(2, 4, 2), Vector3.new(0, 2, 0))
	end)
	expectProblem("Office", "não está ancorada", function(model)
		model.Shell.Floor.Anchored = false
	end)
end)

test("a planta fixa encaixa, sem sobreposição nem sala isolada, e usa todos os módulos", function()
	local resolved = LayoutRules.resolve(FixedLayout)
	assert(#resolved.Problems == 0, table.concat(resolved.Problems, "; "))
	local used = {}
	for _, placement in FixedLayout do
		used[placement.Module] = true
		local points = 0
		for _, descendant in folder[placement.Module]:GetDescendants() do
			points += if descendant:HasTag("ResourcePoint") then 1 else 0
		end
		for _, itemId in placement.Items or {} do
			assert(ItemConfig[itemId], itemId)
		end
		assert(#(placement.Items or {}) <= points, `{placement.Module}: itens demais`)
	end
	for _, name in names do
		assert(used[name], `{name} não aparece`)
	end
	print(`        {#resolved.Links} ligações, {#resolved.Seals} aberturas seladas`)
end)

Report.finish()
