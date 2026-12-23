--!strict
-- Ajusta o tamanho dos painéis à altura da tela, de celulares a monitores grandes.
local ScreenScale = {}

local REFERENCE_HEIGHT = 900
local MIN_SCALE = 0.9
local MAX_SCALE = 1.5

function ScreenScale.attach(panel: GuiObject)
	local scale = Instance.new("UIScale")
	local camera = workspace.CurrentCamera
	local function update()
		scale.Scale = math.clamp(camera.ViewportSize.Y / REFERENCE_HEIGHT, MIN_SCALE, MAX_SCALE)
	end
	update()
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	scale.Parent = panel
end

return ScreenScale
