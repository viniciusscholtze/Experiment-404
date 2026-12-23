-- Etapa 01: inicialização, papel do servidor e rede validada.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Configurations.GameConfig)
local RemoteDefinitions = require(ReplicatedStorage.Shared.RemoteDefinitions)
local Harness = require(script.Parent.Parent.Harness)
local clientController = script.Parent.Parent.Parent.ClientController
local Network = require(clientController.Core.Network)

local test, equal, waitUntil = Harness.test, Harness.equal, Harness.waitUntil
local player = Players.LocalPlayer
local state = ReplicatedStorage.SessionState
local remotes = ReplicatedStorage.Remotes

-- Tempo para o limite de frequência dos remotes de teste se recuperar por completo.
local function recover()
	task.wait(1.2)
end

return function()
	test("o servidor publica papel, versão e que está pronto", function()
		equal(state:GetAttribute("ServerRole"), ReplicatedStorage:GetAttribute("TestExpectedRole"))
		equal(state:GetAttribute("Version"), GameConfig.Version)
		equal(state:GetAttribute("ServerReady"), true)
	end)

	test("o servidor registrou que este cliente está pronto", function()
		assert(waitUntil(function()
			return player:GetAttribute("ClientReady") == true
		end, 5))
	end)

	test("os remotes são exatamente os declarados", function()
		local count = 0
		for name, definition in RemoteDefinitions do
			count += 1
			local expected = if definition.Kind == "Request" then "RemoteFunction" else "RemoteEvent"
			equal(remotes[name].ClassName, expected)
		end
		equal(#remotes:GetChildren(), count)
	end)

	test("o personagem nasce de pé sobre a base", function()
		local character = player.Character or player.CharacterAdded:Wait()
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		assert(waitUntil(function()
			return humanoid.FloorMaterial ~= Enum.Material.Air
		end, 5), "sem chão")
		equal(humanoid.Health, humanoid.MaxHealth)
	end)

	test("uma pergunta válida recebe a resposta do serviço", function()
		local ok, userId, text, number = Network.request("TestEcho", "olá", 3)
		equal(ok, true)
		equal(userId, player.UserId)
		equal(text, "olá")
		equal(number, 3)
	end)

	-- Chama o remote direto, como faria um cliente adulterado.
	local attacks = {
		["tipos trocados"] = table.pack(3, "olá"),
		["texto longo demais"] = table.pack("12345678901", 3),
		["NaN"] = table.pack("olá", 0 / 0),
		["infinito"] = table.pack("olá", math.huge),
		["número quebrado"] = table.pack("olá", 1.5),
		["fora da faixa"] = table.pack("olá", -1),
		["argumento faltando"] = table.pack("olá"),
		["argumento a mais"] = table.pack("olá", 3, true),
		["tabela no lugar do texto"] = table.pack({ "olá" }, 3),
	}
	for name, arguments in attacks do
		test(`o servidor recusa: {name}`, function()
			task.wait(0.3)
			local ok, reason = remotes.TestEcho:InvokeServer(table.unpack(arguments, 1, arguments.n))
			equal(ok, false)
			equal(reason, "InvalidArguments")
		end)
	end

	test("50 pedidos de uma vez: passam só os do limite", function()
		recover()
		local accepted, limited, finished = 0, 0, 0
		for _ = 1, 50 do
			task.spawn(function()
				local ok, reason = remotes.TestEcho:InvokeServer("olá", 1)
				if ok then
					accepted += 1
				elseif reason == "RateLimited" then
					limited += 1
				end
				finished += 1
			end)
		end
		assert(waitUntil(function()
			return finished == 50
		end, 10), `só {finished} respostas`)
		-- Os pedidos podem chegar espalhados por alguns quadros, e o limite se recupera um pouco.
		assert(accepted >= 5 and accepted <= 7, `{accepted} aceitos`)
		equal(accepted + limited, 50)
	end)

	test("depois da rajada, o jogador volta a ser atendido", function()
		recover()
		equal((Network.request("TestEcho", "olá", 1)), true)
	end)

	test("erro em um serviço não vaza detalhes nem derruba o servidor", function()
		local ok, reason = Network.request("TestCrash")
		equal(ok, false)
		equal(reason, "ServerError")
		equal((Network.request("TestEcho", "olá", 1)), true)
	end)

	test("evento vai ao servidor e volta", function()
		local received
		local connection = Network.on("TestPong", function(text)
			received = text
		end)
		Network.fire("TestPing", "ida")
		local arrived = waitUntil(function()
			return received == "ida"
		end, 5)
		connection:Disconnect()
		assert(arrived, "sem resposta")
	end)

	test("evento inválido ou em excesso não chega ao serviço", function()
		recover()
		local before = ReplicatedStorage:GetAttribute("TestPings")
		for _ = 1, 3 do
			remotes.TestPing:FireServer({})
		end
		for _ = 1, 30 do
			remotes.TestPing:FireServer("ok")
		end
		task.wait(1)
		local handled = ReplicatedStorage:GetAttribute("TestPings") - before
		assert(handled >= 2 and handled <= 4, `{handled} atendidos`)
	end)
end
