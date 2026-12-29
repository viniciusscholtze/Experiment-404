--!strict
-- Os sons do lugar: portas, gerador, luzes que zumbem, sirenes e os acontecimentos.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(script.Parent.Parent.Core.Audio)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Tags = require(ReplicatedStorage.Shared.Tags)

-- O tempo entre dois golpes: o mesmo do tremor, em DoorController.
local BLOW_SECONDS = 0.7
-- Luzes que falham zumbem; só as mais próximas, para não somar dezenas de sons.
local BUZZ_COUNT, BUZZ_DISTANCE, BUZZ_CHECK_SECONDS = 2, 26, 0.6

type Near = { Panel: BasePart, Distance: number }

local WorldSoundController = {}

local state = ReplicatedStorage.SessionState
local events = ReplicatedStorage.Events
local doorConnections: { [Instance]: RBXScriptConnection } = {}
local buzzing: { [Instance]: Sound } = {}
local hum: Sound?, siren: Sound? = nil, nil
local eventLoops: { [Instance]: Sound } = {}

local function getCenter(door: Instance): Vector3
	return (door :: Model):GetPivot().Position + Vector3.new(0, 4, 0)
end

local function onDoorAdded(door: Instance)
	if not door:IsA("Model") or doorConnections[door] then
		return
	end
	doorConnections[door] = door.AttributeChanged:Connect(function(name)
		if name == "Open" then
			Audio.play("DoorSlide", getCenter(door), { Speed = if door:GetAttribute("Open") then 1 else 0.92 })
		elseif name == "Lockdown" then
			Audio.play("DoorLock", getCenter(door))
		elseif name == "Forced" then
			while door:GetAttribute("Forced") and not door:GetAttribute("Open") and door.Parent do
				Audio.play("DoorBlow", getCenter(door))
				task.wait(BLOW_SECONDS)
			end
		end
	end)
end

local function onDoorRemoved(door: Instance)
	if doorConnections[door] then
		doorConnections[door]:Disconnect()
		doorConnections[door] = nil
	end
end

-- A peça de um equipamento da missão, se já chegou a este cliente.
local function findEquipment(kind: string): BasePart?
	for _, target in CollectionService:GetTagged(Tags.Interactable) do
		if target:GetAttribute("Kind") == kind and target:IsDescendantOf(workspace) then
			local anchor = target:FindFirstChild("PromptAnchor")
			return if anchor and anchor:IsA("BasePart") then anchor else nil
		end
	end
	return nil
end

-- Um som contínuo preso a um equipamento. O streaming pode levar a peça embora e trazer outra.
local function keepLoop(current: Sound?, name: string, isOn: boolean, kind: string): Sound?
	local isAlive = current ~= nil and current:IsDescendantOf(game)
	if not isOn then
		Audio.stop(current, 1.5)
		return nil
	elseif isAlive then
		return current
	end
	local anchor = findEquipment(kind)
	return if anchor then Audio.loop(name, anchor) else nil
end

local function updateBuzz()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local near: { Near } = {}
	for _, fixture in CollectionService:GetTagged(Tags.LightFixture) do
		local panel = fixture:FindFirstChild("Panel")
		local isFailing = fixture:GetAttribute("Mode") == "Flicker" or fixture:GetAttribute("Alert") == "Failing"
		if isFailing and fixture:GetAttribute("Powered") ~= false and panel and panel:IsA("BasePart") and panel:IsDescendantOf(workspace) then
			local distance = (panel.Position - camera.CFrame.Position).Magnitude
			if distance < BUZZ_DISTANCE then
				table.insert(near, { Panel = panel, Distance = distance })
			end
		end
	end
	table.sort(near, function(a: Near, b: Near)
		return a.Distance < b.Distance
	end)
	local chosen: { [Instance]: boolean } = {}
	for index = 1, math.min(BUZZ_COUNT, #near) do
		local panel = near[index].Panel
		chosen[panel] = true
		if not buzzing[panel] then
			buzzing[panel] = Audio.loop("LightBuzz", panel)
		end
	end
	for panel, sound in table.clone(buzzing) do
		if not chosen[panel] then
			buzzing[panel] = nil
			Audio.stop(sound, 0.4)
		end
	end
end

local function onEvent(entry: Instance)
	local function update()
		local position = entry:GetAttribute("Position") :: Vector3?
		if entry:GetAttribute("Phase") == "Warning" then
			Audio.play("EventWarning", nil)
			if entry.Name == "ChemicalLeak" and position then
				eventLoops[entry] = Audio.loop("LeakHiss", position)
			end
		elseif entry:GetAttribute("Phase") == "Active" then
			if entry.Name == "Blackout" then
				Audio.play("PowerDown", nil)
			elseif entry.Name == "ContainmentBreach" then
				Audio.play("BreachSting", nil)
			elseif entry.Name == "FalseAlarm" and position then
				eventLoops[entry] = Audio.loop("FalseAlarm", position)
			end
		end
	end
	entry:GetAttributeChangedSignal("Phase"):Connect(update)
	update()
end

function WorldSoundController.Start()
	task.spawn(Audio.start)
	CollectionService:GetInstanceAddedSignal(Tags.Door):Connect(onDoorAdded)
	CollectionService:GetInstanceRemovedSignal(Tags.Door):Connect(onDoorRemoved)
	for _, door in CollectionService:GetTagged(Tags.Door) do
		onDoorAdded(door)
	end
	events.ChildAdded:Connect(onEvent)
	events.ChildRemoved:Connect(function(entry)
		if entry.Name == "Blackout" and entry:GetAttribute("Phase") == "Active" then
			Audio.play("PowerUp", nil)
		end
		Audio.stop(eventLoops[entry], 1)
		eventLoops[entry] = nil
	end)
	state:GetAttributeChangedSignal(SessionAttributes.IsPowered):Connect(function()
		if state:GetAttribute(SessionAttributes.IsPowered) then
			Audio.play("PowerUp", findEquipment("Generator"))
		end
	end)
	while true do
		task.wait(BUZZ_CHECK_SECONDS)
		updateBuzz()
		local phase = state:GetAttribute(SessionAttributes.MissionPhase)
		hum = keepLoop(hum, "GeneratorHum", state:GetAttribute(SessionAttributes.IsPowered) == true, "Generator")
		siren = keepLoop(siren, "ExtractionSiren", phase == "Extracting" or phase == "Boarding", "ExtractionPanel")
	end
end

return WorldSoundController
