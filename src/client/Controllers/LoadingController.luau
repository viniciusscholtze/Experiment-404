--!strict
--[[
	Tela de carregamento da missão. Cobre a construção do mapa e os primeiros segundos dentro dele,
	em que o Roblox ainda calcula as luzes e tudo aparece escuro.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Create = require(script.Parent.Parent.UI.Create)
local MissionConfig = require(ReplicatedStorage.Configurations.MissionConfig)
local Screen = require(script.Parent.Parent.UI.Screen)
local ScreenScale = require(script.Parent.Parent.UI.ScreenScale)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

-- Depois de o personagem surgir.
local LIGHT_SECONDS = 4
local FADE = TweenInfo.new(1)

local LoadingController = {}

local localPlayer = Players.LocalPlayer
local state = ReplicatedStorage.SessionState

local function label(size: number, color: Color3, y: number, height: number): TextLabel
	return Create("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, y),
		Size = UDim2.new(1, 0, 0, height),
		BackgroundTransparency = 1,
		FontFace = Theme.Label,
		TextSize = size,
		TextColor3 = color,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = "",
	})
end

function LoadingController.Start()
	local title = label(34, Theme.Light, 0, 44)
	local briefing = label(19, Theme.LightMuted, 60, 80)
	briefing.FontFace = Theme.Body
	local status = label(16, Theme.Energy, 170, 24)
	local content = Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(640, 200),
		BackgroundTransparency = 1,
	}, { title, briefing, status })
	ScreenScale.attach(content)
	local cover = Create("Frame", {
		Name = "Cover",
		BackgroundColor3 = Theme.Ink,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, { content })
	local gui = Create("ScreenGui", {
		Name = "Loading",
		Enabled = false,
		ResetOnSpawn = false,
		DisplayOrder = 100,
		IgnoreGuiInset = true,
		Parent = localPlayer:WaitForChild("PlayerGui"),
	}, { cover })

	-- Muda a cada exibição; uma animação antiga percebe que não vale mais.
	local showing = 0

	local function hide(current: number)
		while not localPlayer.Character do
			localPlayer.CharacterAdded:Wait()
		end
		task.wait(LIGHT_SECONDS)
		if showing ~= current then
			return
		end
		content.Visible = false
		local fade = TweenService:Create(cover, FADE, { BackgroundTransparency = 1 })
		fade:Play()
		fade.Completed:Wait()
		if showing == current then
			gui.Enabled = false
		end
	end

	local function show()
		showing += 1
		local current = showing
		local mission = MissionConfig.Missions[(state:GetAttribute(SessionAttributes.MissionId) or "") :: string]
		title.Text = if mission then mission.Title else ""
		briefing.Text = if mission then mission.Briefing else ""
		Screen.closeAny()
		content.Visible = true
		cover.BackgroundTransparency = 0
		gui.Enabled = true
		local dots = 0
		while showing == current and state:GetAttribute(SessionAttributes.MissionPhase) == "Preparing" do
			status.Text = Texts.Mission.Loading .. string.rep(".", dots)
			dots = (dots + 1) % 4
			task.wait(0.4)
		end
		if showing == current then
			hide(current)
		end
	end

	state:GetAttributeChangedSignal(SessionAttributes.MissionPhase):Connect(function()
		if state:GetAttribute(SessionAttributes.MissionPhase) == "Preparing" then
			show()
		end
	end)
	-- Quem chega com a missão já em andamento também espera as luzes.
	if state:GetAttribute(SessionAttributes.MissionPhase) then
		show()
	end
end

return LoadingController
