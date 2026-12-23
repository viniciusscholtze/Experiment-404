--!strict
--[[
	Armas no cliente: comandos de disparar e recarregar, mira, recuo e o desenho dos disparos de
	todos. O recuo e a mira respondem na hora; o que foi atingido vem do servidor.
]]
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Create = require(script.Parent.Parent.UI.Create)
local InventoryController = require(script.Parent.InventoryController)
local Life = require(script.Parent.Parent.Core.Life)
local Network = require(script.Parent.Parent.Core.Network)
local Screen = require(script.Parent.Parent.UI.Screen)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Texts = require(ReplicatedStorage.Configurations.Texts)
local Theme = require(script.Parent.Parent.UI.Theme)
local ViewmodelController = require(script.Parent.ViewmodelController)
local WeaponConfig = require(ReplicatedStorage.Configurations.WeaponConfig)

local FIRE, RELOAD = "FireWeapon", "ReloadWeapon"
-- Do centro até o começo de cada traço, em pixels, por grau de desvio.
local GAP, GAP_PER_DEGREE = 4, 5
local MOVING_SPEED = 2
local MARKER_SECONDS = 0.22
local TRACER_FADE = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local FLASH_SECONDS = 0.07
local SPARK_SECONDS = 0.25

local WeaponController = {}

local localPlayer = Players.LocalPlayer
local crosshair: Frame
local lines: { Frame } = {}
local marker: Frame
local readyAt = 0
local markerUntil = 0
local gap = GAP

local function getWeapon(): (string?, WeaponConfig.Weapon?)
	-- Quem foi derrubado não segura nada.
	if Life.isDowned(localPlayer) then
		return nil, nil
	end
	local itemId = InventoryController.getSelectedItem()
	return itemId, if itemId then WeaponConfig[itemId] else nil
end

function WeaponController.reload()
	local _, weapon = getWeapon()
	if weapon and localPlayer:GetAttribute(SessionAttributes.IsReloading) ~= true then
		Network.fire("ReloadWeapon")
	end
end

function WeaponController.fire()
	local _, weapon = getWeapon()
	local now = os.clock()
	if
		not weapon
		or Screen.isAnyOpen()
		or now < readyAt
		or localPlayer:GetAttribute(SessionAttributes.IsReloading) == true
	then
		return
	end
	if InventoryController.getSelectedCharge() < 1 then
		-- Vazia, o clique recarrega.
		WeaponController.reload()
		return
	end
	readyAt = now + weapon.FireSeconds
	Network.fire("FireWeapon", workspace.CurrentCamera.CFrame.LookVector)
	ViewmodelController.kick(weapon.Recoil)
	gap += weapon.Recoil * GAP_PER_DEGREE
end

local function updateActions()
	ContextActionService:UnbindAction(FIRE)
	ContextActionService:UnbindAction(RELOAD)
	local _, weapon = getWeapon()
	crosshair.Visible = weapon ~= nil
	if not weapon then
		return
	end
	local function bind(name: string, title: string, run: () -> (), ...: Enum.KeyCode | Enum.UserInputType)
		ContextActionService:BindAction(name, function(_, inputState: Enum.UserInputState)
			if inputState == Enum.UserInputState.Begin then
				run()
			end
			return Enum.ContextActionResult.Pass
		end, true, ...)
		ContextActionService:SetTitle(name, title)
	end
	bind(FIRE, Texts.Hud.FireButton, WeaponController.fire, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2)
	bind(RELOAD, Texts.Hud.ReloadButton, WeaponController.reload, Enum.KeyCode.R, Enum.KeyCode.ButtonY)
end

local function createEffect(position: Vector3, size: number, color: Color3, range: number): Part
	local part = Create("Part", {
		Name = "ShotEffect",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Shape = Enum.PartType.Ball,
		Material = Enum.Material.Neon,
		Color = color,
		Size = Vector3.one * size,
		CFrame = CFrame.new(position),
		Parent = workspace.CurrentCamera,
	}, {
		Create("PointLight", { Color = color, Range = range, Brightness = 1.6 }),
	})
	return part
end

local function drawShot(userId: number, itemId: string, finish: Vector3, kind: string)
	local weapon = WeaponConfig[itemId]
	local shooter = Players:GetPlayerByUserId(userId)
	local start: Vector3? = nil
	if shooter == localPlayer then
		start = ViewmodelController.getMuzzle()
		if kind == "Body" or kind == "WeakSpot" then
			markerUntil = os.clock() + MARKER_SECONDS
			for _, line in marker:GetChildren() do
				if line:IsA("Frame") then
					line.BackgroundColor3 = if kind == "WeakSpot" then Theme.Danger else Theme.Light
				end
			end
		end
	else
		local held = shooter and shooter.Character and shooter.Character:FindFirstChild("HeldItem")
		local muzzle = held and held:FindFirstChild("Muzzle")
		start = if muzzle and muzzle:IsA("BasePart") then muzzle.Position else nil
	end
	if not weapon then
		return
	end
	if start then
		local length = (finish - start).Magnitude
		local tracer = Create("Part", {
			Name = "ShotEffect",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Material = Enum.Material.Neon,
			Color = weapon.Color,
			Transparency = 0.25,
			Size = Vector3.new(0.05, 0.05, length),
			CFrame = CFrame.lookAt((start + finish) / 2, finish + Vector3.new(0, 1e-3, 0)),
			Parent = workspace.CurrentCamera,
		})
		TweenService:Create(tracer, TRACER_FADE, { Transparency = 1 }):Play()
		task.delay(TRACER_FADE.Time, tracer.Destroy, tracer)
		task.delay(FLASH_SECONDS, game.Destroy, createEffect(start, 0.18, weapon.Color, 12))
	end
	if kind ~= "None" then
		task.delay(SPARK_SECONDS, game.Destroy, createEffect(finish, if kind == "Wall" then 0.2 else 0.4, weapon.Color, 7))
	end
end

local function step(dt: number)
	marker.Visible = os.clock() < markerUntil
	local _, weapon = getWeapon()
	if not weapon then
		return
	end
	local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
	local isMoving = root ~= nil
		and root:IsA("BasePart")
		and (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude > MOVING_SPEED
	local target = GAP + GAP_PER_DEGREE * (if isMoving then weapon.MovingSpread else weapon.Spread)
	gap += (target - gap) * (1 - math.exp(-10 * dt))
	local isReloading = localPlayer:GetAttribute(SessionAttributes.IsReloading) == true
	for index, line in lines do
		local angle = (index - 1) * math.pi / 2
		line.Position = UDim2.new(0.5, math.round(math.cos(angle) * (gap + 4)), 0.5, math.round(math.sin(angle) * (gap + 4)))
		line.BackgroundTransparency = if isReloading then 0.8 else 0.15
	end
end

local function createLine(size: UDim2, rotation: number): Frame
	return Create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size,
		Rotation = rotation,
		BackgroundColor3 = Theme.Light,
		BorderSizePixel = 0,
	})
end

function WeaponController.Init()
	for index = 1, 4 do
		lines[index] = createLine(if index % 2 == 1 then UDim2.fromOffset(8, 2) else UDim2.fromOffset(2, 8), 0)
	end
	crosshair = Create("Frame", {
		Name = "Crosshair",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
	}, lines :: { any })
	marker = Create("Frame", {
		Name = "HitMarker",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(24, 24),
		BackgroundTransparency = 1,
		Visible = false,
	}, { createLine(UDim2.fromOffset(22, 2), 45), createLine(UDim2.fromOffset(22, 2), -45) })
	InventoryController.SelectionChanged:connect(updateActions)
	localPlayer:GetAttributeChangedSignal(SessionAttributes.LifeState):Connect(updateActions)
end

function WeaponController.Start()
	Create("ScreenGui", {
		Name = "WeaponUI",
		ResetOnSpawn = false,
		-- A mira fica no centro exato da câmera.
		ScreenInsets = Enum.ScreenInsets.None,
		Parent = localPlayer:WaitForChild("PlayerGui"),
	}, { crosshair, marker })
	Network.on("ShotFired", drawShot)
	RunService.RenderStepped:Connect(step)
	updateActions()
end

return WeaponController
