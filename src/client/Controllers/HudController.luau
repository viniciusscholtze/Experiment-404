--!strict
--[[
	HUD da missão: vida, energia e contaminação. Só lê os atributos que o servidor publica no
	Player. A contaminação aparece apenas quando existe.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local CharacterConfig = require(ReplicatedStorage.Configurations.CharacterConfig)
local Create = require(script.Parent.Parent.UI.Create)
local Meter = require(script.Parent.Parent.UI.Meter)
local ScreenScale = require(script.Parent.Parent.UI.ScreenScale)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

-- Abaixo desta fração, a vida fica vermelha.
local LOW_HEALTH = 0.3
local MARGIN = 28

local HudController = {}

local localPlayer = Players.LocalPlayer

local function read(name: string, default: number): number
	return (localPlayer:GetAttribute(name) :: number?) or default
end

local function watch(names: { string }, update: () -> ())
	for _, name in names do
		localPlayer:GetAttributeChangedSignal(name):Connect(update)
	end
	update()
end

function HudController.Start()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)

	local health = Meter.new(Texts.Hud.Health, Theme.Health, 2)
	local energy = Meter.new(Texts.Hud.Energy, Theme.Energy, 3)
	local contamination = Meter.new(Texts.Hud.Contamination, Theme.Contamination, 1)
	health.Frame.Name, energy.Frame.Name, contamination.Frame.Name = "Health", "Energy", "Contamination"

	-- No toque, o canto de baixo é do direcional.
	local isTop = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local vertical = if isTop then 0 else 1
	local panel = Create("Frame", {
		Name = "Vitals",
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY,
		AnchorPoint = Vector2.new(0, vertical),
		Position = UDim2.new(0, MARGIN, vertical, if isTop then MARGIN else -MARGIN),
	}, {
		Create("UIListLayout", {
			Padding = UDim.new(0, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		health.Frame,
		energy.Frame,
		contamination.Frame,
	})
	ScreenScale.attach(panel)
	Create("ScreenGui", {
		Name = "MissionHUD",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = localPlayer:WaitForChild("PlayerGui"),
	}, { panel })

	-- Sem personagem (carregando, embarcado), não há o que medir.
	local function updateVisibility()
		panel.Visible = localPlayer.Character ~= nil
	end
	localPlayer:GetPropertyChangedSignal("Character"):Connect(updateVisibility)
	updateVisibility()

	watch({ SessionAttributes.Health, SessionAttributes.MaxHealth }, function()
		local max = read(SessionAttributes.MaxHealth, CharacterConfig.MaxHealth)
		local value = read(SessionAttributes.Health, max)
		health:set(value, max)
		health:setColor(if value / max < LOW_HEALTH then Theme.Danger else Theme.Health)
	end)
	watch({ SessionAttributes.Energy, SessionAttributes.EnergyLimit, SessionAttributes.IsExhausted }, function()
		local max = CharacterConfig.Energy.Max
		energy:set(read(SessionAttributes.Energy, max), max, read(SessionAttributes.EnergyLimit, max))
		local isExhausted = localPlayer:GetAttribute(SessionAttributes.IsExhausted) == true
		energy:setColor(if isExhausted then Theme.Danger else Theme.Energy)
	end)
	watch({ SessionAttributes.Contamination }, function()
		local value = read(SessionAttributes.Contamination, 0)
		contamination:set(value, CharacterConfig.Contamination.Max)
		contamination.Frame.Visible = value > 0
	end)
end

return HudController
