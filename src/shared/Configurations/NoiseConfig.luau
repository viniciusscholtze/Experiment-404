--!strict
-- Ruídos que as criaturas ouvem: até que distância cada um chega, em studs.
return table.freeze({
	Radius = table.freeze({
		Walk = 14,
		Sprint = 45,
		Door = 30,
		ItemDrop = 14,
		Generator = 60,
		PistolShot = 60,
		RifleShot = 110,
		-- Dispositivo de distração.
		Distraction = 60,
		-- Sirene do alarme falso.
		FalseAlarm = 90,
		-- O alarme da retirada chega a todo o mapa.
		Alarm = 2000,
	}),
	-- Por quanto tempo um ruído continua valendo.
	LifetimeSeconds = 1.2,
	-- De quanto em quanto tempo os passos de cada jogador fazem barulho.
	FootstepSeconds = 0.5,
	AlarmRepeatSeconds = 2,
})
