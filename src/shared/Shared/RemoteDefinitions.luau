--!strict
--[[
	Todos os remotes do jogo. O servidor os cria em ReplicatedStorage.Remotes a partir daqui.

	Kind:
	  ToServer - RemoteEvent do cliente para o servidor.
	  ToClient - RemoteEvent do servidor para o cliente.
	  Request  - RemoteFunction: o cliente pergunta e o servidor responde.

	ToServer e Request exigem Args (uma verificação por parâmetro) e Rate (limite de
	frequência por jogador).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClassConfig = require(ReplicatedStorage.Configurations.ClassConfig)
local GenerationConfig = require(ReplicatedStorage.Configurations.GenerationConfig)
local InventoryConfig = require(ReplicatedStorage.Configurations.InventoryConfig)
local MissionConfig = require(ReplicatedStorage.Configurations.MissionConfig)
local RateLimiter = require(ReplicatedStorage.Modules.RateLimiter)
local SettingsConfig = require(ReplicatedStorage.Configurations.SettingsConfig)
local ShopConfig = require(ReplicatedStorage.Configurations.ShopConfig)
local Validate = require(ReplicatedStorage.Modules.Validate)

export type Kind = "ToServer" | "ToClient" | "Request"

export type Definition = {
	Kind: Kind,
	Args: { Validate.Check }?,
	Rate: RateLimiter.Rate?,
}

-- Identificadores dos tamanhos de mapa que o jogador pode escolher.
local mapSizes: { string } = {}
for name in GenerationConfig.Sizes do
	table.insert(mapSizes, name)
end

local RemoteDefinitions: { [string]: Definition } = {
	-- O cliente terminou de iniciar e já pode receber eventos.
	ClientReady = {
		Kind = "ToServer",
		Args = {},
		Rate = { Max = 2, Seconds = 10 },
	},
	-- O jogador segurou (true) ou soltou (false) o botão de correr.
	SetSprinting = {
		Kind = "ToServer",
		Args = { Validate.boolean() },
		Rate = { Max = 10, Seconds = 1 },
	},
	-- O parâmetro é o espaço do inventário.
	UseItem = {
		Kind = "ToServer",
		Args = { Validate.integer(1, #InventoryConfig.Slots) },
		Rate = { Max = 4, Seconds = 1 },
	},
	DropItem = {
		Kind = "ToServer",
		Args = { Validate.integer(1, #InventoryConfig.Slots) },
		Rate = { Max = 4, Seconds = 1 },
	},
	-- O jogador passou a segurar este espaço.
	SelectSlot = {
		Kind = "ToServer",
		Args = { Validate.integer(1, #InventoryConfig.Slots) },
		Rate = { Max = 20, Seconds = 1 },
	},
	-- Só a direção da mira: de onde sai, o que acerta e quanto causa são do servidor.
	FireWeapon = {
		Kind = "ToServer",
		Args = { Validate.direction() },
		Rate = { Max = 5, Seconds = 1 },
	},
	ReloadWeapon = { Kind = "ToServer", Args = {}, Rate = { Max = 4, Seconds = 1 } },
	-- Um disparo aconteceu: UserId, arma, onde terminou e o que acertou (None, Wall, Body, WeakSpot).
	ShotFired = { Kind = "ToClient" },
	-- Leitura do detector: { Vector3 } com quem se mexe por perto, a partir do jogador.
	DetectorPing = { Kind = "ToClient" },
	-- Um derrubado chama a equipe.
	CallForHelp = { Kind = "ToServer", Args = {}, Rate = { Max = 2, Seconds = 4 } },
	-- O UserId de quem chamou.
	HelpRequested = { Kind = "ToClient" },
	-- Um espectador passou a acompanhar este UserId (negativo nos testes do Studio).
	Spectate = { Kind = "ToServer", Args = { Validate.integer(-1000, 1e13) }, Rate = { Max = 6, Seconds = 1 } },
	-- Aviso curto na tela: uma chave de Texts.Notifications e, em alguns, o nome de um jogador.
	Notify = { Kind = "ToClient" },

	-- Grupos da base. Uma recusa chega pelo Notify; o estado dos grupos está em
	-- ReplicatedStorage.Parties.
	CreateParty = { Kind = "ToServer", Args = {}, Rate = { Max = 3, Seconds = 3 } },
	JoinParty = { Kind = "ToServer", Args = { Validate.integer(1, 1e9) }, Rate = { Max = 4, Seconds = 2 } },
	LeaveParty = { Kind = "ToServer", Args = {}, Rate = { Max = 3, Seconds = 3 } },
	SetReady = { Kind = "ToServer", Args = { Validate.boolean() }, Rate = { Max = 6, Seconds = 3 } },
	SelectMission = {
		Kind = "ToServer",
		Args = { Validate.oneOf(MissionConfig.Order), Validate.oneOf(mapSizes) },
		Rate = { Max = 8, Seconds = 2 },
	},
	StartMission = { Kind = "ToServer", Args = {}, Rate = { Max = 2, Seconds = 2 } },
	-- O jogador abriu o painel de missões.
	OpenTerminal = { Kind = "ToClient" },

	-- Mostra um documento: uma chave de DocumentConfig.
	ShowDocument = { Kind = "ToClient" },
	-- Abre o console da segurança, com a lista { Id, Label, IsOpen } das portas.
	OpenConsole = { Kind = "ToClient" },
	-- Abre ou fecha uma porta pelo console. Responde com a lista atualizada.
	SetConsoleDoor = {
		Kind = "Request",
		Args = { Validate.integer(1, 1000), Validate.boolean() },
		Rate = { Max = 4, Seconds = 1 },
	},
	-- O que o grupo fez e o que este jogador recebeu.
	MissionResults = { Kind = "ToClient" },

	-- O progresso do próprio jogador mudou (ver ProfileService).
	ProfileChanged = { Kind = "ToClient" },
	-- O jogador abriu o terminal do agente.
	OpenAgent = { Kind = "ToClient" },
	SelectClass = { Kind = "ToServer", Args = { Validate.oneOf(ClassConfig.Order) }, Rate = { Max = 6, Seconds = 2 } },
	-- Desbloqueia a classe ou sobe o nível dela.
	UpgradeClass = { Kind = "ToServer", Args = { Validate.oneOf(ClassConfig.Order) }, Rate = { Max = 4, Seconds = 2 } },

	-- O jogador abriu o balcão de equipamentos.
	OpenShop = { Kind = "ToClient" },
	-- Compra uma unidade ou um desbloqueio: uma chave de ShopConfig.Products.
	BuyProduct = { Kind = "ToServer", Args = { Validate.oneOf(ShopConfig.Order) }, Rate = { Max = 10, Seconds = 2 } },
	-- Leva (true) ou deixa (false) um item na próxima missão.
	SetLoadoutItem = {
		Kind = "ToServer",
		Args = { Validate.oneOf(ShopConfig.Order), Validate.boolean() },
		Rate = { Max = 10, Seconds = 2 },
	},
	WearSuit = { Kind = "ToServer", Args = { Validate.oneOf(ShopConfig.Order) }, Rate = { Max = 6, Seconds = 2 } },
	-- Guarda uma opção: uma chave de SettingsConfig.ById e o valor.
	SetSetting = {
		Kind = "ToServer",
		Args = { Validate.oneOf(SettingsConfig.Ids), Validate.integer(0, SettingsConfig.LargestValue) },
		Rate = { Max = 24, Seconds = 2 },
	},
	-- Sinaliza para a equipe o que está nesta direção.
	Ping = { Kind = "ToServer", Args = { Validate.direction() }, Rate = { Max = 3, Seconds = 2 } },
	UseAbility = { Kind = "ToServer", Args = {}, Rate = { Max = 4, Seconds = 1 } },
	-- Alguém usou a habilidade: UserId e classe.
	AbilityUsed = { Kind = "ToClient" },
	-- Marcas através das paredes: de onde vieram, { Position, Kind, Label } e por quantos segundos. As novas
	-- de uma origem substituem as anteriores.
	Reveal = { Kind = "ToClient" },
}

return RemoteDefinitions
