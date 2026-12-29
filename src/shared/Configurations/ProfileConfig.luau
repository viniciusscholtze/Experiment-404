--!strict
--[[
	Como o progresso é salvo. No jogo publicado, em um DataStore. No Studio, só na memória: fechar a janela
	apaga tudo, e nenhum teste mexe no progresso de verdade.
]]
return table.freeze({
	StoreName = "Profiles",
	-- Aumente junto com uma conversão em ProfileRules sempre que o formato mudar.
	-- 2: loja, opções e documentos lidos. O que falta em um progresso da 1 começa do inicial.
	Version = 2,

	AutosaveSeconds = 120,
	-- Um servidor que não salva há tanto tempo caiu: outro pode assumir o progresso.
	LockSeconds = 300,

	-- Ao entrar, o servidor anterior pode ainda estar salvando.
	LoadAttempts = 7,
	SaveAttempts = 4,
	RetrySeconds = 2,

	-- Missões já pagas que o progresso lembra, para nunca pagar a mesma duas vezes.
	RememberedClaims = 20,
})
