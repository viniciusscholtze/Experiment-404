--!strict
-- Personagem durante a missão (seção 7). Velocidades em studs por segundo.
return table.freeze({
	MaxHealth = 100,
	WalkSpeed = 16,
	SprintSpeed = 24,
	JumpHeight = 4,

	-- Intervalo entre atualizações do personagem no servidor.
	TickSeconds = 0.1,

	Energy = table.freeze({
		Max = 100,
		DrainPerSecond = 12.5,
		RegenPerSecond = 10,
		-- Pausa entre parar de correr e começar a recuperar.
		RegenDelay = 1,
		-- Quem zera a energia só volta a correr a partir deste valor.
		RecoverThreshold = 25,
	}),

	Contamination = table.freeze({
		Initial = 0,
		Max = 100,
		-- Parte perdida com a contaminação no máximo; abaixo dele, a perda é proporcional.
		EnergyLimitPenalty = 0.5,
		EnergyRegenPenalty = 0.5,
	}),

	-- Detecção de velocidade e posição adulteradas.
	MovementAudit = table.freeze({
		-- Folga sobre a velocidade permitida.
		Tolerance = 1.25,
		-- Quanto deslocamento atrasado pela conexão é aceito de uma vez, em segundos de movimento.
		BurstSeconds = 1.5,
	}),
})
