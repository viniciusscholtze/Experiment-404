--!strict
-- Regras de interação. O tipo vem do atributo InteractionType do objeto.
export type TypeConfig = {
	-- Os atributos MaxDistance e HoldSeconds do objeto, se existirem, valem no lugar destes.
	read MaxDistance: number,
	-- Segundos segurando a tecla.
	read HoldSeconds: number,
}

local Types: { [string]: TypeConfig } = {
	Door = { MaxDistance = 8, HoldSeconds = 0 },
	Button = { MaxDistance = 7, HoldSeconds = 0 },
	Item = { MaxDistance = 7, HoldSeconds = 0 },
	-- Equipamentos da missão; cada um define o próprio HoldSeconds.
	Objective = { MaxDistance = 7, HoldSeconds = 0 },
	-- Socorro a um colega derrubado.
	Revive = { MaxDistance = 7, HoldSeconds = 5 },
	-- Painel de missões da base.
	Terminal = { MaxDistance = 9, HoldSeconds = 0 },
	-- Classe e progresso do agente, na base.
	AgentTerminal = { MaxDistance = 9, HoldSeconds = 0 },
	-- Loja e equipamento, na base.
	ShopTerminal = { MaxDistance = 9, HoldSeconds = 0 },
}

return table.freeze({
	Types = Types,
	-- Folga do servidor para compensar o atraso da conexão.
	DistanceTolerance = 4,
	HoldTolerance = 0.35,
	-- Interações por jogador.
	Rate = { Max = 5, Seconds = 1 },

	-- Dois acionamentos seguidos do mesmo aviso, em menos que isto, contam como um.
	RepeatSeconds = 0.15,

	DoorSlideSeconds = 0.5,
	-- Dois jogadores acionando a mesma porta em menos que isto querem a mesma coisa.
	DoorSharedSeconds = 0.6,
	ButtonCooldownSeconds = 1,
})
