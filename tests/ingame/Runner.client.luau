-- Roda as etapas presentes na variante, em ordem alfabética, e encerra a sessão.
if not game:IsLoaded() then
	game.Loaded:Wait()
end
local clientController = script.Parent.Parent:WaitForChild("ClientController")
local Harness = require(script.Parent:WaitForChild("Harness"))
local Network = require(clientController:WaitForChild("Core"):WaitForChild("Network"))
local Session = require(clientController.Core:WaitForChild("Session"))

-- Antes do limite de tools/studio-test.ps1: o relatório só é gravado se a sessão terminar sozinha.

local DEADLINE_SECONDS = tonumber(game:GetService("ReplicatedStorage"):GetAttribute("TestDeadline")) or 520
task.delay(DEADLINE_SECONDS, function()
	print(`[TESTE] FALHA tempo esgotado; {Harness.summary()}`)
	-- Sem servidor pronto não há remote: o Studio é encerrado pelo script de tools/studio-test.ps1.
	pcall(Network.fire, "TestFinish", "tempo esgotado")
end)

Session.waitForServer()
task.wait(3)
-- A tela inicial cobre a base e prende os controles.
local TitleController = require(clientController.Controllers.TitleController)
script:SetAttribute("SawTitle", TitleController.isOpen())
TitleController.close()
print("[TESTE] início")
local stages = script.Parent:WaitForChild("Stages"):GetChildren()
table.sort(stages, function(a, b)
	return a.Name < b.Name
end)
for _, stage in stages do
	-- Uma etapa que nem carrega encerra a sessão na hora, em vez de esperar o limite.
	local ok, err = pcall(function()
		require(stage)()
	end)
	if not ok then
		print(`[TESTE] FALHA {stage.Name} parou: {err}; {Harness.summary()}`)
		Network.fire("TestFinish", "etapa interrompida")
		return
	end
end
print(`[TESTE] {Harness.summary()}`)
Network.fire("TestFinish", Harness.summary())
