-- Base dos testes com vários jogadores de verdade, cada um em seu cliente. O servidor dá as ordens,
-- para que todos ajam no mesmo instante, e confere o resultado.
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local StudioTestService = game:GetService("StudioTestService")

local CharacterService = require(ServerScriptService.Services.CharacterService)
local Network = require(ServerScriptService.Core.Network)

local EXPECTED = ServerScriptService:GetAttribute("TestPlayers")

local MultiHarness = {}

local passed, failed, report = 0, 0, {}
local ready, replies, nextId = {}, {}, 0

function MultiHarness.log(line)
	table.insert(report, `[TESTE] {line}`)
	-- Aparece na hora no log do Studio; o relatório só sai no fim.
	print(`[TESTE] {line}`)
end

function MultiHarness.test(name, body)
	local ok, err = pcall(body)
	if ok then
		passed += 1
		MultiHarness.log(`ok    {name}`)
	else
		failed += 1
		MultiHarness.log(`FALHA {name}: {err}`)
	end
end

function MultiHarness.waitUntil(condition, timeout)
	local deadline = os.clock() + timeout
	while not condition() do
		if os.clock() > deadline then
			return false
		end
		task.wait(0.05)
	end
	return true
end

-- Dá a mesma ordem a todos e retorna as respostas, na ordem de players.
function MultiHarness.ask(players, name, argument)
	nextId += 1
	local id = nextId
	replies[id] = {}
	for _, player in players do
		Network.send(player, "TestOrder", id, name, argument)
	end
	assert(MultiHarness.waitUntil(function()
		for _, player in players do
			if not replies[id][player] then
				return false
			end
		end
		return true
	end, 90), `{name}: alguém não respondeu`)
	local results = {}
	for index, player in players do
		local reply = replies[id][player]
		assert(reply.Ok, `{player.Name} em {name}: {reply.Result}`)
		results[index] = reply.Result
	end
	return results
end

function MultiHarness.place(player, x, z, lookX, lookZ)
	local position = Vector3.new(x, 3, z)
	assert(CharacterService.teleport(player, CFrame.lookAt(position, Vector3.new(lookX, 3, lookZ))), "sem personagem")
end

function MultiHarness.Init()
	Network.onEvent("TestReply", function(player, id, ok, result)
		if id == 0 then
			ready[player] = true
		elseif replies[id] then
			replies[id][player] = { Ok = ok, Result = result }
		end
	end)
end

-- Espera todos entrarem, roda os testes e encerra a sessão com o relatório.
function MultiHarness.run(body)
	local ok, err = pcall(function()
		assert(MultiHarness.waitUntil(function()
			local count = 0
			for player in ready do
				count += if CharacterService.getPosition(player) then 1 else 0
			end
			return count == EXPECTED
		end, 400), "nem todos os jogadores entraram")
		task.wait(3)
		local everyone = Players:GetPlayers()
		MultiHarness.log(`{#everyone} jogadores conectados`)
		body(everyone)
	end)
	if not ok then
		failed += 1
		MultiHarness.log(`FALHA {err}`)
	end
	MultiHarness.log(`fim: {passed} passaram, {failed} falharam`)
	StudioTestService:EndTest(table.concat(report, "\n"))
end

return MultiHarness
