--!strict
-- Anima as folhas das portas quando o servidor muda o atributo Open.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local DoorMotion = require(ReplicatedStorage.Modules.DoorMotion)
local InteractionConfig = require(ReplicatedStorage.Configurations.InteractionConfig)
local Tags = require(ReplicatedStorage.Shared.Tags)

local SLIDE = TweenInfo.new(InteractionConfig.DoorSlideSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local DoorController = {}

local connections: { [Instance]: RBXScriptConnection } = {}

local function slide(door: Instance)
	local isOpen = door:GetAttribute("Open") == true
	local leaves = DoorMotion.getLeaves(door)
	local openness = Instance.new("NumberValue")
	openness.Value = if isOpen then 0 else 1
	openness.Changed:Connect(function(value)
		for _, leaf in leaves do
			DoorMotion.pose(leaf, value)
		end
	end)
	local tween = TweenService:Create(openness, SLIDE, { Value = if isOpen then 1 else 0 })
	tween.Completed:Once(function()
		openness:Destroy()
	end)
	tween:Play()
end

local function onAdded(door: Instance)
	connections[door] = door:GetAttributeChangedSignal("Open"):Connect(function()
		slide(door)
	end)
end

local function onRemoved(door: Instance)
	local connection = connections[door]
	if connection then
		connections[door] = nil
		connection:Disconnect()
	end
end

function DoorController.Start()
	CollectionService:GetInstanceAddedSignal(Tags.Door):Connect(onAdded)
	CollectionService:GetInstanceRemovedSignal(Tags.Door):Connect(onRemoved)
	for _, door in CollectionService:GetTagged(Tags.Door) do
		onAdded(door)
	end
end

return DoorController
