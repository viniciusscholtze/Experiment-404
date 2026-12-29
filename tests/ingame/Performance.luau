-- Mede os quadros por segundo no mesmo corredor, vazio e com duas criaturas e dois agentes. Só vale com a
-- janela do Studio na frente (-Focus), e só para comparar medidas feitas no mesmo PC.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

local Harness = require(script.Parent.Parent.Harness)
local Network = require(script.Parent.Parent.Parent.ClientController.Core.Network)

local ROUNDS = 3
local SECONDS = 5

local function command(name: string, first: any?, second: number?): any
	local _, result = Network.request("TestCommand", name, first, second)
	return result
end

local function measure(title: string)
	task.wait(1.5)
	local frames, started, slowest = 0, os.clock(), 0
	while os.clock() - started < SECONDS do
		slowest = math.max(slowest, RunService.RenderStepped:Wait())
		frames += 1
	end
	print(
		string.format(
			"[TESTE] IA: %s: %.1f FPS, pior quadro %.0f ms; processador %.1f ms, placa de vídeo %.1f ms, %d triângulos",
			title,
			frames / (os.clock() - started),
			slowest * 1000,
			Stats.RenderCPUFrameTime,
			Stats.RenderGPUFrameTime,
			Stats.SceneTriangleCount
		)
	)
end

return function()
	repeat
		task.wait(1)
	until Players.LocalPlayer.Character and command("Teleport", 48, 52)
	command("SetPower", 1)
	command("Teleport", 48, 46)
	Harness.lookAt(Vector3.new(48, 3.8, 32))
	task.wait(4)
	for round = 1, ROUNDS do
		measure(`corredor vazio {round}`)
		command("ShowPair")
		measure(`duas criaturas e dois agentes {round}`)
		command("ShowCrawlerPose", "Chasing", 1)
		measure(`com um Rastejante a mais {round}`)
		command("ClearCrawlerPoses")
		command("ClearPair")
	end
	Harness.lookAt(nil)
end
