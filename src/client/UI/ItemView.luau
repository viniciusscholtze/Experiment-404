--!strict
-- Mostra um modelo em miniatura dentro de um ViewportFrame.
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local Create = require(script.Parent.Create)

local FRONT_VIEW = CFrame.Angles(math.rad(-20), math.rad(30), 0)
local SIDE_VIEW = CFrame.Angles(math.rad(-10), math.rad(75), 0)

local ItemView = {}

function ItemView.new(size: UDim2): ViewportFrame
	return Create("ViewportFrame", {
		Name = "Item",
		BackgroundTransparency = 1,
		Size = size,
		Ambient = Color3.fromRGB(170, 180, 180),
		LightDirection = Vector3.new(-1, -1.5, -1),
	})
end

-- Troca o modelo à mostra. Sem view, escolhe o melhor lado; distance é em múltiplos do tamanho dele.
function ItemView.show(viewport: ViewportFrame, model: Model?, view: CFrame?, distance: number?)
	viewport:ClearAllChildren()
	if not model then
		return
	end
	local center, size = model:GetBoundingBox()
	model.Parent = viewport
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	-- Um item comprido, como uma arma, é visto de lado.
	local angle = view or (if size.Z > size.X * 1.5 then SIDE_VIEW else FRONT_VIEW)
	camera.CFrame = center * angle:Inverse() * CFrame.new(0, 0, size.Magnitude * (distance or 2))
	camera.Parent = viewport
	viewport.CurrentCamera = camera
end

--[[
	Gira devagar em volta do modelo à mostra, até ele ser trocado ou sair da tela. Além de mostrar todos os
	lados, redesenha a miniatura: parada, o Roblox às vezes não a desenha quando ela acaba de ser criada.
	Com movimento reduzido, só balança de leve o bastante para ser desenhada.
]]
function ItemView.spin(viewport: ViewportFrame, degreesPerSecond: number)
	local camera, model = viewport.CurrentCamera, viewport:FindFirstChildWhichIsA("Model")
	if not camera or not model then
		return
	end
	local center = CFrame.new(model:GetBoundingBox().Position)
	local start = center:ToObjectSpace(camera.CFrame)
	local angle = 0
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function(dt)
		if not camera:IsDescendantOf(game) then
			connection:Disconnect()
			return
		end
		angle = if GuiService.ReducedMotionEnabled then math.sin(os.clock()) * 1e-3 else angle + math.rad(degreesPerSecond) * dt
		camera.CFrame = center * CFrame.Angles(0, angle, 0) * start
	end)
end

return ItemView
