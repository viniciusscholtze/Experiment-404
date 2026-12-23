--!strict
-- XP total para alcançar cada nível (seção 11.2). Os níveis entre dois marcos serão
-- calculados a partir deles.
return table.freeze({
	LevelMilestones = table.freeze({
		{ Level = 1, XP = 0 },
		{ Level = 2, XP = 100 },
		{ Level = 3, XP = 250 },
		{ Level = 4, XP = 450 },
		{ Level = 5, XP = 700 },
		{ Level = 10, XP = 2500 },
		{ Level = 20, XP = 8000 },
	}),
})
