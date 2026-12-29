-- Etapa 02: primeira pessoa, corrida, energia, vida, contaminação e trapaça de movimento.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CharacterConfig = require(ReplicatedStorage.Configurations.CharacterConfig)
local Harness = require(script.Parent.Parent.Harness)
local clientController = script.Parent.Parent.Parent.ClientController
local MovementController = require(clientController.Controllers.MovementController)
local Network = require(clientController.Core.Network)

local test, equal, waitUntil = Harness.test, Harness.equal, Harness.waitUntil
local player = Players.LocalPlayer
local remotes = ReplicatedStorage.Remotes

local function parts(): (Humanoid, BasePart)
	local character = player.Character or player.CharacterAdded:Wait()
	return character:WaitForChild("Humanoid"), character:WaitForChild("HumanoidRootPart")
end

local function get(name: string): any
	return player:GetAttribute(name)
end

local function command(name: string, first: number?, second: number?): any
	local ok, result = Network.request("TestCommand", name, first, second)
	assert(ok, `{name}: {result}`)
	return result
end

local function teleport(x: number, z: number)
	equal(command("Teleport", x, z), true)
	task.wait(0.6)
	local _, root = parts()
	assert(math.abs(root.Position.X - x) < 3 and math.abs(root.Position.Z - z) < 3, `parou em {root.Position}`)
end

-- Anda na direção dada por alguns segundos; retorna a velocidade média horizontal, ignorando o
-- primeiro meio segundo, de aceleração.
local function walk(direction: (number) -> Vector3, seconds: number, until_: (() -> boolean)?): number
	local humanoid, root = parts()
	local started, last = os.clock(), root.Position
	local distance, measured = 0, 0
	while os.clock() - started < seconds and not (until_ and until_()) do
		humanoid:Move(direction(os.clock() - started))
		local dt = RunService.RenderStepped:Wait()
		if os.clock() - started > 0.5 then
			distance += ((root.Position - last) * Vector3.new(1, 0, 1)).Magnitude
			measured += dt
		end
		last = root.Position
	end
	humanoid:Move(Vector3.zero)
	return distance / measured
end

-- Um teste repetido começa do mesmo estado que na primeira vez.
local function rest()
	MovementController.setSprintRequested(false)
	assert(waitUntil(function()
		return get("Energy") == CharacterConfig.Energy.Max
	end, 15), "a energia não encheu")
end

local function straight(): Vector3
	return Vector3.xAxis
end

-- Em círculo, para correr por muito tempo sem sair do piso.
local function circle(seconds: number): Vector3
	return Vector3.new(math.cos(seconds), 0, math.sin(seconds))
end

local function near(actual: number, expected: number, tolerance: number)
	if math.abs(actual - expected) > tolerance then
		error(`esperado {expected} ± {tolerance}, obtido {actual}`, 2)
	end
end

return function()
	-- O controle padrão chama Move a cada quadro e anularia o dos testes.
	local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
	controls:Disable()

	test("o jogador surge de uniforme, com o seu número, e não vê as próprias etiquetas", function()
		local character = player.Character or player.CharacterAdded:Wait()
		local number = get("AgentNumber")
		assert(type(number) == "number" and number >= 1, `número {number}`)
		assert(waitUntil(function()
			local uniform = command("GetUniform")
			return uniform.Clothes == 0 and uniform.Loose == 0 and uniform.Pieces >= 25
		end, 10), "uniforme incompleto")
		local text = command("GetUniform").Text
		assert(string.find(text, string.format("%02d", number), 1, true), text)
		for _, descendant in character:GetDescendants() do
			assert(not descendant:IsA("SurfaceGui") or not descendant.Enabled, "vê a própria etiqueta")
		end
	end)

	test("a câmera fica na cabeça, em primeira pessoa", function()
		local _, root = parts()
		equal(player.CameraMode, Enum.CameraMode.LockFirstPerson)
		assert((workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude < 3, "câmera longe")
	end)

	test("o personagem começa com os valores da configuração", function()
		local humanoid = parts()
		assert(waitUntil(function()
			return get("Energy") == CharacterConfig.Energy.Max
		end, 5), "energia")
		equal(humanoid.MaxHealth, CharacterConfig.MaxHealth)
		equal(get("Health"), CharacterConfig.MaxHealth)
		equal(get("Contamination"), 0)
		equal(humanoid.WalkSpeed, CharacterConfig.WalkSpeed)
		near(humanoid.JumpHeight, CharacterConfig.JumpHeight, 0.01)
	end)

	test("andar mantém a velocidade normal e não gasta energia", function()
		rest()
		teleport(-60, 30)
		near(walk(straight, 3), CharacterConfig.WalkSpeed, 1.5)
		equal(get("Energy"), CharacterConfig.Energy.Max)
	end)

	test("correr aumenta a velocidade e gasta energia sem ser confundido com trapaça", function()
		rest()
		teleport(-70, 30)
		MovementController.setSprintRequested(true)
		task.wait(0.4)
		equal(get("Energy"), CharacterConfig.Energy.Max)
		local speed = walk(straight, 4)
		equal(get("IsSprinting"), true)
		near(speed, CharacterConfig.SprintSpeed, 2)
		near(get("Energy"), CharacterConfig.Energy.Max - 4 * CharacterConfig.Energy.DrainPerSecond, 10)
	end)

	test("o campo de visão abre na corrida", function()
		assert(workspace.CurrentCamera.FieldOfView > 74, tostring(workspace.CurrentCamera.FieldOfView))
	end)

	test("soltar o botão volta à velocidade normal, e a energia se recupera", function()
		MovementController.setSprintRequested(false)
		local humanoid = parts()
		assert(waitUntil(function()
			return humanoid.WalkSpeed == CharacterConfig.WalkSpeed
		end, 2), "continuou correndo")
		local before = get("Energy")
		task.wait(CharacterConfig.Energy.RegenDelay + 2)
		near(get("Energy") - before, 2 * CharacterConfig.Energy.RegenPerSecond, 6)
	end)

	test("sem energia o jogador cansa, anda e só depois volta a correr", function()
		-- O círculo tem 24 studs de raio e se abre para +Z a partir daqui.
		teleport(0, 10)
		MovementController.setSprintRequested(true)
		walk(circle, 12, function()
			return get("IsExhausted") == true
		end)
		assert(get("IsExhausted") == true, `energia {get("Energy")}`)
		local humanoid = parts()
		assert(waitUntil(function()
			return humanoid.WalkSpeed == CharacterConfig.WalkSpeed
		end, 1), "continuou rápido")
		assert(waitUntil(function()
			return get("IsExhausted") == false
		end, 8), "não se recuperou")
		near(get("Energy"), CharacterConfig.Energy.RecoverThreshold, 3)
		assert(waitUntil(function()
			return humanoid.WalkSpeed == CharacterConfig.SprintSpeed
		end, 1), "não voltou a correr")
		MovementController.setSprintRequested(false)
	end)

	test("apertar e soltar rápido demais não deixa a corrida presa", function()
		for index = 1, 40 do
			MovementController.setSprintRequested(index % 2 == 1)
			task.wait()
		end
		task.wait(0.8)
		local humanoid = parts()
		equal(humanoid.WalkSpeed, CharacterConfig.WalkSpeed)
	end)

	test("dano reduz a vida, que não volta sozinha; tratamento a recupera", function()
		command("Damage", 40)
		task.wait(3)
		equal(get("Health"), CharacterConfig.MaxHealth - 40)
		equal(command("GetServerHealth"), CharacterConfig.MaxHealth - 40)
		command("Heal", 500)
		task.wait(0.3)
		equal(get("Health"), CharacterConfig.MaxHealth)
	end)

	test("o cliente não consegue se curar nem encher a própria energia", function()
		command("Damage", 50)
		task.wait(0.3)
		local humanoid = parts()
		humanoid.Health = 100
		player:SetAttribute("Health", 100)
		task.wait(0.5)
		equal(command("GetServerHealth"), 50)
		command("Heal", 50)
	end)

	test("efeito de lentidão vale e depois é retirado", function()
		local humanoid = parts()
		command("SlowDown", 0.5)
		task.wait(0.4)
		equal(humanoid.WalkSpeed, CharacterConfig.WalkSpeed / 2)
		command("SlowDown")
		task.wait(0.4)
		equal(humanoid.WalkSpeed, CharacterConfig.WalkSpeed)
	end)

	local hud = player.PlayerGui:WaitForChild("MissionHUD").Vitals

	test("zona contaminada contamina e reduz a energia máxima, e o HUD mostra", function()
		equal(hud.Contamination.Visible, false)
		teleport(-20, -24)
		assert(waitUntil(function()
			return get("Contamination") >= 40
		end, 8), `contaminação {get("Contamination")}, X no servidor {command("GetServerX")}`)
		teleport(0, 40)
		local value = get("Contamination")
		near(get("EnergyLimit"), 100 - value * CharacterConfig.Contamination.EnergyLimitPenalty, 1)
		assert(get("Energy") <= get("EnergyLimit"), "energia acima do limite")
		equal(hud.Contamination.Visible, true)
		equal(hud.Contamination.Number.Text, tostring(value))
		near(hud.Energy.Bar.Blocked.Size.X.Scale, 1 - get("EnergyLimit") / 100, 0.01)
		task.wait(2)
		equal(get("Contamination"), value)
	end)

	test("zona de tratamento remove a contaminação", function()
		teleport(20, -24)
		assert(waitUntil(function()
			return get("Contamination") == 0
		end, 8), "não tratou")
		equal(hud.Contamination.Visible, false)
		assert(waitUntil(function()
			return get("EnergyLimit") == CharacterConfig.Energy.Max
		end, 1), "limite não voltou")
	end)

	test("o HUD acompanha vida e energia", function()
		command("Damage", 80)
		task.wait(0.6)
		equal(hud.Health.Number.Text, "20")
		near(hud.Health.Bar.Fill.Size.X.Scale, 0.2, 0.01)
		equal(hud.Energy.Number.Text, tostring(get("Energy")))
		command("Heal", 80)
	end)

	test("o clarão de dano aparece e some", function()
		local edge = player.PlayerGui.Effects.Left
		task.wait(1)
		equal(edge.BackgroundTransparency, 1)
		command("Damage", 50)
		assert(waitUntil(function()
			return edge.BackgroundTransparency < 0.6
		end, 1), "não apareceu")
		task.wait(1)
		equal(edge.BackgroundTransparency, 1)
		command("Heal", 50)
	end)

	test("trapaça: velocidade alterada no cliente é contida", function()
		teleport(-70, 30)
		local humanoid = parts()
		local connection = RunService.RenderStepped:Connect(function()
			humanoid.WalkSpeed = 90
		end)
		walk(straight, 1.5)
		connection:Disconnect()
		humanoid.WalkSpeed = CharacterConfig.WalkSpeed
		task.wait(0.6)
		-- Sem a conferência, teria andado cerca de 130 studs.
		local traveled = command("GetServerX") + 70
		local audit = CharacterConfig.MovementAudit
		local limit = CharacterConfig.WalkSpeed * audit.Tolerance * (1.5 + 0.6 + audit.BurstSeconds)
		assert(traveled <= limit + 1, `andou {traveled}, limite {limit}`)
	end)

	test("trapaça: salto de posição é desfeito", function()
		-- O trajeto que o servidor enxerga varia; por isso, várias vezes.
		for _ = 1, 4 do
			teleport(-60, 30)
			task.wait(1)
			local _, root = parts()
			root.CFrame = CFrame.new(60, 3, 30)
			task.wait(1)
			near(command("GetServerX"), -60, 3)
			near(root.Position.X, -60, 3)
		end
	end)

	test("depois de contido, o jogador anda normalmente", function()
		teleport(-60, 30)
		near(walk(straight, 2), CharacterConfig.WalkSpeed, 1.5)
	end)

	test("pedidos de corrida inválidos são ignorados", function()
		for _, value in { 1, "true", {} :: any } do
			remotes.SetSprinting:FireServer(value)
		end
		remotes.SetSprinting:FireServer()
		task.wait(0.5)
		local humanoid = parts()
		equal(humanoid.WalkSpeed, CharacterConfig.WalkSpeed)
		task.wait(0.6)
	end)

	test("depois de morrer, o personagem volta com tudo restaurado", function()
		command("Contaminate", 60)
		command("Damage", 1000)
		local old = player.Character
		assert(waitUntil(function()
			return player.Character ~= nil and player.Character ~= old
		end, 15), "não renasceu")
		assert(waitUntil(function()
			return get("Health") == CharacterConfig.MaxHealth and get("Contamination") == 0
		end, 5), `vida {get("Health")}, contaminação {get("Contamination")}`)
		task.wait(1)
		equal(get("Energy"), CharacterConfig.Energy.Max)
		teleport(-60, 30)
		MovementController.setSprintRequested(true)
		task.wait(0.4)
		near(walk(straight, 2), CharacterConfig.SprintSpeed, 2)
		MovementController.setSprintRequested(false)
	end)

	controls:Enable()
end
