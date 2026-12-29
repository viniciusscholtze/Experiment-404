-- Loja, equipamento para a missão, uniformes, opções e o que disso é salvo. Uso, na raiz do projeto:
-- lune run tests/shop
local load = require("./loader")
local Report = require("./report")
local test, equal = Report.test, Report.equal

local AgentConfig = load("src/shared/Configurations/AgentConfig.luau")
local ClassConfig = load("src/shared/Configurations/ClassConfig.luau")
local ClassStats = load("src/shared/Modules/ClassStats.luau")
local DocumentConfig = load("src/shared/Configurations/DocumentConfig.luau")
local EconomyConfig = load("src/shared/Configurations/EconomyConfig.luau")
local ItemConfig = load("src/shared/Configurations/ItemConfig.luau")
local ProfileConfig = load("src/shared/Configurations/ProfileConfig.luau")
local ProfileRules = load("src/server/Rules/ProfileRules.luau")
local Progression = load("src/shared/Modules/Progression.luau")
local Settings = load("src/shared/Modules/Settings.luau")
local SettingsConfig = load("src/shared/Configurations/SettingsConfig.luau")
local ShopConfig = load("src/shared/Configurations/ShopConfig.luau")
local ShopRules = load("src/server/Rules/ShopRules.luau")
local Texts = load("src/shared/Configurations/Texts.luau")

local NAN = 0 / 0

local function rich()
	local profile = ProfileRules.create()
	profile.Credits, profile.ResearchData = 100000, 500
	profile.XP = Progression.getRequired(20)
	return profile
end

test("todo produto está no catálogo uma vez, com preço, texto e categoria", function()
	local seen, perCategory = {}, {}
	for _, id in ShopConfig.Order do
		local product = ShopConfig.Products[id]
		assert(product and not seen[id], id)
		seen[id] = true
		perCategory[product.Category] = (perCategory[product.Category] or 0) + 1
		assert(Texts.Shop.Categories[product.Category] and table.find(ShopConfig.Categories, product.Category), id)
		assert(product.Text ~= "" and product.Credits >= 0 and product.ResearchData >= 0, id)
		assert(product.AgentLevel >= 1 and product.AgentLevel <= Progression.MaxLevel, id)
		if product.Kind == "Equipment" or product.Kind == "Supply" then
			assert(ItemConfig[id], `{id}: não é um item`)
			equal(product.Kind == "Supply", ItemConfig[id].Category == "Consumable")
		elseif product.Kind == "Suit" then
			assert(AgentConfig.Suits[id], `{id}: sem uniforme`)
		else
			assert(ClassConfig.Neutral[product.Stat] and product.Factor ~= 1 and product.Name, id)
		end
	end
	for id in ShopConfig.Products do
		assert(seen[id], `{id} fora da ordem`)
	end
	for _, category in ShopConfig.Categories do
		-- Mais que isto não cabe na tela sem rolagem.
		assert(perCategory[category] >= 1 and perCategory[category] <= 6, category)
	end
	for id in AgentConfig.Suits do
		assert(seen[id], `uniforme {id} não está à venda`)
	end
	-- Um item de missão não se compra, e tudo o mais, sim.
	for id, item in ItemConfig do
		equal(seen[id] == true, item.Category ~= "MissionItem")
	end
end)

test("melhorias ajudam pouco: menos que o primeiro nível da classe que faz o mesmo", function()
	for id, product in ShopConfig.Products do
		if product.Kind ~= "Upgrade" then
			continue
		end
		local best = 0
		for _, class in ClassConfig.Classes do
			local values = class.Stats[product.Stat]
			best = if values then math.max(best, math.abs(values[#values] - 1)) else best
		end
		assert(math.abs(product.Factor - 1) <= best / 2 + 1e-6, `{id}: {product.Factor}`)
	end
	equal(ClassStats.getUpgradeFactor(nil, "StepNoise"), 1)
	equal(ClassStats.getUpgradeFactor("SoftSoles,SpareBattery", "StepNoise"), 0.9)
	equal(ClassStats.getUpgradeFactor("SoftSoles,SpareBattery", "ReloadTime"), 1)
	equal(ClassStats.getUpgradeFactor("Hack,,", "StepNoise"), 1)
end)

test("um agente novo leva a lanterna e veste o padrão, sem ter pagado nada", function()
	local profile = ProfileRules.create()
	equal(profile.Credits, EconomyConfig.InitialCredits)
	equal(table.concat(ShopRules.getAvailable(profile), ","), "Flashlight")
	equal(profile.Suit, "StandardSuit")
	assert(ShopRules.isOwned(profile, "Flashlight") and ShopRules.isOwned(profile, "StandardSuit"))
	equal(#profile.UnlockedEquipment, 0)
	equal(ShopRules.buy(profile, "Flashlight"), "AlreadyOwned")
	-- A lista inicial não pode ser a mesma para todos.
	ShopRules.unequip(profile, "Flashlight")
	equal(#ProfileRules.create().Loadout, 1)
end)

test("comprar exige nível, créditos e dados, e só cobra quando entrega", function()
	local profile = ProfileRules.create()
	equal(ShopRules.buy(profile, "ContainmentPistol"), "AgentLevelTooLow")
	profile.XP = Progression.getRequired(20)
	equal(ShopRules.buy(profile, "ContainmentPistol"), "NotEnoughCredits")
	profile.Credits = 5000
	equal(ShopRules.buy(profile, "ExperimentalRifle"), "NotEnoughData")
	equal(ShopRules.buy(profile, "BioSample"), "ProductUnknown")
	equal(profile.Credits, 5000)
	equal(#profile.UnlockedEquipment, 0)
	equal(ShopRules.buy(profile, "ContainmentPistol"), nil)
	equal(profile.Credits, 5000 - ShopConfig.Products.ContainmentPistol.Credits)
	equal(ShopRules.buy(profile, "ContainmentPistol"), "AlreadyOwned")
	equal(#profile.UnlockedEquipment, 1)
end)

test("consumíveis se acumulam até o limite do estoque", function()
	local profile = rich()
	for index = 1, ShopConfig.MaxStock do
		equal(ShopRules.buy(profile, "MedicalKit"), nil)
		equal(profile.Inventory.MedicalKit, index)
	end
	local credits = profile.Credits
	equal(ShopRules.buy(profile, "MedicalKit"), "StockFull")
	equal(profile.Credits, credits)
	equal(ShopRules.isOwned(profile, "MedicalKit"), false)
end)

test("a mochila respeita os espaços, e um equipamento toma o lugar do outro", function()
	local profile = rich()
	equal(ShopRules.equip(profile, "PortableShield"), "NotOwned")
	equal(ShopRules.equip(profile, "MedicalKit"), "OutOfStock")
	equal(ShopRules.equip(profile, "SoftSoles"), "ProductUnknown")
	equal(ShopRules.equip(profile, "BioSample"), "ProductUnknown")
	for _, id in { "PortableShield", "ContainmentPistol", "ExperimentalRifle", "MedicalKit", "MedicalKit", "NoiseMaker" } do
		equal(ShopRules.buy(profile, id), nil)
	end
	equal(ShopRules.equip(profile, "PortableShield"), nil)
	equal(ShopRules.equip(profile, "ContainmentPistol"), nil)
	equal(ShopRules.equip(profile, "ExperimentalRifle"), nil)
	equal(table.concat(profile.Loadout, ","), "PortableShield,ExperimentalRifle")
	equal(ShopRules.equip(profile, "MedicalKit"), nil)
	equal(ShopRules.equip(profile, "MedicalKit"), nil)
	equal(ShopRules.equip(profile, "MedicalKit"), "OutOfStock")
	equal(ShopRules.equip(profile, "NoiseMaker"), "LoadoutFull")
	equal(#profile.Loadout, 4)
	ShopRules.unequip(profile, "MedicalKit")
	equal(ShopRules.equip(profile, "NoiseMaker"), nil)
	-- Escolher de novo o mesmo não duplica.
	equal(ShopRules.equip(profile, "ExperimentalRifle"), nil)
	equal(#profile.Loadout, 4)
end)

test("só vai para a missão o que há no estoque, e o que volta não passa do limite", function()
	local profile = rich()
	ShopRules.buy(profile, "MedicalKit")
	ShopRules.buy(profile, "MedicalKit")
	ShopRules.equip(profile, "MedicalKit")
	ShopRules.equip(profile, "MedicalKit")
	equal(table.concat(ShopRules.getAvailable(profile), ","), "Flashlight,MedicalKit,MedicalKit")
	equal(ShopRules.takeSupply(profile, "MedicalKit"), true)
	equal(table.concat(ShopRules.getAvailable(profile), ","), "Flashlight,MedicalKit")
	equal(ShopRules.takeSupply(profile, "MedicalKit"), true)
	equal(profile.Inventory.MedicalKit, nil)
	equal(ShopRules.takeSupply(profile, "MedicalKit"), false)
	-- A escolha continua lá, à espera de estoque.
	equal(#profile.Loadout, 3)
	ShopRules.returnSupply(profile, "MedicalKit")
	equal(profile.Inventory.MedicalKit, 1)
	profile.Inventory.MedicalKit = ShopConfig.MaxStock
	ShopRules.returnSupply(profile, "MedicalKit")
	equal(profile.Inventory.MedicalKit, ShopConfig.MaxStock)
end)

test("uniformes: só os comprados se vestem, e nenhum tem dois tons iguais", function()
	local profile = rich()
	equal(ShopRules.wear(profile, "NightSuit"), "NotOwned")
	equal(ShopRules.wear(profile, "MedicalKit"), "ProductUnknown")
	equal(ShopRules.buy(profile, "NightSuit"), nil)
	equal(ShopRules.wear(profile, "NightSuit"), nil)
	equal(profile.Suit, "NightSuit")
	for id, suit in AgentConfig.Suits do
		-- A prévia da loja troca um tom pelo outro: iguais, se confundiriam.
		local tones = {}
		for _, tone in { "Suit", "Armor", "Plate", "Glove" } do
			local key = suit[tone]:ToHex()
			assert(not tones[key], `{id}: {tone} repetido`)
			tones[key] = true
		end
	end
	equal(AgentConfig.getSuit("Hack"), AgentConfig.Suits.StandardSuit)
end)

test("o que é da loja sobrevive ao salvamento, e o estragado fica de fora", function()
	local profile = rich()
	for _, id in { "PortableShield", "SoftSoles", "HazardSuit", "MedicalKit" } do
		equal(ShopRules.buy(profile, id), nil)
	end
	ShopRules.equip(profile, "PortableShield")
	ShopRules.equip(profile, "MedicalKit")
	ShopRules.wear(profile, "HazardSuit")
	local again = ProfileRules.sanitize(profile)
	equal(table.concat(again.UnlockedEquipment, ","), "PortableShield,SoftSoles,HazardSuit")
	equal(table.concat(again.Loadout, ","), "PortableShield,MedicalKit")
	equal(again.Suit, "HazardSuit")
	equal(again.Inventory.MedicalKit, 1)
	equal(table.concat(ShopRules.getUpgrades(again), ","), "SoftSoles")

	local broken = ProfileRules.sanitize({
		UnlockedEquipment = { "SoftSoles", "SoftSoles", 5, "Hack", "MedicalKit", "Flashlight" },
		Inventory = { MedicalKit = 9999, Decontaminant = NAN, NoiseMaker = -4, ContainmentPistol = 3, Hack = 2, RevivalKit = 1.7 },
		Loadout = { "ExperimentalRifle", "Flashlight", "Flashlight", "MedicalKit", "MedicalKit", "MedicalKit", 7, "BioSample" },
		Suit = "NightSuit",
	})
	equal(table.concat(broken.UnlockedEquipment, ","), "SoftSoles")
	equal(broken.Inventory.MedicalKit, ShopConfig.MaxStock)
	equal(broken.Inventory.Decontaminant, nil)
	equal(broken.Inventory.NoiseMaker, nil)
	equal(broken.Inventory.ContainmentPistol, nil)
	equal(broken.Inventory.RevivalKit, 1)
	equal(table.concat(broken.Loadout, ","), "Flashlight,MedicalKit,MedicalKit")
	equal(broken.Suit, "StandardSuit")
end)

test("um progresso da versão anterior abre inteiro, com a loja no começo", function()
	local old = { Version = 1, XP = 700, Credits = 340, ResearchData = 9, Classes = { Medic = 2 }, SelectedClass = "Medic", DiscoveredExperiments = { "Observer" }, Statistics = { MissionsPlayed = 4 }, Claims = { "a" } }
	local stored, status = ProfileRules.claim({ Data = old }, "s", 1000, false)
	equal(status, "Claimed")
	local profile = stored.Data
	equal(profile.Version, ProfileConfig.Version)
	equal(profile.Credits, 340)
	equal(profile.Classes.Medic, 2)
	equal(profile.Statistics.MissionsPlayed, 4)
	equal(table.concat(profile.Loadout, ","), "Flashlight")
	equal(next(profile.Settings), nil)
end)

test("documentos lidos entram no arquivo com a missão, uma vez cada", function()
	local profile = ProfileRules.create()
	local gains = { Credits = 0, XP = 0, ResearchData = 0, Discoveries = {}, Documents = { "Foundation", "Foundation", "Unnamed" }, Statistics = {} }
	equal(ProfileRules.claimReward(profile, "a", gains), true)
	equal(table.concat(profile.DiscoveredDocuments, ","), "Foundation,Unnamed")
	local raw = { DiscoveredDocuments = { "Foundation", "Hack", 4 } }
	equal(table.concat(ProfileRules.sanitize(raw).DiscoveredDocuments, ","), "Foundation")
	assert(DocumentConfig.Foundation)
end)

test("opções: valores fora da faixa ou do passo são recusados, e só o que mudou é guardado", function()
	for _, setting in SettingsConfig.List do
		assert(Settings.isValid(setting.Id, setting.Default), `{setting.Id}: padrão inválido`)
		assert(Settings.isValid(setting.Id, setting.Min) and Settings.isValid(setting.Id, setting.Max), setting.Id)
		assert(not Settings.isValid(setting.Id, setting.Max + setting.Step), setting.Id)
		assert(not Settings.isValid(setting.Id, setting.Min - setting.Step), setting.Id)
		assert(Texts.Settings.Names[setting.Id] and Texts.Settings.Sections[setting.Section], setting.Id)
		assert(setting.Max <= SettingsConfig.LargestValue, setting.Id)
	end
	for _, value in { NAN, 1 / 0, "50", true, 55 } do
		equal(Settings.isValid("MasterVolume", value), false)
	end
	equal(Settings.isValid("Hack", 0), false)
	local clean = Settings.sanitize({ MasterVolume = 40, CreaturesVolume = 100, FieldOfView = 71, Hack = 1, SprintToggle = 1 })
	equal(clean.MasterVolume, 40)
	equal(clean.CreaturesVolume, nil)
	equal(clean.FieldOfView, nil)
	equal(clean.Hack, nil)
	equal(Settings.get(clean, "SprintToggle"), 1)
	equal(Settings.get(clean, "FieldOfView"), 70)
	equal(next(Settings.sanitize("x")), nil)
	equal(ProfileRules.sanitize({ Settings = { Brightness = 80 } }).Settings.Brightness, 80)
end)

test("toda recusa da loja tem texto", function()
	for _, key in { "ProductUnknown", "AlreadyOwned", "StockFull", "OutOfStock", "NotOwned", "LoadoutFull", "SuppliesReturned" } do
		assert(Texts.Notifications[key], key)
	end
	for _, field in Texts.Archive.Fields do
		assert(field.Name ~= "", field.Id)
	end
end)

Report.finish()
