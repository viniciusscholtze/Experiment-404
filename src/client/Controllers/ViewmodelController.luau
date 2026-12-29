--!strict
--[[
	O que se vê das próprias mãos, em primeira pessoa: uma cópia do item à frente da câmera, segurada
	por mãos enluvadas. Balança ao andar, recua ao disparar e, na recarga, a mão esquerda traz a carga
	até a arma. Os outros jogadores veem a cópia do HeldItemService.
]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AgentConfig = require(ReplicatedStorage.Configurations.AgentConfig)
local ClassStats = require(ReplicatedStorage.Modules.ClassStats)
local GripConfig = require(ReplicatedStorage.Configurations.GripConfig)
local ItemModels = require(ReplicatedStorage.Modules.ItemModels)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local WeaponConfig = require(ReplicatedStorage.Configurations.WeaponConfig)

local BIND_NAME = "ExperimentViewmodel"
local REST = CFrame.new(0.72, -0.62, -1.75)
-- Menor que no mundo: no tamanho real, tão perto da câmera, o item taparia a tela.
local SCALE = 0.5
-- De onde o item sobe ao ser sacado.
local LOWERED = CFrame.new(0, -1.3, 0.3) * CFrame.Angles(math.rad(-35), 0, 0)
-- Na recarga, a arma desce um pouco e vira o lado para quem a segura.
local RELOADING = CFrame.new(-0.12, -0.02, 0.1) * CFrame.Angles(math.rad(14), math.rad(16), math.rad(-24))
local RAISE_RESPONSE = 9
local RELOAD_RESPONSE = 8
local RECOIL_RESPONSE = 11
local SWAY = 0.05

-- No quadro de uma mão, onde o antebraço começa; e os cotovelos, fora da tela, no quadro da câmera.
local WRIST = Vector3.new(0.18, -0.1, 0.42)
local ELBOWS = { Right = Vector3.new(1.25, -1.5, -0.35), Left = Vector3.new(-1.05, -1.5, -0.45) }

-- A mão esquerda durante a recarga, a partir do centro da arma: busca a carga e a encaixa.
local FETCH = CFrame.new(-1.5, -2.6, 0.9) * CFrame.Angles(math.rad(-30), 0, math.rad(20))
local INSERT = CFrame.new(-0.42, -0.62, -0.1) * CFrame.Angles(math.rad(-10), 0, math.rad(-30))

-- Peças que se movem juntas, com o lugar de cada uma em relação ao centro do modelo.
type Group = { Parts: { BasePart }, Offsets: { CFrame } }
type Hand = { Glove: Group, Sleeve: Group, IsLeft: boolean }

-- A cor da luva em assets/Hands.rbxm (tools/map/Hands.luau).
local GLOVE_COLOR = Color3.fromRGB(58, 64, 66)

local ViewmodelController = {}

local localPlayer = Players.LocalPlayer
local model: Model? = nil
local shownItem: string? = nil
local hands: { [string]: Hand } = {}
-- A carga na mão esquerda, só durante a recarga.
local cell: Model? = nil
local cellGroup: Group? = nil
local itemGroup: Group = { Parts = {}, Offsets = {} }
-- Todas as peças do quadro e onde cada uma fica: movidas de uma vez, custam bem menos.
local movedParts: { BasePart } = {}
local movedFrames: { CFrame } = {}
-- 0 guardado, 1 na mão.
local raised = 0
-- 0 pronto, 1 recarregando.
local reloading = 0
local reloadStarted = 0
-- Recuo do último disparo, em graus, voltando a zero.
local kick = 0
local phase = 0

local function damp(response: number, dt: number): number
	return 1 - math.exp(-response * dt)
end

local function prepare(copy: Model, parent: Instance): Group
	copy:ScaleTo(SCALE)
	local group: Group = { Parts = {}, Offsets = {} }
	local toPivot = copy:GetPivot():Inverse()
	for _, part in copy:GetDescendants() do
		if part:IsA("BasePart") then
			part.CastShadow = false
			table.insert(group.Parts, part)
			table.insert(group.Offsets, toPivot * part.CFrame)
		end
	end
	copy.Parent = parent
	return group
end

local function place(group: Group, frame: CFrame)
	for index, part in group.Parts do
		table.insert(movedParts, part)
		table.insert(movedFrames, frame * group.Offsets[index])
	end
end

-- Luvas e mangas da cor do uniforme escolhido. O modelo vem com as do padrão.
local function tint(model: Model, from: Color3, to: Color3)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Color == from then
			part.Color = to
		end
	end
end

local function addHand(side: string, parent: Instance)
	local source = ReplicatedStorage.Assets.Hands
	local glove = (source:FindFirstChild(side) :: Model):Clone()
	local sleeve = (source:FindFirstChild("Sleeve") :: Model):Clone()
	local suitId = localPlayer:GetAttribute(SessionAttributes.Suit) :: string?
	if suitId and suitId ~= AgentConfig.DefaultSuit then
		local suit = AgentConfig.getSuit(suitId)
		tint(sleeve, AgentConfig.getSuit(nil).Suit, suit.Suit)
		tint(glove, GLOVE_COLOR, suit.Glove)
	end
	local band = sleeve:FindFirstChild("Band") :: BasePart
	band.Color = AgentConfig.getColor(localPlayer:GetAttribute(SessionAttributes.AgentNumber) :: number?)
	hands[side] = { Glove = prepare(glove, parent), Sleeve = prepare(sleeve, parent), IsLeft = side == "Left" }
end

local function show(itemId: string?)
	if model then
		model:Destroy()
		model = nil
	end
	table.clear(hands)
	cell, cellGroup = nil, nil
	shownItem = itemId
	raised, reloading, kick = 0, 0, 0
	if not itemId then
		return
	end
	local copy = ItemModels.cloneForDisplay(itemId)
	copy.Name = "Viewmodel"
	itemGroup = prepare(copy, workspace.CurrentCamera)
	model = copy
	addHand("Right", copy)
	if GripConfig[itemId].Left or WeaponConfig[itemId] then
		addHand("Left", copy)
	end
end

-- frame: o quadro da mão, já na escala da primeira pessoa.
local function placeHand(hand: Hand, frame: CFrame, camera: CFrame)
	place(hand.Glove, frame)
	local offset = if hand.IsLeft then WRIST * Vector3.new(-1, 1, 1) else WRIST
	local wrist = frame * (offset * SCALE)
	local elbow = camera * (if hand.IsLeft then ELBOWS.Left else ELBOWS.Right)
	-- A manga cresce para +Z: a frente dela aponta para longe do cotovelo.
	place(hand.Sleeve, CFrame.lookAt(wrist, wrist * 2 - elbow))
end

local function scaled(frame: CFrame): CFrame
	return CFrame.new(frame.Position * SCALE) * frame.Rotation
end

local function setCell(ammo: string?)
	if ammo and not cell and model then
		local copy = ItemModels.cloneForDisplay(ammo)
		copy.Name = "Cell"
		cell, cellGroup = copy, prepare(copy, model)
	elseif not ammo and cell then
		cell:Destroy()
		cell, cellGroup = nil, nil
	end
end

-- Onde está a mão esquerda: no apoio da arma, ou indo e vindo com a carga.
local function getLeftGrip(itemId: string): CFrame
	local rest = GripConfig[itemId].Left
	local weapon = WeaponConfig[itemId]
	if not weapon or reloading < 0.01 then
		return rest or FETCH
	end
	local progress = math.clamp((os.clock() - reloadStarted) / (weapon.ReloadSeconds * ClassStats.get(localPlayer, "ReloadTime")), 0, 1)
	-- Desce para buscar, sobe com a carga, encaixa e solta.
	local reach = math.clamp((progress - 0.25) / 0.35, 0, 1)
	reach = reach * reach * (3 - 2 * reach)
	setCell(if reach > 0 and progress < 0.78 then weapon.Ammo else nil)
	local moving = FETCH:Lerp(INSERT, reach)
	local home = rest or FETCH
	local away = math.clamp(math.min(progress / 0.2, (1 - progress) / 0.18), 0, 1)
	return home:Lerp(moving, away)
end

local function step(dt: number)
	local current, itemId = model, shownItem
	local camera = workspace.CurrentCamera
	if not current or not itemId or not camera then
		return
	end
	local isReloading = localPlayer:GetAttribute(SessionAttributes.IsReloading) == true
	if isReloading and reloading < 0.01 then
		reloadStarted = os.clock()
	end
	raised += (1 - raised) * damp(RAISE_RESPONSE, dt)
	reloading += ((if isReloading then 1 else 0) - reloading) * damp(RELOAD_RESPONSE, dt)
	kick -= kick * damp(RECOIL_RESPONSE, dt)

	local sway = CFrame.identity
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") and not GuiService.ReducedMotionEnabled then
		local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		phase += speed * dt * 0.55
		local strength = math.min(1, speed / 16) * SWAY
		sway = CFrame.new(math.sin(phase) * strength, -math.abs(math.cos(phase)) * strength, 0)
	end
	local pivot = camera.CFrame
		* REST
		* sway
		* LOWERED:Lerp(CFrame.identity, raised)
		* CFrame.identity:Lerp(RELOADING, reloading)
		* CFrame.new(0, 0, kick * 0.06)
		* CFrame.Angles(math.rad(kick * 2.5), 0, 0)
	table.clear(movedParts)
	table.clear(movedFrames)
	place(itemGroup, pivot)
	placeHand(hands.Right, pivot * scaled(GripConfig[itemId].Right), camera.CFrame)
	if hands.Left then
		if not isReloading then
			setCell(nil)
		end
		local left = pivot * scaled(getLeftGrip(itemId))
		placeHand(hands.Left, left, camera.CFrame)
		if cellGroup then
			place(cellGroup, left)
		end
	end
	workspace:BulkMoveTo(movedParts, movedFrames, Enum.BulkMoveMode.FireCFrameChanged)
end

function ViewmodelController.kick(degrees: number)
	kick = if GuiService.ReducedMotionEnabled then degrees * 0.3 else degrees
end

-- A ponta do item, de onde sai o disparo; nil se não houver item à mostra.
function ViewmodelController.getMuzzle(): Vector3?
	local muzzle = model and model:FindFirstChild("Muzzle")
	return if muzzle and muzzle:IsA("BasePart") then muzzle.Position else nil
end

function ViewmodelController.Start()
	local function refresh()
		show(if localPlayer.Character then localPlayer:GetAttribute(SessionAttributes.HeldItem) :: string? else nil)
	end
	localPlayer:GetAttributeChangedSignal(SessionAttributes.HeldItem):Connect(refresh)
	localPlayer:GetPropertyChangedSignal("Character"):Connect(refresh)
	refresh()
	-- Depois da câmera, para não atrasar um quadro.
	RunService:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Camera.Value + 2, step)
end

return ViewmodelController
