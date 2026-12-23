--!strict
-- Iluminação geral de cada tipo de servidor. As chaves são propriedades de Lighting e Atmosphere.
return table.freeze({
	Lobby = {
		Lighting = {
			ClockTime = 14,
			Brightness = 2,
			-- A base é o lugar seguro: clara mesmo longe das luminárias.
			Ambient = Color3.fromRGB(118, 124, 126),
			OutdoorAmbient = Color3.fromRGB(128, 132, 134),
			EnvironmentDiffuseScale = 0.5,
			EnvironmentSpecularScale = 0.5,
			ExposureCompensation = 0,
		},
		Atmosphere = { Density = 0.25, Haze = 0.5, Color = Color3.fromRGB(190, 200, 204) },
	},
	Mission = {
		Lighting = {
			ClockTime = 0,
			Brightness = 0,
			-- Claro o bastante para achar o caminho em uma sala apagada.
			Ambient = Color3.fromRGB(30, 35, 35),
			OutdoorAmbient = Color3.fromRGB(0, 0, 0),
			EnvironmentDiffuseScale = 0,
			EnvironmentSpecularScale = 0.15,
			ExposureCompensation = 0.25,
		},
		Atmosphere = { Density = 0.36, Haze = 1.6, Color = Color3.fromRGB(52, 62, 60) },
	},
})
