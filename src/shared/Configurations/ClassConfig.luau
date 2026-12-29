--!strict
--[[
	As cinco classes (seção 10). Cada lista tem um valor por nível de especialização, do 1 ao 5.

	Stats: o que a classe muda o tempo todo. As chaves e o valor de quem não tem classe estão em Neutral.
	Quase todas multiplicam: 0.8 em um tempo é 20% mais rápido.
	Ability: o que a tecla de habilidade faz. Seconds é quanto dura, e Cooldown, a espera até a próxima.

	Nenhuma missão exige uma classe: tudo o que uma faz melhor, qualquer agente também faz.
]]
export type Values = { read number }

export type Passive = {
	-- %s é o número do nível, já formatado.
	read Text: string,
	read Stat: string,
	-- More: quanto a mais, em %. Less: quanto a menos, em %. Studs: uma distância.
	read Format: "More" | "Less" | "Studs",
}

export type Ability = {
	read Name: string,
	read Text: string,
	read Cooldown: Values,
	-- Quanto dura o efeito, ou por quanto tempo as marcas ficam na tela.
	read Seconds: Values,
	read Range: Values?,
	-- Vida devolvida, ou carga de bateria.
	read Amount: Values?,
}

export type Class = {
	read Name: string,
	read Role: string,
	read Color: Color3,
	read Stats: { [string]: Values },
	read Passives: { Passive },
	read Ability: Ability,
	-- O que só o último nível tem.
	read Mastery: string,
}

export type Level = {
	read Credits: number,
	read ResearchData: number,
	-- Nível de agente exigido.
	read AgentLevel: number,
}

local Neutral: { [string]: number } = {
	-- Dano e atordoamento das armas.
	WeaponPower = 1,
	ReloadTime = 1,
	DamageTaken = 1,
	ResearchGain = 1,
	-- Até onde reconhece uma criatura à vista, e um item por perto.
	IdentifyRange = 0,
	ResourceRange = 0,
	-- Tempo segurando a tecla em equipamentos e em socorros.
	MachineTime = 1,
	ReviveTime = 1,
	MachineNoise = 1,
	BatteryRecharge = 1,
	HealPower = 1,
	-- Vida de quem este agente socorre.
	ReviveHealth = 1,
	StepNoise = 1,
}

local Classes: { [string]: Class } = {
	Security = {
		Name = "Segurança",
		Role = "Proteção e combate",
		Color = Color3.fromRGB(214, 104, 84),
		Stats = {
			WeaponPower = { 1.1, 1.15, 1.2, 1.25, 1.3 },
			ReloadTime = { 0.9, 0.85, 0.8, 0.75, 0.7 },
			DamageTaken = { 0.9, 0.87, 0.84, 0.8, 0.75 },
		},
		Passives = {
			{ Text = "Armas %s mais fortes", Stat = "WeaponPower", Format = "More" },
			{ Text = "Recarrega %s mais rápido", Stat = "ReloadTime", Format = "Less" },
			{ Text = "Sofre %s menos dano", Stat = "DamageTaken", Format = "Less" },
		},
		Ability = {
			Name = "Bloqueio defensivo",
			Text = "Por alguns segundos, segura todos os golpes e atordoa quem bate. Você anda devagar.",
			Cooldown = { 70, 65, 60, 55, 50 },
			Seconds = { 3, 3.5, 4, 4.5, 5 },
			-- Protege também os colegas a esta distância; só no último nível.
			Range = { 0, 0, 0, 0, 10 },
		},
		Mastery = "O bloqueio protege também os colegas ao seu lado.",
	},
	Scientist = {
		Name = "Cientista",
		Role = "Investigação",
		Color = Color3.fromRGB(150, 132, 214),
		Stats = {
			ResearchGain = { 1.25, 1.35, 1.5, 1.75, 2 },
			IdentifyRange = { 40, 50, 60, 70, 80 },
		},
		Passives = {
			{ Text = "Reconhece criaturas à vista a até %s", Stat = "IdentifyRange", Format = "Studs" },
			{ Text = "Ganha %s mais dados experimentais", Stat = "ResearchGain", Format = "More" },
		},
		Ability = {
			Name = "Scanner biológico",
			Text = "Mostra, através das paredes, as criaturas e as amostras por perto.",
			Cooldown = { 60, 56, 52, 48, 42 },
			Seconds = { 5, 6, 7, 8, 10 },
			Range = { 80, 90, 100, 110, 130 },
		},
		Mastery = "A equipe inteira vê o que o scanner encontra.",
	},
	Engineer = {
		Name = "Engenheiro",
		Role = "Sistemas e reparos",
		Color = Color3.fromRGB(226, 172, 78),
		Stats = {
			MachineTime = { 0.8, 0.75, 0.7, 0.65, 0.6 },
			MachineNoise = { 0.8, 0.75, 0.7, 0.6, 0.5 },
			BatteryRecharge = { 1.25, 1.4, 1.55, 1.75, 2 },
		},
		Passives = {
			{ Text = "Aciona equipamentos %s mais rápido", Stat = "MachineTime", Format = "Less" },
			{ Text = "O gerador que ele religa faz %s menos barulho", Stat = "MachineNoise", Format = "Less" },
			{ Text = "Baterias recarregam %s mais rápido", Stat = "BatteryRecharge", Format = "More" },
		},
		Ability = {
			Name = "Reparo acelerado",
			Text = "Recarrega as baterias que você carrega e, por alguns segundos, aciona equipamentos em um terço do tempo.",
			Cooldown = { 80, 75, 70, 65, 60 },
			Seconds = { 10, 12, 14, 16, 18 },
			Amount = { 30, 35, 40, 50, 60 },
			-- Recarrega também as dos colegas a esta distância; só no último nível.
			Range = { 0, 0, 0, 0, 20 },
		},
		Mastery = "O reparo recarrega também as baterias dos colegas por perto.",
	},
	Medic = {
		Name = "Médico",
		Role = "Recuperação",
		Color = Color3.fromRGB(104, 196, 142),
		Stats = {
			HealPower = { 1.2, 1.25, 1.3, 1.4, 1.5 },
			ReviveTime = { 0.8, 0.75, 0.7, 0.65, 0.6 },
			ReviveHealth = { 1, 1, 1, 1, 1.6 },
		},
		Passives = {
			{ Text = "Kits médicos curam %s mais", Stat = "HealPower", Format = "More" },
			{ Text = "Socorre %s mais rápido", Stat = "ReviveTime", Format = "Less" },
		},
		Ability = {
			Name = "Recuperação emergencial",
			Text = "Cura você e os colegas por perto e trata parte da contaminação.",
			Cooldown = { 90, 85, 80, 75, 65 },
			-- A cura é na hora.
			Seconds = { 0, 0, 0, 0, 0 },
			Range = { 14, 15, 16, 17, 20 },
			Amount = { 25, 28, 32, 36, 42 },
		},
		Mastery = "Quem você socorre se levanta com 60% mais vida.",
	},
	Explorer = {
		Name = "Explorador",
		Role = "Reconhecimento",
		Color = Color3.fromRGB(98, 178, 214),
		Stats = {
			StepNoise = { 0.85, 0.8, 0.75, 0.7, 0.6 },
			ResourceRange = { 16, 20, 24, 28, 34 },
		},
		Passives = {
			{ Text = "Seus passos são ouvidos %s menos longe", Stat = "StepNoise", Format = "Less" },
			{ Text = "Percebe itens à vista a até %s", Stat = "ResourceRange", Format = "Studs" },
		},
		Ability = {
			Name = "Pulso de rastreamento",
			Text = "Mostra, através das paredes, os itens e os objetivos pendentes por perto.",
			Cooldown = { 50, 47, 44, 40, 35 },
			Seconds = { 6, 7, 8, 9, 10 },
			Range = { 60, 70, 80, 90, 110 },
		},
		Mastery = "O pulso encontra os objetivos pendentes a qualquer distância.",
	},
}

local Order: { string } = { "Security", "Scientist", "Engineer", "Medic", "Explorer" }

-- O que custa chegar a cada nível. O primeiro é o desbloqueio: os créditos iniciais pagam uma classe.
local Levels: { Level } = {
	{ Credits = 500, ResearchData = 0, AgentLevel = 1 },
	{ Credits = 400, ResearchData = 0, AgentLevel = 3 },
	{ Credits = 700, ResearchData = 5, AgentLevel = 5 },
	{ Credits = 1100, ResearchData = 10, AgentLevel = 8 },
	{ Credits = 1600, ResearchData = 20, AgentLevel = 12 },
}

return table.freeze({
	Classes = Classes,
	-- Ordem em que aparecem na tela.
	Order = Order,
	Neutral = Neutral,
	Levels = Levels,
	-- Bloqueio defensivo: velocidade de quem bloqueia.
	BlockSpeed = 0.55,
	-- Reparo acelerado: multiplica o tempo segurando a tecla.
	RepairTime = 0.35,
	-- Recuperação emergencial: quanto trata da contaminação.
	CareTreatment = 20,
	-- De quanto em quanto tempo o scanner atualiza onde estão as criaturas.
	ScanRefreshSeconds = 1,
})
