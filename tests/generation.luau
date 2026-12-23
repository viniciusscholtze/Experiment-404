--[[
	Gera milhares de mapas e confere cada um sem confiar no gerador: refaz a ocupação e a circulação
	célula por célula. Uso: lune run tests/generation 1000
	O número é a quantidade de sementes do tamanho médio; sem ele, 100, para a verificação rápida.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local load = require("./loader")
local Report = require("./report")
local test, equal = Report.test, Report.equal

local ContentRules = load("src/server/Rules/ContentRules.luau")
local GenerationConfig = load("src/shared/Configurations/GenerationConfig.luau")
local LayoutGenerator = load("src/server/Rules/LayoutGenerator.luau")
local LayoutRules = load("src/server/Rules/LayoutRules.luau")
local ModuleCatalog = load("src/server/Rules/ModuleCatalog.luau")

local MEDIUM_SEEDS = tonumber(process.args[1]) or 100
-- O máximo que uma missão pede.
local NEEDS = { Samples = 3, Documents = 3 }
local OTHER_SEEDS = math.ceil(MEDIUM_SEEDS / 4)
local STEPS = { [0] = { 0, -1 }, [1] = { 1, 0 }, [2] = { 0, 1 }, [3] = { -1, 0 } }

-- Quantos pontos de cada tipo os modelos de verdade têm.
local points = {}
do
	local folder = roblox.deserializeModel(fs.readFile("assets/MapModules.rbxm"))[1]
	for _, model in folder:GetChildren() do
		local count = { ResourcePoints = 0, SamplePoints = 0, ExperimentPoints = 0, DocumentPoints = 0 }
		for _, descendant in model:GetDescendants() do
			if descendant:HasTag("ResourcePoint") then
				count.ResourcePoints += 1
			elseif descendant:HasTag("ExperimentPoint") then
				count.ExperimentPoints += 1
			elseif descendant:HasTag("ObjectivePoint") and descendant:GetAttribute("Kind") == "Sample" then
				count.SamplePoints += 1
			elseif descendant:HasTag("ObjectivePoint") and descendant:GetAttribute("Kind") == "Document" then
				count.DocumentPoints += 1
			end
		end
		points[model.Name] = count
	end
end

local function summarize(result)
	local modules = {}
	for index, placement in result.Layout do
		local count = points[placement.Module]
		modules[index] = {
			Category = ModuleCatalog.Modules[placement.Module].Category,
			Distance = result.Distances[index],
			ResourcePoints = count.ResourcePoints,
			SamplePoints = count.SamplePoints,
			DocumentPoints = count.DocumentPoints,
			ExperimentPoints = count.ExperimentPoints,
		}
	end
	return modules
end

local function describe(result, plan)
	local parts = {}
	for _, placement in result.Layout do
		table.insert(parts, `{placement.Module}:{placement.X}:{placement.Z}:{placement.Rotation}`)
	end
	for _, list in { plan.Items, plan.Samples, plan.Documents, plan.Experiments } do
		for _, spot in list do
			table.insert(parts, `{spot.Module}/{spot.Point}{spot.ItemId or ""}`)
		end
	end
	return table.concat(parts, " ") .. table.concat(plan.ContaminatedModules, ",")
end

-- Refaz o mapa em uma grade e anda por ele, sem usar as ligações calculadas pelo jogo.
local function verifyLayout(layout, size)
	local owner, openings = {}, {}
	local counts = {}
	for index, placement in layout do
		counts[placement.Module] = (counts[placement.Module] or 0) + 1
		local module = ModuleCatalog.Modules[placement.Module]
		local swap = placement.Rotation % 2 == 1
		for x = 0, (if swap then module.Depth else module.Width) - 1 do
			for z = 0, (if swap then module.Width else module.Depth) - 1 do
				local key = `{placement.X + x},{placement.Z + z}`
				assert(not owner[key], `sobreposição em {key}`)
				owner[key] = index
			end
		end
		for _, opening in LayoutRules.getOpenings(placement, index) do
			assert(owner[`{opening.X},{opening.Z}`] == index, "abertura fora do próprio módulo")
			openings[`{opening.X},{opening.Z},{opening.Side}`] = index
		end
	end
	for name, count in counts do
		local module = ModuleCatalog.Modules[name]
		assert(module.Category == "Corridor" or count <= (module.Max or 1), `{count} vezes {name}`)
	end
	for name, module in ModuleCatalog.Modules do
		local isNeeded = module.IsRequired or module.Category == "Start" or module.Category == "Extraction"
		assert(not isNeeded or counts[name], `falta {name}`)
	end

	-- Anda de módulo em módulo pelas aberturas que se encontram. blocked: módulo que não se usa.
	local function walk(blocked)
		local seen, queue, total = { [1] = true }, { 1 }, 0
		while #queue > 0 do
			local current = table.remove(queue)
			total += 1
			for key, index in openings do
				if index == current then
					local x, z, side = string.match(key, "^(-?%d+),(-?%d+),(%d)$")
					local step = STEPS[tonumber(side)]
					local other = openings[`{x + step[1]},{z + step[2]},{(side + 2) % 4}`]
					if other and not seen[other] and other ~= blocked then
						seen[other] = true
						table.insert(queue, other)
					end
				end
			end
		end
		return total, seen
	end
	equal((walk(nil)), #layout)

	-- Sem a sala secreta, o resto do mapa continua acessível: ninguém depende de achá-la.
	for index, placement in layout do
		if ModuleCatalog.Modules[placement.Module].Category == "Secret" then
			equal((walk(index)), #layout - 1)
		end
	end
	assert(#layout >= size.Rooms + 2, "mapa pequeno demais")
end

local function verifyPlan(result, plan, size)
	local used = {}
	local function claim(kind, spot, limit)
		local key = `{kind}{spot.Module}/{spot.Point}`
		assert(not used[key], `dois itens no mesmo ponto: {key}`)
		used[key] = true
		assert(spot.Point >= 1 and spot.Point <= limit, `ponto inexistente: {key}`)
	end
	local itemCounts, perModule = {}, {}
	for _, item in plan.Items do
		claim("R", item, points[result.Layout[item.Module].Module].ResourcePoints)
		itemCounts[item.ItemId] = (itemCounts[item.ItemId] or 0) + 1
		perModule[item.Module] = (perModule[item.Module] or 0) + 1
		assert(perModule[item.Module] <= GenerationConfig.MaxItemsPerModule, "itens demais em um módulo")
	end
	for _, budget in GenerationConfig.Items do
		local count = itemCounts[budget.ItemId] or 0
		assert(count >= budget.Min and count <= budget.Max, `{count} de {budget.ItemId}`)
	end
	equal(#plan.Samples, NEEDS.Samples)
	for _, spot in plan.Samples do
		claim("S", spot, points[result.Layout[spot.Module].Module].SamplePoints)
	end
	equal(#plan.Documents, NEEDS.Documents)
	for _, spot in plan.Documents do
		local placement = result.Layout[spot.Module]
		claim("D", spot, points[placement.Module].DocumentPoints)
		assert(ModuleCatalog.Modules[placement.Module].Category ~= "Secret", "documento obrigatório na sala secreta")
	end
	assert(#plan.SecretDocuments > 0, "sala secreta sem documentos")
	equal(#plan.Experiments, size.Experiments)
	for _, spot in plan.Experiments do
		claim("E", spot, points[result.Layout[spot.Module].Module].ExperimentPoints)
		assert(result.Distances[spot.Module] >= GenerationConfig.MinExperimentDistance, "criatura perto da entrada")
	end
	for _, index in plan.ContaminatedModules do
		equal(ModuleCatalog.Modules[result.Layout[index].Module].Category, "Corridor")
	end
end

for _, case in {
	{ Size = "Small", Seeds = OTHER_SEEDS },
	{ Size = "Medium", Seeds = MEDIUM_SEEDS },
	{ Size = "Large", Seeds = OTHER_SEEDS },
} do
	test(`{case.Seeds} sementes, mapa {case.Size}: todas válidas e diferentes entre si`, function()
		local size = GenerationConfig.Sizes[case.Size]
		local seen, distinct = {}, 0
		local modules, seals, loops, worst, exits = 0, 0, 0, 0, 0
		for seed = 1, case.Seeds do
			local ok, err = pcall(function()
				local result = LayoutGenerator.generate(seed, case.Size)
				assert(result, "não gerou mapa")
				verifyLayout(result.Layout, size)
				local plan = ContentRules.plan(summarize(result), seed, size, NEEDS)
				verifyPlan(result, plan, size)
				local text = describe(result, plan)
				distinct += if seen[text] then 0 else 1
				seen[text] = true
				modules += #result.Layout
				seals += #result.Resolved.Seals
				loops += #result.Resolved.Links - #result.Layout + 1
				worst = math.max(worst, result.Attempts)
				for index, placement in result.Layout do
					if placement.Module == "Extraction" then
						assert(result.Distances[index] >= size.MinExitDistance, "extração perto demais")
						exits += result.Distances[index]
					end
				end
			end)
			assert(ok, `semente {seed}: {err}`)
		end
		equal(distinct, case.Seeds)
		print(
			string.format(
				"        médias: %.1f módulos, %.1f selos, %.1f voltas, extração a %.1f módulos; pior sorteio: %d tentativas",
				modules / case.Seeds,
				seals / case.Seeds,
				loops / case.Seeds,
				exits / case.Seeds,
				worst
			)
		)
	end)
end

test("o verificador percebe um mapa estragado", function()
	local size = GenerationConfig.Sizes.Medium
	local function breakLayout(change)
		local layout = table.clone(LayoutGenerator.generate(7, "Medium").Layout)
		for index, placement in layout do
			layout[index] = table.clone(placement)
		end
		change(layout)
		return pcall(verifyLayout, layout, size)
	end
	equal((breakLayout(function() end)), true)
	equal((breakLayout(function(layout)
		layout[#layout].X += 50
	end)), false)
	equal((breakLayout(function(layout)
		layout[3].X, layout[3].Z = layout[2].X, layout[2].Z
	end)), false)
	equal((breakLayout(function(layout)
		table.remove(layout, 4)
	end)), false)
end)

test("a mesma semente dá o mesmo mapa e o mesmo conteúdo", function()
	for seed = 1, 50 do
		local texts = {}
		for round = 1, 2 do
			local result = LayoutGenerator.generate(seed * 7919, "Medium")
			local plan = ContentRules.plan(summarize(result), seed * 7919, GenerationConfig.Sizes.Medium, NEEDS)
			texts[round] = describe(result, plan)
		end
		equal(texts[1], texts[2])
	end
end)

-- Se este teste falhar, o sorteio mudou, e sementes anotadas antes passam a dar outros mapas.
test("a semente 404 continua dando o mesmo mapa de sempre", function()
	local result = LayoutGenerator.generate(404, "Medium")
	local hash = 0
	for _, placement in result.Layout do
		for _, byte in { string.byte(`{placement.Module}{placement.X},{placement.Z},{placement.Rotation}`, 1, -1) } do
			hash = (hash * 31 + byte) % 2 ^ 31
		end
	end
	equal(hash, 1483773950)
end)

Report.finish()
