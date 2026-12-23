-- Etapa 07: o EX-001, o Observador, na planta fixa.
--
-- O corredor central vai de z = 12 a z = 108 em x = 48. A criatura fica em (48, 30), olhando para
-- o sul; o jogador, a uns 22 studs, no cruzamento em (48, 52). A porta do laboratório fica em
-- (60, 48), e o laboratório, a leste dela.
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
			assert(facing.Look > 0.95 and facing.Eye > 0.95, `olhar {facing.Look}, olho {facing.Eye}`)
			task.wait(1.5)
		end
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
