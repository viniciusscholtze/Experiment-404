--!strict
--[[
	Acende, apaga e faz piscar as luminárias (tag LightFixture). Atributos, definidos no mapa ou
	pelo servidor:
	  Mode    - Steady, Flicker ou Off (queimada).
	  Powered - se há energia. Sem ela, as que têm Emergency ficam fracas e vermelhas.

	Cada cliente desenha o próprio piscar. As falhas são curtas e espaçadas, com no máximo duas por
	segundo, para não incomodar pessoas fotossensíveis; com movimento reduzido, a luz só fica fraca.
]]
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tags = require(ReplicatedStorage.Shared.Tags)

local TICK_SECONDS = 0.05
-- Fora deste raio não há por que animar.
local ACTIVE_RADIUS = 110
local DIM = 0.12
local EMERGENCY_LEVEL = 0.3
local EMERGENCY_COLOR = Color3.fromRGB(226, 88, 70)
local MIN_BREAK, MAX_BREAK = 0.06, 0.18
-- Contado a partir do fim da falha anterior.
local MIN_PAUSE, MAX_PAUSE = 0.5, 4

type Fixture = {
	Panel: BasePart,
	Light: Light,
	Brightness: number,
	Color: Color3,
	LightColor: Color3,
	IsFlickering: boolean,
	IsBroken: boolean,
	NextChange: number,
}

local LightController = {}

local fixtures: { [Instance]: Fixture } = {}
local connections: { [Instance]: RBXScriptConnection } = {}
local random = Random.new()

local function setLevel(fixture: Fixture, level: number, color: Color3?)
	fixture.Light.Brightness = fixture.Brightness * level
	fixture.Light.Enabled = level > 0
	fixture.Light.Color = color or fixture.LightColor
	fixture.Panel.Color = (color or fixture.Color):Lerp(Color3.new(0.05, 0.06, 0.06), 1 - level)
	fixture.Panel.Material = if level > 0 then Enum.Material.Neon else Enum.Material.SmoothPlastic
end

local function apply(model: Instance)
	local fixture = fixtures[model]
	local mode = model:GetAttribute("Mode")
	if model:GetAttribute("Powered") == false and model:GetAttribute("Emergency") then
		fixture.IsFlickering = false
		setLevel(fixture, EMERGENCY_LEVEL, EMERGENCY_COLOR)
		return
	end
	local isOn = model:GetAttribute("Powered") ~= false and mode ~= "Off"
	fixture.IsFlickering = isOn and mode == "Flicker" and not GuiService.ReducedMotionEnabled
	fixture.IsBroken = false
	fixture.NextChange = os.clock() + random:NextNumber(MIN_PAUSE, MAX_PAUSE)
	setLevel(fixture, if not isOn then 0 elseif mode == "Flicker" and not fixture.IsFlickering then 0.5 else 1)
end

local function onAdded(model: Instance)
	local panel = model:WaitForChild("Panel", 10)
	local light = panel and panel:WaitForChild("Light", 10)
	if not (panel and panel:IsA("BasePart") and light and light:IsA("Light")) then
		return
	end
	-- Pode ter saído do alcance do streaming durante a espera.
	if not model:IsDescendantOf(workspace) then
		return
	end
	fixtures[model] = {
		Panel = panel,
		Light = light,
		Brightness = light.Brightness,
		Color = panel.Color,
		LightColor = light.Color,
		IsFlickering = false,
		IsBroken = false,
		NextChange = 0,
	}
	connections[model] = model.AttributeChanged:Connect(function()
		apply(model)
	end)
	apply(model)
end

local function onRemoved(model: Instance)
	fixtures[model] = nil
	if connections[model] then
		connections[model]:Disconnect()
		connections[model] = nil
	end
end

local function animate(now: number, eye: Vector3)
	for _, fixture in fixtures do
		if
			fixture.IsFlickering
			and now >= fixture.NextChange
			and (fixture.Panel.Position - eye).Magnitude < ACTIVE_RADIUS
		then
			fixture.IsBroken = not fixture.IsBroken
			setLevel(fixture, if fixture.IsBroken then DIM else 1)
			fixture.NextChange = now
				+ if fixture.IsBroken
					then random:NextNumber(MIN_BREAK, MAX_BREAK)
					else random:NextNumber(MIN_PAUSE, MAX_PAUSE)
		end
	end
end

function LightController.Start()
	CollectionService:GetInstanceAddedSignal(Tags.LightFixture):Connect(onAdded)
	CollectionService:GetInstanceRemovedSignal(Tags.LightFixture):Connect(onRemoved)
	for _, model in CollectionService:GetTagged(Tags.LightFixture) do
		task.spawn(onAdded, model)
	end
	while true do
		local camera = workspace.CurrentCamera
		if camera then
			animate(os.clock(), camera.CFrame.Position)
		end
		task.wait(TICK_SECONDS)
	end
end

return LightController
