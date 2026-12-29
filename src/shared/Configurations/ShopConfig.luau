--!strict
--[[
	A loja da base. Tudo custa créditos, dados experimentais ou os dois; nada é vendido por Robux.

	Kind:
	  Equipment  desbloqueio permanente de um item, que o agente passa a poder levar em toda missão.
	  Supply     unidade de um consumível. Sai do estoque ao ser levada e volta se não for usada.
	  Upgrade    melhoria permanente, sempre valendo. Stat é uma chave de ClassConfig.Neutral que multiplica,
	             e Factor, por quanto.
	  Suit       aparência do uniforme (AgentConfig.Suits). Não muda nada no jogo.

	Em Equipment e Supply, a chave é também o id do item em ItemConfig.
]]
export type Kind = "Equipment" | "Supply" | "Upgrade" | "Suit"

export type Product = {
	read Kind: Kind,
	-- Uma chave de Texts.Shop.Categories.
	read Category: string,
	-- Os de item usam o nome de ItemConfig, e os de uniforme, o de AgentConfig.
	read Name: string?,
	read Text: string,
	read Credits: number,
	read ResearchData: number,
	-- Nível de agente exigido.
	read AgentLevel: number,
	read Stat: string?,
	read Factor: number?,
}

local Products: { [string]: Product } = {
	ContainmentPistol = {
		Kind = "Equipment",
		Category = "Weapons",
		Text = "Atordoa por alguns segundos. Quatro disparos por carga, cada atordoamento seguido dura menos.",
		Credits = 900,
		ResearchData = 0,
		AgentLevel = 3,
	},
	ExperimentalRifle = {
		Kind = "Equipment",
		Category = "Weapons",
		Text = "Causa dano, e o dobro no ponto fraco. Pesa, e o disparo chama tudo o que estiver por perto.",
		Credits = 2400,
		ResearchData = 12,
		AgentLevel = 7,
	},
	PistolCell = {
		Kind = "Supply",
		Category = "Weapons",
		Text = "Recarrega a pistola de contenção uma vez.",
		Credits = 50,
		ResearchData = 0,
		AgentLevel = 1,
	},
	RifleCell = {
		Kind = "Supply",
		Category = "Weapons",
		Text = "Recarrega o rifle experimental uma vez.",
		Credits = 90,
		ResearchData = 0,
		AgentLevel = 1,
	},

	Flashlight = {
		Kind = "Equipment",
		Category = "Defense",
		Text = "Equipamento padrão. O facho também afasta o Rastejante.",
		Credits = 0,
		ResearchData = 0,
		AgentLevel = 1,
	},
	PortableShield = {
		Kind = "Equipment",
		Category = "Defense",
		Text = "Na mão, segura três golpes de frente. Ocupa o lugar da lanterna.",
		Credits = 1200,
		ResearchData = 4,
		AgentLevel = 4,
	},

	MedicalKit = {
		Kind = "Supply",
		Category = "Medical",
		Text = "Recupera metade da vida.",
		Credits = 60,
		ResearchData = 0,
		AgentLevel = 1,
	},
	Decontaminant = {
		Kind = "Supply",
		Category = "Medical",
		Text = "Trata boa parte da contaminação.",
		Credits = 45,
		ResearchData = 0,
		AgentLevel = 1,
	},
	RevivalKit = {
		Kind = "Supply",
		Category = "Medical",
		Text = "Levanta um colega derrubado, ou você mesmo, se não houver ninguém de pé.",
		Credits = 140,
		ResearchData = 0,
		AgentLevel = 2,
	},

	MotionDetector = {
		Kind = "Equipment",
		Category = "Tools",
		Text = "Na mão, mostra quem se mexe por perto, mesmo atrás das paredes. Ocupa o lugar da lanterna.",
		Credits = 700,
		ResearchData = 2,
		AgentLevel = 2,
	},
	NoiseMaker = {
		Kind = "Supply",
		Category = "Tools",
		Text = "Lançado, faz barulho por dez segundos e atrai as criaturas para lá.",
		Credits = 70,
		ResearchData = 0,
		AgentLevel = 1,
	},

	SoftSoles = {
		Kind = "Upgrade",
		Category = "Upgrades",
		Name = "Solas de borracha",
		Text = "Seus passos são ouvidos 10% menos longe.",
		Credits = 500,
		ResearchData = 5,
		AgentLevel = 3,
		Stat = "StepNoise",
		Factor = 0.9,
	},
	SpareBattery = {
		Kind = "Upgrade",
		Category = "Upgrades",
		Name = "Bateria de reserva",
		Text = "Lanterna e detector recarregam 30% mais rápido.",
		Credits = 450,
		ResearchData = 4,
		AgentLevel = 2,
		Stat = "BatteryRecharge",
		Factor = 1.3,
	},
	InsulatedGloves = {
		Kind = "Upgrade",
		Category = "Upgrades",
		Name = "Luvas isolantes",
		Text = "Você aciona equipamentos 10% mais rápido.",
		Credits = 600,
		ResearchData = 6,
		AgentLevel = 4,
		Stat = "MachineTime",
		Factor = 0.9,
	},
	QuickLatch = {
		Kind = "Upgrade",
		Category = "Upgrades",
		Name = "Engate rápido",
		Text = "Você recarrega as armas 10% mais rápido.",
		Credits = 600,
		ResearchData = 6,
		AgentLevel = 4,
		Stat = "ReloadTime",
		Factor = 0.9,
	},
	TraumaDressing = {
		Kind = "Upgrade",
		Category = "Upgrades",
		Name = "Curativo de trauma",
		Text = "Os kits médicos que você usa curam 10% mais.",
		Credits = 700,
		ResearchData = 8,
		AgentLevel = 5,
		Stat = "HealPower",
		Factor = 1.1,
	},

	StandardSuit = {
		Kind = "Suit",
		Category = "Appearance",
		Text = "O uniforme de todo agente em campo.",
		Credits = 0,
		ResearchData = 0,
		AgentLevel = 1,
	},
	NightSuit = {
		Kind = "Suit",
		Category = "Appearance",
		Text = "Tecido quase preto, das equipes que entram sem luz.",
		Credits = 300,
		ResearchData = 0,
		AgentLevel = 1,
	},
	ResearchSuit = {
		Kind = "Suit",
		Category = "Appearance",
		Text = "Branco de laboratório. Mostra cada mancha.",
		Credits = 300,
		ResearchData = 0,
		AgentLevel = 1,
	},
	RangerSuit = {
		Kind = "Suit",
		Category = "Appearance",
		Text = "Verde de campo, de quando a A.R.C. trabalhava ao ar livre.",
		Credits = 400,
		ResearchData = 0,
		AgentLevel = 3,
	},
	HazardSuit = {
		Kind = "Suit",
		Category = "Appearance",
		Text = "Amarelo de contenção, usado por quem limpava as câmaras.",
		Credits = 600,
		ResearchData = 4,
		AgentLevel = 6,
	},
}

local Order: { string } = {
	"ContainmentPistol", "ExperimentalRifle", "PistolCell", "RifleCell",
	"Flashlight", "PortableShield",
	"MedicalKit", "Decontaminant", "RevivalKit",
	"MotionDetector", "NoiseMaker",
	"SpareBattery", "SoftSoles", "InsulatedGloves", "QuickLatch", "TraumaDressing",
	"StandardSuit", "NightSuit", "ResearchSuit", "RangerSuit", "HazardSuit",
}
local Categories: { string } = { "Weapons", "Defense", "Medical", "Tools", "Upgrades", "Appearance" }
local InitialLoadout: { string } = { "Flashlight" }

return table.freeze({
	Products = Products,
	-- Ordem em que aparecem na tela.
	Order = Order,
	Categories = Categories,

	-- O que um agente novo leva e veste. Os dois custam zero: já são de todos.
	InitialLoadout = InitialLoadout,
	InitialSuit = "StandardSuit",

	-- Unidades de cada consumível que cabem no estoque.
	MaxStock = 20,
})
