-- Sons, tensão e luzes. Uso, na raiz do projeto: lune run tests/atmosphere
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local load = require("./loader")
local Report = require("./report")
local test, equal = Report.test, Report.equal

-- SoundConfig usa Enum, que o carregador não oferece.
local SoundConfig = luau.load(fs.readFile("src/shared/Configurations/SoundConfig.luau"), {
	injectGlobals = true,
	environment = { Enum = roblox.Enum },
})()
local AmbienceConfig = load("src/shared/Configurations/AmbienceConfig.luau")
local ContentRules = load("src/server/Rules/ContentRules.luau")
local GenerationConfig = load("src/shared/Configurations/GenerationConfig.luau")
local Tension = load("src/shared/Modules/Tension.luau")

test("todo som tem gravações medidas, um grupo que existe e valores que fazem sentido", function()
	local count = 0
	for name, sound in SoundConfig.Sounds do
		count += 1
		assert(#sound.Takes > 0, `{name}: sem gravação`)
		assert(SoundConfig.Groups[sound.Group], `{name}: grupo {sound.Group}`)
		assert(sound.Volume > 0 and sound.Volume <= 2, `{name}: volume {sound.Volume}`)
		assert((sound.Near or 8) < (sound.Range or 80), `{name}: Near maior que Range`)
		assert((sound.Spread or 0) < 0.3, `{name}: Spread {sound.Spread}`)
		assert(sound.Seconds == nil or sound.Seconds > 1, `{name}: corta cedo demais`)
		for _, take in sound.Takes do
			assert(take.Id > 1e6 and take.Peak > 0, `{name}: {take.Id}`)
			assert(sound.Seconds == nil or (take.Start or 0) < 3, `{name}: começa em {take.Start}`)
		end
	end
	assert(count > 40, `{count} sons`)
end)

test("todo som pedido pelo código existe, e nenhum som sobra", function()
	local source = ""
	for _, folder in { "src/client/Controllers", "src/client/Core" } do
		for _, name in fs.readDir(folder) do
			if string.find(name, "Sound") then
				source ..= fs.readFile(`{folder}/{name}`)
			end
		end
	end
	for name in string.gmatch(source, 'Audio%.%a+%("(%a+)"') do
		assert(SoundConfig.Sounds[name], `som desconhecido: {name}`)
	end
	for name in string.gmatch(source, 'playFrom%(%a+, "(%a+)"') do
		assert(SoundConfig.Sounds[name], `som desconhecido: {name}`)
	end
	for name in SoundConfig.Sounds do
		assert(string.find(source, `"{name}"`, 1, true), `{name} nunca toca`)
	end
end)

test("o mais grave dos monstros se ouve de longe; os passos dizem de perto", function()
	local S = SoundConfig.Sounds
	assert(S.ObserverRoar.Range > S.ObserverStep.Range and S.ObserverStep.Range > S.ObserverIdle.Range, "Observador")
	assert(S.CrawlerScream.Range > S.CrawlerNotice.Range, "Rastejante")
	assert(S.Step.Range < S.ObserverStep.Range, "os agentes pisam mais alto que o monstro")
end)

test("tensão: cresce com a proximidade e com a caçada, e some longe", function()
	local function at(distance, state)
		return Tension.measure({ { Distance = distance, State = state } })
	end
	equal(Tension.measure({}), 0)
	equal(at(10, "Chasing"), 1)
	equal(at(200, "Chasing"), 0)
	equal(at(5, "Sleeping"), 0)
	assert(at(10, "Patrolling") < at(10, "Suspicious") and at(10, "Suspicious") < at(10, "Chasing"), "ordem dos estados")
	assert(at(55, "Chasing") > at(70, "Chasing"), "distância")
	assert(at(30, "Chasing") >= Tension.HUNTED and at(5, "Suspicious") < Tension.HUNTED, "caçada")
	-- Vale a pior ameaça, e não a soma.
	equal(Tension.measure({ { Distance = 5, State = "Patrolling" }, { Distance = 5, State = "Chasing" } }), 1)
end)

test("batimento: só com medo ou ferido, e mais rápido quanto pior", function()
	equal(Tension.getHeartbeat(0, 100), nil)
	equal(Tension.getHeartbeat(0.2, 100), nil)
	local mild, strong = Tension.getHeartbeat(0.6, 100), Tension.getHeartbeat(1, 100)
	assert(strong.Seconds < mild.Seconds and strong.Volume > mild.Volume, "não acelera")
	assert(strong.Seconds > 0.4, "rápido demais")
	assert(Tension.getHeartbeat(0, 10) ~= nil, "ferido, não ouve o coração")
end)

test("luz: a reserva é mais fraca que a energia ligada, e nenhuma apaga tudo", function()
	assert(AmbienceConfig.Lamps.Reserve > 0.1 and AmbienceConfig.Lamps.Reserve < AmbienceConfig.Lamps.Powered, "reserva")
	assert(AmbienceConfig.Lamps.Powered <= 1, "energia")
end)

test("corredores queimados: alguns em cada mapa, nunca junto da entrada, e iguais para a mesma semente", function()
	local modules = {}
	for index = 1, 30 do
		modules[index] = {
			Category = if index % 3 == 0 then "Room" else "Corridor",
			Distance = index - 1, ResourcePoints = 3, SamplePoints = 1, DocumentPoints = 1, ExperimentPoints = 1,
		}
	end
	local needs, size = { Samples = 2, Documents = 2 }, GenerationConfig.Sizes.Medium
	local dead, failing, total = 0, 0, 0
	for seed = 1, 60 do
		local plan, again = ContentRules.plan(modules, seed, size, needs), ContentRules.plan(modules, seed, size, needs)
		for index, module in modules do
			equal(plan.Lamps[index], again.Lamps[index])
			local mode = plan.Lamps[index]
			if mode then
				equal(module.Category, "Corridor")
				assert(mode ~= "Off" or module.Distance >= GenerationConfig.MinDeadDistance, "escuro na entrada")
			end
			total += if module.Category == "Corridor" then 1 else 0
			dead += if mode == "Off" then 1 else 0
			failing += if mode == "Flicker" then 1 else 0
		end
	end
	assert(math.abs(dead / total - GenerationConfig.DeadCorridorChance) < 0.05, `queimados: {dead / total}`)
	assert(math.abs(failing / total - GenerationConfig.FailingCorridorChance) < 0.06, `falhando: {failing / total}`)
end)

Report.finish()
