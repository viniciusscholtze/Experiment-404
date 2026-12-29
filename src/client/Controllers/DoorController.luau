--!strict
-- Anima as folhas das portas quando o servidor muda o atributo Open.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local DoorMotion = require(ReplicatedStorage.Modules.DoorMotion)
local InteractionConfig = require(ReplicatedStorage.Configurations.InteractionConfig)
local Tags = require(ReplicatedStorage.Shared.Tags)

local SLIDE = TweenInfo.new(InteractionConfig.DoorSlideSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- Tempo entre dois golpes de uma criatura, e quanto a porta cede em cada um.
local BLOW_SECONDS = 0.7
local BLOW_OPENNESS = 0.07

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

-- Uma criatura força a porta: as folhas estremecem, em golpes, até ela ceder.
local function shake(door: Instance)
	local leaves = DoorMotion.getLeaves(door)
	local started = os.clock()
	while door:GetAttribute("Forced") and not door:GetAttribute("Open") and door.Parent do
		local through = ((os.clock() - started) % BLOW_SECONDS) / BLOW_SECONDS
		local strength = (1 - through) ^ 3 * BLOW_OPENNESS
		for _, leaf in leaves do
			DoorMotion.pose(leaf, strength * math.abs(math.cos(through * 18)))
		end
		RunService.RenderStepped:Wait()
	end
	-- Desistiu: volta a ficar fechada. Se abriu, quem a move é slide.
	if not door:GetAttribute("Open") then
		for _, leaf in leaves do
			DoorMotion.pose(leaf, 0)
		end
	end
end

local function onAdded(door: Instance)
	connections[door] = door.AttributeChanged:Connect(function(name)
		if name == "Open" then
			slide(door)
		elseif name == "Forced" and door:GetAttribute("Forced") then
			shake(door)
		end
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
