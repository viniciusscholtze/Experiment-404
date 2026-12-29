--!strict
-- Acabamento da câmera. Response: quanto maior, mais rápida a transição.
return table.freeze({
	-- Graus a mais na corrida. O campo de visão em si é uma opção do jogador (SettingsConfig).
	SprintExtraView = 7,
	FieldOfViewResponse = 7,

	HeadBob = table.freeze({
		CyclesPerStud = 0.085,
		Horizontal = 0.05,
		Vertical = 0.07,
		Response = 12,
	}),
})
