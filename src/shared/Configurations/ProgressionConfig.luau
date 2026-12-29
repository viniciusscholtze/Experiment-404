--!strict
-- Nível do agente (seção 11.2). Os níveis entre dois marcos são calculados a partir deles; o último
-- marco é o nível máximo.
return table.freeze({
	-- XP total para alcançar cada nível.
	LevelMilestones = table.freeze({
		{ Level = 1, XP = 0 },
		{ Level = 2, XP = 100 },
		{ Level = 3, XP = 250 },
		{ Level = 4, XP = 450 },
		{ Level = 5, XP = 700 },
		{ Level = 10, XP = 2500 },
		{ Level = 20, XP = 8000 },
	}),

	-- XP de cada linha do resultado (chaves de EconomyConfig.Rewards e as duas que só dão XP e dados).
	Rewards = table.freeze({
		PrimaryObjective = 60,
		SecondaryObjective = 25,
		Sample = 15,
		Document = 10,
		TeamExtraction = 40,
		Revive = 20,
		Help = 5,
		Discovery = 30,
	}) :: { [string]: number },
})
