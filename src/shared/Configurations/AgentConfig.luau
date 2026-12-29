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

local AgentConfig = {
	Colors = COLORS,
	Suit = Color3.fromRGB(112, 122, 118),
	Armor = Color3.fromRGB(48, 54, 58),
	Plate = Color3.fromRGB(78, 86, 88),
	Glove = Color3.fromRGB(38, 42, 44),
}

-- Na base cabem mais de seis pessoas: as cores se repetem, os números não.
function AgentConfig.getColor(number: number?): Color3
	return COLORS[((number or 1) - 1) % #COLORS + 1]
end

return table.freeze(AgentConfig)
