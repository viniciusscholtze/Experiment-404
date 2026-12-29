--!strict
--[[
	Os sons do jogo. São da biblioteca da Pro Sound Effects que o Roblox oferece a qualquer experiência: nada
	foi enviado à conta.

	Cada gravação foi feita em um nível diferente. Peak é o pico medido dentro do jogo (PlaybackLoudness com
	Volume 0,4), e Volume, o nível que se quer ouvir: 1 é um som forte. O Audio faz a conta. Start pula o
	silêncio do começo, em segundos.

	Near e Range, em studs: até onde se ouve inteiro, e onde some.
]]
export type Take = { read Id: number, read Peak: number, read Start: number? }

export type Sound = {
	-- Um deles é sorteado a cada vez.
	read Takes: { Take },
	-- Uma chave de Groups.
	read Group: string,
	read Volume: number,
	read Speed: number?,
	-- Variação sorteada da velocidade: 0,1 é até 10% para cada lado.
	read Spread: number?,
	read Near: number?,
	read Range: number?,
	-- Corta, com um fim suave, uma gravação mais longa.
	read Seconds: number?,
}

local function take(id: number, peak: number, start: number?): Take
	return { Id = id, Peak = peak, Start = start }
end

local STOMPS = { take(9114523161, 108), take(9114523345, 61), take(9114523351, 56), take(9114523358, 74) }

local Sounds: { [string]: Sound } = {
	-- Agentes
	Step = { Takes = STOMPS, Group = "Agents", Volume = 0.35, Spread = 0.08, Near = 6, Range = 48 },
	FlashlightClick = { Takes = { take(9114480853, 32) }, Group = "Agents", Volume = 0.3, Near = 5, Range = 25 },
	Reload = { Takes = { take(9116357383, 73, 0.1) }, Group = "Agents", Volume = 0.6, Range = 45 },
	PistolShot = { Takes = { take(9118792577, 130, 0.22) }, Group = "Agents", Volume = 1.1, Spread = 0.05, Near = 20, Range = 160 },
	RifleShot = { Takes = { take(9118803809, 177, 0.78) }, Group = "Agents", Volume = 1.5, Spread = 0.04, Near = 25, Range = 230 },
	ShotWall = { Takes = { take(9119727134, 183) }, Group = "World", Volume = 0.6, Spread = 0.15, Range = 70 },
	AgentHurt = { Takes = { take(9114555843, 72), take(9114482569, 33) }, Group = "Agents", Volume = 0.9, Spread = 0.06, Range = 50 },
	AgentFall = { Takes = { take(9114482544, 285) }, Group = "Agents", Volume = 1, Speed = 0.7, Range = 60 },
	ShieldBlock = { Takes = { take(9113515276, 48) }, Group = "Agents", Volume = 1.1, Range = 60 },

	-- O Observador: pesado e grave.
	ObserverStep = { Takes = { STOMPS[1], STOMPS[4] }, Group = "Creatures", Volume = 1.1, Speed = 0.5, Spread = 0.07, Near = 12, Range = 95 },
	ObserverIdle = {
		Takes = { take(9114628113, 212), take(9114630281, 145), take(9114629311, 91), take(9114628818, 160) },
		Group = "Creatures", Volume = 0.55, Speed = 0.8, Spread = 0.06, Near = 10, Range = 72,
	},
	ObserverNotice = { Takes = { take(9125842820, 166), take(9116297045, 306) }, Group = "Creatures", Volume = 0.9, Speed = 0.8, Near = 14, Range = 100 },
	ObserverRoar = {
		Takes = { take(9113987603, 252, 0.5), take(9113980507, 257, 0.3) },
		Group = "Creatures", Volume = 1.7, Speed = 0.85, Near = 22, Range = 170, Seconds = 4.5,
	},
	ObserverAttack = {
		Takes = { take(9116302323, 179), take(9116302511, 243), take(9116302309, 157) },
		Group = "Creatures", Volume = 1.4, Speed = 0.8, Spread = 0.05, Near = 14, Range = 95,
	},
	ObserverHurt = { Takes = { take(9125628981, 170, 0.2) }, Group = "Creatures", Volume = 1, Speed = 0.85, Spread = 0.06, Near = 14, Range = 95 },

	-- O Rastejante: estalos, chiado e um grito agudo.
	CrawlerStep = { Takes = { take(9125467584, 262), take(9125467704, 428) }, Group = "Creatures", Volume = 0.4, Spread = 0.16, Near = 7, Range = 58 },
	CrawlerIdle = { Takes = { take(9125476001, 44, 0.3), take(9125475729, 40) }, Group = "Creatures", Volume = 0.55, Spread = 0.08, Near = 8, Range = 60 },
	CrawlerNotice = { Takes = { take(9113991080, 117) }, Group = "Creatures", Volume = 0.95, Spread = 0.06, Near = 10, Range = 80 },
	CrawlerScream = { Takes = { take(9125478014, 140, 0.1) }, Group = "Creatures", Volume = 1.6, Spread = 0.05, Near = 20, Range = 150 },
	CrawlerAttack = { Takes = { take(9125471800, 153) }, Group = "Creatures", Volume = 1.3, Spread = 0.08, Near = 12, Range = 85 },
	CrawlerHurt = { Takes = { take(9125475724, 38) }, Group = "Creatures", Volume = 1, Speed = 1.15, Spread = 0.06, Near = 12, Range = 85 },
	CreatureHit = { Takes = { take(9114482544, 285) }, Group = "Creatures", Volume = 0.8, Spread = 0.1, Range = 70 },
	CreatureFall = { Takes = { take(9114482544, 285) }, Group = "Creatures", Volume = 1.5, Speed = 0.5, Near = 14, Range = 90 },

	-- O lugar
	DoorSlide = { Takes = { take(9114305290, 88, 0.72) }, Group = "World", Volume = 0.65, Speed = 1.2, Spread = 0.04, Near = 9, Range = 65, Seconds = 1.6 },
	DoorLock = { Takes = { take(9116725218, 66) }, Group = "World", Volume = 0.8, Spread = 0.05, Range = 65 },
	DoorBlow = { Takes = { take(9116523708, 301), take(9119631707, 225, 1.75) }, Group = "World", Volume = 1.5, Speed = 0.8, Spread = 0.08, Near = 16, Range = 120 },
	DuctMove = { Takes = { take(9125667610, 321, 1.2) }, Group = "World", Volume = 0.65, Near = 12, Range = 75 },
	DuctRattle = { Takes = { take(9116844094, 175) }, Group = "World", Volume = 1, Spread = 0.1, Near = 10, Range = 80 },
	DuctOpen = { Takes = { take(9116523708, 301) }, Group = "World", Volume = 1.2, Spread = 0.06, Near = 14, Range = 95 },
	GeneratorHum = { Takes = { take(9112840423, 61) }, Group = "World", Volume = 0.4, Near = 8, Range = 62 },
	LightBuzz = { Takes = { take(9112823811, 4) }, Group = "World", Volume = 0.1, Near = 4, Range = 27 },
	PowerUp = { Takes = { take(9117883108, 73, 0.3) }, Group = "World", Volume = 0.85, Near = 40, Range = 400, Seconds = 5 },
	PowerDown = { Takes = { take(9117871125, 161) }, Group = "World", Volume = 1, Speed = 0.7 },
	FalseAlarm = { Takes = { take(9119662416, 46) }, Group = "World", Volume = 0.9, Near = 20, Range = 180 },
	ExtractionSiren = { Takes = { take(9125898704, 69) }, Group = "World", Volume = 0.7, Near = 22, Range = 260 },
	LeakHiss = { Takes = { take(9113074084, 322, 0.5) }, Group = "World", Volume = 0.4, Near = 8, Range = 48 },

	-- O clima
	Rumble = { Takes = { take(9112795583, 179) }, Group = "Ambience", Volume = 0.45 },
	Drone = { Takes = { take(9114353539, 50) }, Group = "Ambience", Volume = 0.5 },
	Air = { Takes = { take(9125446564, 249) }, Group = "Ambience", Volume = 0.16 },
	LobbyAir = { Takes = { take(9125446564, 249) }, Group = "Ambience", Volume = 0.12 },
	Chase = { Takes = { take(9114353261, 108) }, Group = "Ambience", Volume = 0.95, Speed = 1.12 },
	Heartbeat = { Takes = { take(9113042060, 98), take(9113042263, 88) }, Group = "Ambience", Volume = 0.85, Speed = 0.8 },
	SpottedSting = { Takes = { take(9117322696, 311) }, Group = "Ambience", Volume = 1.15, Seconds = 5 },
	BreachSting = { Takes = { take(9117325234, 219, 0.3) }, Group = "Ambience", Volume = 1.1, Seconds = 5 },
	Distant = {
		Takes = {
			take(9119387133, 23, 0.2), take(9119388187, 19, 0.3), take(9114225400, 249, 0.4), take(9116638811, 185, 0.6),
			take(9113134899, 29, 0.2), take(9120329480, 211, 1.3),
		},
		Group = "Ambience", Volume = 0.5, Spread = 0.08, Near = 30, Range = 110, Seconds = 8,
	},

	-- Habilidades das classes
	AbilitySecurity = { Takes = { take(9116725218, 66) }, Group = "Agents", Volume = 1, Speed = 0.7, Near = 8, Range = 50 },
	AbilityScientist = { Takes = { take(9113880475, 47) }, Group = "Agents", Volume = 0.5, Speed = 0.6, Near = 6, Range = 35 },
	AbilityEngineer = { Takes = { take(9117883108, 73, 0.3) }, Group = "Agents", Volume = 0.5, Speed = 1.6, Near = 8, Range = 45, Seconds = 2 },
	AbilityMedic = { Takes = { take(9113880400, 47) }, Group = "Agents", Volume = 0.5, Speed = 0.8, Near = 8, Range = 40 },
	AbilityExplorer = { Takes = { take(9113880475, 47) }, Group = "Agents", Volume = 0.5, Speed = 1.4, Near = 6, Range = 35 },

	-- A interface
	EventWarning = { Takes = { take(9118805665, 89, 0.1) }, Group = "Interface", Volume = 0.4 },
	ObjectiveDone = { Takes = { take(9113880400, 47) }, Group = "Interface", Volume = 0.35 },
	Paper = { Takes = { take(9125633461, 7, 0.45) }, Group = "Interface", Volume = 0.35 },
	ConsoleBeep = { Takes = { take(9113880475, 47) }, Group = "Interface", Volume = 0.3 },
	DetectorPing = { Takes = { take(9113880475, 47) }, Group = "Interface", Volume = 0.2 },
	Click = { Takes = { take(9114480853, 32) }, Group = "Interface", Volume = 0.2, Speed = 1.2, Spread = 0.03 },
	Notice = { Takes = { take(9113880475, 47) }, Group = "Interface", Volume = 0.12, Speed = 1.25 },
	Purchase = { Takes = { take(9113880400, 47) }, Group = "Interface", Volume = 0.4, Speed = 1.25 },
	Ping = { Takes = { take(9113880475, 47) }, Group = "Interface", Volume = 0.35, Speed = 1.7 },
	PickUp = { Takes = { take(9113260699, 153, 0.3) }, Group = "Interface", Volume = 0.35, Speed = 1.3 },
}

return table.freeze({
	Sounds = Sounds,
	-- O volume de cada grupo, que as opções do jogador reduzem (SettingsConfig).
	Groups = table.freeze({ Agents = 1, Creatures = 1, World = 1, Ambience = 0.9, Interface = 0.9 }) :: { [string]: number },
	-- O eco: corredores longos na missão, uma sala comum na base.
	Reverb = table.freeze({ Mission = Enum.ReverbType.Hallway, Lobby = Enum.ReverbType.Room }),
	-- Nenhuma gravação fraca é ampliada além disto: só o chiado subiria.
	MaxGain = 6,
})
