--!strict
--[[
	Acende, apaga e faz piscar as luminárias (tag LightFixture). Atributos, definidos no mapa ou
	pelo servidor:
	  Mode    - Steady, Flicker ou Off (queimada).
	  Powered - se há energia. Sem ela, as que têm Emergency ficam fracas e vermelhas.
	  Alert   - aviso de um acontecimento: Failing falha seguido, antes de um apagão; Alarm pulsa
	            devagar em vermelho.

	Cada cliente desenha o próprio piscar. As falhas são curtas e espaçadas, com no máximo duas por
	segundo, para não incomodar pessoas fotossensíveis; com movimento reduzido, a luz só fica fraca.
]]
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AmbienceConfig = require(ReplicatedStorage.Configurations.AmbienceConfig)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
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
-- Falhando, ainda no máximo duas vezes por segundo.
local FAILING_PAUSE = 0.55
-- Uma pulsação completa do alarme, em segundos.
local ALARM_SECONDS = 2.4
local ALARM_COLOR = Color3.fromRGB(232, 58, 44)

type Fixture = {
	Panel: BasePart,
	Light: Light,
	Brightness: number,
	Range: number,
	Color: Color3,
	LightColor: Color3,
	IsFlickering: boolean,
	IsBroken: boolean,
	-- Pulsando em vermelho.
	IsAlarm: boolean,
	MaxPause: number,
	NextChange: number,
}

local LightController = {}

local fixtures: { [Instance]: Fixture } = {}
local connections: { [Instance]: { RBXScriptConnection } } = {}
local random = Random.new()
local state = ReplicatedStorage.SessionState
-- Vale para toda luz comum: 1 na base, menos na missão (AmbienceConfig.Lamps).
local strength, reach = 1, 1

local function setLevel(fixture: Fixture, level: number, color: Color3?)
	-- A de emergência e a do alarme trazem a própria cor, e já são fracas.
	fixture.Light.Brightness = fixture.Brightness * level * (if color then 1 else strength)
	;(fixture.Light :: any).Range = fixture.Range * reach
	fixture.Light.Enabled = level > 0
	fixture.Light.Color = color or fixture.LightColor
	fixture.Panel.Color = (color or fixture.Color):Lerp(Color3.new(0.05, 0.06, 0.06), 1 - level)
	fixture.Panel.Material = if level > 0 then Enum.Material.Neon else Enum.Material.SmoothPlastic
end

local function apply(model: Instance)
	local fixture = fixtures[model]
	local mode = model:GetAttribute("Mode")
	local alert = model:GetAttribute("Alert")
	fixture.IsAlarm = alert == "Alarm"
	if fixture.IsAlarm then
		fixture.IsFlickering = false
		setLevel(fixture, 0.8, ALARM_COLOR)
		return
	end
	if model:GetAttribute("Powered") == false and model:GetAttribute("Emergency") then
		fixture.IsFlickering = false
		setLevel(fixture, EMERGENCY_LEVEL, EMERGENCY_COLOR)
		return
	end
	local isOn = model:GetAttribute("Powered") ~= false and mode ~= "Off"
	local isFailing = mode == "Flicker" or alert == "Failing"
	fixture.IsFlickering = isOn and isFailing and not GuiService.ReducedMotionEnabled
	fixture.MaxPause = if alert == "Failing" then FAILING_PAUSE else MAX_PAUSE
	fixture.IsBroken = false
	fixture.NextChange = os.clock() + random:NextNumber(MIN_PAUSE, fixture.MaxPause)
	setLevel(fixture, if not isOn then 0 elseif isFailing and not fixture.IsFlickering then 0.5 else 1)
end

-- Assume a luminária com as peças que ela tem agora. O streaming leva o painel embora e o traz de volta
-- como outra peça, com o brilho original: sem isto, uma sala apagada voltaria acesa.
local function collect(model: Instance)
	local panel = model:FindFirstChild("Panel")
	local light = panel and panel:FindFirstChildWhichIsA("Light")
	if not (panel and panel:IsA("BasePart") and light) or not model:IsDescendantOf(workspace) then
		return
	end
	local current = fixtures[model]
	if not current or current.Light ~= light then
		fixtures[model] = {
			Panel = panel,
			Light = light,
			Brightness = light.Brightness,
			Range = (light :: any).Range,
			Color = panel.Color,
			LightColor = light.Color,
			IsFlickering = false,
			IsBroken = false,
			IsAlarm = false,
			MaxPause = MAX_PAUSE,
			NextChange = 0,
		}
	end
	apply(model)
end

local function onAdded(model: Instance)
	if connections[model] then
		return
	end
	connections[model] = {
		model.AttributeChanged:Connect(function()
			if fixtures[model] then
				apply(model)
			end
		end),
		model.DescendantAdded:Connect(function(descendant)
			if descendant:IsA("Light") or descendant.Name == "Panel" then
				collect(model)
			end
		end),
	}
	collect(model)
end

local function onRemoved(model: Instance)
	fixtures[model] = nil
	for _, connection in connections[model] or {} do
		connection:Disconnect()
	end
	connections[model] = nil
end

local function animate(now: number, eye: Vector3)
	local pulse = 0.55 + 0.45 * math.sin(now * 2 * math.pi / ALARM_SECONDS)
	for _, fixture in fixtures do
		if fixture.IsAlarm then
			if not GuiService.ReducedMotionEnabled then
				setLevel(fixture, pulse, ALARM_COLOR)
			end
		elseif
			fixture.IsFlickering
			and now >= fixture.NextChange
			and (fixture.Panel.Position - eye).Magnitude < ACTIVE_RADIUS
		then
			fixture.IsBroken = not fixture.IsBroken
			setLevel(fixture, if fixture.IsBroken then DIM else 1)
			fixture.NextChange = now
				+ if fixture.IsBroken
					then random:NextNumber(MIN_BREAK, MAX_BREAK)
					else random:NextNumber(MIN_PAUSE, fixture.MaxPause)
		end
	end
end

function LightController.Start()
	CollectionService:GetInstanceAddedSignal(Tags.LightFixture):Connect(onAdded)
	CollectionService:GetInstanceRemovedSignal(Tags.LightFixture):Connect(onRemoved)
	for _, model in CollectionService:GetTagged(Tags.LightFixture) do
		onAdded(model)
	end
	local function updateStrength()
		local lamps = AmbienceConfig.Lamps
		local isMission = state:GetAttribute(SessionAttributes.ServerRole) == "Mission"
		local isPowered = state:GetAttribute(SessionAttributes.IsPowered) == true
		strength = if not isMission then 1 elseif isPowered then lamps.Powered else lamps.Reserve
		reach = if isMission then lamps.Range else 1
		for model in fixtures do
			apply(model)
		end
	end
	state:GetAttributeChangedSignal(SessionAttributes.ServerRole):Connect(updateStrength)
	state:GetAttributeChangedSignal(SessionAttributes.IsPowered):Connect(updateStrength)
	updateStrength()
	while true do
		local camera = workspace.CurrentCamera
		if camera then
			animate(os.clock(), camera.CFrame.Position)
		end
		task.wait(TICK_SECONDS)
	end
end

return LightController
