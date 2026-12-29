-- Etapa 10B: sons e iluminação, na planta fixa. A criatura e o jogador ficam no corredor central (x = 48); a
-- porta do laboratório está em (60, 48).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local AmbienceConfig = require(ReplicatedStorage.Configurations.AmbienceConfig)
local SoundConfig = require(ReplicatedStorage.Configurations.SoundConfig)
local Harness = require(script.Parent.Parent.Harness)
local clientController = script.Parent.Parent.Parent.ClientController
local Audio = require(clientController.Core.Audio)
local Network = require(clientController.Core.Network)
local SoundscapeController = require(clientController.Controllers.SoundscapeController)

local test, equal, waitUntil = Harness.test, Harness.equal, Harness.waitUntil
local player = Players.LocalPlayer

local function command(name: string, first: any?, second: number?): any
	local ok, result = Network.request("TestCommand", name, first, second)
	assert(ok, `{name}: {result}`)
	return result
end

local function expect(message: string, condition: () -> boolean, timeout: number)
	assert(waitUntil(condition, timeout), message)
end

-- Todo som que começa, pelo nome.
local heard: { [string]: number } = {}
local function onSound(instance: Instance)
	if instance:IsA("Sound") then
		-- Um som ganha o nome antes de entrar no mundo.
		heard[instance.Name] = (heard[instance.Name] or 0) + 1
	end
end

local function listen()
	table.clear(heard)
end

local function expectSound(name: string, timeout: number)
	expect(`não tocou {name}`, function()
		return (heard[name] or 0) > 0
	end, timeout)
end

local function findSound(name: string): Sound?
	for _, root in { SoundService, workspace } :: { Instance } do
		local found = root:FindFirstChild(name, true)
		if found and found:IsA("Sound") then
			return found
		end
	end
	return nil
end

local function setup()
	command("StopEvents")
	command("ClearCreatures")
	command("Recover")
	command("SetPhase", "InProgress")
	command("SetPower", 1)
	command("CloseDoorAt", 60, 48)
	equal(command("Teleport", 48, 60), true)
	Harness.lookAt(Vector3.new(48, 4, 20))
	task.wait(0.8)
	listen()
end

local function walk(seconds: number)
	local humanoid = (player.Character :: Model):FindFirstChildOfClass("Humanoid") :: Humanoid
	local ends = os.clock() + seconds
	while os.clock() < ends do
		humanoid:Move(Vector3.new(0, 0, -1))
		task.wait()
	end
	humanoid:Move(Vector3.zero)
end

return function()
	local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
	controls:Disable()
	for _, root in { SoundService, workspace } :: { Instance } do
		root.DescendantAdded:Connect(onSound)
	end
	expect("sem personagem", function()
		return player.Character ~= nil and command("Teleport", 48, 60)
	end, 60)

	test("toda gravação carrega no jogo", function()
		local pending, failed = 0, {}
		for name, config in SoundConfig.Sounds do
			for _, take in config.Takes do
				pending += 1
				task.spawn(function()
					local sound = Instance.new("Sound")
					sound.Name = "Check"
					sound.SoundId = `rbxassetid://{take.Id}`
					sound.Parent = SoundService
					if not waitUntil(function()
						return sound.IsLoaded
					end, 40) then
						table.insert(failed, `{name} ({take.Id})`)
					end
					sound:Destroy()
					pending -= 1
				end)
			end
		end
		expect("a conferência não terminou", function()
			return pending == 0
		end, 50)
		equal(table.concat(failed, ", "), "")
	end)

	test("o fundo da missão toca sempre, e o ar só com energia", function()
		setup()
		local rumble, air = findSound("Rumble") :: Sound, findSound("Air") :: Sound
		assert(rumble and air, "sem fundo")
		expect("o ar não entrou com a energia", function()
			return air.Volume > 0.015 and rumble.IsPlaying and rumble.Volume > 0.03
		end, 6)
		command("SetPower", 0)
		expect("o ar continuou sem energia", function()
			return air.Volume < 0.005
		end, 6)
		command("SetPower", 1)
	end)

	test("os passos do Roblox foram trocados pelos nossos, e só tocam andando", function()
		setup()
		equal((player.Character :: Model):FindFirstChild("Running", true), nil)
		task.wait(1)
		equal(heard.Step, nil)
		walk(1.5)
		assert((heard.Step or 0) >= 3, `{heard.Step} passos`)
	end)

	test("a porta soa ao abrir, e os golpes da criatura se repetem até ela ceder", function()
		setup()
		command("OpenDoorAt", 60, 48)
		expectSound("DoorSlide", 2)
		command("CloseDoorAt", 60, 48)
		command("Teleport", 68, 48)
		task.wait(0.6)
		listen()
		command("SpawnObserver", 56, 48)
		command("MakeNoise", 74, 48)
		expect("golpes de menos", function()
			return (heard.DoorBlow or 0) >= 2
		end, 6)
	end)

	test("o Observador pisa, rosna e ruge ao caçar, e o coração acompanha", function()
		setup()
		command("SpawnObserver", 48, 20)
		command("FaceObserver", 48, 60)
		listen()
		walk(1.6)
		expectSound("ObserverNotice", 4)
		walk(1.2)
		expectSound("ObserverRoar", 6)
		expectSound("ObserverStep", 4)
		expectSound("Heartbeat", 4)
		expect(`tensão {SoundscapeController.getTension()}`, function()
			return SoundscapeController.getTension() > 0.7
		end, 4)
		expect("a perseguição não tem fundo", function()
			local chase = findSound("Chase")
			return chase ~= nil and chase.Volume > 0.02
		end, 4)
		command("ClearCreatures")
		expect("a tensão não passou", function()
			return SoundscapeController.getTension() < 0.2
		end, 12)
	end)

	test("o Rastejante estala, grita, e geme dentro dos dutos", function()
		setup()
		command("SpawnCrawler", 48, 40)
		listen()
		walk(0.8)
		expectSound("CrawlerScream", 5)
		expectSound("CrawlerStep", 3)
		command("ClearCreatures")
		command("Teleport", 48, 90)
		task.wait(0.5)
		command("SpawnCrawler", 48, 48)
		listen()
		command("MakeNoise", 48, 98)
		expectSound("DuctOpen", 8)
		expectSound("DuctMove", 4)
		expectSound("DuctRattle", 8)
		expect("o gemido do duto não parou", function()
			return findSound("DuctMove") == nil
		end, 6)
		command("ClearCreatures")
	end)

	test("uma parede abafa o som; à vista, ele é limpo", function()
		setup()
		local open = Audio.loop("GeneratorHum", Vector3.new(48, 4, 40))
		-- Dentro da sala de segurança, longe do corredor.
		local walled = Audio.loop("GeneratorHum", Vector3.new(72, 4, 60))
		local function getMuffler(sound: Sound): EqualizerSoundEffect
			return sound:FindFirstChild("Muffler") :: EqualizerSoundEffect
		end
		task.wait(0.8)
		equal(getMuffler(open).Enabled, false)
		equal(getMuffler(walled).Enabled, true)
		assert(walled.Volume < open.Volume, "não ficou mais baixo")
		Audio.stop(open)
		Audio.stop(walled)
	end)

	test("cada acontecimento avisa com som, e a sirene falsa para quando acaba", function()
		setup()
		equal(command("StartEvent", "FalseAlarm"), "")
		expectSound("EventWarning", 3)
		command("SkipEventPhase")
		expectSound("FalseAlarm", 3)
		command("StopEvents")
		expect("a sirene continuou", function()
			return findSound("FalseAlarm") == nil
		end, 5)
		listen()
		equal(command("StartEvent", "Blackout"), "")
		task.wait(0.4)
		command("SkipEventPhase")
		expectSound("PowerDown", 3)
		command("StopEvents")
		expectSound("PowerUp", 3)
	end)

	test("a retirada chamada toca a sirene, e o fim dela a desliga", function()
		setup()
		-- A sala de extração fica em (-24, 24).
		command("Teleport", -24, 28)
		task.wait(2)
		command("SetPhase", "Extracting")
		expect("sem sirene", function()
			return findSound("ExtractionSiren") ~= nil
		end, 5)
		command("SetPhase", "InProgress")
		expect("a sirene não parou", function()
			return findSound("ExtractionSiren") == nil
		end, 6)
	end)

	test("luz: fraca na reserva, mais forte com energia", function()
		setup()
		local which = ""
		local function getBrightest(): number
			local brightest = 0
			for _, fixture in CollectionService:GetTagged("LightFixture") do
				local panel = fixture:FindFirstChild("Panel")
				if panel and panel:IsDescendantOf(workspace) and fixture:GetAttribute("Mode") == "Steady" and fixture:GetAttribute("Powered") ~= false and math.abs(panel.Position.X - 48) < 6 then
					brightest = math.max(brightest, panel.Light.Brightness)
					which ..= string.format(" %d:%.2f", panel.Position.Z, panel.Light.Brightness)
				end
			end
			return brightest
		end
		local powered = getBrightest()
		which ..= ` | {ReplicatedStorage.SessionState:GetAttribute("IsPowered")} -> `
		command("SetPower", 0)
		task.wait(0.5)
		local reserve = getBrightest()
		local wasPowered = ReplicatedStorage.SessionState:GetAttribute("IsPowered")
		command("SetPower", 1)
		assert(powered > 0 and reserve > 0, `{powered} e {reserve}`)
		local expected = AmbienceConfig.Lamps.Reserve / AmbienceConfig.Lamps.Powered
		assert(math.abs(reserve / powered - expected) < 0.05, `razão {reserve / powered}, esperada {expected}; luzes:{which} {wasPowered}`)
	end)

	test("luz: quem se afasta e volta encontra as salas apagadas como as deixou", function()
		setup()
		command("SetPower", 0)
		-- O arquivo, em (48, 0), sem energia. Longe dali, o Roblox pode descarregar as luminárias dele.
		for _ = 1, 2 do
			command("Teleport", 60, 118)
			task.wait(2.5)
			command("Teleport", 48, 8)
			task.wait(1.5)
			local checked = 0
			for _, fixture in CollectionService:GetTagged("LightFixture") do
				local panel = fixture:FindFirstChild("Panel")
				if panel and panel:IsDescendantOf(workspace) and fixture:GetAttribute("Powered") == false then
					checked += 1
					local light = panel.Light
					local limit = if fixture:GetAttribute("Emergency") then 0.5 else 0
					assert(not light.Enabled or light.Brightness <= limit, `acesa sem energia, com {light.Brightness}: {fixture:GetFullName()}`)
				end
			end
			assert(checked > 0, "nenhuma sala sem energia por perto")
		end
		command("SetPower", 1)
	end)

	test("depois de tudo, nenhum som curto fica preso", function()
		setup()
		task.wait(13)
		assert(Audio.countShots() < 6, `{Audio.countShots()} sons`)
		local places = 0
		for _, child in workspace.Terrain:GetChildren() do
			places += if child.Name == "SoundPlace" then 1 else 0
		end
		assert(places < 6, `{places} lugares de som`)
	end)

	Harness.lookAt(nil)
	controls:Enable()
end
