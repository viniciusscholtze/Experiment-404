--!strict
-- Os sons da interface, em um lugar só: botões, avisos, compras e marcas da equipe.
local Audio = require(script.Parent.Audio)

local InterfaceSound = {}

function InterfaceSound.click()
	Audio.play("Click", nil)
end

function InterfaceSound.notice()
	Audio.play("Notice", nil)
end

function InterfaceSound.purchase()
	Audio.play("Purchase", nil)
end

function InterfaceSound.ping()
	Audio.play("Ping", nil)
end

return InterfaceSound
