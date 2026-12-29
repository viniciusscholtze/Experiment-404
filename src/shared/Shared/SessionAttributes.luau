--!strict
-- Nomes dos atributos que o servidor publica e o cliente lê.
return table.freeze({
	-- Em ReplicatedStorage.SessionState
	ServerReady = "ServerReady",
	ServerRole = "ServerRole",
	Version = "Version",
	-- Só na missão: o bastante para reproduzir o mapa.
	MapSeed = "MapSeed",
	MapSize = "MapSize",
	MissionId = "MissionId",
	-- Preparing, InProgress, Extracting (alarme), Boarding ou Results. Ausente fora de uma missão.
	MissionPhase = "MissionPhase",
	-- Quando a fase atual acaba, no relógio workspace:GetServerTimeNow().
	PhaseEndsAt = "PhaseEndsAt",
	IsPowered = "IsPowered",
	-- No Player
	ClientReady = "ClientReady",
	-- O jogador já embarcou na retirada.
	IsExtracted = "IsExtracted",
	-- Número do agente, de 1 em diante; a cor sai dele (AgentConfig).
	AgentNumber = "AgentNumber",
	-- Um colega está socorrendo este jogador, e este jogador está socorrendo alguém.
	IsBeingHelped = "IsBeingHelped",
	IsHelping = "IsHelping",
	Health = "Health",
	MaxHealth = "MaxHealth",
	-- Alive, Downed ou Eliminated. Ausente para quem nunca caiu e fora da missão.
	LifeState = "LifeState",
	-- Segundos até um derrubado ser eliminado.
	BleedLeft = "BleedLeft",
	Energy = "Energy",
	-- Energia máxima no momento; a contaminação a reduz.
	EnergyLimit = "EnergyLimit",
	IsExhausted = "IsExhausted",
	IsSprinting = "IsSprinting",
	Contamination = "Contamination",
	-- Um item por espaço, separados por vírgula: "" vazio, "+" continuação do anterior.
	Inventory = "Inventory",
	-- Carga de cada espaço, na mesma ordem: disparos, bloqueios ou bateria.
	Charges = "Charges",
	-- Id do item na mão, se houver.
	HeldItem = "HeldItem",
	IsReloading = "IsReloading",
	IsFlashlightOn = "IsFlashlightOn",
	-- Nível do agente, classe escolhida e nível dela. Sem classe, os dois últimos ficam ausentes.
	Level = "Level",
	Class = "Class",
	ClassLevel = "ClassLevel",
	-- Melhorias compradas, separadas por vírgula, e o uniforme em uso: chaves de ShopConfig.
	Upgrades = "Upgrades",
	Suit = "Suit",
	-- Quando a habilidade volta a poder ser usada e até quando faz efeito, em GetServerTimeNow().
	AbilityReadyAt = "AbilityReadyAt",
	AbilityEndsAt = "AbilityEndsAt",
})
