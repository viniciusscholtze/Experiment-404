-- Etapa 05: mapas sorteados, construídos e percorridos no jogo de verdade.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GenerationConfig = require(ReplicatedStorage.Configurations.GenerationConfig)
local MissionConfig = require(ReplicatedStorage.Configurations.MissionConfig)
local Harness = require(script.Parent.Parent.Harness)
local clientController = script.Parent.Parent.Parent.ClientController
local Network = require(clientController.Core.Network)

local test, equal, waitUntil = Harness.test, Harness.equal, Harness.waitUntil
local player = Players.LocalPlayer
local state = ReplicatedStorage.SessionState

-- A mesma de tests/generation.luau: o jogo e os testes fora dele precisam gerar mapas iguais.
local SEED_404_HASH = 1483773950
local OTHER_SEEDS = { 1, 2, 3, 77, 5150, 31337, 777777, 999999 }

local function command(name: string, first: number?, second: number?): any
	local ok, result = Network.request("TestCommand", name, first, second)
	assert(ok, `{name}: {result}`)
	return result
end

local function getRoot(): BasePart
	local character = player.Character or player.CharacterAdded:Wait()
	return character:WaitForChild("HumanoidRootPart")
end

return function()
	local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
	getRoot()
	assert(waitUntil(function()
		return player:GetAttribute("Energy") ~= nil
	end, 30), "o personagem não ficou pronto")
	controls:Disable()

	test("a missão usa a semente pedida e a informa", function()
		equal(state:GetAttribute("MapSeed"), 404)
		equal(state:GetAttribute("MapSize"), "Medium")
	end)

	test("só existe o mapa da partida, sem restos da amostra do editor nem da base", function()
		local report = command("GetMapReport")
		equal(report.Modules, 25)
		equal(report.HasLobby, false)
	end)

	test("o jogador surge na entrada do mapa sorteado", function()
		local position = getRoot().Position
		assert(math.abs(position.X) < 11 and math.abs(position.Z) < 11 and position.Y > 1, tostring(position))
	end)

	test("itens, amostras e criaturas previstas estão no mapa", function()
		local minimum, maximum = MissionConfig.Objectives.CollectSamples.Goal, MissionConfig.Objectives.CollectSamples.Goal
		for _, budget in GenerationConfig.Items do
			minimum += budget.Min
			maximum += budget.Max
		end
		local count = command("CountItems")
		assert(count >= minimum and count <= maximum, `{count} itens`)
		equal(command("CountFloatingItems"), 0)
		equal(command("CountLairs"), GenerationConfig.Sizes.Medium.Experiments)
	end)

	test("o jogo gera o mesmo mapa que os testes fora dele", function()
		local report = command("Rebuild", 404)
		equal(report.Hash, SEED_404_HASH)
		equal(report.Unreachable, 0)
	end)

	for _, seed in OTHER_SEEDS do
		test(`semente {seed}: há caminho até todos os módulos, com as portas fechadas e abertas`, function()
			local report = command("Rebuild", seed)
			equal(report.Unreachable, 0)
			assert(report.Modules >= 15, `{report.Modules} módulos`)
			command("OpenAllDoors")
			equal(command("GetUnreachable").Names, "")
			equal(command("CountFloatingItems"), 0)
		end)
	end

	test("andar da entrada até a extração de um mapa sorteado", function()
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
	end)

	controls:Enable()
end
