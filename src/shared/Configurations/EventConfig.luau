--!strict
--[[
	Acontecimentos aleatórios da missão. Cada um avisa antes (WarningSeconds), dura Seconds e tem uma
	resposta: uma ação dos jogadores que o encerra mais cedo, ou um jeito de contorná-lo. Os textos ficam
	em Texts.Events.
]]
export type Event = {
	-- Chance relativa entre os que podem acontecer no momento.
	read Weight: number,
	read MaxPerMission: number,
	read WarningSeconds: number,
	read Seconds: number,
	-- Quanto pesa na dificuldade; a soma dos que estão ativos tem um limite.
	read Threat: number,
	-- Só acontece com o gerador religado.
	read NeedsPower: boolean?,
	-- Equipamento que o encerra: um Kind de ObjectivePoint.
	read EndedBy: string?,
	-- A retirada chamada o encerra: a saída nunca fica mais difícil do que já é.
	read EndsOnExtraction: boolean?,
	-- Nunca ao mesmo tempo que estes. Vale nos dois sentidos.
	read Incompatible: { string },
}

local Events: { [string]: Event } = {
	-- Parte da instalação perde energia.
	Blackout = {
		Weight = 3,
		MaxPerMission = 3,
		WarningSeconds = 5,
		Seconds = 75,
		Threat = 2,
		NeedsPower = true,
		EndedBy = "Generator",
		-- Sem energia, nem o console nem a contenção responderiam aos outros dois.
		Incompatible = { "Lockdown", "ContainmentBreach" },
	},
	-- O EX-027 escapa e fica solto até ser recolhido ou se cansar.
	ContainmentBreach = {
		Weight = 4,
		MaxPerMission = 2,
		WarningSeconds = 8,
		Seconds = 150,
		Threat = 3,
		EndedBy = "Containment",
		-- Portas trancadas com uma criatura rápida atrás seriam uma armadilha.
		Incompatible = { "Blackout", "Lockdown" },
	},
	-- Uma sirene chama as criaturas para uma sala vazia.
	FalseAlarm = {
		Weight = 2,
		MaxPerMission = 3,
		WarningSeconds = 4,
		Seconds = 45,
		Threat = 1,
		EndedBy = "Console",
		Incompatible = {},
	},
	-- Uma sala ou corredor fica contaminado.
	ChemicalLeak = {
		Weight = 3,
		MaxPerMission = 3,
		WarningSeconds = 6,
		Seconds = 60,
		Threat = 1,
		Incompatible = { "Lockdown" },
	},
	-- Algumas portas trancam, sem prender ninguém nem fechar o caminho até a saída e os equipamentos.
	Lockdown = {
		Weight = 2,
		MaxPerMission = 2,
		WarningSeconds = 6,
		Seconds = 50,
		Threat = 1,
		NeedsPower = true,
		EndedBy = "Console",
		EndsOnExtraction = true,
		Incompatible = { "Blackout", "ContainmentBreach", "ChemicalLeak" },
	},
}

return table.freeze({
	Events = Events,

	-- Segundos do início da missão ao primeiro acontecimento, e entre um e o seguinte.
	FirstDelay = table.freeze({ 60, 90 }),
	Interval = table.freeze({ 45, 75 }),
	-- Quando nada pode acontecer agora, quanto espera para tentar de novo.
	RetrySeconds = 10,

	MaxActive = 2,
	MaxThreat = 4,
	-- Quem joga sozinho não tem quem o socorra.
	MaxThreatAlone = 3,
	-- Com um colega derrubado, só acontece o que pesa até isto.
	MaxThreatWhileDowned = 1,

	-- Quantos módulos o apagão alcança, a partir do escolhido.
	BlackoutModules = 7,
	MaxLockedDoors = 4,
	LeakContaminationPerSecond = 7,
	AlarmRepeatSeconds = 2,
	-- Na contenção violada, ninguém pode estar a menos disto de onde a criatura surge.
	BreachDistance = 30,
})
