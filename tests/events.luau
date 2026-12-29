-- Acontecimentos aleatórios e o comportamento do Rastejante. Uso, na raiz do projeto: lune run tests/events
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local load = require("./loader")
local Report = require("./report")
local test, equal = Report.test, Report.equal

local AIBrain = load("src/server/Rules/AIBrain.luau")
local CharacterConfig = load("src/shared/Configurations/CharacterConfig.luau")
local DuctRules = load("src/server/Rules/DuctRules.luau")
local EventConfig = load("src/shared/Configurations/EventConfig.luau")
local EventRules = load("src/server/Rules/EventRules.luau")
local ExperimentConfig = load("src/shared/Configurations/ExperimentConfig.luau")
local GlareRules = load("src/server/Rules/GlareRules.luau")
local ItemConfig = load("src/shared/Configurations/ItemConfig.luau")
local LayoutGenerator = load("src/server/Rules/LayoutGenerator.luau")
local LayoutRules = load("src/server/Rules/LayoutRules.luau")
local ModuleCatalog = load("src/server/Rules/ModuleCatalog.luau")
local MissionConfig = load("src/shared/Configurations/MissionConfig.luau")
local Texts = load("src/shared/Configurations/Texts.luau")

local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local CRAWLER = ExperimentConfig.Experiments.Crawler

local function context(changes)
	local result = {
		IsInProgress = true, IsPowered = true, IsContained = false, IsCrawlerLoose = false, LockableDoors = 3,
		PlayersStanding = 2, PlayersDowned = 0, Active = {}, Counts = {}, Last = nil,
	}
	for key, value in changes or {} do
		result[key] = value
	end
	return result
end

test("são ao menos cinco acontecimentos, cada um com aviso, duração, resposta, textos e código", function()
	local count = 0
	for kind, event in EventConfig.Events do
		count += 1
		assert(event.WarningSeconds >= 3 and event.Seconds >= 20 and event.Weight > 0 and event.Threat > 0, kind)
		for _, group in { "Titles", "Warnings", "Hints" } do
			assert(#Texts.Events[group][kind] > 0, `{kind}: {group}`)
		end
		assert(fs.isFile(`src/server/Events/{kind}.luau`), `{kind}: sem módulo`)
		assert(event.EndedBy == nil or MissionConfig.HoldSeconds[event.EndedBy], `{kind}: {event.EndedBy}`)
		for _, other in event.Incompatible do
			assert(EventConfig.Events[other] and other ~= kind, `{kind}: {other}`)
		end
	end
	assert(count >= 5, `{count} acontecimentos`)
	for _, key in { "DoorLockdown", "SectorBlackout", "BlackoutOver", "SecurityReset", "CrawlerRecalled" } do
		assert(Texts.Notifications[key], key)
	end
end)

test("fora da missão em andamento, ou com a retirada chamada, nada começa", function()
	for kind in EventConfig.Events do
		equal(EventRules.getRefusal(kind, context({ IsInProgress = false })), "NotInProgress")
		equal(EventRules.getRefusal(kind, context({ PlayersStanding = 0 })), "NobodyStanding")
		equal(EventRules.getRefusal(kind, context({ Counts = { [kind] = 99 } })), "TooMany")
	end
	equal(EventRules.pick(context({ IsInProgress = false }), 0.5), nil)
end)

test("cada um respeita suas condições", function()
	equal(EventRules.getRefusal("Blackout", context({ IsPowered = false })), "NoPower")
	equal(EventRules.getRefusal("Lockdown", context({ LockableDoors = 0 })), "NoDoors")
	equal(EventRules.getRefusal("ContainmentBreach", context({ IsContained = true })), "NothingToEscape")
	equal(EventRules.getRefusal("ContainmentBreach", context({ IsCrawlerLoose = true })), "NothingToEscape")
	equal(EventRules.getRefusal("ContainmentBreach", context()), nil)
	equal(EventRules.getRefusal("Blackout", context({ PlayersDowned = 1 })), "SomeoneDowned")
end)

test("pares proibidos nunca acontecem juntos, em milhares de partidas simuladas", function()
	local random = math.random
	math.randomseed(404)
	local seenPairs = {}
	for _ = 1, 4000 do
		local active, counts, last = {}, {}, nil
		local isLoose = random() < 0.2
		local standing = random(1, 6)
		for _ = 1, 12 do
			if #active > 0 and random() < 0.5 then
				table.remove(active, random(1, #active))
			end
			local now = context({
				Active = active, Counts = counts, Last = last, IsPowered = random() < 0.8,
				IsCrawlerLoose = isLoose or table.find(active, "ContainmentBreach") ~= nil,
				PlayersStanding = standing, PlayersDowned = if standing > 1 and random() < 0.2 then 1 else 0,
			})
			local kind = EventRules.pick(now, random())
			if kind then
				table.insert(active, kind)
				counts[kind] = (counts[kind] or 0) + 1
				last = kind
			end
			local present, threat = table.clone(active), 0
			if isLoose and not table.find(present, "ContainmentBreach") then
				table.insert(present, "ContainmentBreach")
			end
			assert(#active <= EventConfig.MaxActive, "acontecimentos demais")
			for index, first in present do
				threat += EventConfig.Events[first].Threat
				for other = index + 1, #present do
					assert(EventRules.areCompatible(first, present[other]), `{first} com {present[other]}`)
					seenPairs[first .. present[other]] = true
				end
			end
			assert(threat <= EventConfig.MaxThreat, `ameaça {threat}`)
			-- As duas situações que tirariam qualquer saída.
			local function has(name)
				return table.find(present, name) ~= nil
			end
			assert(not (has("Blackout") and has("ContainmentBreach")), "apagão com a criatura solta")
			assert(not (has("Lockdown") and has("ContainmentBreach")), "portas trancadas com a criatura solta")
		end
	end
	assert(next(seenPairs), "nenhum par aconteceu")
end)

test("o sorteio alcança todos e não repete o último", function()
	local seen = {}
	for step = 0, 200 do
		local kind = EventRules.pick(context({ Last = "Blackout" }), step / 200)
		seen[kind] = true
	end
	equal(seen.Blackout, nil)
	for kind in EventConfig.Events do
		assert(kind == "Blackout" or seen[kind], kind)
	end
	equal(EventRules.pick(context({ IsPowered = false, IsContained = true, Last = "ChemicalLeak", Counts = { FalseAlarm = 9 } }), 0.5), "ChemicalLeak")
end)

-- As passagens de uma planta, como o MapAssembler as monta.
local function getLinks(layout)
	local links, doors = {}, {}
	for number, link in LayoutRules.resolve(layout).Links do
		if link.Kind ~= "Secret" then
			table.insert(links, { A = link.From.Placement, B = link.To.Placement, Door = if link.Kind == "Door" then number else nil })
			if link.Kind == "Door" then
				table.insert(doors, number)
			end
		end
	end
	return links, doors
end

-- Os módulos a que se chega da entrada.
local function getReached(links, locked)
	local reached, isGrowing = { [1] = true }, true
	while isGrowing do
		isGrowing = false
		for _, link in links do
			if not (link.Door and locked[link.Door]) and reached[link.A] ~= reached[link.B] then
				reached[link.A], reached[link.B] = true, true
				isGrowing = true
			end
		end
	end
	return reached
end

test("o bloqueio nunca prende ninguém nem isola um lugar essencial, em 60 mapas sorteados", function()
	local withDoors, total = 0, 0
	for _, size in { "Small", "Medium", "Large" } do
		for seed = 1, 20 do
			local result = LayoutGenerator.generate(seed, size)
			if not result then
				continue
			end
			total += 1
			local links, doors = getLinks(result.Layout)
			-- Essenciais: tudo que não é sala comum e, em cada mapa, uma sala com alguém dentro.
			local essential, common = {}, {}
			for index, placement in result.Layout do
				local category = ModuleCatalog.Modules[placement.Module].Category
				local isCommon = category == "Room" and not table.find({ "GeneratorRoom", "SecurityRoom", "Containment" }, placement.Module)
				essential[index] = not isCommon
				if isCommon then
					table.insert(common, index)
				end
			end
			essential[common[seed % #common + 1]] = true
			local chosen = EventRules.chooseLockedDoors(links, doors, EventConfig.MaxLockedDoors, essential)
			assert(#chosen <= EventConfig.MaxLockedDoors, "portas demais")
			local locked = {}
			for _, door in chosen do
				locked[door] = true
			end
			local reached = getReached(links, locked)
			for index in result.Layout do
				if essential[index] and result.Layout[index].Module ~= "SecretRoom" then
					assert(reached[index], `{size} {seed}: {result.Layout[index].Module} ficou sem caminho`)
				end
			end
			withDoors += if #chosen > 0 then 1 else 0
		end
	end
	assert(withDoors > total * 0.9, `só {withDoors} de {total} mapas têm porta que possa ser trancada`)
	print(`        {withDoors} de {total} mapas têm porta que pode ser trancada`)
end)

test("a região de um apagão junta os lugares mais próximos, no número pedido, e pula os protegidos", function()
	local links = { { A = 1, B = 2 }, { A = 2, B = 3 }, { A = 3, B = 4 }, { A = 4, B = 5 }, { A = 2, B = 6 } }
	local region = EventRules.getRegion(links, 3, 3, { [2] = true })
	table.sort(region)
	equal(table.concat(region, " "), "1 3 4")
	equal(#EventRules.getRegion(links, 1, 99, {}), 6)
end)

do
	local HERE = Vector3.new(0, 3, 0)
	local function duct(x, z)
		return CFrame.new(x, 0, z)
	end

	test("dutos: só servem de atalho para longe, e nunca saem em cima de alguém", function()
		local ducts = { duct(5, 0), duct(100, 0), duct(120, 0) }
		local entry, exit = DuctRules.chooseRoute(ducts, HERE, Vector3.new(105, 3, 0), {})
		equal(entry, 1)
		equal(exit, 2)
		equal(DuctRules.chooseRoute(ducts, HERE, Vector3.new(20, 3, 0), {}), nil)
		local _, other = DuctRules.chooseRoute(ducts, HERE, Vector3.new(105, 3, 0), { Vector3.new(98, 3, 0) })
		equal(other, 3)
		equal(DuctRules.chooseRoute({ duct(5, 0) }, HERE, Vector3.new(105, 3, 0), {}), nil)
	end)

	test("dutos: na fuga, não passa por quem a ameaça; para surgir, prefere longe de todos", function()
		local ducts = { duct(10, 0), duct(-18, 0) }
		equal(DuctRules.chooseHideout(ducts, HERE, { Vector3.new(8, 3, 0) }), 2)
		equal(DuctRules.chooseHideout(ducts, HERE, {}), 1)
		equal(DuctRules.chooseHideout({}, HERE, {}), nil)
		equal(DuctRules.chooseFar({ duct(5, 0), duct(80, 0) }, { HERE }, 30, 0.1), 2)
		equal(DuctRules.chooseFar({ duct(5, 0), duct(20, 0) }, { HERE }, 30, 0.1), 2)
	end)

	test("luz: um facho firme o faz fugir; piscar não; cada fuga o deixa mais teimoso", function()
		local glare = CRAWLER.Glare
		local function shine(state, lights, start)
			for step = 1, 100 do
				if GlareRules.step(state, lights, 0.2, start + step * 0.2, glare) then
					return step * 0.2
				end
			end
			return nil
		end
		local state = GlareRules.new()
		local first = shine(state, 1, 0)
		assert(first >= glare.Seconds and first < glare.Seconds + 0.3, `{first} s`)
		local second = shine(state, 1, 10)
		assert(second > first, "não ficou mais teimoso")
		assert(shine(GlareRules.new(), 2, 0) < first, "duas lanternas não ajudam")
		-- Depois de um tempo sem luz, volta ao começo.
		equal(shine(state, 1, 10 + glare.ResetSeconds * 2), first)
		local blinking = GlareRules.new()
		for step = 1, 60 do
			assert(not GlareRules.step(blinking, step % 2, 0.2, step * 0.2, glare), "fugiu de uma luz que pisca")
		end
	end)

	test("luz: espantá-lo várias vezes esvazia a lanterna", function()
		local repels = ItemConfig.Flashlight.Charges / CRAWLER.Glare.BatteryCost
		assert(repels >= 4 and repels <= 10, `{repels} vezes`)
	end)

	local function senses(now, targets, noises, position)
		return {
			Now = now, Position = position or HERE, Targets = targets or {}, Noises = noises or {},
			PatrolPoint = Vector3.new(60, 3, 0), Home = HERE,
		}
	end
	local function player(distance, isMoving, isVisible)
		return { Id = 1, Position = Vector3.new(0, 3, distance), Distance = distance, IsVisible = isVisible, IsMoving = isMoving }
	end
	local function awake(state)
		local memory = AIBrain.new(0, CRAWLER)
		memory.WakeAt = 0
		memory.State = state or "Patrolling"
		return memory
	end

	test("Rastejante: vai atrás do som, e caça quem se mexe por perto em menos de 1,5 s", function()
		local memory = awake()
		local noise = { Position = Vector3.new(0, 3, 50), Distance = 50 }
		local decision = AIBrain.step(memory, senses(1, {}, { noise }), 0.2, CRAWLER)
		equal(memory.State, "Investigating")
		equal(decision.MoveTo, noise.Position)
		local seconds = 0
		while memory.State ~= "Chasing" and seconds < 5 do
			seconds += 0.2
			AIBrain.step(memory, senses(1 + seconds, { player(18, true, true) }), 0.2, CRAWLER)
		end
		assert(seconds <= 1.5, `{seconds} s`)
	end)

	test("Rastejante: perseguindo, segue os passos de quem não vê; o Observador, não", function()
		local function chase(profile)
			local memory = awake("Chasing")
			memory.TargetId, memory.LastSeen, memory.LastVisibleAt = 1, Vector3.new(0, 3, 12), 0
			local target = player(30, true, false)
			local steps = { { Position = target.Position, Distance = 30 } }
			for step = 1, 45 do
				AIBrain.step(memory, senses(step * 0.2, { target }, steps), 0.2, profile)
			end
			return memory
		end
		equal(chase(CRAWLER).State, "Chasing")
		equal(chase(CRAWLER).LastSeen.Z, 30)
		assert(chase(ExperimentConfig.Experiments.Observer).State ~= "Chasing", "o Observador ouviu os passos")
	end)

	test("Rastejante: espantado, foge, ignora tudo por um tempo e volta a vagar", function()
		local memory = awake("Chasing")
		memory.TargetId, memory.Suspicion = 1, { [1] = 100 }
		local hideout = Vector3.new(40, 3, 0)
		AIBrain.repel(memory, 0, hideout, 10)
		for step = 1, 45 do
			local decision = AIBrain.step(memory, senses(step * 0.2, { player(6, true, true) }, { { Position = HERE, Distance = 1 } }), 0.2, CRAWLER)
			equal(memory.State, "Fleeing")
			equal(decision.MoveTo, hideout)
			equal(decision.HitTargetId, nil)
		end
		AIBrain.step(memory, senses(10.2, {}, { { Position = HERE, Distance = 1 } }), 0.2, CRAWLER)
		equal(memory.State, "Patrolling")
		-- Atordoado, a luz não o acorda.
		local stunned = awake()
		AIBrain.stun(stunned, 0, 5)
		AIBrain.repel(stunned, 1, hideout, 10)
		equal(stunned.State, "Stunned")
	end)

	test("Rastejante: no claro é bem mais lento, mas ainda alcança quem só anda", function()
		local lit = CRAWLER.ChaseSpeed * CRAWLER.LitSpeedFactor
		assert(lit > CharacterConfig.WalkSpeed and lit < CRAWLER.ChaseSpeed * 0.85, `{lit}`)
		assert(CRAWLER.ChaseSpeed * CRAWLER.Glare.SlowFactor < CharacterConfig.WalkSpeed, "a luz não o segura")
		assert(CRAWLER.AttackDamage * 4 < CharacterConfig.MaxHealth, "mata em quatro golpes")
	end)

	test("toda criatura que uma missão acrescenta existe", function()
		for name, mission in MissionConfig.Missions do
			for kind in mission.Experiments or {} do
				assert(ExperimentConfig.Experiments[kind], `{name}: {kind}`)
			end
		end
	end)
end

Report.finish()
