--!strict
--[[
	Armas de fogo. O cliente informa só a direção da mira. O servidor confere a arma, a munição, o
	ritmo e o jogador; sorteia o desvio; procura a criatura atingida e as paredes no caminho; e
	aplica o resultado.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CharacterService = require(ServerScriptService.Services.CharacterService)
local ClassStats = require(ReplicatedStorage.Modules.ClassStats)
local CombatRules = require(ServerScriptService.Rules.CombatRules)
local ExperimentAgent = require(ServerScriptService.AI.ExperimentAgent)
local ExperimentService = require(ServerScriptService.Services.ExperimentService)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local Network = require(ServerScriptService.Core.Network)
local NoiseService = require(ServerScriptService.Services.NoiseService)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Sight = require(ReplicatedStorage.Modules.Sight)
local WeaponConfig = require(ReplicatedStorage.Configurations.WeaponConfig)

-- Acima disto, em studs por segundo, o disparo tem o desvio de quem se mexe.
local MOVING_SPEED = 2
local RELOAD_SPEED = 0.7
local MODIFIER = "Reload"

type Reload = { Index: number, ItemId: string, Thread: thread }

local CombatService = {}

local random = Random.new()
local readyAt: { [Player]: number } = {}
local reloads: { [Player]: Reload } = {}

local function endReload(player: Player)
	reloads[player] = nil
	player:SetAttribute(SessionAttributes.IsReloading, nil)
	CharacterService.setModifier(player, "Speed", MODIFIER, nil)
end

-- Trocar de item, largar a arma ou morrer interrompe a recarga, sem gastar nada.
local function onInventoryChanged(player: Player)
	local reload = reloads[player]
	if not reload then
		return
	end
	local index, itemId = InventoryService.getSelected(player)
	if index ~= reload.Index or itemId ~= reload.ItemId then
		task.cancel(reload.Thread)
		endReload(player)
	end
end

-- A criatura que o disparo encontra primeiro, se nenhuma parede vier antes.
local function findHit(origin: Vector3, direction: Vector3, range: number): (ExperimentAgent.Agent?, CombatRules.Hit?, number, string)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignored = Sight.getCharacters()
	table.insert(ignored, workspace.DynamicObjects)
	-- A raiz da criatura é sólida, mas não é parede: quem decide o acerto é o corpo dela.
	for _, agent in ExperimentService.getAgents() do
		table.insert(ignored, agent.Model)
	end
	params.FilterDescendantsInstances = ignored
	local wall = workspace:Raycast(origin, direction * range, params)
	local reach = if wall then wall.Distance else range

	local target: ExperimentAgent.Agent?, best: CombatRules.Hit? = nil, nil
	for _, agent in ExperimentService.getAgents() do
		local hit = CombatRules.trace(origin, direction, reach, agent:getBody())
		if hit and (not best or hit.Distance < best.Distance) then
			target, best = agent, hit
		end
	end
	if best then
		return target, best, best.Distance, if best.IsWeakSpot then "WeakSpot" else "Body"
	end
	return nil, nil, reach, if wall then "Wall" else "None"
end

local function fire(player: Player, aim: Vector3)
	local now = os.clock()
	local index, itemId = InventoryService.getSelected(player)
	local weapon = itemId and WeaponConfig[itemId]
	local origin = CharacterService.getEyePosition(player)
	local refusal = CombatRules.getFireRefusal({
		IsAlive = origin ~= nil,
		HasWeapon = weapon ~= nil,
		IsReloading = reloads[player] ~= nil,
		SecondsUntilReady = (readyAt[player] or 0) - now,
		Charges = InventoryService.getCharge(player, index),
	})
	if refusal or not weapon or not origin then
		return
	end
	-- A partir do instante previsto, e não de agora: chegar cedo não acelera o ritmo.
	readyAt[player] = math.max(now, readyAt[player] or 0) + weapon.FireSeconds
	InventoryService.setCharge(player, index, InventoryService.getCharge(player, index) - 1)

	local spread = if CharacterService.getSpeed(player) > MOVING_SPEED then weapon.MovingSpread else weapon.Spread
	local direction = CombatRules.applySpread(aim.Unit, spread, random:NextNumber(), random:NextNumber())
	local agent, hit, distance, kind = findHit(origin, direction, weapon.Range)
	NoiseService.emit(origin, weapon.Noise)
	Network.broadcast("ShotFired", player.UserId, itemId, origin + direction * distance, kind)
	if agent and hit then
		local multiplier = (if hit.IsWeakSpot then weapon.WeakSpotMultiplier else 1) * ClassStats.get(player, "WeaponPower")
		local isDown = agent:takeHit({
			Damage = weapon.Damage * multiplier,
			StunSeconds = weapon.StunSeconds * multiplier,
			From = origin,
		}, now)
		if isDown then
			Network.send(player, "Notify", "CreatureDown")
		end
	end
end

local function reload(player: Player)
	local index, itemId = InventoryService.getSelected(player)
	local weapon = itemId and WeaponConfig[itemId]
	if not itemId or not weapon or reloads[player] or not CharacterService.getPosition(player) then
		return
	end
	local full = ItemConfig[itemId].Charges :: number
	if InventoryService.getCharge(player, index) >= full then
		Network.send(player, "Notify", "WeaponFull")
		return
	elseif not InventoryService.find(player, weapon.Ammo) then
		Network.send(player, "Notify", "NoAmmo")
		return
	end
	player:SetAttribute(SessionAttributes.IsReloading, true)
	CharacterService.setModifier(player, "Speed", MODIFIER, RELOAD_SPEED)
	reloads[player] = {
		Index = index,
		ItemId = itemId,
		Thread = task.delay(weapon.ReloadSeconds * ClassStats.get(player, "ReloadTime"), function()
			endReload(player)
			-- A munição pode ter sido largada durante a recarga.
			if InventoryService.take(player, weapon.Ammo) then
				InventoryService.setCharge(player, index, full)
			else
				Network.send(player, "Notify", "NoAmmo")
			end
		end),
	}
end

function CombatService.Init()
	Network.onEvent("FireWeapon", fire)
	Network.onEvent("ReloadWeapon", reload)
	InventoryService.Changed:connect(onInventoryChanged)
	Players.PlayerRemoving:Connect(function(player)
		readyAt[player] = nil
		local current = reloads[player]
		if current then
			task.cancel(current.Thread)
			reloads[player] = nil
		end
	end)
end

return CombatService
