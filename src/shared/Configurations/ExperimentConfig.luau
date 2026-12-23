--!strict
--[[
	Experimentos: as criaturas das instalações. Velocidades em studs por segundo, distâncias em studs,
	ângulos em graus. A ficha (Name, History, Weakness, Identification, Survival) vai para o arquivo
	de experimentos da base (Etapa 12).
]]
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
	-- O corpo que os disparos acertam, e o tamanho do ponto fraco (o olho).
	read BodyHeight: number,
	read BodyRadius: number,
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
		BodyHeight = 7.4,
		BodyRadius = 1.2,
		WeakRadius = 0.7,

		PatrolSpeed = 9,
		InvestigateSpeed = 14,
		ChaseSpeed = 19,
		LungeSpeed = 23,

		-- O maior corredor da planta fixa tem 96 studs: de uma ponta, ele vê a outra.
		VisionRange = 120,
		DarkVisionRange = 80,
		FieldOfView = 140,
		AlertFieldOfView = 260,
		CloseSense = 7,

		-- Nota depressa e avisa com o olho amarelo; daí à perseguição sobra perto de 1 s para parar.
		SuspicionGain = 100,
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

-- Quantos de cada experimento surgem, por tamanho de mapa.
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
	-- Porta fechada a menos disto, no caminho, é aberta pela criatura.
	DoorReach = 7,
})
