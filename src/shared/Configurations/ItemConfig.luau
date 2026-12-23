--!strict
--[[
	Itens que podem ser coletados. A chave é também o nome do modelo em
	ReplicatedStorage.Assets.Items.

	Category: tipo de espaço que o item ocupa (ver InventoryConfig).
	Size: quantos espaços ocupa.
	Effect: o que acontece ao usar. Sem ele, o item não é usado com o clique.
	Charges: carga de um item novo: disparos, bloqueios ou bateria. Acompanha o item largado.
	HoldSpeed: multiplica a velocidade de quem está com o item na mão.

	Os números das armas ficam em WeaponConfig; os dos equipamentos, em EquipmentConfig.
]]
export type Effect = {
	read Kind: "Heal" | "Treat" | "Light" | "Distract" | "Revive",
	read Amount: number?,
	-- O item continua no inventário depois de usado.
	read IsReusable: boolean?,
}

export type Item = {
	read Name: string,
	read Category: string,
	read Size: number,
	read Effect: Effect?,
	read Charges: number?,
	-- A carga é uma bateria, mostrada em porcentagem.
	read IsBattery: boolean?,
	read HoldSpeed: number?,
}

local Items: { [string]: Item } = {
	ContainmentPistol = {
		Name = "Pistola de contenção",
		Category = "Weapon",
		Size = 1,
		Charges = 4,
	},
	ExperimentalRifle = {
		Name = "Rifle experimental",
		Category = "Weapon",
		Size = 1,
		Charges = 4,
		HoldSpeed = 0.88,
	},

	Flashlight = {
		Name = "Lanterna",
		Category = "Defensive",
		Size = 1,
		Effect = { Kind = "Light", IsReusable = true },
		Charges = 100,
		IsBattery = true,
	},
	MotionDetector = {
		Name = "Detector de movimento",
		Category = "Defensive",
		Size = 1,
		Charges = 100,
		IsBattery = true,
	},
	PortableShield = {
		Name = "Escudo portátil",
		Category = "Defensive",
		Size = 1,
		Charges = 3,
		HoldSpeed = 0.8,
	},

	MedicalKit = {
		Name = "Kit médico",
		Category = "Consumable",
		Size = 1,
		Effect = { Kind = "Heal", Amount = 50 },
	},
	RevivalKit = {
		Name = "Kit de revivificação",
		Category = "Consumable",
		Size = 1,
		Effect = { Kind = "Revive" },
	},
	Decontaminant = {
		Name = "Descontaminante",
		Category = "Consumable",
		Size = 1,
		Effect = { Kind = "Treat", Amount = 60 },
	},
	NoiseMaker = {
		Name = "Dispositivo de distração",
		Category = "Consumable",
		Size = 1,
		Effect = { Kind = "Distract" },
	},
	PistolCell = {
		Name = "Carga de contenção",
		Category = "Consumable",
		Size = 1,
	},
	RifleCell = {
		Name = "Célula do rifle",
		Category = "Consumable",
		Size = 1,
	},

	BioSample = {
		Name = "Amostra biológica",
		Category = "MissionItem",
		Size = 1,
	},
}

return Items
