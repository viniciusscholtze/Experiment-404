--!strict
-- Sinalização: o jogador aponta e a equipe vê a marca. Distâncias em studs, ângulos em graus.
return table.freeze({
	Range = 160,
	Seconds = 7,
	-- Uma criatura à vista conta como apontada se a mira passar a esta distância do centro dela, para os lados
	-- e na altura. De longe, CreatureSpread acrescenta uma folga por stud.
	CreatureReach = 2.5,
	CreatureHeight = 5,
	CreatureSpread = 0.04,
	-- Um objeto a esta distância da linha da mira dá nome à marca.
	ObjectReach = 1.6,
	-- Começo do nome da origem das marcas; o resto é o UserId.
	Source = "Ping_",
})
