-- Níveis, recompensas, classes e o progresso salvo. Uso, na raiz do projeto: lune run tests/progression
local load = require("./loader")
local Report = require("./report")
local test, equal = Report.test, Report.equal

local ClassConfig = load("src/shared/Configurations/ClassConfig.luau")
local ClassStats = load("src/shared/Modules/ClassStats.luau")
local EconomyConfig = load("src/shared/Configurations/EconomyConfig.luau")
local ExperimentConfig = load("src/shared/Configurations/ExperimentConfig.luau")
local ProfileConfig = load("src/shared/Configurations/ProfileConfig.luau")
local ProfileRules = load("src/server/Rules/ProfileRules.luau")
local ProfileStore = load("src/server/Core/ProfileStore.luau")
local Progression = load("src/shared/Modules/Progression.luau")
local ProgressionConfig = load("src/shared/Configurations/ProgressionConfig.luau")
local RewardRules = load("src/server/Rules/RewardRules.luau")
local Texts = load("src/shared/Configurations/Texts.luau")

local NAN = 0 / 0

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, entry in value do
		copy[key] = deepCopy(entry)
	end
	return copy
end

test("os níveis seguem os marcos da especificação e nunca voltam atrás", function()
	for _, milestone in ProgressionConfig.LevelMilestones do
		equal(Progression.getRequired(milestone.Level), milestone.XP)
		equal(Progression.getLevel(milestone.XP), milestone.Level)
		if milestone.XP > 0 then
			equal(Progression.getLevel(milestone.XP - 1), milestone.Level - 1)
		end
	end
	for level = 2, Progression.MaxLevel do
		assert(Progression.getRequired(level) > Progression.getRequired(level - 1), `nível {level}`)
	end
	equal(Progression.getLevel(1e9), Progression.MaxLevel)
	local current, total = Progression.getStep(150)
	equal(current, 50)
	equal(total, 150)
	current, total = Progression.getStep(1e9)
	equal(current, total)
end)

test("toda classe tem cinco níveis, melhora a cada um e tem textos", function()
	equal(#ClassConfig.Order, 5)
	equal(#ClassConfig.Levels, 5)
	for _, classId in ClassConfig.Order do
		local class = ClassConfig.Classes[classId]
		for stat, values in class.Stats do
			local neutral = ClassConfig.Neutral[stat]
			assert(neutral, `{classId}: {stat} sem valor neutro`)
			equal(#values, 5)
			local isLess = values[5] < neutral
			for level = 2, 5 do
				local isBetter = if isLess then values[level] <= values[level - 1] else values[level] >= values[level - 1]
				assert(isBetter, `{classId}: {stat} piora no nível {level}`)
			end
		end
		for _, passive in class.Passives do
			assert(class.Stats[passive.Stat], `{classId}: passiva sem {passive.Stat}`)
			equal(select(2, string.gsub(passive.Text, "%%s", "")), 1)
		end
		for _, name in { "Cooldown", "Seconds", "Range", "Amount" } do
			local values = class.Ability[name]
			assert(values == nil or #values == 5, `{classId}: {name}`)
		end
		for level = 1, 5 do
			assert(class.Ability.Cooldown[level] > class.Ability.Seconds[level], `{classId}: habilidade sem pausa`)
		end
		assert(class.Mastery ~= "", classId)
	end
end)

test("sem classe, tudo é neutro", function()
	for stat, neutral in ClassConfig.Neutral do
		equal(ClassStats.getValue(nil, 0, stat), neutral)
	end
	equal(ClassStats.getValue("Medic", 1, "WeaponPower"), 1)
	equal(ClassStats.getValue("Medic", 3, "HealPower"), ClassConfig.Classes.Medic.Stats.HealPower[3])
end)

local MISSION = { Size = "Medium", Seconds = 600, IsPrimaryDone = true, SecondaryDone = 2, ExtractedRatio = 1 }
local function deeds(changes)
	local own = RewardRules.newDeeds()
	own.Seconds = 600
	for name, value in changes or {} do
		own[name] = value
	end
	return own
end
local function find(reward, id)
	for _, line in reward.Lines do
		if line.Id == id then
			return line
		end
	end
	return nil
end

test("a missão completa paga os valores da especificação", function()
	local reward = RewardRules.compute(deeds({ Samples = 3, Documents = 1, Revives = 1 }), "Extracted", MISSION, 1)
	equal(find(reward, "PrimaryObjective").Credits, 250)
	equal(find(reward, "SecondaryObjective").Credits, 200)
	equal(find(reward, "TeamExtraction").Credits, 150)
	equal(find(reward, "Sample").Credits, 225)
	equal(find(reward, "Document").Credits, 25)
	equal(find(reward, "Revive").Credits, 30)
	equal(reward.Credits, 880)
	local credits, xp, data = 0, 0, 0
	for _, line in reward.Lines do
		credits += line.Credits
		xp += line.XP
		data += line.ResearchData
	end
	equal(reward.Credits, credits)
	equal(reward.XP, xp)
	equal(reward.ResearchData, data)
end)

test("quem cai, fica para trás ou chega no fim recebe menos do que é da equipe", function()
	local full = RewardRules.compute(deeds(), "Extracted", MISSION, 1)
	local eliminated = RewardRules.compute(deeds(), "Eliminated", MISSION, 1)
	equal(find(eliminated, "PrimaryObjective").Credits, 125)
	equal(find(eliminated, "TeamExtraction"), nil)
	assert(eliminated.Credits < full.Credits and eliminated.Credits > 0)
	local late = RewardRules.compute(deeds({ Seconds = 60 }), "Extracted", MISSION, 1)
	equal(find(late, "PrimaryObjective").Credits, 50)
	-- O que fez com as próprias mãos é dele por inteiro.
	equal(find(RewardRules.compute(deeds({ Samples = 1 }), "Eliminated", MISSION, 1), "Sample").Credits, 75)
	-- Meia equipe retirada, meia recompensa pela retirada.
	local half = table.clone(MISSION)
	half.ExtractedRatio = 0.5
	equal(find(RewardRules.compute(deeds(), "Extracted", half, 1), "TeamExtraction").Credits, 75)
end)

test("sem concluir nada, não há recompensa; curar tem limite", function()
	local failed = { Size = "Medium", Seconds = 300, IsPrimaryDone = false, SecondaryDone = 0, ExtractedRatio = 0 }
	local reward = RewardRules.compute(deeds(), "Eliminated", failed, 1)
	equal(#reward.Lines, 0)
	equal(reward.Credits + reward.XP + reward.ResearchData, 0)
	reward = RewardRules.compute(deeds({ Helps = 500 }), "Eliminated", failed, 1)
	equal(find(reward, "Help").Count, EconomyConfig.MaxHelps)
end)

test("mapas maiores pagam mais, e o cientista aproveita melhor as pesquisas", function()
	local large, small = table.clone(MISSION), table.clone(MISSION)
	large.Size, small.Size = "Large", "Small"
	assert(RewardRules.compute(deeds(), "Extracted", large, 1).Credits > RewardRules.compute(deeds(), "Extracted", small, 1).Credits)
	local own = deeds({ Samples = 3, Documents = 3, Discoveries = { "Observer" } })
	equal(find(RewardRules.compute(own, "Extracted", MISSION, 2), "Document").ResearchData, 6)
	equal(find(RewardRules.compute(own, "Extracted", MISSION, 1), "Discovery").ResearchData, 4)
end)

test("o texto de cada linha do resultado e de cada recusa existe", function()
	for id in ProgressionConfig.Rewards do
		assert(Texts.Rewards.Lines[id], id)
	end
	for id in EconomyConfig.Rewards do
		assert(ProgressionConfig.Rewards[id], id)
	end
	for _, key in { "ClassMaxed", "AgentLevelTooLow", "NotEnoughCredits", "NotEnoughData", "ClassLocked" } do
		assert(Texts.Notifications[key], key)
	end
end)

test("os créditos iniciais pagam uma classe, que já fica escolhida, e só uma", function()
	local profile = ProfileRules.create()
	equal(ProfileRules.selectClass(profile, "Medic"), "ClassLocked")
	equal(ProfileRules.upgradeClass(profile, "Medic"), nil)
	equal(profile.Classes.Medic, 1)
	equal(profile.SelectedClass, "Medic")
	equal(profile.Credits, 0)
	equal(ProfileRules.upgradeClass(profile, "Security"), "NotEnoughCredits")
	equal(profile.Classes.Security, nil)
end)

test("subir uma classe exige nível, créditos e dados, e para no último nível", function()
	local profile = ProfileRules.create()
	ProfileRules.upgradeClass(profile, "Engineer")
	profile.Credits = 1e6
	equal(ProfileRules.upgradeClass(profile, "Engineer"), "AgentLevelTooLow")
	profile.XP = Progression.getRequired(20)
	equal(ProfileRules.upgradeClass(profile, "Engineer"), nil)
	equal(ProfileRules.upgradeClass(profile, "Engineer"), "NotEnoughData")
	equal(profile.Classes.Engineer, 2)
	profile.ResearchData = 1000
	for _ = 3, 5 do
		equal(ProfileRules.upgradeClass(profile, "Engineer"), nil)
	end
	equal(ProfileRules.upgradeClass(profile, "Engineer"), "ClassMaxed")
	equal(profile.Classes.Engineer, 5)
	equal(profile.ResearchData, 1000 - 35)
end)

test("a mesma missão nunca é paga duas vezes", function()
	local profile = ProfileRules.create()
	local gains = { Credits = 100, XP = 120, ResearchData = 2, Discoveries = { "Observer" }, Statistics = { MissionsPlayed = 1 } }
	equal(ProfileRules.claimReward(profile, "a", gains), true)
	equal(ProfileRules.claimReward(profile, "a", gains), false)
	equal(profile.Credits, EconomyConfig.InitialCredits + 100)
	equal(profile.XP, 120)
	equal(profile.Statistics.MissionsPlayed, 1)
	equal(ProfileRules.claimReward(profile, "b", gains), true)
	equal(#profile.DiscoveredExperiments, 1)
	for index = 1, 100 do
		ProfileRules.claimReward(profile, `m{index}`, gains)
	end
	equal(#profile.Claims, ProfileConfig.RememberedClaims)
end)

test("um progresso estragado volta ao que dá para aproveitar", function()
	local clean = ProfileRules.sanitize({
		XP = NAN,
		Credits = -50,
		ResearchData = 7.9,
		Classes = { Medic = 99, Security = "x", Hacker = 3, Explorer = 0 },
		SelectedClass = "Security",
		DiscoveredExperiments = { "Observer", "Observer", 5, "Dragao" },
		Statistics = { MissionsPlayed = 3, Hack = 1 },
		Claims = "nada",
	})
	equal(clean.XP, 0)
	equal(clean.Credits, EconomyConfig.InitialCredits)
	equal(clean.ResearchData, 7)
	equal(clean.Classes.Medic, 5)
	equal(clean.Classes.Security, nil)
	equal(clean.Classes.Hacker, nil)
	equal(clean.Classes.Explorer, nil)
	equal(clean.SelectedClass, nil)
	equal(#clean.DiscoveredExperiments, 1)
	equal(clean.Statistics.MissionsPlayed, 3)
	equal(clean.Statistics.Hack, nil)
	equal(#clean.Claims, 0)
	for _, raw in { nil, 5, "x", {} } do
		equal(ProfileRules.sanitize(raw).Credits, EconomyConfig.InitialCredits)
	end
	assert(ExperimentConfig.Experiments.Observer)
end)

-- Um armazenamento de mentira. failures: quantas das próximas chamadas falham.
local function newBackend()
	local backend = { Data = {}, failures = 0, calls = 0 }
	backend.update = function(key, transform)
		backend.calls += 1
		if backend.failures > 0 then
			backend.failures -= 1
			error("armazenamento fora do ar")
		end
		local new = transform(deepCopy(backend.Data[key]))
		if new ~= nil then
			backend.Data[key] = deepCopy(new)
		end
	end
	return backend
end
local clock = 1000
local function newStore(backend, server, onWait)
	return ProfileStore.new(backend, {
		Server = server,
		now = function()
			return clock
		end,
		wait = function(seconds)
			clock += seconds
			if onWait then
				onWait()
			end
		end,
		warn = function() end,
	})
end

test("o progresso vai da base à missão e volta", function()
	local backend = newBackend()
	local base, mission = newStore(backend, "base"), newStore(backend, "missao")
	local profile = base:load("p")
	equal(profile.Credits, EconomyConfig.InitialCredits)
	ProfileRules.upgradeClass(profile, "Scientist")
	equal(base:save("p", profile, true), "Saved")
	local inMission = mission:load("p")
	equal(inMission.SelectedClass, "Scientist")
	inMission.Credits = 777
	equal(mission:save("p", inMission, true), "Saved")
	equal(base:load("p").Credits, 777)
end)

test("o servidor novo espera o anterior terminar de salvar", function()
	local backend = newBackend()
	local base = newStore(backend, "base")
	local profile = base:load("p")
	local waits = 0
	local mission = newStore(backend, "missao", function()
		waits += 1
		if waits == 2 then
			profile.Credits = 42
			equal(base:save("p", profile, true), "Saved")
		end
	end)
	equal(mission:load("p").Credits, 42)
	equal(waits, 2)
end)

test("um servidor que caiu não prende o progresso, e não grava mais por cima", function()
	local backend = newBackend()
	local dead = newStore(backend, "caido")
	local old = dead:load("p")
	local new = newStore(backend, "novo"):load("p")
	assert(new, "não assumiu")
	old.Credits = 999999
	equal(dead:save("p", old, false), "Lost")
	equal(backend.Data.p.Data.Credits, EconomyConfig.InitialCredits)
	-- Passado o prazo do cadeado, assume na hora.
	clock += ProfileConfig.LockSeconds
	local waits = 0
	assert(newStore(backend, "outro", function()
		waits += 1
	end):load("p"))
	equal(waits, 0)
end)

test("falhas passageiras são contornadas; uma queda longa não apaga nada", function()
	local backend = newBackend()
	local store = newStore(backend, "base")
	backend.failures = 2
	local profile = store:load("p")
	assert(profile, "não insistiu")
	profile.Credits = 300
	backend.failures = 2
	equal(store:save("p", profile, false), "Saved")
	backend.failures = 100
	equal(store:save("p", profile, false), "Failed")
	equal(store:load("p"), nil)
	backend.failures = 0
	equal(backend.Data.p.Data.Credits, 300)
end)

test("um progresso de uma versão mais nova do jogo não é lido nem alterado", function()
	local backend = newBackend()
	backend.Data.p = { Data = { Version = ProfileConfig.Version + 1, Credits = 5 } }
	equal(newStore(backend, "base"):load("p"), nil)
	equal(backend.Data.p.Data.Version, ProfileConfig.Version + 1)
	equal(backend.Data.p.Lock, nil)
end)

Report.finish()
