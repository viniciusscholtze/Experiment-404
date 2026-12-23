--!strict
--[[
	Estado das portas. O servidor decide e publica o atributo Open; cada cliente anima as folhas
	na própria máquina (DoorController). No fim do movimento o servidor aplica a posição final,
	para que colisão, visão e navegação fiquem certas do seu lado.

	Uma porta com Locked só abre pelo seu canal (Channel), acionado por um botão.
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

export type Refusal = "Unchanged" | "Moving" | "Obstructed"

local DoorService = {}

local moving: { [Instance]: boolean } = {}

local function setup(door: Instance)
	for _, leaf in DoorMotion.getLeaves(door) do
		if not leaf:GetAttribute("ClosedPivot") then
			leaf:SetAttribute("ClosedPivot", leaf:GetPivot())
		end
	end
end

-- Há alguém no espaço que as folhas fechadas ocupam?
local function isObstructed(door: Instance): boolean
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
	if (door:GetAttribute("Open") == true) == isOpen then
		return "Unchanged"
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

local function toggle(door: Instance, player: Player)
	if DoorService.setOpen(door, door:GetAttribute("Open") ~= true) == "Obstructed" then
		Network.send(player, "Notify", "DoorObstructed")
	end
end

function DoorService.Init()
	InteractionService.registerHandler("Door", {
		getActionText = function(door)
			if door:GetAttribute("Locked") then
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
