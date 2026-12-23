--!strict
--[[
	Espectador: quem foi eliminado ou já embarcou acompanha os colegas que continuam no mapa, em
	terceira pessoa. O servidor é avisado de quem está sendo visto, para carregar o mapa em volta.
]]
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Create = require(script.Parent.Parent.UI.Create)
local Life = require(script.Parent.Parent.Core.Life)
local Network = require(script.Parent.Parent.Core.Network)
local Screen = require(script.Parent.Parent.UI.Screen)
local ScreenScale = require(script.Parent.Parent.UI.ScreenScale)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

local ACTION = "SpectateNext"
local UPDATE_SECONDS = 0.2
local CAMERA_DISTANCE = 9
-- O servidor aceita poucas trocas por segundo.
local MIN_SWITCH_SECONDS = 0.25

local SpectatorController = {}

local localPlayer = Players.LocalPlayer
local target: Player? = nil
local isActive = false
local switchedAt = 0
local original = {
	CameraMode = localPlayer.CameraMode,
	Min = localPlayer.CameraMinZoomDistance,
	Max = localPlayer.CameraMaxZoomDistance,
}
local nameLabel: TextLabel
local gui: ScreenGui

-- Quem está sendo acompanhado agora, se houver.
function SpectatorController.getTarget(): Player?
	return target
end

local function watch(player: Player?)
	target = player
	nameLabel.Text = if player then player.DisplayName else ""
	if player then
		Network.fire("Spectate", player.UserId)
	end
end

function SpectatorController.next()
	local teammates = Life.getActiveTeammates()
	if not isActive or #teammates == 0 or os.clock() - switchedAt < MIN_SWITCH_SECONDS then
		return
	end
	switchedAt = os.clock()
	local index = if target then table.find(teammates, target) or 0 else 0
	watch(teammates[index % #teammates + 1])
end

local function setActive(shouldBeActive: boolean)
	if isActive == shouldBeActive then
		return
	end
	isActive = shouldBeActive
	gui.Enabled = isActive
	if not isActive then
		watch(nil)
		ContextActionService:UnbindAction(ACTION)
		localPlayer.CameraMode = original.CameraMode
		localPlayer.CameraMinZoomDistance = original.Min
		localPlayer.CameraMaxZoomDistance = original.Max
		return
	end
	localPlayer.CameraMode = Enum.CameraMode.Classic
	-- O máximo primeiro: o mínimo não pode passar dele.
	localPlayer.CameraMaxZoomDistance = math.max(original.Max, CAMERA_DISTANCE)
	localPlayer.CameraMinZoomDistance = CAMERA_DISTANCE
	localPlayer.CameraMaxZoomDistance = CAMERA_DISTANCE
	ContextActionService:BindAction(ACTION, function(_, inputState: Enum.UserInputState)
		if inputState == Enum.UserInputState.Begin and not Screen.isAnyOpen() then
			SpectatorController.next()
		end
		return Enum.ContextActionResult.Pass
	end, true, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR1)
	ContextActionService:SetTitle(ACTION, Texts.Life.NextButton)
end

local function update()
	local teammates = Life.getActiveTeammates()
	local isOut = Life.isEliminated(localPlayer) or Life.isExtracted(localPlayer)
	-- O corpo de quem acabou de morrer ainda fica alguns segundos no mapa.
	setActive(Life.isPlaying() and isOut and localPlayer.Character == nil and #teammates > 0)
	if not isActive then
		return
	end
	if not target or not table.find(teammates, target) then
		watch(teammates[1])
	end
	local character = target and target.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and workspace.CurrentCamera.CameraSubject ~= humanoid then
		workspace.CurrentCamera.CameraSubject = humanoid
	end
end

function SpectatorController.Start()
	local function label(size: number, font: Font, color: Color3, order: number): TextLabel
		return Create("TextLabel", {
			LayoutOrder = order,
			Size = UDim2.fromOffset(500, size + 7),
			BackgroundTransparency = 1,
			FontFace = font,
			TextSize = size,
			TextColor3 = color,
			TextStrokeColor3 = Theme.Ink,
			TextStrokeTransparency = 0.4,
			Text = "",
		})
	end
	local title = label(15, Theme.Label, Theme.LightMuted, 1)
	title.Text = Texts.Life.Spectating
	nameLabel = label(28, Theme.Label, Theme.Light, 2)
	nameLabel.Name = "Target"
	local hint = label(16, Theme.Body, Theme.LightMuted, 3)
	hint.Text = if UserInputService.MouseEnabled then Texts.Life.SpectateHint else ""
	local panel = Create("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -28),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
	}, {
		Create("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		title,
		nameLabel,
		hint,
	})
	ScreenScale.attach(panel)
	gui = Create("ScreenGui", {
		Name = "Spectator",
		Enabled = false,
		ResetOnSpawn = false,
		Parent = localPlayer:WaitForChild("PlayerGui"),
	}, { panel })
	while true do
		update()
		task.wait(UPDATE_SECONDS)
	end
end

return SpectatorController
