-- Testes dos módulos puros. Uso, na raiz do projeto: lune run tests/unit
local load = require("./loader")
local Report = require("./report")
local test, equal, throws = Report.test, Report.equal, Report.throws

local Lifecycle = load("src/shared/Modules/Lifecycle.luau")
local RateLimiter = load("src/shared/Modules/RateLimiter.luau")
local Validate = load("src/shared/Modules/Validate.luau")
local RemoteDefinitions = load("src/shared/Shared/RemoteDefinitions.luau")
local RemoteGuard = load("src/server/Core/RemoteGuard.luau")
local ServerRole = load("src/server/Core/ServerRole.luau")
local CharacterConfig = load("src/shared/Configurations/CharacterConfig.luau")
local ContaminationRules = load("src/server/Rules/ContaminationRules.luau")
local EnergyModel = load("src/server/Rules/EnergyModel.luau")
local Modifiers = load("src/server/Rules/Modifiers.luau")
local MovementAudit = load("src/server/Rules/MovementAudit.luau")
local InteractionConfig = load("src/shared/Configurations/InteractionConfig.luau")
local InteractionRules = load("src/server/Rules/InteractionRules.luau")
local InventoryConfig = load("src/shared/Configurations/InventoryConfig.luau")
local InventoryRules = load("src/server/Rules/InventoryRules.luau")
local ItemConfig = load("src/shared/Configurations/ItemConfig.luau")
local LayoutRules = load("src/server/Rules/LayoutRules.luau")
local DocumentConfig = load("src/shared/Configurations/DocumentConfig.luau")
local GameConfig = load("src/shared/Configurations/GameConfig.luau")
local MissionConfig = load("src/shared/Configurations/MissionConfig.luau")
local ObjectiveRules = load("src/server/Rules/ObjectiveRules.luau")
local PartyRules = load("src/server/Rules/PartyRules.luau")
local Texts = load("src/shared/Configurations/Texts.luau")
local AIBrain = load("src/server/Rules/AIBrain.luau")
local ExperimentConfig = load("src/shared/Configurations/ExperimentConfig.luau")
local Perception = load("src/server/Rules/Perception.luau")
local Signal = load("src/shared/Modules/Signal.luau")
local EconomyConfig = load("src/shared/Configurations/EconomyConfig.luau")
local ProgressionConfig = load("src/shared/Configurations/ProgressionConfig.luau")
local BatteryRules = load("src/server/Rules/BatteryRules.luau")
local CombatRules = load("src/server/Rules/CombatRules.luau")
local EquipmentConfig = load("src/shared/Configurations/EquipmentConfig.luau")
local NoiseConfig = load("src/shared/Configurations/NoiseConfig.luau")
local WeaponConfig = load("src/shared/Configurations/WeaponConfig.luau")
local AgentConfig = load("src/shared/Configurations/AgentConfig.luau")
local AgentNumbers = load("src/server/Rules/AgentNumbers.luau")
local AgentPose = load("src/shared/Modules/AgentPose.luau")
local GripConfig = load("src/shared/Configurations/GripConfig.luau")

local LifeConfig = load("src/shared/Configurations/LifeConfig.luau")
local LifeRules = load("src/server/Rules/LifeRules.luau")

local NAN = 0 / 0

test("Lifecycle roda todos os Init, em ordem, antes dos Start", function()
	local calls = {}
	local function entry(name)
		return {
			Name = name,
			Module = {
				Init = function()
					table.insert(calls, "Init" .. name)
				end,
				Start = function()
					table.insert(calls, "Start" .. name)
				end,
			},
		}
	end
	Lifecycle.run({ entry("A"), { Name = "Vazio", Module = {} }, entry("B") })
	equal(table.concat(calls, " "), "InitA InitB StartA StartB")
end)

test("Lifecycle para no Init com erro e diz qual módulo falhou", function()
	local started = false
	throws(function()
		Lifecycle.run({
			{
				Name = "Quebrado",
				Module = {
					Init = function()
						error("motivo")
					end,
				},
			},
			{
				Name = "Outro",
				Module = {
					Start = function()
						started = true
					end,
				},
			},
		})
	end, "Init de Quebrado falhou")
	equal(started, false)
end)

test("RateLimiter permite a rajada, recusa o excesso e se recupera aos poucos", function()
	local now = 0
	local limiter = RateLimiter.new({ Max = 4, Seconds = 2 }, function()
		return now
	end)
	for _ = 1, 4 do
		equal(limiter:allow(1), true)
	end
	equal(limiter:allow(1), false)
	now = 0.5
	equal(limiter:allow(1), true)
	equal(limiter:allow(1), false)
	now = 100
	for _ = 1, 4 do
		equal(limiter:allow(1), true)
	end
	equal(limiter:allow(1), false)
end)

test("RateLimiter separa os jogadores e esquece quem saiu", function()
	local limiter = RateLimiter.new({ Max = 1, Seconds = 10 }, function()
		return 0
	end)
	equal(limiter:allow(1), true)
	equal(limiter:allow(1), false)
	equal(limiter:allow(2), true)
	limiter:forget(1)
	equal(limiter:allow(1), true)
end)

test("Validate.number e integer recusam NaN, infinito, fora da faixa e outros tipos", function()
	for _, check in { Validate.number(0, 10), Validate.integer(0, 10) } do
		equal(check(0), true)
		equal(check(10), true)
		for _, bad in { NAN, math.huge, -math.huge, -1, 11, "5", {}, true } do
			equal(check(bad), false)
		end
		equal(check(nil), false)
	end
	equal(Validate.number(0, 10)(2.5), true)
	equal(Validate.integer(0, 10)(2.5), false)
end)

test("Validate.string limita o tamanho e recusa UTF-8 inválido", function()
	local check = Validate.string(4)
	equal(check(""), true)
	equal(check("abcd"), true)
	equal(check("abcde"), false)
	equal(check("\255\254"), false)
	equal(check(12), false)
end)

test("Validate.oneOf, boolean e optional", function()
	local role = Validate.oneOf({ "Medic", "Engineer" })
	equal(role("Medic"), true)
	equal(role("Admin"), false)
	equal(role(1), false)
	equal(Validate.boolean()(false), true)
	equal(Validate.boolean()(0), false)
	equal(Validate.optional(role)(nil), true)
	equal(Validate.optional(role)("Admin"), false)
end)

test("Validate.arguments recusa argumentos a mais, a menos e trocados", function()
	local checks = { Validate.string(10), Validate.optional(Validate.boolean()) }
	equal(Validate.arguments(checks, table.pack("a", true)), true)
	equal(Validate.arguments(checks, table.pack("a")), true)
	equal(Validate.arguments(checks, table.pack()), false)
	equal(Validate.arguments(checks, table.pack(true, "a")), false)
	equal(Validate.arguments(checks, table.pack("a", true, 1)), false)
	equal(Validate.arguments(checks, table.pack("a", true, nil)), false)
end)

test("RemoteGuard aceita, recusa por parâmetro e por frequência", function()
	local guard = RemoteGuard.new({
		Buy = { Kind = "Request", Args = { Validate.string(5) }, Rate = { Max = 2, Seconds = 1 } },
		Notice = { Kind = "ToClient" },
	}, function()
		return 0
	end)
	equal(guard:check(1, "Buy", table.pack("item")), nil)
	equal(guard:check(1, "Buy", table.pack(99)), "InvalidArguments")
	equal(guard:check(1, "Buy", table.pack("item")), "RateLimited")
	equal(guard:check(2, "Buy", table.pack("item")), nil)
	guard:forget(1)
	equal(guard:check(1, "Buy", table.pack("item")), nil)
end)

test("RemoteGuard impede remote do cliente sem validação ou sem limite", function()
	throws(function()
		RemoteGuard.new({ Open = { Kind = "ToServer", Args = {} } })
	end, "precisa de Args e Rate")
	throws(function()
		RemoteGuard.new({ Open = { Kind = "Request", Rate = { Max = 1, Seconds = 1 } } })
	end, "precisa de Args e Rate")
end)

test("RemoteDefinitions do jogo é aceito pelo RemoteGuard", function()
	RemoteGuard.new(RemoteDefinitions)
end)

local function resolve(overrides)
	local info = { IsStudio = false, StudioRole = "Mission", PrivateServerId = "", PrivateServerOwnerId = 0 }
	for key, value in overrides do
		info[key] = value
	end
	return ServerRole.resolve(info)
end

test("ServerRole: público e VIP são base, reservado é missão", function()
	equal(resolve({}), "Lobby")
	equal(resolve({ PrivateServerId = "vip", PrivateServerOwnerId = 7 }), "Lobby")
	equal(resolve({ PrivateServerId = "reservado" }), "Mission")
end)

test("ServerRole: no Studio vale o atributo, e um valor errado é avisado", function()
	equal(resolve({ IsStudio = true }), "Mission")
	equal(resolve({ IsStudio = true, StudioRole = "Lobby" }), "Lobby")
	throws(function()
		resolve({ IsStudio = true, StudioRole = "Missao" })
	end, "StudioServerRole deve ser")
end)

local ENERGY = { Max = 100, DrainPerSecond = 20, RegenPerSecond = 10, RegenDelay = 1, RecoverThreshold = 25 }

-- Roda a energia por alguns segundos, em passos de 0,1 s; retorna quantos passos foram correndo.
local function runEnergy(state, seconds, overrides)
	local step = {
		Seconds = 0.1,
		WantsSprint = true,
		IsMoving = true,
		Limit = 100,
		DrainMultiplier = 1,
		RegenMultiplier = 1,
	}
	for key, value in overrides or {} do
		step[key] = value
	end
	local sprinted = 0
	for _ = 1, math.round(seconds / 0.1) do
		if EnergyModel.step(state, step, ENERGY) then
			sprinted += 1
		end
	end
	return sprinted
end

local function near(actual, expected)
	if math.abs(actual - expected) > 1e-6 then
		error(`esperado {expected}, obtido {actual}`, 2)
	end
end

test("energia: correr gasta; parado ou sem pedir, não", function()
	local state = EnergyModel.new(ENERGY)
	equal(runEnergy(state, 2), 20)
	near(state.Value, 60)
	equal(runEnergy(state, 0.5, { IsMoving = false }), 0)
	equal(runEnergy(state, 0.5, { WantsSprint = false }), 0)
	near(state.Value, 60)
end)

test("energia: recupera depois da pausa e não passa do limite", function()
	local state = EnergyModel.new(ENERGY)
	runEnergy(state, 2)
	runEnergy(state, 1, { WantsSprint = false })
	assert(state.Value < 61.1, `{state.Value}`)
	runEnergy(state, 2, { WantsSprint = false })
	assert(state.Value > 79 and state.Value < 82, `{state.Value}`)
	runEnergy(state, 60, { WantsSprint = false, Limit = 90 })
	near(state.Value, 90)
end)

test("energia: quem zera só volta a correr a partir do mínimo, mesmo segurando o botão", function()
	local state = EnergyModel.new(ENERGY)
	runEnergy(state, 5.1)
	equal(state.IsExhausted, true)
	equal(runEnergy(state, 3), 0)
	assert(state.Value > 15 and state.Value < 25, `{state.Value}`)
	assert(runEnergy(state, 2) > 0, "não voltou a correr")
end)

test("energia: multiplicadores e limite reduzido valem na hora", function()
	local state = EnergyModel.new(ENERGY)
	runEnergy(state, 1, { DrainMultiplier = 0.5 })
	near(state.Value, 90)
	runEnergy(state, 0.1, { WantsSprint = false, Limit = 50 })
	near(state.Value, 50)
end)

test("contaminação: perda proporcional, e o limite mínimo ainda permite correr", function()
	local config = CharacterConfig.Contamination
	equal(ContaminationRules.getEnergyFactors(0, config), 1)
	local limit, regen = ContaminationRules.getEnergyFactors(50, config)
	near(limit, 1 - config.EnergyLimitPenalty / 2)
	near(regen, 1 - config.EnergyRegenPenalty / 2)
	local worst, worstRegen = ContaminationRules.getEnergyFactors(config.Max, config)
	assert(worst * CharacterConfig.Energy.Max > CharacterConfig.Energy.RecoverThreshold, "exaustão permanente")
	assert(worstRegen > 0, "a energia nunca voltaria")
end)

test("Modifiers acumula fontes e retira uma de cada vez", function()
	local modifiers = Modifiers.new()
	equal(modifiers:get("Speed"), 1)
	modifiers:set("Speed", "Lama", 0.5)
	modifiers:set("Speed", "Lama", 0.5)
	modifiers:set("Speed", "Dardo", 0.5)
	equal(modifiers:get("Speed"), 0.25)
	equal(modifiers:get("EnergyDrain"), 1)
	modifiers:set("Speed", "Lama", nil)
	equal(modifiers:get("Speed"), 0.5)
end)

local AUDIT = CharacterConfig.MovementAudit

-- Anda em linha reta; retorna quantos passos foram recusados.
local function walk(audit, x, speed, seconds, allowed)
	local refused = 0
	for _ = 1, math.round(seconds / 0.1) do
		x += speed * 0.1
		if audit:step(x, 0, 0.1, allowed) == "Refused" then
			refused += 1
		end
	end
	return refused, x
end

test("movimento: velocidade normal nunca é recusada, nem ao parar de correr", function()
	local audit = MovementAudit.new(AUDIT, 0, 0)
	local refused, x = walk(audit, 0, 24, 60, 24)
	equal(refused, 0)
	-- O cliente ainda corre por 0,5 s depois que o servidor já reduziu a velocidade.
	refused, x = walk(audit, x, 24, 0.5, 16)
	equal(refused, 0)
	equal((walk(audit, x, 16, 60, 16)), 0)
end)

test("movimento: aceita o atraso de 1 s da conexão", function()
	local audit = MovementAudit.new(AUDIT, 0, 0)
	local _, x = walk(audit, 0, 24, 5, 24)
	equal((walk(audit, x, 0, 1, 24)), 0)
	equal(audit:step(x + 24, 0, 0.1, 24), "Burst")
	equal(audit:step(x + 26, 0, 0.1, 24), "Normal")
end)

test("movimento: velocidade dobrada e salto de posição são recusados", function()
	local audit = MovementAudit.new(AUDIT, 0, 0)
	local refused = walk(audit, 0, 32, 5, 16)
	assert(refused > 0, "velocidade dobrada passou")
	audit = MovementAudit.new(AUDIT, 0, 0)
	equal(audit:step(60, 0, 0.1, 16), "Refused")
	equal(audit:step(0 / 0, 0, 0.1, 16), "Refused")
	-- Continua medindo a partir da última posição aceita.
	equal(audit:step(1, 0, 0.1, 16), "Normal")
end)

test("movimento: um salto visto aos pedaços volta para antes do salto inteiro", function()
	local audit = MovementAudit.new(AUDIT, 0, 0)
	equal(audit:step(1, 0, 0.1, 16), "Normal")
	equal(audit:step(25, 0, 0.1, 16), "Burst")
	equal(audit:step(60, 0, 0.1, 16), "Refused")
	equal(audit:step(25, 0, 0.1, 16), "Refused")
	equal(audit:step(2, 0, 0.1, 16), "Normal")
end)

test("movimento: transporte feito pelo servidor é aceito", function()
	local audit = MovementAudit.new(AUDIT, 0, 0)
	audit:moveTo(500, 500)
	equal(audit:step(501, 500, 0.1, 16), "Normal")
	equal(audit:step(0, 0, 0.1, 16), "Refused")
end)

local function interact(overrides)
	local request =
		{ IsEnabled = true, Distance = 5, MaxDistance = 7, HasSight = true, HoldSeconds = 1, HeldFor = 1 }
	for key, value in overrides do
		request[key] = value
	end
	return InteractionRules.getRefusal(request, { DistanceTolerance = 4, HoldTolerance = 0.3 })
end

test("interação: aceita a válida, com folga para o atraso", function()
	equal(interact({}), nil)
	equal(interact({ Distance = 11, HeldFor = 0.7 }), nil)
	equal(interact({ HoldSeconds = 0, HeldFor = 0 }), nil)
end)

test("interação: recusa distância, parede, tecla solta e aviso desligado", function()
	equal(interact({ Distance = 11.1 }), "TooFar")
	equal(interact({ Distance = 0 / 0 }), "TooFar")
	equal(interact({ HasSight = false }), "Blocked")
	equal(interact({ HeldFor = 0.5 }), "HoldTooShort")
	equal(interact({ IsEnabled = false }), "Disabled")
end)

test("inventário: cada categoria vai para o seu espaço, até encher", function()
	local slots = InventoryConfig.Slots
	local inventory = InventoryRules.new(slots)
	equal(InventoryRules.add(inventory, slots, "Kit", "Consumable", 1), 3)
	equal(InventoryRules.add(inventory, slots, "Spray", "Consumable", 1), 4)
	equal(InventoryRules.add(inventory, slots, "Kit", "Consumable", 1), nil)
	equal(InventoryRules.add(inventory, slots, "Sample", "MissionItem", 1), 5)
	equal(InventoryRules.add(inventory, slots, "Sample", "MissionItem", 1), nil)
	equal(table.concat(inventory, ","), ",,Kit,Spray,Sample")
	equal(InventoryRules.remove(inventory, 3), "Kit")
	equal(InventoryRules.remove(inventory, 3), nil)
	equal(InventoryRules.add(inventory, slots, "Other", "Consumable", 1), 3)
end)

test("inventário: item grande ocupa espaços vizinhos e os libera inteiros", function()
	local slots = { "Consumable", "Consumable", "Consumable", "MissionItem" }
	local inventory = InventoryRules.new(slots)
	equal(InventoryRules.add(inventory, slots, "Big", "Consumable", 2), 1)
	equal(table.concat(inventory, ","), "Big,+,,")
	equal(InventoryRules.add(inventory, slots, "Big", "Consumable", 2), nil)
	equal(InventoryRules.get(inventory, 2), nil)
	equal(InventoryRules.remove(inventory, 2), nil)
	equal(InventoryRules.remove(inventory, 1), "Big")
	equal(table.concat(inventory, ","), ",,,")
	equal(InventoryRules.get(inventory, 99), nil)
end)

test("todo item cabe em um inventário vazio", function()
	for itemId, item in ItemConfig do
		local inventory = InventoryRules.new(InventoryConfig.Slots)
		assert(InventoryRules.add(inventory, InventoryConfig.Slots, itemId, item.Category, item.Size), itemId)
		assert(not string.find(itemId, "[,+]"), `{itemId} tem um caractere reservado`)
	end
end)

test("Signal avisa todos, e quem se desconecta para de ouvir", function()
	local signal, heard = Signal.new(), {}
	local disconnect = signal:connect(function(value)
		table.insert(heard, "a" .. value)
	end)
	signal:connect(function(value)
		table.insert(heard, "b" .. value)
	end)
	signal:fire(1)
	disconnect()
	signal:fire(2)
	table.sort(heard)
	equal(table.concat(heard, " "), "a1 b1 b2")
end)

test("toda interação tem alcance e tempo válidos", function()
	for name, config in InteractionConfig.Types do
		assert(config.MaxDistance > 0 and config.HoldSeconds >= 0, name)
	end
end)

local function placed(module, x, z, rotation)
	return { Module = module, X = x, Z = z, Rotation = rotation or 0 }
end

local function hasOpening(openings, x, z, side)
	for _, opening in openings do
		if opening.X == x and opening.Z == z and opening.Side == side then
			return true
		end
	end
	return false
end

test("planta: girar um módulo leva junto células e aberturas", function()
	-- Enfermaria: 2 por 1, com aberturas ao sul da primeira célula e a leste da segunda.
	local straight = LayoutRules.getOpenings(placed("Infirmary", 5, 5, 0), 1)
	assert(hasOpening(straight, 5, 5, 2) and hasOpening(straight, 6, 5, 1), "sem giro")
	local quarter = LayoutRules.getOpenings(placed("Infirmary", 5, 5, 1), 1)
	assert(hasOpening(quarter, 5, 5, 3) and hasOpening(quarter, 5, 6, 2), "um quarto")
	local half = LayoutRules.getOpenings(placed("Infirmary", 5, 5, 2), 1)
	assert(hasOpening(half, 6, 5, 0) and hasOpening(half, 5, 5, 3), "meia volta")
	local width, depth = LayoutRules.getFootprint(placed("Infirmary", 5, 5, 3))
	equal(width, 1)
	equal(depth, 2)
end)

test("planta: liga aberturas opostas com a porta certa e sela as demais", function()
	local resolved = LayoutRules.resolve({
		placed("Entrance", 0, 2),
		placed("CorridorCross", 0, 1),
		placed("CorridorStraight", 0, 0),
		placed("SecretRoom", 1, 1, 1),
		placed("Extraction", 0, -1),
	})
	equal(#resolved.Problems, 0)
	local kinds = {}
	for _, link in resolved.Links do
		kinds[link.Kind] = (kinds[link.Kind] or 0) + 1
	end
	equal(kinds.Door, 2)
	equal(kinds.Open, 1)
	equal(kinds.Secret, 1)
	equal(#resolved.Seals, 1)
	equal(resolved.Seals[1].Side, 3)
end)

test("planta: acusa sobreposição, sala isolada e falta de saída", function()
	local function problems(layout)
		return table.concat(LayoutRules.resolve(layout).Problems, "; ")
	end
	local overlap = problems({ placed("Entrance", 0, 0), placed("Containment", -1, -1), placed("Extraction", 9, 9) })
	assert(string.find(overlap, "se sobrepõem", 1, true), overlap)
	assert(string.find(overlap, "2 módulos sem ligação", 1, true), overlap)
	local noExit = problems({ placed("Entrance", 0, 0), placed("Office", 0, -1) })
	assert(string.find(noExit, "0 módulos Extraction", 1, true), noExit)
end)

test("objetivos: os principais são os da missão, e os secundários saem da semente sem repetir", function()
	for _, missionId in MissionConfig.Order do
		for seed = 1, 50 do
			local states = ObjectiveRules.create(missionId, seed)
			local again = ObjectiveRules.create(missionId, seed)
			local seen, primary = {}, 0
			for index, state in states do
				equal(again[index].Id, state.Id)
				assert(not seen[state.Id], `{state.Id} repetido`)
				seen[state.Id] = true
				primary += if state.IsPrimary then 1 else 0
			end
			equal(primary, #MissionConfig.Missions[missionId].Primary)
			assert(#states > primary, "sem secundários")
		end
	end
end)

test("objetivos: avançam até a meta, e só os principais liberam a extração", function()
	local states = ObjectiveRules.create("BiologicalRecovery", 1)
	equal(ObjectiveRules.arePrimaryDone(states), false)
	equal(ObjectiveRules.advance(states, "RestorePower"), true)
	equal(ObjectiveRules.advance(states, "RestorePower"), false)
	equal(ObjectiveRules.advance(states, "ReactivateContainment"), false)
	for _ = 1, 2 do
		equal(ObjectiveRules.advance(states, "CollectSamples"), true)
	end
	equal(ObjectiveRules.arePrimaryDone(states), false)
	ObjectiveRules.advance(states, "CollectSamples")
	equal(ObjectiveRules.arePrimaryDone(states), true)
	equal(ObjectiveRules.arePrimaryDone({}), false)
end)

test("toda missão usa objetivos que existem, e toda recusa de grupo tem um aviso", function()
	for _, missionId in MissionConfig.Order do
		assert(MissionConfig.Missions[missionId], missionId)
		for _, id in MissionConfig.Missions[missionId].Primary do
			assert(MissionConfig.Objectives[id], id)
		end
	end
	for _, id in MissionConfig.SecondaryPool do
		assert(MissionConfig.Objectives[id], id)
	end
	for _, key in
		{
			"AlreadyInParty",
			"PartyGone",
			"PartyFull",
			"PartyStarting",
			"NoParty",
			"NotLeader",
			"NotEveryoneReady",
		}
	do
		assert(Texts.Notifications[key], key)
	end
end)

test("há documentos comuns e secretos suficientes, e as cinco partes da história aparecem", function()
	local common, secret, chapters = 0, 0, {}
	for id, document in DocumentConfig do
		assert(#document.Title > 0 and #document.Body > 0 and #document.Source > 0, id)
		chapters[document.Chapter] = true
		if document.IsSecret then
			secret += 1
		else
			common += 1
		end
	end
	assert(common >= MissionConfig.Objectives.FindDocuments.Goal and secret >= 2, `{common} e {secret}`)
	for chapter = 1, 5 do
		assert(chapters[chapter], `falta a parte {chapter}`)
	end
end)

test("grupo: criar, entrar, lotar e sair; a liderança passa adiante", function()
	local state = PartyRules.new()
	equal(PartyRules.create(state, 1), nil)
	equal(PartyRules.create(state, 1), "AlreadyInParty")
	equal(PartyRules.join(state, 2, 99), "PartyGone")
	for userId = 2, GameConfig.MaxPlayersPerMission do
		equal(PartyRules.join(state, userId, 1), nil)
	end
	equal(PartyRules.join(state, 100, 1), "PartyFull")
	equal(PartyRules.join(state, 2, 1), "AlreadyInParty")
	PartyRules.leave(state, 1)
	local party = PartyRules.getPartyOf(state, 2)
	equal(PartyRules.isLeader(party, 2), true)
	equal(PartyRules.join(state, 100, 1), nil)
	for _, userId in table.clone(party.Members) do
		PartyRules.leave(state, userId)
	end
	equal(next(state.Parties), nil)
	PartyRules.leave(state, 1)
end)

test("grupo: só o líder escolhe e inicia, com todos prontos", function()
	local state = PartyRules.new()
	equal(PartyRules.start(state, 1), "NoParty")
	equal(PartyRules.setReady(state, 1, true), "NoParty")
	PartyRules.create(state, 1)
	PartyRules.join(state, 2, 1)
	equal(PartyRules.select(state, 2, "Investigation", "Small"), "NotLeader")
	equal(PartyRules.start(state, 2), "NotLeader")
	equal(PartyRules.start(state, 1), "NotEveryoneReady")
	PartyRules.setReady(state, 2, true)
	-- Trocar a missão desfaz a confirmação.
	equal(PartyRules.select(state, 1, "Investigation", "Small"), nil)
	equal(PartyRules.start(state, 1), "NotEveryoneReady")
	PartyRules.setReady(state, 2, true)
	-- Escolher de novo a mesma, não.
	PartyRules.select(state, 1, "Investigation", "Small")
	equal(PartyRules.start(state, 1), nil)
end)

test("grupo: partindo, nada muda; se a viagem falha, todos confirmam de novo", function()
	local state = PartyRules.new()
	PartyRules.create(state, 1)
	PartyRules.join(state, 2, 1)
	PartyRules.setReady(state, 2, true)
	PartyRules.start(state, 1)
	equal(PartyRules.start(state, 1), "PartyStarting")
	equal(PartyRules.join(state, 3, 1), "PartyStarting")
	equal(PartyRules.setReady(state, 2, false), "PartyStarting")
	equal(PartyRules.select(state, 1, "Investigation", "Small"), "PartyStarting")
	PartyRules.cancelStart(state, 1)
	equal(PartyRules.start(state, 1), "NotEveryoneReady")
	equal(#PartyRules.getPartyOf(state, 1).Members, 2)
	PartyRules.cancelStart(state, 99)
end)

do
	local Vector3 = require("@lune/roblox").Vector3
	local OBSERVER = ExperimentConfig.Experiments.Observer
	local HOME = Vector3.new(0, 3, 0)

	-- Um mundo de mentira: a criatura em HOME e um jogador.
	local function senses(now, targets, noises)
		return {
			Now = now,
			Position = HOME,
			Targets = targets or {},
			Noises = noises or {},
			PatrolPoint = Vector3.new(50, 3, 0),
			Home = HOME,
		}
	end
	local function player(distance, isMoving, isVisible)
		return {
			Id = 1,
			Position = Vector3.new(0, 3, distance),
			Distance = distance,
			IsVisible = if isVisible == nil then true else isVisible,
			IsMoving = isMoving,
		}
	end
	-- Roda a criatura por alguns segundos, em passos de 0,2 s; retorna a última decisão.
	local function run(memory, seconds, start, makeSenses)
		local decision
		for step = 1, math.round(seconds / 0.2) do
			decision = AIBrain.step(memory, makeSenses(start + step * 0.2), 0.2, OBSERVER)
		end
		return decision, start + seconds
	end
	local function awake()
		local memory = AIBrain.new(0, OBSERVER)
		memory.WakeAt = 0
		return memory
	end

	test("percepção: cone de visão e distância", function()
		equal(Perception.isInFieldOfView(0, -1, 0, -10, 120), true)
		equal(Perception.isInFieldOfView(0, -1, 10, -2, 120), false)
		equal(Perception.isInFieldOfView(0, -1, 0, 10, 120), false)
		equal(Perception.isInFieldOfView(0, -1, 0, 0, 120), true)
		equal(Perception.getProximityFactor(5, 70), 1)
		equal(Perception.getProximityFactor(70, 70), 0.65)
	end)

	test("Observador: dorme no começo, a menos que algo o acorde", function()
		local memory = AIBrain.new(0, OBSERVER)
		local decision = run(memory, 5, 0, function(now)
			return senses(now)
		end)
		equal(memory.State, "Sleeping")
		equal(decision.MoveTo, nil)
		run(memory, 0.2, 5, function(now)
			return senses(now, {}, { { Position = Vector3.new(10, 3, 0), Distance = 10 } })
		end)
		equal(memory.State, "Investigating")
		local late = AIBrain.new(0, OBSERVER)
		run(late, OBSERVER.SleepSeconds + 1, 0, function(now)
			return senses(now)
		end)
		equal(late.State, "Patrolling")
	end)

	test("Observador: quem fica parado à vista não é perseguido", function()
		local memory = awake()
		run(memory, 20, 0, function(now)
			return senses(now, { player(20, false) })
		end)
		equal(memory.State, "Patrolling")
		equal(memory.Suspicion[1], 0)
	end)

	test("Observador: movimento à vista leva à desconfiança e à perseguição", function()
		local memory = awake()
		local decision = run(memory, 0.4, 0, function(now)
			return senses(now, { player(15, true) })
		end)
		equal(memory.State, "Suspicious")
		equal(decision.Speed, OBSERVER.PatrolSpeed)
		decision = run(memory, 2, 0.6, function(now)
			return senses(now, { player(15, true) })
		end)
		equal(memory.State, "Chasing")
		equal(decision.MoveTo, Vector3.new(0, 3, 15))
	end)

	test("Observador: longe, demora mais para desconfiar; atrás da parede, nem desconfia", function()
		local near, far, hidden = awake(), awake(), awake()
		run(near, 0.6, 0, function(now)
			return senses(now, { player(10, true) })
		end)
		run(far, 0.6, 0, function(now)
			return senses(now, { player(OBSERVER.VisionRange - 5, true) })
		end)
		run(hidden, 5, 0, function(now)
			return senses(now, { player(10, true, false) })
		end)
		assert(near.Suspicion[1] > far.Suspicion[1] * 1.5, `{near.Suspicion[1]} e {far.Suspicion[1]}`)
		equal(hidden.Suspicion[1], 0)
	end)

	test("Observador: perto demais, percebe até quem está parado", function()
		local memory = awake()
		run(memory, 3, 0, function(now)
			return senses(now, { player(OBSERVER.CloseSense - 1, false) })
		end)
		assert(memory.State == "Chasing" or memory.State == "Attacking", memory.State)
	end)

	test("Observador: do outro lado do corredor, no claro ou no escuro, persegue em até 2 segundos", function()
		for _, distance in { 30, OBSERVER.DarkVisionRange, OBSERVER.VisionRange } do
			local memory = awake()
			run(memory, 2.2, 0, function(now)
				return senses(now, { player(distance, true) })
			end)
			equal(memory.State, "Chasing")
		end
	end)

	test("Observador: do olho amarelo à perseguição, sobra tempo para reagir e parar", function()
		for _, distance in { 10, 20, 50 } do
			local memory = awake()
			local suspiciousAt, chasingAt
			for step = 1, 40 do
				local now = step * 0.1
				AIBrain.step(memory, senses(now, { player(distance, true) }), 0.1, OBSERVER)
				if memory.State == "Suspicious" then
					suspiciousAt = suspiciousAt or now
				elseif memory.State == "Chasing" then
					chasingAt = chasingAt or now
				end
			end
			assert(chasingAt - suspiciousAt >= 0.75, `a {distance} studs, só {chasingAt - suspiciousAt} s`)
		end
	end)

	test("Observador: desconfiado, chega perto e encara; quem não se mexe é deixado em paz", function()
		local memory = awake()
		run(memory, 0.4, 0, function(now)
			return senses(now, { player(30, true) })
		end)
		local decision = run(memory, 0.2, 0.4, function(now)
			return senses(now, { player(30, false) })
		end)
		equal(memory.State, "Suspicious")
		equal(decision.MoveTo, Vector3.new(0, 3, 30))
		decision = run(memory, 0.2, 0.6, function(now)
			return senses(now, { player(OBSERVER.InspectDistance - 1, false) })
		end)
		equal(decision.MoveTo, nil)
		run(memory, 4, 0.8, function(now)
			return senses(now, { player(OBSERVER.InspectDistance - 1, false) })
		end)
		equal(memory.State, "Searching")
		equal(memory.InvestigatePoint, nil)
	end)

	test("Observador: quem dobra a esquina ainda é seguido, até ele chegar aonde o viu por último", function()
		local memory = awake()
		run(memory, 2, 0, function(now)
			return senses(now, { player(20, true) })
		end)
		equal(memory.State, "Chasing")
		run(memory, OBSERVER.TrackSeconds - 0.2, 2, function(now)
			return senses(now, { player(28, true, false) })
		end)
		local decision = run(memory, 2, 3, function(now)
			return senses(now, { player(60, true, false) })
		end)
		equal(memory.State, "Chasing")
		equal(decision.MoveTo, memory.LastSeen)
		assert(memory.LastSeen.Z >= 28, tostring(memory.LastSeen))
		run(memory, 0.2, 5, function(now)
			local current = senses(now, { player(60, true, false) })
			current.Position = memory.LastSeen
			return current
		end)
		equal(memory.State, "Searching")
	end)

	test("Observador: alcança quem só anda, e o golpe acerta; quem corre escapa", function()
		-- Uma perseguição em linha reta, com os dois se movendo de verdade.
		local function chase(speed)
			local memory = awake()
			memory.State, memory.TargetId = "Chasing", 1
			local creature, prey = 0, 15
			for step = 1, 60 do
				local now = step * 0.2
				prey += speed * 0.2
				local current = senses(now, { player(prey, true) })
				current.Position = Vector3.new(0, 3, creature)
				current.Targets[1].Distance = prey - creature
				local decision = AIBrain.step(memory, current, 0.2, OBSERVER)
				if decision.HitTargetId then
					return true
				end
				if decision.MoveTo then
					creature += math.min(decision.Speed * 0.2, prey - creature)
				end
			end
			return false
		end
		equal(chase(16), true)
		equal(chase(24), false)
	end)

	test("Observador: ataca ao alcance, depois de preparar o golpe, e espera para atacar de novo", function()
		local memory = awake()
		memory.State, memory.TargetId, memory.LastMovedAt = "Chasing", 1, 0
		local hits, now = 0, 0
		for _ = 1, 25 do
			now += 0.2
			local decision = AIBrain.step(memory, senses(now, { player(3, true) }), 0.2, OBSERVER)
			if decision.HitTargetId then
				hits += 1
			end
		end
		-- Em 5 s: o primeiro golpe depois do preparo, e os demais a cada AttackCooldown + preparo.
		local cycle = OBSERVER.AttackWindup + OBSERVER.AttackCooldown
		local expected = 1 + math.floor((5 - OBSERVER.AttackWindup) / cycle)
		assert(math.abs(hits - expected) <= 1, `{hits} golpes, esperados {expected}`)
	end)

	test("Observador: quem foge para longe do alcance não é atingido", function()
		local memory = awake()
		memory.State, memory.TargetId, memory.LastMovedAt = "Chasing", 1, 0
		AIBrain.step(memory, senses(0.2, { player(3, true) }), 0.2, OBSERVER)
		equal(memory.State, "Attacking")
		local decision = AIBrain.step(memory, senses(0.8, { player(12, true) }), 0.6, OBSERVER)
		equal(decision.HitTargetId, nil)
	end)

	test("Observador: perseguido que congela é esquecido; ele procura e volta", function()
		local memory = awake()
		memory.State, memory.TargetId, memory.LastMovedAt, memory.LastSeen = "Chasing", 1, 0, Vector3.new(0, 3, 20)
		run(memory, OBSERVER.FreezeForgetSeconds + 0.4, 0, function(now)
			return senses(now, { player(20, false) })
		end)
		equal(memory.State, "Searching")
		run(memory, OBSERVER.SearchSeconds + 1, 10, function(now)
			local current = senses(now, { player(20, false) })
			current.Position = Vector3.new(0, 3, 20)
			return current
		end)
		equal(memory.State, "Returning")
	end)

	test("Observador: atordoado, não faz nada até passar", function()
		local memory = awake()
		AIBrain.stun(memory, 0, 3)
		local decision = run(memory, 2, 0, function(now)
			return senses(now, { player(3, true) })
		end)
		equal(memory.State, "Stunned")
		equal(decision.MoveTo, nil)
		equal(decision.HitTargetId, nil)
		run(memory, 1.4, 2, function(now)
			return senses(now)
		end)
		assert(memory.State ~= "Stunned", "continuou atordoado")
	end)

	test("Observador: cada atordoamento seguido dura menos, até ele se recuperar", function()
		local memory = awake()
		AIBrain.stun(memory, 100, 4)
		equal(memory.StunnedUntil, 104)
		AIBrain.stun(memory, 104, 4)
		near(memory.StunnedUntil, 104 + 4 * ExperimentConfig.StunFalloff)
		local later = memory.StunnedUntil + ExperimentConfig.StunFalloffResetSeconds + 1
		AIBrain.stun(memory, later, 4)
		equal(memory.StunnedUntil, later + 4)
	end)

	test("Observador: atordoado, perde o rastro; atingido, vai até quem disparou", function()
		local shooter = Vector3.new(0, 3, 40)
		local memory = awake()
		memory.State, memory.TargetId, memory.Suspicion = "Chasing", 1, { [1] = 100 }
		AIBrain.stun(memory, 0, 2)
		AIBrain.alert(memory, 0, shooter)
		equal(memory.State, "Stunned")
		equal(memory.Suspicion[1], nil)
		local decision = run(memory, 2.4, 0, function(now)
			return senses(now)
		end)
		equal(memory.State, "Searching")
		equal(decision.MoveTo, shooter)

		local asleep = AIBrain.new(0, OBSERVER)
		AIBrain.alert(asleep, 1, shooter)
		equal(asleep.State, "Investigating")

		-- No meio de uma perseguição, um disparo que não atordoa não a distrai.
		local chasing = awake()
		chasing.State = "Chasing"
		AIBrain.alert(chasing, 0, shooter)
		equal(chasing.State, "Chasing")
	end)

	test("toda criatura cabe nas portas e tem o que a ficha pede", function()
		for name, profile in ExperimentConfig.Experiments do
			assert(#profile.Name > 0 and #profile.Survival > 0 and #profile.Weakness > 0, name)
			assert(profile.ChaseSpeed > CharacterConfig.WalkSpeed, `{name} não alcança nem quem anda`)
			assert(profile.LungeSpeed < CharacterConfig.SprintSpeed, `{name} mais rápido que quem corre`)
			assert(profile.SuspiciousAt < profile.ChaseAt, name)
			assert(profile.WatchSeconds[1] > 0 and profile.WatchSeconds[2] >= profile.WatchSeconds[1], name)
		end
	end)
end

do
	local Vector3 = require("@lune/roblox").Vector3
	-- Uma criatura em (0, 0, -20), de frente para quem dispara da origem.
	local BODY = {
		Capsules = {
			{ A = Vector3.new(0, 1.2, -20), B = Vector3.new(0, 6.2, -20), Radius = 1.2 },
		},
		WeakSpot = Vector3.new(0, 6.75, -19),
		WeakRadius = 0.7,
	}
	local EYE = Vector3.new(0, 4.5, 0)
	local function aim(target)
		return (target - EYE).Unit
	end

	local function fireContext(overrides)
		local context = { IsAlive = true, HasWeapon = true, IsReloading = false, SecondsUntilReady = 0, Charges = 1 }
		for key, value in overrides do
			context[key] = value
		end
		return CombatRules.getFireRefusal(context)
	end

	test("disparo: aceito só com arma, munição, no ritmo e fora da recarga", function()
		equal(fireContext({}), nil)
		equal(fireContext({ IsAlive = false }), "Dead")
		equal(fireContext({ HasWeapon = false }), "Unarmed")
		equal(fireContext({ IsReloading = true }), "Reloading")
		equal(fireContext({ SecondsUntilReady = 0.5 }), "TooSoon")
		equal(fireContext({ SecondsUntilReady = 0.05 }), nil)
		equal(fireContext({ Charges = 0 }), "Empty")
	end)

	test("disparo: acerta o corpo na distância certa, e o olho quando mira nele", function()
		local hit = CombatRules.trace(EYE, Vector3.new(0, 0, -1), 100, BODY)
		equal(hit.IsWeakSpot, false)
		assert(math.abs(hit.Distance - 18.8) < 0.01, `a {hit.Distance}`)
		equal(CombatRules.trace(EYE, aim(BODY.WeakSpot), 100, BODY).IsWeakSpot, true)
		-- Pés, topo e de lado.
		assert(CombatRules.trace(EYE, aim(Vector3.new(0, 0.3, -20)), 100, BODY), "errou os pés")
		assert(CombatRules.trace(EYE, aim(Vector3.new(1, 3, -20)), 100, BODY), "errou o lado")
	end)

	test("disparo: erra ao lado, acima, para trás, atrás da parede e fora do alcance", function()
		equal(CombatRules.trace(EYE, aim(Vector3.new(1.6, 4.5, -20)), 100, BODY), nil)
		equal(CombatRules.trace(EYE, aim(Vector3.new(0, 9, -20)), 100, BODY), nil)
		equal(CombatRules.trace(EYE, Vector3.new(0, 0, 1), 100, BODY), nil)
		equal(CombatRules.trace(EYE, Vector3.new(0, 0, -1), 15, BODY), nil)
	end)

	test("disparo: por trás, o olho não é atingido", function()
		local behind = Vector3.new(0, 6.75, -40)
		local hit = CombatRules.trace(behind, Vector3.new(0, 0, 1), 100, BODY)
		assert(hit, "errou o corpo")
		equal(hit.IsWeakSpot, false)
	end)

	test("disparo: entre as partes do corpo não há acerto; de duas no caminho, vale a primeira", function()
		local legs = {
			Capsules = {
				{ A = Vector3.new(-1, 0, -20), B = Vector3.new(-1, 3, -20), Radius = 0.4 },
				{ A = Vector3.new(1, 0, -20), B = Vector3.new(1, 3, -20), Radius = 0.4 },
				{ A = Vector3.new(1, 0, -10), B = Vector3.new(1, 3, -10), Radius = 0.4 },
			},
			WeakSpot = Vector3.new(0, 7, -20),
			WeakRadius = 0.5,
		}
		local ahead = Vector3.new(0, 0, -1)
		equal(CombatRules.trace(Vector3.new(0, 2, 0), ahead, 100, legs), nil)
		assert(math.abs(CombatRules.trace(Vector3.new(1, 2, 0), ahead, 100, legs).Distance - 9.6) < 0.01)
		assert(math.abs(CombatRules.trace(Vector3.new(-1, 2, 0), ahead, 100, legs).Distance - 19.6) < 0.01)
		-- Encostado no corpo, o disparo acerta na hora.
		equal(CombatRules.trace(Vector3.new(1, 2, -10), ahead, 100, legs).Distance, 0)
	end)

	test("disparo: o desvio nunca passa do limite, em nenhuma direção", function()
		for _, direction in { Vector3.new(0, 0, -1), Vector3.new(0, 1, 0), Vector3.new(0, -1, 0), aim(BODY.WeakSpot) } do
			for a = 0, 1, 0.25 do
				for b = 0, 1, 0.125 do
					local result = CombatRules.applySpread(direction, 3, a, b)
					near(result.Magnitude, 1)
					local angle = math.deg(math.acos(math.min(1, result:Dot(direction))))
					assert(angle <= 3.01, `{angle} graus`)
				end
			end
		end
	end)

	test("direção da mira: só vetores unitários passam", function()
		local check = Validate.direction()
		equal(check(Vector3.new(0, 0, -1)), true)
		for _, bad in { Vector3.zero, Vector3.new(0, 0, -50), Vector3.new(NAN, 0, 0), Vector3.new(math.huge, 0, 0), 1, "x", {} } do
			equal(check(bad), false)
		end
		equal(check(nil), false)
	end)
end

test("bateria: gasta ligada, desliga ao zerar e recupera desligada até o máximo", function()
	local battery = { DrainPerSecond = 10, RechargePerSecond = 5, MinToStart = 20 }
	local charge, isOn = BatteryRules.step(100, true, 4, 100, battery)
	equal(charge, 60)
	equal(isOn, true)
	charge, isOn = BatteryRules.step(5, true, 1, 100, battery)
	equal(charge, 0)
	equal(isOn, false)
	equal(BatteryRules.canStart(19, battery), false)
	equal(BatteryRules.canStart(20, battery), true)
	equal((BatteryRules.step(98, false, 1, 100, battery)), 100)
end)

test("toda arma, bateria e item inicial aponta para itens e ruídos que existem", function()
	for itemId, weapon in WeaponConfig do
		equal(ItemConfig[itemId].Category, "Weapon")
		assert(ItemConfig[itemId].Charges > 0, itemId)
		equal(ItemConfig[weapon.Ammo].Category, "Consumable")
		assert(NoiseConfig.Radius[weapon.Noise], weapon.Noise)
		assert(weapon.MovingSpread >= weapon.Spread and weapon.FireSeconds >= 0.25, itemId)
	end
	for itemId, item in ItemConfig do
		assert(item.Category ~= "Weapon" or WeaponConfig[itemId], `{itemId} sem WeaponConfig`)
	end
	for itemId, battery in EquipmentConfig.Batteries do
		assert(ItemConfig[itemId].IsBattery and battery.MinToStart < ItemConfig[itemId].Charges, itemId)
	end
	for _, itemId in load("src/shared/Configurations/ShopConfig.luau").InitialLoadout do
		assert(ItemConfig[itemId], itemId)
	end
end)

test("nenhum rifle sozinho derruba o Observador com disparos no corpo", function()
	local rifle, health = WeaponConfig.ExperimentalRifle, ExperimentConfig.Experiments.Observer.Health
	local loaded = ItemConfig.ExperimentalRifle.Charges
	assert(rifle.Damage * loaded < health, "fácil demais")
	-- Mas quem acerta o olho com a carga inteira consegue.
	assert(rifle.Damage * rifle.WeakSpotMultiplier * loaded >= health, "nem no olho")
end)

test("derrubado: cada queda dá menos tempo, e depois da última o golpe elimina", function()
	local life = LifeRules.new()
	local previous = math.huge
	for _, seconds in LifeConfig.BleedSeconds do
		equal(LifeRules.knockDown(life, LifeConfig), true)
		equal(life.State, "Downed")
		equal(life.BleedLeft, seconds)
		assert(seconds < previous, "o tempo não diminuiu")
		previous = seconds
		-- Caído, não cai de novo.
		equal(LifeRules.knockDown(life, LifeConfig), false)
		equal(LifeRules.revive(life), true)
		equal(life.State, "Alive")
	end
	equal(LifeRules.knockDown(life, LifeConfig), false)
	equal(life.State, "Alive")
	LifeRules.eliminate(life)
	equal(LifeRules.revive(life), false)
	equal(life.State, "Eliminated")
end)

test("derrubado: o tempo corre, para durante o socorro e acaba uma vez", function()
	local life = LifeRules.new()
	equal(LifeRules.bleed(life, 1000, false), false)
	LifeRules.knockDown(life, { BleedSeconds = { 10 } })
	equal(LifeRules.bleed(life, 4, false), false)
	equal(LifeRules.bleed(life, 100, true), false)
	equal(life.BleedLeft, 6)
	equal(LifeRules.bleed(life, 6, false), true)
	equal(life.BleedLeft, 0)
	LifeRules.eliminate(life)
	equal(LifeRules.bleed(life, 1, false), false)
end)

test("equipe perdida: só quando ninguém pode se levantar nem rastejar até a retirada", function()
	local function member(state, hasKit)
		return { State = state, HasKit = hasKit == true }
	end
	local lost = LifeRules.isTeamLost
	equal(lost({}, false), false)
	equal(lost({ member("Alive"), member("Eliminated") }, false), false)
	equal(lost({ member("Downed"), member("Downed") }, false), true)
	equal(lost({ member("Downed", true), member("Eliminated") }, false), false)
	equal(lost({ member("Downed") }, true), false)
	equal(lost({ member("Eliminated", true), member("Eliminated") }, true), true)
end)

test("o kit de revivificação existe e sempre há um no mapa", function()
	equal(ItemConfig[LifeConfig.ReviveItem].Effect.Kind, "Revive")
	local found = false
	for _, budget in load("src/shared/Configurations/GenerationConfig.luau").Items do
		found = found or (budget.ItemId == LifeConfig.ReviveItem and budget.Min >= 1)
	end
	assert(found, "nenhum garantido")
	for _, itemId in MissionConfig.SoloItems do
		assert(ItemConfig[itemId], itemId)
	end
	-- Quem é revivido não cai no mesmo instante, e o rastejo é mais lento que andar.
	assert(LifeConfig.ReviveHealth > ExperimentConfig.Experiments.Observer.AttackDamage)
	assert(LifeConfig.CrawlSpeed < CharacterConfig.WalkSpeed / 2)
end)

test("os níveis e o XP da progressão só crescem, a partir do nível 1 com 0 XP", function()
	local milestones = ProgressionConfig.LevelMilestones
	equal(milestones[1].Level, 1)
	equal(milestones[1].XP, 0)
	for index = 2, #milestones do
		assert(milestones[index].Level > milestones[index - 1].Level, `nível do marco {index}`)
		assert(milestones[index].XP > milestones[index - 1].XP, `XP do marco {index}`)
	end
end)

test("as recompensas são inteiros positivos", function()
	for name, amount in EconomyConfig.Rewards do
		assert(amount > 0 and amount % 1 == 0, name)
	end
end)

test("cada agente tem um número só, o menor livre, e quem volta recupera o seu", function()
	local numbers = AgentNumbers.new()
	equal(AgentNumbers.take(numbers, 10), 1)
	equal(AgentNumbers.take(numbers, 20), 2)
	equal(AgentNumbers.take(numbers, 30), 3)
	equal(AgentNumbers.take(numbers, 20), 2)
	AgentNumbers.release(numbers, 20)
	equal(AgentNumbers.take(numbers, 20), 2)
	AgentNumbers.release(numbers, 10)
	equal(AgentNumbers.take(numbers, 40), 1)
	-- O número 1 já é de outra pessoa.
	equal(AgentNumbers.take(numbers, 10), 4)
end)

test("há uma cor para cada agente de uma missão, e nenhuma se parece com outra", function()
	assert(#AgentConfig.Colors >= GameConfig.MaxPlayersPerMission, "faltam cores")
	for first = 1, #AgentConfig.Colors do
		for second = first + 1, #AgentConfig.Colors do
			local a, b = AgentConfig.getColor(first), AgentConfig.getColor(second)
			local apart = math.sqrt((a.R - b.R) ^ 2 + (a.G - b.G) ^ 2 + (a.B - b.B) ^ 2)
			assert(apart > 0.35, `cores {first} e {second}: {apart}`)
		end
	end
	equal(AgentConfig.getColor(#AgentConfig.Colors + 1), AgentConfig.getColor(1))
end)

test("as posturas dos agentes movem todas as juntas e mantêm o quadril acima do chão", function()
	for _, name in { "Crawling", "Helped", "Helping", "Rising" } do
		for step = 0, 20 do
			local pose = AgentPose.get(name, { Phase = step / 10, Moving = 1, Clock = step / 7, HipHeight = 2 })
			for joint in AgentPose.Parts do
				assert(pose[joint], `{name}: falta {joint}`)
			end
			-- A raiz desce do quadril de pé, a 2 studs do chão.
			local height = 2 + pose.Root.Position.Y
			assert(height > 0.4 and height < 1.6, `{name}: quadril a {height}`)
		end
	end
	throws(function()
		AgentPose.get("Voando", { Phase = 0, Moving = 0, Clock = 0, HipHeight = 2 })
	end, "postura desconhecida")
end)

test("todo item tem onde ser segurado", function()
	for itemId in ItemConfig do
		assert(GripConfig[itemId], itemId)
	end
	for itemId in GripConfig do
		assert(ItemConfig[itemId], `{itemId} não existe`)
	end
end)

Report.finish()
