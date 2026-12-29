--[[
	Copia o jogo já montado e acrescenta os testes, sem mexer no arquivo principal.
	Uso, depois de montar o jogo:
	  lune run tools/build-variant lobby     build/TesteLobby.rbxl: servidor da base
	  lune run tools/build-variant flow      build/TesteCiclo.rbxl: da base à missão, e de volta
	  lune run tools/build-variant mission   build/TesteMission.rbxl: servidor de missão
	  lune run tools/build-variant generation build/TesteGeracao.rbxl: mapas sorteados
	  lune run tools/build-variant creature  build/TesteCriatura.rbxl: o EX-001
	  lune run tools/build-variant crawler   build/TesteRastejante.rbxl: o EX-027
	  lune run tools/build-variant events    build/TesteEventos.rbxl: acontecimentos aleatórios
	  lune run tools/build-variant sound     build/TesteSom.rbxl: sons e iluminação
	  lune run tools/build-variant combat    build/TesteCombate.rbxl: armas e equipamentos
	  lune run tools/build-variant progress  build/TesteProgresso.rbxl: classes, habilidades e recompensas
	  lune run tools/build-variant shop      build/TesteLoja.rbxl: loja, menu, opções e sinalização
	  lune run tools/build-variant lab       build/Laboratorio.rbxl: o laboratório, para jogar com F5
	  lune run tools/build-variant tour      build/VisualLaboratorio.rbxl: para em cada sala
	  lune run tools/build-variant solo      build/TesteSozinho.rbxl: derrubado sem equipe
	  lune run tools/build-variant life 2    build/TesteVida.rbxl: socorro, eliminação e espectador
	  lune run tools/build-variant classes 2 build/TesteClasses.rbxl: classes e recompensas a dois
	  lune run tools/build-variant agenttour build/VisualAgentes.rbxl: uniforme, posturas e mãos
	  lune run tools/build-variant performance build/Desempenho.rbxl: quadros por segundo com criaturas
	  lune run tools/build-variant multi 2   build/TesteMultijogador.rbxl: com 2 jogadores
	  lune run tools/build-variant preview   build/Visual.rbxl: parado, com o HUD todo visível
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local addPreview = require("./map/Preview")

local VARIANTS = {
	-- UsesTestGround: troca a base pelo campo de testes, com posições fixas.
	lobby = {
		Output = "build/TesteLobby.rbxl",
		Role = "Lobby",
		UsesTestGround = true,
		Stages = { "Stage01", "Stage02", "Stage03" },
	},
	-- MultiTest: o módulo que conduz vários jogadores.
	multi = { Output = "build/TesteMultijogador.rbxl", Role = "Lobby", UsesTestGround = true, IsQuick = true, MultiTest = "MultiTest", Stages = {} },
	life = { Output = "build/TesteVida.rbxl", Role = "Mission", MapSize = "Fixed", IsQuick = true, MultiTest = "LifeTest", HasNoLobby = true, Stages = {} },
	classes = { Output = "build/TesteClasses.rbxl", Role = "Mission", MapSize = "Fixed", IsQuick = true, MultiTest = "ClassTest", HasNoLobby = true, Stages = {} },
	lifetour = { Output = "build/VisualVida.rbxl", Role = "Mission", MapSize = "Fixed", HasNoLobby = true, MultiTest = "LifeTour", Stages = {} },
	solo = { Output = "build/TesteSozinho.rbxl", Role = "Mission", MapSize = "Fixed", IsQuick = true, HasNoLobby = true, Stages = { "Stage09" } },
	preview = { Output = "build/Visual.rbxl", Role = "Lobby", UsesTestGround = true, Stages = { "Preview" } },
	-- O ciclo completo, da base à volta. IsQuick: alarme e resultados curtos.
	missiontour = { Output = "build/VisualMissao.rbxl", Role = "Lobby", IsQuick = true, Stages = { "MissionTour" } },
	flow = { Output = "build/TesteCiclo.rbxl", Role = "Lobby", IsQuick = true, Stages = { "Stage06" } },
	progresstour = { Output = "build/VisualProgresso.rbxl", Role = "Lobby", IsQuick = true, Stages = { "ProgressTour" } },
	shoptour = { Output = "build/VisualLoja.rbxl", Role = "Lobby", IsQuick = true, Stages = { "ShopTour" } },
	shop = { Output = "build/TesteLoja.rbxl", Role = "Lobby", IsQuick = true, Stages = { "Stage12" } },
	progress = { Output = "build/TesteProgresso.rbxl", Role = "Lobby", IsQuick = true, Stages = { "Stage11" } },
	mission = {
		Output = "build/TesteMission.rbxl",
		Role = "Mission",
		MapSize = "Fixed",
		Stages = { "Stage01", "Stage04" },
	},
	-- Com a amostra de outro mapa, para provar que ela é apagada.
	generation = {
		Output = "build/TesteGeracao.rbxl",
		Role = "Mission",
		MapSeed = 404,
		Preview = 7,
		Stages = { "Stage05" },
	},
	-- A bateria das criaturas as faz surgir onde precisa.
	creature = {
		Output = "build/TesteCriatura.rbxl",
		Role = "Mission",
		MapSize = "Fixed",
		Stages = { "Stage07" },
	},
	-- Armas e equipamentos, contra a criatura.
	combat = { Output = "build/TesteCombate.rbxl", Role = "Mission", MapSize = "Fixed", Stages = { "Stage08" } },
	-- O EX-027 e os acontecimentos aleatórios.
	crawler = { Output = "build/TesteRastejante.rbxl", Role = "Mission", MapSize = "Fixed", Stages = { "Stage10" } },
	events = { Output = "build/TesteEventos.rbxl", Role = "Mission", MapSize = "Fixed", Stages = { "Stage10Events" } },
	-- Sons e iluminação.
	sound = { Output = "build/TesteSom.rbxl", Role = "Mission", MapSize = "Fixed", Stages = { "Stage10Sound" } },
	lighttour = { Output = "build/VisualLuz.rbxl", Role = "Mission", MapSeed = 404, Stages = { "LightTour" } },
	crawlertour = { Output = "build/VisualRastejante.rbxl", Role = "Mission", MapSize = "Fixed", Stages = { "CrawlerTour" } },
	combattour = { Output = "build/VisualCombate.rbxl", Role = "Mission", MapSize = "Fixed", Stages = { "CombatTour" } },
	creaturetour = { Output = "build/VisualCriatura.rbxl", Role = "Mission", MapSize = "Fixed", Stages = { "CreatureTour" } },
	performance = { Output = "build/Desempenho.rbxl", Role = "Mission", MapSize = "Fixed", Stages = { "Performance" } },
	agenttour = { Output = "build/VisualAgentes.rbxl", Role = "Mission", MapSize = "Fixed", Stages = { "AgentTour" } },
	tour = { Output = "build/VisualLaboratorio.rbxl", Role = "Mission", MapSize = "Fixed", Stages = { "Tour" } },
	-- Sem Stages: nenhum teste é acrescentado. Preview: semente do mapa à mostra no editor.
	lab = { Output = "build/Laboratorio.rbxl", Role = "Mission", Preview = 404 },
}

local function add(parent, className, name, path)
	local added = roblox.Instance.new(className)
	added.Name = name
	if path then
		added.Source = fs.readFile(path)
	end
	added.Parent = parent
	return added
end

-- Insere um texto antes de um trecho, que precisa aparecer uma única vez no script.
local function insertBefore(target, anchor, text)
	local source = target.Source
	local from, to = string.find(source, anchor, 1, true)
	assert(from and not string.find(source, anchor, to, true), `{target.Name}: "{anchor}" não é único`)
	target.Source = string.sub(source, 1, from - 1) .. text .. string.sub(source, from)
end

local variant = VARIANTS[process.args[1]]
assert(variant, "informe a variante: lobby, flow, creature, combat, mission, generation, lab, tour, solo, life, multi ou preview")

local game = roblox.deserializePlace(fs.readFile("build/Experiment404.rbxl"))
local replicated = game:GetService("ReplicatedStorage")
local server = game:GetService("ServerScriptService")

local function save()
	fs.writeFile(variant.Output, roblox.serializePlace(game))
	print(`{variant.Output} pronto`)
end

server:SetAttribute("StudioServerRole", variant.Role)
server:SetAttribute("StudioMapSize", variant.MapSize or "Medium")
server:SetAttribute("StudioMapSeed", variant.MapSeed or 0)
-- Só as cópias para jogar e a bateria das criaturas têm criaturas sozinhas.
server:SetAttribute("StudioExperiments", variant.HasExperiments == true or variant.Stages == nil)
server:SetAttribute("StudioEvents", variant.Stages == nil)
if variant.UsesTestGround then
	local workspace = game:GetService("Workspace")
	workspace:FindFirstChild("Lobby"):Destroy()
	roblox.deserializeModel(fs.readFile("assets/TestGround.rbxm"))[1].Parent = workspace
end
-- Sem a base, o fim de uma missão começa outra, como em Laboratorio.rbxl.
if variant.HasNoLobby then
	game:GetService("Workspace"):FindFirstChild("Lobby"):Destroy()
end
if variant.IsQuick then
	local config = replicated.Configurations.MissionConfig
	for old, new in
		{
			["ExtractionSeconds = 60"] = "ExtractionSeconds = 6",
			["BoardingSeconds = 20"] = "BoardingSeconds = 12",
			["ResultsSeconds = 15"] = "ResultsSeconds = 5",
		}
	do
		local changed, count = string.gsub(config.Source, old, new)
		assert(count == 1, old)
		config.Source = changed
	end
end
if variant.Preview then
	addPreview(game, variant.Preview, "Medium")
end
if not variant.Stages then
	save()
	return
end
replicated:SetAttribute("TestExpectedRole", variant.Role)

insertBefore(
	replicated.Shared.RemoteDefinitions,
	"return RemoteDefinitions",
	fs.readFile("tests/ingame/Definitions.luau") .. "\n"
)
add(server.Services, "ModuleScript", "TestService", "tests/ingame/TestService.luau")
local isMulti = variant.MultiTest ~= nil
local entries = '{ Name = "TestService", Module = require(Services.TestService) },\n\t'
if isMulti then
	server:SetAttribute("TestPlayers", tonumber(process.args[2]) or 2)
	add(server.Services, "ModuleScript", "MultiHarness", "tests/ingame/MultiHarness.luau")
	add(server.Services, "ModuleScript", variant.MultiTest, `tests/ingame/{variant.MultiTest}.luau`)
	entries ..= '{ Name = "MultiHarness", Module = require(Services.MultiHarness) },\n\t'
	entries ..= `\{ Name = "{variant.MultiTest}", Module = require(Services.{variant.MultiTest}) },\n\t`
end
insertBefore(server.Main, '{ Name = "SessionService"', entries)

local folder = add(game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts"), "Folder", "InGameTests")
add(folder, "ModuleScript", "Harness", "tests/ingame/Harness.luau")
if isMulti then
	add(folder, "LocalScript", "MultiClient", "tests/ingame/MultiClient.client.luau")
else
	add(folder, "LocalScript", "Runner", "tests/ingame/Runner.client.luau")
end
local stages = add(folder, "Folder", "Stages")
for _, stage in variant.Stages do
	add(stages, "ModuleScript", stage, `tests/ingame/{stage}.luau`)
end
save()
