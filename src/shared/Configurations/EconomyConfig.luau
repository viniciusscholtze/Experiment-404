--!strict
--[[
	Créditos A.R.C. e dados experimentais: saldo inicial (seção 17), recompensas de referência
	(seção 11.3) e como a participação de cada um pesa nelas.
]]
return table.freeze({
	InitialCredits = 500,

	-- Créditos por linha do resultado.
	Rewards = table.freeze({
		PrimaryObjective = 250,
		SecondaryObjective = 100,
		Sample = 75,
		Document = 25,
		TeamExtraction = 150,
		Revive = 30,
	}) :: { [string]: number },

	-- Dados experimentais por linha do resultado.
	ResearchData = table.freeze({
		SecondaryObjective = 1,
		Sample = 1,
		Document = 1,
		Discovery = 4,
	}) :: { [string]: number },

	-- Quanto das recompensas da equipe cabe a quem terminou assim.
	OutcomeShare = table.freeze({ Extracted = 1, LeftBehind = 0.5, Eliminated = 0.5 }) :: { [string]: number },
	-- Quem esteve presente nesta parte da missão, ou mais, recebe a parte inteira.
	FullPresence = 0.5,
	-- Mapas maiores pagam mais pelo que é da equipe.
	SizeFactor = table.freeze({ Small = 0.8, Medium = 1, Large = 1.25 }) :: { [string]: number },
	-- Ajudas pagas por missão: curar não pode virar um jeito de juntar XP.
	MaxHelps = 6,

	-- Até onde, em studs, ver uma criatura conta como descobri-la.
	DiscoveryRange = 70,
})
