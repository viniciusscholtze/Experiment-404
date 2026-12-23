--!strict
--[[
	Corpo usado em todo cálculo de caminho: na conferência do mapa e pelos experimentos.

	As portas têm 6 studs. Com raio 2, o navegador do Roblox aceita ou recusa uma porta aberta
	conforme a posição dela no mapa; com 1,5 sobra folga. Uma criatura visualmente maior continua
	usando este raio.
]]
return table.freeze({
	AgentRadius = 1.5,
	AgentHeight = 5,
	AgentCanJump = false,
})
