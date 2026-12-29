--!strict
--[[
	Identidade dos agentes. Cada jogador recebe um número, o menor livre no servidor, e a cor sai dele.
	As cores são as que melhor se distinguem entre si, também para quem não diferencia verde e
	vermelho; o número resolve o que a luz de emergência confundir.
]]
local COLORS = table.freeze({
	Color3.fromRGB(236, 118, 36),
	Color3.fromRGB(74, 166, 232),
	Color3.fromRGB(240, 212, 58),
	Color3.fromRGB(216, 92, 168),
	Color3.fromRGB(66, 176, 112),
	Color3.fromRGB(230, 236, 234),
})

-- O tecido e as proteções. A cor do agente continua por cima: é ela que diferencia os colegas.
export type Suit = { read Name: string, read Suit: Color3, read Armor: Color3, read Plate: Color3, read Glove: Color3 }

-- As chaves são também os produtos de aparência da loja (ShopConfig).
local Suits: { [string]: Suit } = {
	StandardSuit = {
		Name = "Uniforme padrão",
		Suit = Color3.fromRGB(112, 122, 118),
		Armor = Color3.fromRGB(48, 54, 58),
		Plate = Color3.fromRGB(78, 86, 88),
		Glove = Color3.fromRGB(38, 42, 44),
	},
	NightSuit = {
		Name = "Operação noturna",
		Suit = Color3.fromRGB(40, 44, 50),
		Armor = Color3.fromRGB(22, 24, 28),
		Plate = Color3.fromRGB(50, 54, 60),
		Glove = Color3.fromRGB(20, 22, 24),
	},
	ResearchSuit = {
		Name = "Pesquisa",
		Suit = Color3.fromRGB(206, 212, 210),
		Armor = Color3.fromRGB(126, 136, 140),
		Plate = Color3.fromRGB(170, 178, 180),
		Glove = Color3.fromRGB(82, 104, 116),
	},
	RangerSuit = {
		Name = "Campo",
		Suit = Color3.fromRGB(84, 98, 66),
		Armor = Color3.fromRGB(54, 56, 42),
		Plate = Color3.fromRGB(92, 88, 66),
		Glove = Color3.fromRGB(50, 44, 34),
	},
	HazardSuit = {
		Name = "Contenção",
		Suit = Color3.fromRGB(196, 164, 52),
		Armor = Color3.fromRGB(52, 52, 50),
		Plate = Color3.fromRGB(92, 90, 80),
		Glove = Color3.fromRGB(34, 36, 36),
	},
}

local AgentConfig = {
	Colors = COLORS,
	Suits = Suits,
	DefaultSuit = "StandardSuit",
}

function AgentConfig.getSuit(id: string?): Suit
	return Suits[id or ""] or Suits[AgentConfig.DefaultSuit]
end

-- Na base cabem mais de seis pessoas: as cores se repetem, os números não.
function AgentConfig.getColor(number: number?): Color3
	return COLORS[((number or 1) - 1) % #COLORS + 1]
end

return table.freeze(AgentConfig)
