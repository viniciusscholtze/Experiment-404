--!strict
-- Identidade visual: leitura de instrumento de laboratório, sobre o escuro.
return table.freeze({
	Ink = Color3.fromRGB(9, 13, 14),
	Surface = Color3.fromRGB(28, 37, 39),
	Light = Color3.fromRGB(222, 232, 230),
	LightMuted = Color3.fromRGB(164, 180, 178),

	Health = Color3.fromRGB(222, 232, 230),
	Energy = Color3.fromRGB(96, 190, 196),
	Contamination = Color3.fromRGB(190, 204, 64),
	Danger = Color3.fromRGB(222, 74, 58),

	Label = Font.fromEnum(Enum.Font.BuilderSansBold),
	Body = Font.fromEnum(Enum.Font.BuilderSans),
	Number = Font.fromEnum(Enum.Font.RobotoMono),
})
