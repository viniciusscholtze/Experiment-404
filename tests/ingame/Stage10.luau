-- Etapa 10: o EX-027, o Rastejante, na planta fixa.
--
-- O corredor central vai de z = 12 a z = 108 em x = 48. Há um duto no cruzamento, em (43, 45), e outro
-- mais ao sul, em (53, 77).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ExperimentConfig = require(ReplicatedStorage.Configurations.ExperimentConfig)
local Harness = require(script.Parent.Parent.Harness)
local clientController = script.Parent.Parent.Parent.ClientController
local InventoryController = require(clientController.Controllers.InventoryController)
local Network = require(clientController.Core.Network)
local WeaponController = require(clientController.Controllers.WeaponController)

local test, equal, waitUntil = Harness.test, Harness.equal, Harness.waitUntil
local player = Players.LocalPlayer
local CRAWLER = ExperimentConfig.Experiments.Crawler

local function command(name: string, first: any?, second: number?): any
	local ok, result = Network.request("TestCommand", name, first, second)
	assert(ok, `{name}: {result}`)
	return result
end

local function crawler(): any
	return command("GetCrawler")
end

local function expect(message: string, condition: () -> boolean, timeout: number)
	assert(waitUntil(condition, timeout), message)
end

local function expectState(states: { string }, timeout: number)
	local last
	assert(waitUntil(function()
		last = crawler()
		return last ~= nil and table.find(states, last.State) ~= nil
	end, timeout), `estado {last and last.State}, esperado {table.concat(states, " ou ")}; histórico: {last and last.History}`)
end

local function fidget(seconds: number, until_: (() -> boolean)?)
	local humanoid = (player.Character :: Model):FindFirstChildOfClass("Humanoid") :: Humanoid
	local started = os.clock()
	while os.clock() - started < seconds and not (until_ and until_()) do
		local angle = (os.clock() - started) * 5
		humanoid:Move(Vector3.new(math.cos(angle), 0, math.sin(angle)))
		RunService.RenderStepped:Wait()
	end
	humanoid:Move(Vector3.zero)
end

local function charge(slot: number): number
	return tonumber(string.split(player:GetAttribute("Charges") or "", ",")[slot]) or 0
end

local function setLight(isOn: boolean)
	if (player:GetAttribute("IsFlashlightOn") == true) ~= isOn then
		Network.fire("UseItem", 2)
		expect("a lanterna não obedeceu", function()
			return (player:GetAttribute("IsFlashlightOn") == true) == isOn
		end, 3)
	end
end

local function setup(playerZ: number, crawlerZ: number, hasPower: boolean?)
	command("ClearCreatures")
	command("Recover")
	command("SetPower", if hasPower == false then 0 else 1)
	setLight(false)
	Harness.lookAt(Vector3.new(48, 3, 0))
	equal(command("Teleport", 48, playerZ), true)
	task.wait(0.7)
	command("SpawnCrawler", 48, crawlerZ)
	task.wait(0.8)
end

local function getBody(): Model
	local body = workspace.CurrentCamera:FindFirstChild("CrawlerBody")
	assert(body, "o corpo não foi montado")
	return body
end

local function getMouth(): BasePart
	for _, part in getBody():GetChildren() do
		if part:GetAttribute("Glow") and part:GetAttribute("Bone") == "Head" then
			return part :: BasePart
		end
	end
	error("sem boca")
end

return function()
	local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
	controls:Disable()
	expect("sem personagem", function()
		return player.Character ~= nil and command("Teleport", 48, 100) and player:GetAttribute("Inventory") ~= nil
	end, 60)

	test("o corpo é montado no cliente, junto da raiz, e some com a criatura", function()
		setup(56, 34)
		local at = crawler()
		local near, count = 0, 0
		for _, part in getBody():GetChildren() do
			count += 1
			near += if (part.Position - Vector3.new(at.X, 1, at.Z)).Magnitude < 5 then 1 else 0
		end
		equal(near, count)
		assert(count > 40, `{count} peças`)
		command("ClearCreatures")
		expect("o corpo ficou para trás", function()
			return workspace.CurrentCamera:FindFirstChild("CrawlerBody") == nil
		end, 3)
	end)

	test("as patas se mexem quando ele anda", function()
		setup(100, 30)
		local foot: BasePart
		for _, part in getBody():GetChildren() do
			if part:GetAttribute("Bone") == "Leg3Lower" then
				foot = part :: BasePart
			end
		end
		command("MakeNoise", 48, 60)
		expectState({ "Investigating" }, 2)
		local lowest, highest = math.huge, -math.huge
		waitUntil(function()
			lowest, highest = math.min(lowest, foot.Position.Y), math.max(highest, foot.Position.Y)
			return highest - lowest > 0.4
		end, 5)
		assert(highest - lowest > 0.4, `a pata subiu só {highest - lowest}`)
	end)

	test("parado e longe, o jogador não é notado; perto e em movimento, é caçado e atingido", function()
		setup(54, 34)
		task.wait(3)
		equal(crawler().State, "Patrolling")
		local before = player:GetAttribute("Health")
		fidget(15, function()
			return player:GetAttribute("Health") < before
		end)
		equal(player:GetAttribute("Health"), before - CRAWLER.AttackDamage)
	end)

	test("no escuro ele é mais rápido que no claro", function()
		-- A sala de contenção fica em (12, 36); sem energia, está escura, e o corredor não.
		local function getSpeed(hasPower: boolean): number
			setup(100, 30, hasPower)
			command("SpawnCrawler", 12, 54)
			task.wait(0.6)
			command("MakeNoise", 24, 40)
			expectState({ "Investigating" }, 2)
			local fastest = 0
			waitUntil(function()
				fastest = math.max(fastest, crawler().Speed)
				return fastest >= CRAWLER.InvestigateSpeed
			end, 1.5)
			return fastest
		end
		local dark, lit = getSpeed(false), getSpeed(true)
		assert(dark > lit + 2, `escuro {dark}, claro {lit}`)
		command("SetPower", 1)
	end)

	test("a lanterna firme sobre ele o faz se encolher e fugir, e gasta a bateria", function()
		setup(54, 36)
		command("SetCharge", 2, 100)
		setLight(true)
		Harness.lookAt(Vector3.new(48, 2, 36))
		expect(`não se encolheu: {crawler().Pose}`, function()
			return crawler().Pose == "Dazzled"
		end, 2)
		expectState({ "Fleeing" }, 5)
		assert(charge(2) <= 100 - CRAWLER.Glare.BatteryCost + 1, `bateria {charge(2)}`)
		setLight(false)
		-- E some em um duto.
		expect(`não entrou em um duto: {crawler().Pose}`, function()
			local pose = crawler().Pose
			return pose == "Entering" or pose == "Hidden"
		end, 15)
		expect("não se escondeu", function()
			return crawler().Pose == "Hidden" and getMouth().Position.Y < -100
		end, 4)
		expect("não voltou a sair", function()
			return crawler().Pose == "Rattling"
		end, 20)
		expect("não terminou de sair", function()
			local now = crawler()
			return now.Pose ~= "Rattling" and now.Pose ~= "Emerging" and now.Y < 4
		end, 5)
	end)

	test("de lanterna apagada, ou olhando para o outro lado, ele não se importa", function()
		setup(54, 36)
		setLight(true)
		Harness.lookAt(Vector3.new(48, 2, 90))
		task.wait(2)
		assert(crawler().State ~= "Fleeing" and crawler().Pose ~= "Dazzled", crawler().Pose)
		setLight(false)
	end)

	test("para longe, viaja pelos dutos e sai perto do ruído, com a grade tremendo antes", function()
		setup(100, 48)
		-- Deve sair pelo duto mais próximo do ruído.
		local exit: Vector3 = Vector3.one * 1e4
		for _, duct in command("GetDucts") do
			if ((duct.Position - Vector3.new(48, 0, 98)) * Vector3.new(1, 0, 1)).Magnitude < (exit - Vector3.new(48, 0, 98)).Magnitude then
				exit = duct.Position * Vector3.new(1, 0, 1)
			end
		end
		command("MakeNoise", 48, 98)
		expect(`não entrou no duto; {crawler().State} em ({crawler().X}, {crawler().Z})`, function()
			return crawler().Pose == "Hidden"
		end, 8)
		local function getGrate(): Model
			for _, model in workspace.ActiveMission:GetDescendants() do
				if model.Name == "Grate" and (model:GetPivot().Position * Vector3.new(1, 0, 1) - exit).Magnitude < 1.5 then
					return model :: Model
				end
			end
			error("sem grade")
		end
		local grate = getGrate()
		local home = grate:GetPivot()
		expect("a grade não tremeu", function()
			return crawler().Pose == "Rattling" and (grate:GetPivot().Position - home.Position).Magnitude > 0.005
		end, 6)
		expect("não saiu pelo duto certo", function()
			local now = crawler()
			return now.Pose ~= "Rattling" and now.Pose ~= "Emerging" and (Vector3.new(now.X, 0, now.Z) - exit).Magnitude < 9 and now.Y < 4
		end, 5)
		task.wait(0.3)
		assert((grate:GetPivot().Position - home.Position).Magnitude < 0.01, "a grade não voltou ao lugar")
	end)

	test("atordoado, a boca fica à mostra, e um tiro nela acerta o ponto fraco", function()
		setup(48, 34)
		command("ClearInventory")
		equal(command("GiveItem", "ContainmentPistol"), true)
		InventoryController.select(1)
		expect("sem pistola na mão", function()
			return player:GetAttribute("HeldItem") == "ContainmentPistol"
		end, 3)
		-- Atordoado, fica no lugar: o disparo mede só a pontaria.
		command("FaceObserver", 48, 48)
		command("StunObserver", 20)
		task.wait(1.2)
		local kind: string? = nil
		local connection = ReplicatedStorage.Remotes.ShotFired.OnClientEvent:Connect(function(_, _, _, result)
			kind = result
		end)
		local health = crawler().Health
		for _ = 1, 3 do
			Harness.lookAt(getMouth().Position)
			task.wait(0.3)
			Harness.lookAt(getMouth().Position)
			task.wait()
			task.wait()
			WeaponController.fire()
			task.wait(1)
			if kind == "WeakSpot" then
				break
			end
		end
		connection:Disconnect()
		equal(kind, "WeakSpot")
		assert(crawler().Health < health, "não perdeu vida")
		command("ClearInventory")
		equal(command("GiveItem", "Flashlight"), true)
	end)

	test("recolhido, foge para um duto e deixa o mapa", function()
		setup(54, 40)
		command("RecallCrawler")
		expect(`ainda está no mapa: {crawler() and crawler().Pose}`, function()
			return crawler() == nil
		end, 40)
	end)

	test("solto, patrulha o mapa e gasta pouco do servidor", function()
		setup(108, 40)
		command("ClearCreatures")
		command("SetEventsEnabled", 0)
		command("EmergeAt", 43, 45)
		command("ReleaseObserver")
		local traveled, last = 0, nil
		for _ = 1, 25 do
			task.wait(1)
			local now = crawler()
			local position = Vector3.new(now.X, 0, now.Z)
			traveled += if last then (position - last).Magnitude else 0
			last = position
		end
		assert(traveled > 60, `andou só {math.round(traveled)} studs`)
		local stats = command("GetAIStats")
		print(string.format("[TESTE] IA: %.2f ms por decisão em média, pior %.1f ms", stats.AverageMilliseconds, stats.WorstMilliseconds))
		assert(stats.AverageMilliseconds < 2, "decisões lentas demais")
		command("ClearCreatures")
	end)

	controls:Enable()
end
