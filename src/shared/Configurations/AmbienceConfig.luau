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
			-- Escuro de verdade, mas não preto: dá para adivinhar as paredes de uma sala apagada.
			Ambient = Color3.fromRGB(15, 18, 19),
			OutdoorAmbient = Color3.fromRGB(0, 0, 0),
			EnvironmentDiffuseScale = 0,
			EnvironmentSpecularScale = 0.12,
			ExposureCompensation = 0.1,
		},
		Atmosphere = { Density = 0.42, Haze = 2.1, Color = Color3.fromRGB(34, 42, 41) },
	},

	-- Quanto cada luminária da missão brilha, em relação ao que foi montado: antes de o gerador ser ligado,
	-- as que têm alimentação própria ficam na reserva. Range encurta o alcance: sobram trechos de sombra
	-- entre uma e outra.
	Lamps = { Powered = 0.4, Reserve = 0.18, Range = 0.78 },
	-- Tom da imagem na missão.
	Grade = { Contrast = 0.12, Saturation = -0.18, Brightness = -0.01, TintColor = Color3.fromRGB(236, 246, 242) },
})
