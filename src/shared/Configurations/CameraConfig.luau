--!strict
-- Acabamento da câmera. Response: quanto maior, mais rápida a transição.
return table.freeze({
	FieldOfView = 70,
	SprintFieldOfView = 77,
	FieldOfViewResponse = 7,

	HeadBob = table.freeze({
		CyclesPerStud = 0.085,
		Horizontal = 0.05,
		Vertical = 0.07,
		Response = 12,
	}),
})
