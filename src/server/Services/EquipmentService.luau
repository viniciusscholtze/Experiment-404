--!strict
--[[
	Equipamentos com efeito contínuo: a lanterna, o detector de movimento e as baterias dos dois, e o
	dispositivo de distração. O escudo fica no DefenseService.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local BatteryRules = require(ServerScriptService.Rules.BatteryRules)
local CharacterService = require(ServerScriptService.Services.CharacterService)
local ClassStats = require(ReplicatedStorage.Modules.ClassStats)
local EquipmentConfig = require(ReplicatedStorage.Configurations.EquipmentConfig)
local ExperimentService = require(ServerScriptService.Services.ExperimentService)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local ItemSpawner = require(ServerScriptService.Services.ItemSpawner)
local Network = require(ServerScriptService.Core.Network)
local NoiseService = require(ServerScriptService.Services.NoiseService)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)

local TICK_SECONDS = 0.2

local EquipmentService = {}

-- Quem está com o equipamento ligado, por id do item.
local active: { [string]: { [Player]: boolean } } = { Flashlight = {}, MotionDetector = {} }
local nextPingAt: { [Player]: number } = {}

local function setActive(player: Player, itemId: string, isOn: boolean)
	active[itemId][player] = if isOn then true else nil
	if itemId == "Flashlight" then
		player:SetAttribute(SessionAttributes.IsFlashlightOn, if isOn then true else nil)
	end
end

local function updateBattery(player: Player, itemId: string, seconds: number)
	local index = InventoryService.find(player, itemId)
	local isOn = active[itemId][player] == true
	if not index then
		if isOn then
			setActive(player, itemId, false)
		end
		return
	end
	local max = ItemConfig[itemId].Charges :: number
	local before = InventoryService.getCharge(player, index)
	local charge, isStillOn = BatteryRules.step(
		before,
		isOn,
		seconds,
		max,
		EquipmentConfig.Batteries[itemId],
		ClassStats.get(player, "BatteryRecharge")
	)
	if charge ~= before then
		InventoryService.setCharge(player, index, charge)
	end
	if isOn and not isStillOn then
		setActive(player, itemId, false)
		Network.send(player, "Notify", "BatteryEmpty")
	end
end

-- Quem se mexe por perto, a partir do jogador. Paredes não atrapalham, e quem para some.
local function scan(player: Player, origin: Vector3): { Vector3 }
	local detector = EquipmentConfig.Detector
	local found = {}
	local function check(position: Vector3, speed: number)
		local offset = (position - origin) * Vector3.new(1, 0, 1)
		if speed > detector.MinSpeed and offset.Magnitude <= detector.Range then
			table.insert(found, offset)
		end
	end
	for _, agent in ExperimentService.getAgents() do
		check(agent:getPosition(), agent:getSpeed())
	end
	for _, other in Players:GetPlayers() do
		local position = if other ~= player then CharacterService.getPosition(other) else nil
		if position then
			check(position, CharacterService.getSpeed(other))
		end
	end
	return found
end

-- O detector fica ligado enquanto está na mão.
local function updateDetector(player: Player, now: number)
	local index, itemId = InventoryService.getSelected(player)
	local isHeld = itemId == "MotionDetector"
	local isOn = active.MotionDetector[player] == true
	if isHeld and not isOn then
		isOn = BatteryRules.canStart(InventoryService.getCharge(player, index), EquipmentConfig.Batteries.MotionDetector)
	elseif not isHeld then
		isOn = false
	end
	setActive(player, "MotionDetector", isOn)
	local origin = CharacterService.getPosition(player)
	if isOn and origin and now >= (nextPingAt[player] or 0) then
		nextPingAt[player] = now + EquipmentConfig.Detector.PingSeconds
		Network.send(player, "DetectorPing", scan(player, origin))
	end
end

local function throwNoiseMaker(player: Player): string?
	local root = CharacterService.getCFrame(player)
	if root then
		local settings = EquipmentConfig.NoiseMaker
		local device = ItemSpawner.throw("NoiseMaker", root.Position, root.LookVector, settings.ThrowDistance)
		local position = device:GetPivot().Position
		task.spawn(function()
			local endsAt = os.clock() + settings.Seconds
			-- Com a troca de mapa, o dispositivo é apagado e o barulho para.
			while os.clock() < endsAt and device.Parent do
				NoiseService.emit(position, "Distraction")
				task.wait(settings.RepeatSeconds)
			end
			device:Destroy()
		end)
	end
	return nil
end

local function toggleFlashlight(player: Player, _effect: ItemConfig.Effect, index: number): string?
	local isOn = active.Flashlight[player] == true
	if
		not isOn
		and not BatteryRules.canStart(InventoryService.getCharge(player, index), EquipmentConfig.Batteries.Flashlight)
	then
		return "BatteryEmpty"
	end
	setActive(player, "Flashlight", not isOn)
	return nil
end

-- Devolve carga às baterias que o jogador carrega. Retorna false se todas já estavam cheias.
function EquipmentService.recharge(player: Player, amount: number): boolean
	local hasChanged = false
	for itemId in active do
		local index = InventoryService.find(player, itemId)
		local max = ItemConfig[itemId].Charges :: number
		local before = if index then InventoryService.getCharge(player, index) else max
		if index and before < max then
			InventoryService.setCharge(player, index, math.min(max, before + amount))
			hasChanged = true
		end
	end
	return hasChanged
end

function EquipmentService.Init()
	InventoryService.registerEffect("Light", toggleFlashlight)
	InventoryService.registerEffect("Distract", throwNoiseMaker)
	Players.PlayerRemoving:Connect(function(player)
		for _, players in active do
			players[player] = nil
		end
		nextPingAt[player] = nil
	end)
end

function EquipmentService.Start()
	while true do
		local seconds = task.wait(TICK_SECONDS)
		for _, player in Players:GetPlayers() do
			updateDetector(player, os.clock())
			for itemId in active do
				updateBattery(player, itemId, seconds)
			end
		end
	end
end

return EquipmentService
