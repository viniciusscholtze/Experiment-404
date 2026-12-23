--!strict
--[[
	Armas. A chave é o id do item em ItemConfig, que também diz quantos disparos cabem nela (Charges).
	Distâncias em studs, ângulos em graus.
]]
export type Weapon = {
	read Damage: number,
	-- Atordoamento de uma criatura leve; as mais pesadas o reduzem (StunFactor).
	read StunSeconds: number,
	-- Multiplica dano e atordoamento no ponto fraco.
	read WeakSpotMultiplier: number,
	read Range: number,
	-- Desvio máximo do disparo, parado e em movimento.
	read Spread: number,
	read MovingSpread: number,
	-- Tempo mínimo entre dois disparos.
	read FireSeconds: number,
	read ReloadSeconds: number,
	-- Item gasto para recarregar.
	read Ammo: string,
	-- Chave de NoiseConfig.Radius.
	read Noise: string,
	-- Quanto a mira sobe a cada disparo.
	read Recoil: number,
	read Color: Color3,
}

local Weapons: { [string]: Weapon } = {
	ContainmentPistol = {
		Damage = 10,
		StunSeconds = 4,
		WeakSpotMultiplier = 1.5,
		Range = 70,
		Spread = 0.8,
		MovingSpread = 3,
		FireSeconds = 0.8,
		ReloadSeconds = 2.2,
		Ammo = "PistolCell",
		Noise = "PistolShot",
		Recoil = 1.6,
		Color = Color3.fromRGB(120, 214, 224),
	},
	ExperimentalRifle = {
		Damage = 40,
		StunSeconds = 0,
		WeakSpotMultiplier = 2,
		Range = 140,
		Spread = 0.4,
		MovingSpread = 4,
		FireSeconds = 1.2,
		ReloadSeconds = 3.4,
		Ammo = "RifleCell",
		Noise = "RifleShot",
		Recoil = 3,
		Color = Color3.fromRGB(240, 176, 92),
	},
}

return Weapons
