--!strict
-- Efeitos visuais: o tom frio da missão, clarão vermelho nas bordas ao sofrer dano, perda de cor com a contaminação e o
-- tom vermelho do alarme da extração.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local AmbienceConfig = require(ReplicatedStorage.Configurations.AmbienceConfig)
local CharacterConfig = require(ReplicatedStorage.Configurations.CharacterConfig)
local Create = require(script.Parent.Parent.UI.Create)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Theme = require(script.Parent.Parent.UI.Theme)

-- O clarão cresce com o dano, até este valor de dano em um só golpe.
local FLASH_FULL_DAMAGE = 50
local FLASH_WEAKEST, FLASH_STRONGEST = 0.75, 0.3
local FLASH_FADE = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local CONTAMINATION_FADE = TweenInfo.new(0.5)
-- Com a contaminação no máximo.
local SICK_TINT = Color3.fromRGB(206, 220, 150)
local SICK_SATURATION = -0.55

-- Uma pulsação completa do alarme leva o dobro disto: lenta, para não incomodar.
local ALARM_PULSE = TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
local ALARM_TINT = Color3.fromRGB(255, 176, 166)

local EffectsController = {}

local localPlayer = Players.LocalPlayer

-- Quatro faixas em degradê, uma em cada borda da tela. Cada uma é animada sozinha: um CanvasGroup
-- ignora a própria transparência quando a qualidade gráfica é baixa.
local function createVignette(): { Instance }
	local function edge(name: string, size: UDim2, position: UDim2, rotation: number): Instance
		return Create("Frame", {
			Name = name,
			BackgroundColor3 = Theme.Danger,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = size,
			Position = position,
		}, {
			Create("UIGradient", {
				Rotation = rotation,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.4, 0.65),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
		})
	end
	local edges = {
		edge("Left", UDim2.fromScale(0.12, 1), UDim2.fromScale(0, 0), 0),
		edge("Right", UDim2.fromScale(0.12, 1), UDim2.fromScale(0.88, 0), 180),
		edge("Top", UDim2.fromScale(1, 0.15), UDim2.fromScale(0, 0), 90),
		edge("Bottom", UDim2.fromScale(1, 0.15), UDim2.fromScale(0, 0.85), -90),
	}
	Create("ScreenGui", {
		Name = "Effects",
		ResetOnSpawn = false,
		DisplayOrder = -1,
		IgnoreGuiInset = true,
		Parent = localPlayer:WaitForChild("PlayerGui"),
	}, edges)
	return edges
end

function EffectsController.Start()
	local vignette = createVignette()
	local lastHealth = (localPlayer:GetAttribute(SessionAttributes.Health) :: number?) or 0
	localPlayer:GetAttributeChangedSignal(SessionAttributes.Health):Connect(function()
		local health = (localPlayer:GetAttribute(SessionAttributes.Health) :: number?) or 0
		if health < lastHealth then
			local strength = math.min(1, (lastHealth - health) / FLASH_FULL_DAMAGE)
			for _, edge in vignette :: { any } do
				edge.BackgroundTransparency = FLASH_WEAKEST + (FLASH_STRONGEST - FLASH_WEAKEST) * strength
				TweenService:Create(edge, FLASH_FADE, { BackgroundTransparency = 1 }):Play()
			end
		end
		lastHealth = health
	end)

	local correction = Create("ColorCorrectionEffect", { Name = "Contamination", Parent = Lighting })
	local function updateContamination()
		local value = (localPlayer:GetAttribute(SessionAttributes.Contamination) :: number?) or 0
		local severity = value / CharacterConfig.Contamination.Max
		TweenService:Create(correction, CONTAMINATION_FADE, {
			TintColor = Color3.new(1, 1, 1):Lerp(SICK_TINT, severity),
			Saturation = SICK_SATURATION * severity,
		}):Play()
	end
	localPlayer:GetAttributeChangedSignal(SessionAttributes.Contamination):Connect(updateContamination)
	updateContamination()

	local state = ReplicatedStorage.SessionState
	local grade = Create("ColorCorrectionEffect", { Name = "Grade", Enabled = false, Parent = Lighting })
	for name, value in AmbienceConfig.Grade :: { [string]: any } do
		grade[name] = value
	end
	local function updateGrade()
		grade.Enabled = state:GetAttribute(SessionAttributes.ServerRole) == "Mission"
	end
	state:GetAttributeChangedSignal(SessionAttributes.ServerRole):Connect(updateGrade)
	updateGrade()

	local alarm = Create("ColorCorrectionEffect", { Name = "Alarm", Enabled = false, Parent = Lighting })
	local pulse = TweenService:Create(alarm, ALARM_PULSE, { TintColor = ALARM_TINT })
	local function updateAlarm()
		local phase = state:GetAttribute(SessionAttributes.MissionPhase)
		alarm.Enabled = phase == "Extracting" or phase == "Boarding"
		alarm.TintColor = if GuiService.ReducedMotionEnabled then ALARM_TINT else Color3.new(1, 1, 1)
		if alarm.Enabled and not GuiService.ReducedMotionEnabled then
			pulse:Play()
		else
			pulse:Cancel()
		end
	end
	state:GetAttributeChangedSignal(SessionAttributes.MissionPhase):Connect(updateAlarm)
	updateAlarm()
end

return EffectsController
