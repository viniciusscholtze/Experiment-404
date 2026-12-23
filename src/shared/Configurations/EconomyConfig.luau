--!strict
-- Créditos A.R.C.: saldo inicial (seção 17) e recompensas de referência (seção 11.3).
return table.freeze({
	InitialCredits = 500,
	Rewards = table.freeze({
		PrimaryObjective = 250,
		SecondaryObjective = 100,
		Sample = 75,
		Document = 25,
		TeamExtraction = 150,
		Revive = 30,
	}),
})
