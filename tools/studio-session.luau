-- Roda dentro do Studio, por tools/studio-test.ps1: joga a variante aberta e espera o fim.
local StudioTestService = game:GetService("StudioTestService")

local ATTEMPTS = 8
local players = game:GetService("ServerScriptService"):GetAttribute("TestPlayers") or 1

-- Enquanto o Studio ainda abre o arquivo, ExecutePlayModeAsync volta na hora, sem jogar e sem
-- resultado. Uma sessão que jogou sempre devolve o resumo enviado pelos testes.
local ok, result
for attempt = 1, ATTEMPTS do
	task.wait(10)
	ok, result = pcall(function()
		if players > 1 then
			return StudioTestService:ExecuteMultiplayerTestAsync(players, "Experiment404")
		end
		return StudioTestService:ExecutePlayModeAsync("Experiment404")
	end)
	if result ~= nil then
		break
	end
	print(`[SESSAO] tentativa {attempt}: o Studio ainda não estava pronto`)
end
print(`[RESULTADO] {ok}\n{result}`)
