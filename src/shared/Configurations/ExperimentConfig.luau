--!strict
--[[
	Experimentos: as criaturas das instalações. Velocidades em studs por segundo, distâncias em studs,
	ângulos em graus. A ficha (Name, History, Weakness, Identification, Survival) vai para o arquivo
	de experimentos da base (Etapa 12).
]]
export type Glare = {
	-- Segundos de luz seguidos até fugir, quanto cada fuga acrescenta, e o máximo.
	read Seconds: number,
	read ExtraSeconds: number,
	read MaxSeconds: number,
	-- Sem fugir por este tempo, volta ao começo.
	read ResetSeconds: number,
	read FleeSeconds: number,
	-- Multiplica a velocidade dela enquanto iluminada.
	read SlowFactor: number,
	-- Bateria que cada lanterna gasta para fazê-la fugir.
	read BatteryCost: number,
	read Range: number,
	-- Ângulo inteiro do facho, em graus.
	read Angle: number,
}

export type Profile = {
	read Code: string,
	read Name: string,
	read History: string,
	read Identification: string,
	read Survival: string,
	read Weakness: string,
	read Model: string,

	-- Dano que aguenta antes de cair. Ele não morre: levanta inteiro depois de DownSeconds.
	read Health: number,
	read DownSeconds: number,
	-- Multiplica o tempo de atordoamento: 1 em criaturas leves, menos nas pesadas.
	read StunFactor: number,
	-- Tamanho do ponto fraco (o olho), para os disparos. O corpo vem da postura: ObserverPose.
	read WeakRadius: number,

	read PatrolSpeed: number,
	-- Indo conferir um ruído, um vulto ou onde perdeu alguém.
	read InvestigateSpeed: number,
	-- Mais rápido que quem anda (16) e mais lento que quem corre (24): andar não basta para fugir.
	read ChaseSpeed: number,
	-- Avanço curto no ataque.
	read LungeSpeed: number,

	read VisionRange: number,
	-- Alcance da visão em salas sem energia.
	read DarkVisionRange: number,
	read FieldOfView: number,
	-- Perseguindo ou procurando, vira a cabeça e enxerga quase tudo em volta.
	read AlertFieldOfView: number,
	-- Abaixo disto percebe qualquer um, parado ou não.
	read CloseSense: number,

	-- Desconfiança por segundo ao ver alguém se mexendo, a 10 studs; cai com a distância.
	read SuspicionGain: number,
	read SuspicionDecay: number,
	-- Desconfiança em que para e observa, e em que persegue.
	read SuspiciousAt: number,
	-- Desconfiado, aproxima-se devagar até esta distância e encara.
	read InspectDistance: number,
	read ChaseAt: number,
	-- Quem fica parado durante a perseguição é esquecido depois deste tempo.
	read FreezeForgetSeconds: number,
	-- Quem some atrás de uma parede ainda é seguido por este tempo: ele percebe para onde a pessoa foi.
	read TrackSeconds: number,
	-- Sem ver o alvo por este tempo, desiste, mesmo sem ter chegado aonde o viu.
	read LoseSeconds: number,

	read AttackRange: number,
	read AttackWindup: number,
	read AttackDamage: number,
	read AttackCooldown: number,
	-- Depois do golpe, fica lento por este tempo: é a chance de escapar.
	read RecoverSeconds: number,

	read SearchSeconds: number,
	-- Ao chegar a um ponto de patrulha, fica parado vigiando por um tempo entre estes dois.
	read WatchSeconds: { number },
	-- Depois do início da missão, antes de acordar sozinho.
	read SleepSeconds: number,

	-- Daqui em diante, o que só algumas têm.
	-- Multiplica o alcance de todo ruído, para ela.
	read HearingFactor: number?,
	-- Continua atrás de quem ouve, mesmo sem ver.
	read HuntsBySound: boolean?,
	-- Multiplica a velocidade em salas iluminadas; e a preferência por patrulhar as escuras.
	read LitSpeedFactor: number?,
	read DarkPreference: number?,
	-- Viaja pelos dutos, a esta velocidade.
	read DuctSpeed: number?,
	-- Não suporta a luz de uma lanterna.
	read Glare: Glare?,
}

local Experiments: { [string]: Profile } = {
	Observer = {
		Code = "EX-001",
		Name = "O Observador",
		History = "Encontrado de pé no setor sem nome quando a construção começou. Não come, não dorme e nunca foi visto se movendo enquanto alguém olhava para ele.",
		Identification = "Silhueta alta e magra. Um olho que brilha como um holofote: branco quando procura, amarelo quando desconfia, vermelho quando decide.",
		Survival = "Ele só enxerga o que se mexe. Ao perceber o olho amarelo sobre você, pare. De perto, nada adianta: mantenha distância.",
		Weakness = "O olho: um disparo nele vale por dois. Não alcança quem corre, perde o interesse em quem fica imóvel e fica lento logo depois de atacar.",
		Model = "Observer",

		Health = 320,
		DownSeconds = 60,
		StunFactor = 1,
		WeakRadius = 0.55,

		PatrolSpeed = 9,
		InvestigateSpeed = 14,
		ChaseSpeed = 19,
		LungeSpeed = 23,

		-- O maior corredor da planta fixa tem 96 studs: de uma ponta, ele vê a outra.
		VisionRange = 120,
		DarkVisionRange = 80,
		FieldOfView = 190,
		AlertFieldOfView = 280,
		CloseSense = 7,

		-- Nota depressa e avisa com o olho amarelo; daí à perseguição sobra perto de 1 s para parar.
		SuspicionGain = 105,
		SuspicionDecay = 22,
		SuspiciousAt = 15,
		InspectDistance = 10,
		ChaseAt = 100,
		FreezeForgetSeconds = 2.5,
		TrackSeconds = 1.2,
		LoseSeconds = 8,

		AttackRange = 5,
		AttackWindup = 0.4,
		AttackDamage = 35,
		AttackCooldown = 1.6,
		RecoverSeconds = 1.1,

		SearchSeconds = 8,
		WatchSeconds = { 2, 5 },
		SleepSeconds = 20,
	},
}

Experiments.Crawler = {
	Code = "EX-027",
	Name = "O Rastejante",
	History = "Seis pessoas entraram nos dutos para uma manutenção de rotina. O que saiu, três dias depois, tinha seis membros e respondia aos nomes de todas.",
	Identification = "Baixo, pálido, com seis membros longos e sem olhos. As fendas do corpo brilham: verde quando vaga, amarelo quando ouve algo, vermelho quando caça.",
	Survival = "Ele caça pelo som: não corra perto dele. Uma grade que treme e solta pó avisa de onde vai sair. Prefira as salas iluminadas, onde ele é mais lento.",
	Weakness = "A luz: mantenha a lanterna sobre ele e ele recua, mas isso gasta a bateria. A pistola o atordoa por mais tempo, e a boca é o ponto fraco.",
	Model = "Crawler",

	Health = 170,
	DownSeconds = 45,
	StunFactor = 1.4,
	WeakRadius = 0.5,

	PatrolSpeed = 11,
	InvestigateSpeed = 17,
	-- Quase alcança quem corre, mas só no escuro (ver LitSpeedFactor).
	ChaseSpeed = 22,
	LungeSpeed = 23.5,

	-- Não tem olhos: percebe de perto, em qualquer direção, com ou sem luz.
	VisionRange = 26,
	DarkVisionRange = 26,
	FieldOfView = 360,
	AlertFieldOfView = 360,
	CloseSense = 5,

	SuspicionGain = 150,
	SuspicionDecay = 30,
	SuspiciousAt = 15,
	InspectDistance = 7,
	ChaseAt = 100,
	FreezeForgetSeconds = 2,
	TrackSeconds = 0.6,
	LoseSeconds = 6,

	AttackRange = 4.5,
	AttackWindup = 0.4,
	AttackDamage = 22,
	AttackCooldown = 1.4,
	RecoverSeconds = 0.9,

	SearchSeconds = 5,
	WatchSeconds = { 1, 3 },
	SleepSeconds = 30,

	HearingFactor = 1.4,
	HuntsBySound = true,
	LitSpeedFactor = 0.78,
	DarkPreference = 5,
	DuctSpeed = 28,
	Glare = {
		Seconds = 0.9,
		ExtraSeconds = 0.5,
		MaxSeconds = 2.4,
		ResetSeconds = 60,
		FleeSeconds = 12,
		SlowFactor = 0.45,
		BatteryCost = 14,
		Range = 38,
		Angle = 50,
	},
}

-- Quantos de cada experimento surgem, por tamanho de mapa. O EX-027 surge pela missão (MissionConfig) ou
-- pela contenção violada (EventConfig).
local PerMission: { [string]: { [string]: number } } = {
	Small = { Observer = 1 },
	Medium = { Observer = 1 },
	Large = { Observer = 2 },
	Fixed = { Observer = 1 },
}

return table.freeze({
	Experiments = Experiments,
	PerMission = PerMission,
	-- Intervalo entre decisões de cada criatura.
	TickSeconds = 0.2,
	-- Cada atordoamento seguido dura esta fração do anterior; depois de um tempo sem nenhum, volta ao
	-- normal.
	StunFalloff = 0.6,
	StunFalloffResetSeconds = 25,
	-- Um caminho é refeito quando o destino se afasta mais que isto, ou depois deste tempo.
	RepathDistance = 6,
	RepathSeconds = 1.5,
	-- Porta fechada a menos disto, no caminho, é forçada pela criatura, e cede depois deste tempo: fechar
	-- uma porta atrás de si vale alguns segundos.
	DoorReach = 5,
	DoorForceSeconds = 2.2,
})
