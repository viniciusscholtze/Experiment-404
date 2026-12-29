-- Etapa 07: o EX-001, o Observador, na planta fixa.
--
-- O corredor central vai de z = 12 a z = 108 em x = 48. A criatura fica em (48, 30), olhando para
-- o sul; o jogador, a uns 22 studs, no cruzamento em (48, 52). A porta do laboratório fica em
-- (60, 48), e o laboratório, a leste dela.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ExperimentConfig = require(ReplicatedStorage.Configurations.ExperimentConfig)
local Harness = require(script.Parent.Parent.Harness)
local clientController = script.Parent.Parent.Parent.ClientController
local Network = require(clientController.Core.Network)

local test, equal, waitUntil = Harness.test, Harness.equal, Harness.waitUntil
local player = Players.LocalPlayer
local OBSERVER = ExperimentConfig.Experiments.Observer
local EYE_TO_HEAD = 0.75

local function command(name: string, first: any?, second: number?): any
	local ok, result = Network.request("TestCommand", name, first, second)
	assert(ok, `{name}: {result}`)
	return result
end

local function observer(): any
	return command("GetObserver")
end

local function expectState(states: { string }, timeout: number)
	assert(waitUntil(function()
		return table.find(states, observer().State) ~= nil
	end, timeout), `estado {observer().State}, esperado {table.concat(states, " ou ")}; histórico: {observer().History}`)
end

local function getHumanoid(): Humanoid
	local character = player.Character or player.CharacterAdded:Wait()
	return character:WaitForChild("Humanoid") :: Humanoid
end

local function teleport(x: number, z: number)
	equal(command("Teleport", x, z), true)
	task.wait(0.6)
end

-- Anda em círculos pequenos, sem sair do lugar, por alguns segundos.
local function fidget(seconds: number, until_: (() -> boolean)?)
	local humanoid = getHumanoid()
	local started = os.clock()
	while os.clock() - started < seconds and not (until_ and until_()) do
		local angle = (os.clock() - started) * 5
		humanoid:Move(Vector3.new(math.cos(angle), 0, math.sin(angle)))
		RunService.RenderStepped:Wait()
	end
	humanoid:Move(Vector3.zero)
end

local function setup()
	-- A do teste anterior pode estar na passagem, e a porta não fecharia.
	command("ClearCreatures")
	command("Recover")
	command("SetPower", 1)
	command("CloseDoorAt", 60, 48)
	teleport(48, 52)
	command("SpawnObserver", 48, 30)
	command("FaceObserver", 48, 52)
	task.wait(1)
end

return function()
	local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
	controls:Disable()
	assert(waitUntil(function()
		return player.Character ~= nil and command("Teleport", 48, 100)
	end, 20), "sem personagem")

	test("na missão, a criatura surge em um ponto escolhido e começa dormindo", function()
		command("SpawnForMission")
		local state = observer()
		equal(state.Count, ExperimentConfig.PerMission.Fixed.Observer)
		equal(state.State, "Sleeping")
		task.wait(3)
		local later = observer()
		equal(later.State, "Sleeping")
		assert(math.abs(later.X - state.X) < 0.5 and math.abs(later.Z - state.Z) < 0.5, "andou dormindo")
	end)

	test("virado para o jogador, o olho fica de frente para ele, e continua assim", function()
		setup()
		for _ = 1, 3 do
			local facing = command("GetObserverFacing")
			-- Vigiando, ele vira a cabeça aos trancos, até 48 graus: pelo cálculo da postura, o olho chega
			-- a 0,89 sem o corpo sair do lugar.
			assert(facing.Look > 0.95 and facing.Eye > 0.85, `olhar {facing.Look}, olho {facing.Eye}`)
			task.wait(1.5)
		end
	end)

	test("o olho que o jogador vê está onde o servidor o acerta, parado e em movimento", function()
		setup()
		local function compare(label: string)
			local model = CollectionService:GetTagged("Experiment")[1]
			local server = command("GetObserverEye")
			local serverEye = Vector3.new(server.X, server.Y, server.Z)
			-- O olho fica a 0,75 stud da junta da cabeça: a malha precisa estar junto dele.
			local head = (model.Body:FindFirstChild("Head", true) :: Bone).TransformedWorldCFrame
			local inMesh = (head.Position - model.Eye.Position).Magnitude
			assert(math.abs(inMesh - EYE_TO_HEAD) < 0.1, `{label}: cabeça da malha a {inMesh} studs do olho`)
			local apart = (model.Eye.Position - serverEye).Magnitude
			-- Em movimento, o servidor está sempre um pouco à frente do que o cliente mostra.
			local limit = if observer().State == "Chasing" then 3.5 else 0.6
			assert(apart < limit, `{label}: {apart} studs`)
		end
		for _ = 1, 4 do
			compare("vigiando")
			task.wait(0.7)
		end
		fidget(5, function()
			return observer().State == "Chasing"
		end)
		compare("perseguindo")
	end)

	test("cada postura move os braços e as pernas no cliente", function()
		setup()
		local model = CollectionService:GetTagged("Experiment")[1]
		local root = model.PrimaryPart
		local function getKnee(): Vector3
			local shin = model.Body:FindFirstChild("LeftShin", true) :: Bone
			return root.CFrame:PointToObjectSpace(shin.TransformedWorldCFrame.Position)
		end
		local still = getKnee()
		command("ReleaseObserver")
		local lowest, highest = still.Z, still.Z
		waitUntil(function()
			lowest, highest = math.min(lowest, getKnee().Z), math.max(highest, getKnee().Z)
			return highest - lowest > 1 and root.AssemblyLinearVelocity.Magnitude > 3
		end, 12)
		assert(highest - lowest > 1, `o joelho andou só {highest - lowest}`)
	end)

	test("só a criatura mais próxima da câmera tem sombra", function()
		setup()
		local model = CollectionService:GetTagged("Experiment")[1]
		assert(waitUntil(function()
			return model.Body.CastShadow and model.Eye.GazeOrigin.Gaze.Shadows
		end, 3), "a mais próxima está sem sombra")
		teleport(48, 100)
		assert(waitUntil(function()
			return not model.Body.CastShadow and not model.Eye.GazeOrigin.Gaze.Shadows
		end, 3), "de longe, continua com sombra")
	end)

	test("parado diante dele, o jogador não é notado", function()
		setup()
		task.wait(6)
		local state = observer()
		assert(state.State == "Patrolling" and state.Suspicion == 0, `{state.State}, desconfiança {state.Suspicion}; histórico: {state.History}`)
	end)

	test("quem se mexe à vista faz o olho ficar amarelo; quem para a tempo é deixado em paz", function()
		setup()
		fidget(4, function()
			return observer().State == "Suspicious"
		end)
		expectState({ "Suspicious" }, 1)
		local suspicious = observer()
		assert(suspicious.EyeColor ~= "ecf0e8", "o olho não mudou de cor")
		task.wait(5)
		local state = observer()
		assert(state.State ~= "Chasing" and state.State ~= "Attacking", `ainda {state.State}`)
		assert(state.Suspicion < OBSERVER.SuspiciousAt, `desconfiança {state.Suspicion}`)
	end)

	test("quem continua se mexendo é perseguido, alcançado e atingido", function()
		setup()
		local before = player:GetAttribute("Health")
		fidget(25, function()
			return player:GetAttribute("Health") < before
		end)
		equal(player:GetAttribute("Health"), before - OBSERVER.AttackDamage)
		local state = observer()
		assert(state.State == "Chasing" or state.State == "Attacking", state.State)
	end)

	test("atrás de uma porta fechada, ninguém é visto", function()
		setup()
		teleport(68, 48)
		equal(command("IsDoorOpenAt", 60, 48), false)
		command("FaceObserver", 68, 48)
		fidget(5)
		equal(observer().Suspicion, 0)
	end)

	test("no escuro, da outra ponta do corredor, percebe e alcança quem se mexe em poucos segundos", function()
		setup()
		teleport(48, 98)
		command("FaceObserver", 48, 98)
		command("SetPower", 0)
		local before = player:GetAttribute("Health")
		local started = os.clock()
		fidget(20, function()
			return player:GetAttribute("Health") < before
		end)
		local elapsed = os.clock() - started
		equal(player:GetAttribute("Health"), before - OBSERVER.AttackDamage)
		print(string.format("[TESTE] a 68 studs, no escuro, o primeiro golpe levou %.1f s", elapsed))
		assert(elapsed < 9, `levou {elapsed} s; histórico: {observer().History}`)
		command("SetPower", 1)
	end)

	test("no escuro, enxerga menos longe", function()
		setup()
		command("SpawnObserver", 48, 14)
		teleport(48, 104)
		command("FaceObserver", 48, 104)
		command("SetPower", 0)
		fidget(4)
		equal(observer().Suspicion, 0)
		command("SetPower", 1)
		fidget(3)
		local state = observer()
		assert(state.Suspicion > 0, `nem com luz percebeu; está em ({math.round(state.X)}, {math.round(state.Z)}); histórico: {state.History}`)
		command("SetPower", 1)
	end)

	test("um ruído o faz ir até lá, abrindo a porta do caminho", function()
		setup()
		teleport(48, 100)
		-- A 25 studs da criatura, dentro do alcance de uma corrida.
		command("MakeNoise", 66, 48)
		expectState({ "Investigating" }, 2)
		assert(waitUntil(function()
			return command("IsDoorOpenAt", 60, 48) == true
		end, 20), "não abriu a porta")
		assert(waitUntil(function()
			return observer().X > 62
		end, 15), `não entrou no laboratório: X {observer().X}`)
	end)

	test("uma porta fechada na frente dele treme e o segura por alguns segundos", function()
		setup()
		teleport(66, 48)
		command("SpawnObserver", 56, 48)
		local door
		for _, candidate in CollectionService:GetTagged("Door") do
			if candidate:IsDescendantOf(workspace) and (candidate:GetPivot().Position - Vector3.new(60, 0, 48)).Magnitude < 1 then
				door = candidate
			end
		end
		-- Já foi aberta e fechada antes: é quando as folhas poderiam ter saído do lugar.
		command("MakeNoise", 74, 48)
		assert(waitUntil(function()
			return door:GetAttribute("Forced") == true
		end, 4), "não forçou a porta")
		local started = os.clock()
		local farthest = 0
		assert(waitUntil(function()
			if door:GetAttribute("Open") then
				return true
			end
			farthest = math.max(farthest, observer().X)
			return false
		end, 8), "não abriu a porta")
		assert(farthest < 60, `atravessou a porta fechada: X {farthest}`)
		local held = os.clock() - started
		assert(held > ExperimentConfig.DoorForceSeconds - 0.6, `segurou só {held} s`)
		equal(door:GetAttribute("Forced"), nil)
	end)

	test("com ele na passagem, insistir em fechar não cancela: a porta fecha quando ele sai", function()
		setup()
		teleport(66, 48)
		command("OpenDoorAt", 60, 48)
		command("SpawnObserver", 60, 48)
		-- Atordoado, fica na passagem em vez de ir atrás do jogador.
		command("StunObserver", 20)
		local door
		for _, candidate in CollectionService:GetTagged("Door") do
			if candidate:IsDescendantOf(workspace) and (candidate:GetPivot().Position - Vector3.new(60, 0, 48)).Magnitude < 1 then
				door = candidate
			end
		end
		for _ = 1, 2 do
			Harness.trigger(Harness.focus(door))
			task.wait(0.4)
		end
		equal(door:GetAttribute("Open"), true)
		command("ClearCreatures")
		assert(waitUntil(function()
			return door:GetAttribute("Open") == false
		end, 2), "não fechou depois de ele sair")
		Harness.lookAt(nil)
	end)

	test("parado vigiando, vira-se para os corredores e nota quem se mexe atrás dele", function()
		setup()
		teleport(48, 90)
		command("SpawnObserver", 48, 30)
		-- De costas para o jogador, a 60 studs.
		command("FaceObserver", 48, 0)
		command("StartWatching", 12)
		fidget(9, function()
			return observer().Suspicion > 0
		end)
		assert(observer().Suspicion > 0, `não olhou para trás; histórico: {observer().History}`)
	end)

	test("atordoado, não se mexe nem ataca", function()
		setup()
		-- Perto, mas sem encostar: um empurrão do jogador também moveria a criatura.
		teleport(48, 40)
		command("StunObserver", 3)
		local before = observer()
		local health = player:GetAttribute("Health")
		fidget(2.5)
		local after = observer()
		equal(after.State, "Stunned")
		assert(math.abs(after.Z - before.Z) < 0.5, "andou atordoado")
		equal(player:GetAttribute("Health"), health)
		command("Heal", 200)
	end)

	test("solto, patrulha o mapa sem travar e gasta pouco do servidor", function()
		setup()
		teleport(48, 108)
		command("ReleaseObserver")
		local start = observer()
		local traveled, last = 0, Vector3.new(start.X, 0, start.Z)
		for _ = 1, 30 do
			task.wait(1)
			local now = observer()
			local position = Vector3.new(now.X, 0, now.Z)
			traveled += (position - last).Magnitude
			last = position
		end
		assert(traveled > 60, `andou só {math.round(traveled)} studs em 30 s`)
		local stats = command("GetAIStats")
		print(string.format("[TESTE] IA: %.2f ms por decisão em média, pior %.1f ms", stats.AverageMilliseconds, stats.WorstMilliseconds))
		assert(stats.AverageMilliseconds < 2, "decisões lentas demais")
	end)

	controls:Enable()
end
