--!strict
-- Tela do detector de movimento, enquanto ele está na mão: um radar com quem se mexe por perto. As
-- leituras vêm do servidor; o radar só as gira conforme a câmera.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Create = require(script.Parent.Parent.UI.Create)
local EquipmentConfig = require(ReplicatedStorage.Configurations.EquipmentConfig)
local Network = require(script.Parent.Parent.Core.Network)
local Panel = require(script.Parent.Parent.UI.Panel)
local ScreenScale = require(script.Parent.Parent.UI.ScreenScale)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)

local SIZE = 168
local MARGIN = 28
local BLIP = 11

local DetectorController = {}

local localPlayer = Players.LocalPlayer

type Blip = { Frame: Frame, Offset: Vector3 }

local function circle(diameter: number, transparency: number, stroke: number): Frame
	return Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(diameter, diameter),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = transparency,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Panel.stroke(Theme.Energy, stroke),
	})
end

function DetectorController.Start()
	local dial = circle(SIZE, 0.35, 0.3)
	dial.Name = "Dial"
	circle(SIZE * 2 / 3, 1, 0.7).Parent = dial
	circle(SIZE / 3, 1, 0.7).Parent = dial
	-- O próprio jogador, no centro; para cima é à frente dele.
	Create("Frame", {
		Name = "Self",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(4, 10),
		BackgroundColor3 = Theme.Light,
		BorderSizePixel = 0,
		Parent = dial,
	})
	dial.AnchorPoint = Vector2.zero
	dial.Position = UDim2.fromOffset(0, 22)
	local title = Panel.line(Texts.Hud.Detector, 14, Theme.Energy)
	title.Name = "Title"
	local panel = Create("Frame", {
		Name = "Detector",
		-- Acima do detector, que ocupa o canto de baixo.
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -MARGIN, 0.45, 0),
		Size = UDim2.fromOffset(SIZE, SIZE + 22),
		BackgroundTransparency = 1,
		Visible = false,
	}, { title, dial })
	ScreenScale.attach(panel)
	Create("ScreenGui", {
		Name = "DetectorUI",
		ResetOnSpawn = false,
		Parent = localPlayer:WaitForChild("PlayerGui"),
	}, { panel })

	local blips: { Blip } = {}
	local pingAt = 0
	local function clear()
		for _, blip in blips do
			blip.Frame:Destroy()
		end
		table.clear(blips)
	end
	local function update()
		panel.Visible = localPlayer.Character ~= nil
			and localPlayer:GetAttribute(SessionAttributes.HeldItem) == "MotionDetector"
		if not panel.Visible then
			clear()
		end
	end
	localPlayer:GetAttributeChangedSignal(SessionAttributes.HeldItem):Connect(update)
	localPlayer:GetPropertyChangedSignal("Character"):Connect(update)
	update()

	Network.on("DetectorPing", function(offsets: { Vector3 })
		clear()
		pingAt = os.clock()
		if not panel.Visible then
			return
		end
		for _, offset in offsets do
			local frame = circle(BLIP, 0, 1)
			frame.Name = "Blip"
			frame.BackgroundColor3 = Theme.Danger
			frame.Parent = dial
			table.insert(blips, { Frame = frame, Offset = offset })
		end
	end)
	RunService.RenderStepped:Connect(function()
		if #blips == 0 then
			return
		end
		local look = workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)
		if look.Magnitude < 1e-3 then
			return
		end
		local forward = look.Unit
		local right = forward:Cross(Vector3.yAxis)
		-- Cada leitura vai sumindo até a seguinte; sem novas, o radar fica vazio.
		local age = (os.clock() - pingAt) / EquipmentConfig.Detector.PingSeconds
		for _, blip in blips do
			local scale = 0.5 / EquipmentConfig.Detector.Range
			blip.Frame.Position = UDim2.fromScale(
				0.5 + blip.Offset:Dot(right) * scale,
				0.5 - blip.Offset:Dot(forward) * scale
			)
			blip.Frame.BackgroundTransparency = math.clamp(age * 0.7, 0, 1)
		end
	end)
end

return DetectorController
