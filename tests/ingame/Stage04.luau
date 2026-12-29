-- Etapa 04: o laboratório montado no servidor de missão.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AmbienceConfig = require(ReplicatedStorage.Configurations.AmbienceConfig)
local Harness = require(script.Parent.Parent.Harness)
local clientController = script.Parent.Parent.Parent.ClientController
local Network = require(clientController.Core.Network)

local test, equal, waitUntil = Harness.test, Harness.equal, Harness.waitUntil
local player = Players.LocalPlayer

local CELL = 24

local function command(name: string, first: number?, second: number?): any
	local ok, result = Network.request("TestCommand", name, first, second)
	assert(ok, `{name}: {result}`)
	return result
end

local function getRoot(): BasePart
	local character = player.Character or player.CharacterAdded:Wait()
	return character:WaitForChild("HumanoidRootPart")
end

local function teleport(x: number, z: number)
	equal(command("Teleport", x, z), true)
	task.wait(0.8)
end

local function nearestDoor(label: string): Instance
	local found = Harness.findTargets(function(target)
		return target:GetAttribute("Label") == label
	end)
	table.sort(found, function(a, b)
		local position = getRoot().Position
		return (Harness.getAnchor(a).Position - position).Magnitude < (Harness.getAnchor(b).Position - position).Magnitude
	end)
	assert(found[1], `sem porta "{label}" por perto`)
	return found[1]
end

return function()
	local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
	controls:Disable()

	test("o servidor montou os 17 módulos da planta e descartou a base", function()
		local report = command("GetMapReport")
		equal(report.Modules, 17)
		equal(report.Doors, 12)
		equal(report.HasLobby, false)
	end)

	test("o jogador surge dentro da entrada", function()
		local offset = getRoot().Position - Vector3.new(2 * CELL, 3, 5 * CELL)
		assert(math.abs(offset.X) < 11 and math.abs(offset.Z) < 11 and math.abs(offset.Y) < 2, tostring(offset))
	end)

	test("a iluminação geral é a da missão", function()
		equal(Lighting.ClockTime, AmbienceConfig.Mission.Lighting.ClockTime)
		equal(Lighting.Brightness, AmbienceConfig.Mission.Lighting.Brightness)
		assert(Lighting:FindFirstChildOfClass("Atmosphere"), "sem atmosfera")
	end)

	test("os itens estão apoiados nos móveis", function()
		-- 7 itens comuns e as 3 amostras da missão.
		equal(command("CountItems"), 10)
		equal(command("CountFloatingItems"), 0)
	end)

	test("toda porta abre e fecha no próprio lugar, duas vezes, no servidor e para o jogador", function()
		for _ = 1, 2 do
			for _, isOpen in { 1, 0 } do
				local report = command("MoveAllDoors", isOpen)
				assert(report.Count >= 24, `{report.Count} folhas`)
				equal(report.Wrong, "")
				-- O que este jogador vê, nas portas que o streaming lhe mandou.
				task.wait(0.5)
				local seen = 0
				for _, door in CollectionService:GetTagged("Door") do
					for _, leaf in if door:IsDescendantOf(workspace) then door:GetChildren() else {} do
						if leaf.Name == "Leaf" and leaf.PrimaryPart then
							seen += 1
							local slide = leaf:GetAttribute("SlideOffset") :: Vector3
							local expected = door:GetPivot() * (slide * (if isOpen == 1 then 1.5 else 0.5) + Vector3.new(0, 4, 0))
							local apart = (leaf.PrimaryPart.Position - expected).Magnitude
							assert(apart < 0.1, `{door:GetAttribute("Label")}: a folha está a {apart} studs do lugar`)
						end
					end
				end
				assert(seen >= 2, "nenhuma porta por perto")
			end
		end
	end)

	test("a porta da entrada leva ao corredor", function()
		teleport(2 * CELL, 5 * CELL - 7)
		local door = nearestDoor("Entrada")
		Harness.trigger(Harness.focus(door))
		assert(waitUntil(function()
			return door:GetAttribute("Open") == true
		end, 3), "não abriu")
		-- Continua aberta: um clique não pode valer por dois.
		task.wait(1.5)
		equal(door:GetAttribute("Open"), true)
		local humanoid = getRoot().Parent:FindFirstChildOfClass("Humanoid") :: Humanoid
		local deadline = os.clock() + 1.2
		while os.clock() < deadline do
			humanoid:Move(-Vector3.zAxis)
			RunService.RenderStepped:Wait()
		end
		humanoid:Move(Vector3.zero)
		assert(getRoot().Position.Z < 4.5 * CELL - 1, `parou em Z {getRoot().Position.Z}; aberta: {door:GetAttribute("Open")}, folha em {(door:FindFirstChild("Leaf") :: any).PrimaryPart.Position}, porta em {(door :: Model):GetPivot().Position}`)
	end)

	test("a passagem secreta só aparece de perto e abre ao segurar", function()
		-- Dentro do corredor ao lado da sala secreta, a leste.
		teleport(0, 3 * CELL)
		local door = nearestDoor("Painel solto")
		local prompt = Harness.getPrompt(door)
		Harness.lookAt(Harness.getAnchor(door).Position)
		task.wait(0.7)
		equal(Harness.isShown(prompt), false)
		teleport(8.5, 3 * CELL)
		Harness.focus(door)
		Harness.trigger(prompt, 0.4)
		task.wait(0.5)
		equal(door:GetAttribute("Open"), false)
		Harness.trigger(Harness.focus(door))
		assert(waitUntil(function()
			return door:GetAttribute("Open") == true
		end, 3), "não abriu")
	end)

	test("o corredor contaminado contamina", function()
		teleport(2 * CELL, 3 * CELL)
		assert(waitUntil(function()
			return player:GetAttribute("Contamination") >= 3
		end, 5), "não contaminou")
		teleport(2 * CELL, 5 * CELL)
		command("Contaminate", -100)
	end)

	test("luminárias: queimada apagada, sem energia apagada, e o piscar respeita o limite", function()
		teleport(2 * CELL, 3 * CELL)
		task.wait(1)
		local flickering, broken = nil, nil
		for _, fixture in CollectionService:GetTagged("LightFixture") do
			if not fixture:IsDescendantOf(workspace) or not fixture:FindFirstChild("Panel") then
				continue
			end
			-- As salas começam sem energia; os corredores, não.
			local near = (fixture.Panel.Position - getRoot().Position).Magnitude < 60
				and fixture:GetAttribute("Powered") ~= false
			if near and fixture:GetAttribute("Mode") == "Flicker" then
				flickering = fixture
			elseif near and fixture:GetAttribute("Mode") == "Off" then
				broken = fixture
			end
		end
		assert(flickering and broken, "faltam luminárias por perto")
		-- Uma luminária que o streaming acabou de trazer leva um instante para ser apagada.
		assert(waitUntil(function()
			return broken.Panel.Light.Enabled == false
		end, 4), `a queimada está acesa: {broken:GetFullName()}, sem energia: {broken:GetAttribute("Powered")}, aviso: {broken:GetAttribute("Alert")}`)

		local light = flickering.Panel.Light
		local changes, times = 0, {}
		local connection = light:GetPropertyChangedSignal("Brightness"):Connect(function()
			changes += 1
			table.insert(times, os.clock())
		end)
		task.wait(12)
		connection:Disconnect()
		assert(changes >= 2, `{changes} mudanças em 12 s`)
		for index = 5, #times do
			-- Quatro mudanças são duas falhas completas.
			assert(times[index] - times[index - 4] > 1, "pisca rápido demais")
		end

		flickering:SetAttribute("Powered", false)
		equal(light.Enabled, false)
		flickering:SetAttribute("Powered", true)
		equal(light.Enabled, true)
	end)

	command("OpenAllDoors")

	test("com as portas abertas, chega-se a pé a todas as salas", function()
		local result = command("GetUnreachable")
		equal(result.Names, "")
		equal(result.Total, 16)
	end)

	test("andar da entrada até a extração, sem travar nem ser puxado de volta", function()
		teleport(2 * CELL, 5 * CELL)
		Harness.lookAt(nil)
		local humanoid = getRoot().Parent:FindFirstChildOfClass("Humanoid") :: Humanoid
		local path = command("GetPathToExit")
		assert(#path > 10, `caminho com {#path} pontos`)
		for index, position in path do
			humanoid:MoveTo(position)
			local arrived = waitUntil(function()
				return ((getRoot().Position - position) * Vector3.new(1, 0, 1)).Magnitude < 2
			end, 6)
			assert(arrived, `travou no ponto {index} de {#path}, em {getRoot().Position}`)
		end
		local offset = getRoot().Position - Vector3.new(-CELL, 3, CELL)
		assert(math.abs(offset.X) < 11 and math.abs(offset.Z) < 11, tostring(offset))
	end)

	-- Desempenho nos pontos mais carregados. É só uma medida: depende do PC e do que mais roda nele.
	for name, view in
		{
			["Contenção"] = { Vector3.new(0.9 * CELL, 5, 1.1 * CELL), Vector3.new(0, 4, 2 * CELL) },
			["Enfermaria"] = { Vector3.new(3 * CELL, 5, 4.2 * CELL), Vector3.new(3 * CELL, 3, 5.4 * CELL) },
			["Cruzamento"] = { Vector3.new(2 * CELL, 5, CELL), Vector3.new(2 * CELL, 4, 4 * CELL) },
		}
	do
		teleport(view[1].X, view[1].Z)
		Harness.lookAt(view[2])
		task.wait(1.5)
		local frames, started, slowest = 0, os.clock(), 0
		while os.clock() - started < 4 do
			slowest = math.max(slowest, RunService.RenderStepped:Wait())
			frames += 1
		end
		local stats = game:GetService("Stats")
		print(
			string.format(
				"[TESTE] desempenho em %s: %.0f FPS, pior quadro %.0f ms; desenho: processador %.1f ms, placa de vídeo %.1f ms, %d chamadas",
				name,
				frames / 4,
				slowest * 1000,
				stats.RenderCPUFrameTime,
				stats.RenderGPUFrameTime,
				stats.SceneDrawcallCount
			)
		)
	end

	Harness.lookAt(nil)
	controls:Enable()
end
