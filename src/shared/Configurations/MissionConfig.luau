--!strict
--[[
	Missões e objetivos. Uma missão tem objetivos principais (Primary) e recebe alguns secundários,
	sorteados pela semente entre os de SecondaryPool que ela já não tenha.

	Os objetivos podem ser feitos em qualquer ordem, mas os consoles só funcionam com energia. A
	extração é liberada quando todos os principais estão completos.
]]
export type Objective = {
	read Title: string,
	read Goal: number,
}

export type Mission = {
	read Title: string,
	read Briefing: string,
	read Primary: { string },
	-- Criaturas que esta missão acrescenta às do tamanho do mapa (ExperimentConfig.PerMission).
	read Experiments: { [string]: number }?,
}

local Objectives: { [string]: Objective } = {
	RestorePower = { Title = "Restaurar a energia", Goal = 1 },
	CollectSamples = { Title = "Entregar amostras na extração", Goal = 3 },
	ReactivateContainment = { Title = "Reativar a contenção", Goal = 1 },
	AccessConsole = { Title = "Acessar o console da segurança", Goal = 1 },
	FindDocuments = { Title = "Encontrar documentos", Goal = 3 },
	FindSecretRoom = { Title = "Descobrir a sala oculta", Goal = 1 },
}

local Missions: { [string]: Mission } = {
	BiologicalRecovery = {
		Title = "Recuperação biológica",
		Briefing = "Três amostras ficaram para trás quando o complexo foi abandonado. Encontre-as e leve-as até a extração.",
		Primary = { "RestorePower", "CollectSamples" },
	},
	ContainmentFailure = {
		Title = "Falha de contenção",
		Briefing = "As câmaras do nível 3 perderam energia e o EX-027 está solto nos dutos. Religue o gerador e reative a contenção para recolhê-lo.",
		Primary = { "RestorePower", "ReactivateContainment" },
		-- O EX-027 já está solto; reativar a contenção o recolhe.
		Experiments = { Crawler = 1 },
	},
	Investigation = {
		Title = "Investigação",
		Briefing = "Ninguém sabe ao certo o que aconteceu aqui. Reúna documentos e abra os registros da sala de segurança.",
		Primary = { "RestorePower", "AccessConsole", "FindDocuments" },
	},
}

local Order: { string } = { "BiologicalRecovery", "ContainmentFailure", "Investigation" }
local SecondaryPool: { string } = { "FindSecretRoom", "FindDocuments", "AccessConsole" }

export type SizeOption = { read Id: string, read Title: string }
local SizeOptions: { SizeOption } = {
	{ Id = "Small", Title = "Pequena" },
	{ Id = "Medium", Title = "Média" },
	{ Id = "Large", Title = "Grande" },
}

return table.freeze({
	-- O que cada agente leva ao começar a missão.
	StartingItems = table.freeze({ "Flashlight" }),
	-- A mais, para quem parte sem equipe e não tem quem o socorra.
	SoloItems = table.freeze({ "RevivalKit" }),

	Objectives = Objectives,
	Missions = Missions,
	-- Ordem em que aparecem no painel.
	Order = Order,
	SizeOptions = SizeOptions,
	SecondaryPool = SecondaryPool,
	SecondaryCount = 2,

	-- Segurar a tecla, em segundos, em cada equipamento.
	HoldSeconds = table.freeze({
		Generator = 4,
		Containment = 5,
		Console = 1,
		ExtractionPanel = 2,
		SampleContainer = 0.5,
		Document = 0,
	}),

	-- Alarme entre chamar a retirada e ela chegar.
	ExtractionSeconds = 60,
	-- Depois de chegar, quanto tempo espera os atrasados.
	BoardingSeconds = 20,
	ResultsSeconds = 15,
	-- Alcance de quem usa o console da segurança, em studs.
	ConsoleReach = 12,
})
