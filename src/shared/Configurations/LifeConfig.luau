--!strict
-- Derrubado, revivido e eliminado durante a missão (seção 8 da especificação).
return table.freeze({
	-- Tempo de espera por socorro, em segundos, a cada queda. Depois da última, a próxima elimina.
	BleedSeconds = table.freeze({ 60, 45, 30 }),
	CrawlSpeed = 4,
	-- Vida de quem acabou de ser revivido, e por quanto tempo nada o fere.
	ReviveHealth = 40,
	ProtectionSeconds = 3,
	-- Gasto a cada socorro.
	ReviveItem = "RevivalKit",
	-- Entre ninguém mais poder se levantar e a missão terminar.
	TeamLostSeconds = 4,
})
