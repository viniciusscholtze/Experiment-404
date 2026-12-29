--!strict
--[[
	Estado das portas. O servidor decide e publica o atributo Open; cada cliente anima as folhas
	na própria máquina (DoorController). No fim do movimento o servidor aplica a posição final,
	para que colisão, visão e navegação fiquem certas do seu lado.

	Uma porta com Locked só abre pelo seu canal (Channel), acionado por um botão. Com Lockdown, do
	bloqueio de segurança, não abre de jeito nenhum até ele acabar.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ButtonService = require(ServerScriptService.Services.ButtonService)
local DoorMotion = require(ReplicatedStorage.Modules.DoorMotion)
local InteractionConfig = require(ReplicatedStorage.Configurations.InteractionConfig)
local InteractionService = require(ServerScriptService.Services.InteractionService)
local NoiseService = require(ServerScriptService.Services.NoiseService)
local Network = require(ServerScriptService.Core.Network)
local Sight = require(ReplicatedStorage.Modules.Sight)
local Tags = require(ReplicatedStorage.Shared.Tags)
local Texts = require(ReplicatedStorage.Configurations.Texts)

export type Refusal = "Unchanged" | "Moving" | "Obstructed" | "Lockdown"

local DoorService = {}

local moving: { [Instance]: boolean } = {}
-- O último pedido de um jogador que a porta ainda não pôde atender.
local pending: { [Instance]: { IsOpen: boolean, Until: number } } = {}
-- Quem moveu cada porta por último, e quando.
local movedBy: { [Instance]: { Player: Player, At: number } } = setmetatable({}, { __mode = "k" }) :: any
-- Por quanto tempo a porta tenta de novo, e a cada quanto.
local RETRY_SECONDS, RETRY_STEP = 4, 0.15

local STATUS_FREE = Color3.fromRGB(96, 190, 196)
local STATUS_WARNING = Color3.fromRGB(240, 186, 70)
local STATUS_LOCKED = Color3.fromRGB(222, 74, 58)

-- Anota onde as folhas ficam fechadas. Só nas portas que já estão no mundo: o molde guardado em
-- ServerStorage também tem a tag, e uma anotação nele seria copiada para todas, levando as folhas de
-- cada uma para o lugar do molde.
local function setup(door: Instance)
	if not door:IsDescendantOf(workspace) then
		return
	end
	for _, leaf in DoorMotion.getLeaves(door) do
		if not leaf:GetAttribute("ClosedPivot") then
			leaf:SetAttribute("ClosedPivot", leaf:GetPivot())
		end
	end
end

-- Uma criatura ocupa a passagem quando a raiz dela está a menos disto do meio da soleira: para os lados
-- e para a frente. A raiz não responde a consultas de colisão, então vale a posição.
local CREATURE_HALF_WIDTH, CREATURE_HALF_DEPTH = 3.5, 1.4

local function hasCreature(door: Instance): boolean
	local frame = (door :: Model):GetPivot()
	for _, creature in CollectionService:GetTagged(Tags.Experiment) do
		local root = if creature:IsA("Model") and creature:IsDescendantOf(workspace) then creature.PrimaryPart else nil
		local offset = if root then frame:PointToObjectSpace(root.Position) else nil
		if
			offset
			and math.abs(offset.X) < CREATURE_HALF_WIDTH
			and math.abs(offset.Z) < CREATURE_HALF_DEPTH
			-- Pelos dutos, ela passa por cima.
			and math.abs(offset.Y) < 8
		then
			return true
		end
	end
	return false
end

-- Há alguém, jogador ou criatura, no espaço que as folhas fechadas ocupam?
local function isObstructed(door: Instance): boolean
	if hasCreature(door) then
		return true
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = Sight.getCharacters()
	for _, leaf in DoorMotion.getLeaves(door) do
		local _, size = leaf:GetBoundingBox()
		local closed = leaf:GetAttribute("ClosedPivot") :: CFrame
		if #workspace:GetPartBoundsInBox(closed, size, params) > 0 then
			return true
		end
	end
	return false
end

-- Retorna nil se a porta começou a se mover, ou o motivo de não ter se movido. source é quem a
-- move, se for uma criatura: ela não se distrai com o próprio barulho.
function DoorService.setOpen(door: Instance, isOpen: boolean, source: Instance?): Refusal?
	if moving[door] then
		return "Moving"
	end
	-- O molde guardado fora do mundo também tem a tag: marcado como aberto, toda porta nova nasceria assim,
	-- com as folhas fechadas.
	if not door:IsDescendantOf(workspace) or (door:GetAttribute("Open") == true) == isOpen then
		return "Unchanged"
	end
	if isOpen and door:GetAttribute("Lockdown") then
		return "Lockdown"
	end
	if not isOpen and isObstructed(door) then
		return "Obstructed"
	end
	moving[door] = true
	door:SetAttribute("Open", isOpen)
	NoiseService.emit((door :: Model):GetPivot().Position, "Door", source)
	InteractionService.refresh(door)
	task.delay(InteractionConfig.DoorSlideSeconds, function()
		moving[door] = nil
		for _, leaf in DoorMotion.getLeaves(door) do
			DoorMotion.pose(leaf, if isOpen then 1 else 0)
		end
	end)
	return nil
end

local function setStatus(door: Instance, color: Color3)
	for _, child in door:GetChildren() do
		if child.Name == "Status" and child:IsA("BasePart") then
			child.Color = color
		end
	end
end

-- Aviso de que a porta vai trancar: as luzes dela ficam amarelas.
function DoorService.setAlert(door: Instance, isAlert: boolean)
	setStatus(door, if isAlert then STATUS_WARNING else STATUS_FREE)
end

-- Fecha e tranca a porta, ou a destranca. Com alguém na passagem, não faz nada e retorna false.
function DoorService.setLockdown(door: Instance, isLocked: boolean): boolean
	if (door:GetAttribute("Lockdown") == true) == isLocked then
		return true
	end
	if isLocked and door:GetAttribute("Open") and DoorService.setOpen(door, false) then
		return false
	end
	door:SetAttribute("Lockdown", if isLocked then true else nil)
	setStatus(door, if isLocked then STATUS_LOCKED else STATUS_FREE)
	-- Trancada, a porta deixa de ser passagem para a navegação das criaturas.
	for _, descendant in door:GetDescendants() do
		if descendant:IsA("PathfindingModifier") then
			descendant.PassThrough = not isLocked
		end
	end
	InteractionService.refresh(door)
	return true
end

-- Diz ao jogador por que a porta não obedeceu.
function DoorService.explain(player: Player, refusal: Refusal?)
	if refusal == "Obstructed" then
		Network.send(player, "Notify", "DoorObstructed")
	elseif refusal == "Lockdown" then
		Network.send(player, "Notify", "DoorLockdown")
	end
end

--[[
	Pedido de um jogador. Com a porta ainda em movimento ou alguém na passagem, ele não se perde: a porta
	obedece assim que puder, por alguns segundos. Um pedido novo substitui o anterior.
]]
function DoorService.request(player: Player, door: Instance, isOpen: boolean)
	local refusal = DoorService.setOpen(door, isOpen)
	if refusal ~= "Moving" and refusal ~= "Obstructed" then
		pending[door] = nil
		if not refusal then
			movedBy[door] = { Player = player, At = os.clock() }
		end
		DoorService.explain(player, refusal)
		return
	end
	if refusal == "Obstructed" then
		DoorService.explain(player, refusal)
	end
	local wish = { IsOpen = isOpen, Until = os.clock() + RETRY_SECONDS }
	pending[door] = wish
	task.spawn(function()
		while pending[door] == wish and door.Parent and os.clock() < wish.Until do
			task.wait(RETRY_STEP)
			local result = if pending[door] == wish then DoorService.setOpen(door, isOpen) else "Unchanged"
			if result ~= "Moving" and result ~= "Obstructed" then
				break
			end
		end
		if pending[door] == wish then
			pending[door] = nil
		end
	end)
end

local function toggle(door: Instance, player: Player)
	-- Os dois apertaram ao mesmo tempo vendo o mesmo aviso: o segundo toque não pode desfazer o primeiro.
	local last = movedBy[door]
	if last and last.Player ~= player and os.clock() - last.At < InteractionConfig.DoorSharedSeconds then
		return
	end
	-- O contrário do que o aviso mostra: insistir em "Fechar" com algo na passagem renova o pedido.
	DoorService.request(player, door, door:GetAttribute("Open") ~= true)
end

function DoorService.Init()
	InteractionService.registerHandler("Door", {
		getActionText = function(door)
			if door:GetAttribute("Locked") or door:GetAttribute("Lockdown") then
				return Texts.Actions.TryOpen
			end
			return if door:GetAttribute("Open") then Texts.Actions.Close else Texts.Actions.Open
		end,
		getObjectText = function(door)
			return door:GetAttribute("Label") :: string
		end,
		interact = function(player, door)
			if door:GetAttribute("Locked") then
				Network.send(player, "Notify", "DoorLocked")
			else
				toggle(door, player)
			end
		end,
	})

	ButtonService.Activated:connect(function(channel, player)
		for _, door in CollectionService:GetTagged(Tags.Door) do
			if door:GetAttribute("Channel") == channel and door:IsDescendantOf(workspace) then
				toggle(door, player)
			end
		end
	end)

	CollectionService:GetInstanceAddedSignal(Tags.Door):Connect(setup)
	for _, door in CollectionService:GetTagged(Tags.Door) do
		setup(door)
	end
end

return DoorService
