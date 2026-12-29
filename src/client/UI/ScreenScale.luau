--!strict
-- Ajusta o tamanho dos painéis à tela, de celulares a monitores grandes, e ao que o jogador escolheu nas
-- opções.
local Preferences = require(script.Parent.Parent.Core.Preferences)

local ScreenScale = {}

local REFERENCE_HEIGHT = 900
local MIN_SCALE = 0.9
local MAX_SCALE = 1.5
-- O que uma tela inteira deixa livre: dos lados, e em cima e embaixo, onde ficam os botões do Roblox.
local SIDE_ROOM, TOP_ROOM = 16, 58

-- fit: o tamanho de um painel que precisa caber inteiro. Os do HUD não têm: seguem só a altura.
function ScreenScale.attach(panel: GuiObject, fit: Vector2?)
	local scale = Instance.new("UIScale")
	local camera = workspace.CurrentCamera
	local function update()
		local view = camera.ViewportSize
		local size = math.clamp(view.Y / REFERENCE_HEIGHT, MIN_SCALE, MAX_SCALE) * Preferences.get("InterfaceSize") / 100
		if fit then
			size = math.min(size, (view.X - SIDE_ROOM * 2) / fit.X, (view.Y - TOP_ROOM * 2) / fit.Y)
		end
		-- Uma janela minimizada não tem tamanho.
		scale.Scale = math.max(size, 0.3)
	end
	update()
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	Preferences.Changed:connect(function(id: string)
		if id == "InterfaceSize" then
			update()
		end
	end)
	scale.Parent = panel
end

return ScreenScale
