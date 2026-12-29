--!strict
-- Golpes das criaturas contra os jogadores: o escudo na mão segura os que vêm de frente, e o bloqueio
-- defensivo do Segurança, todos.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CharacterService = require(ServerScriptService.Services.CharacterService)
local ClassConfig = require(ReplicatedStorage.Configurations.ClassConfig)
local ClassStats = require(ReplicatedStorage.Modules.ClassStats)
local EquipmentConfig = require(ReplicatedStorage.Configurations.EquipmentConfig)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local Network = require(ServerScriptService.Core.Network)
local Perception = require(ServerScriptService.Rules.Perception)

local DefenseService = {}

-- Retorna true se o golpe foi bloqueado.
local function block(player: Player, from: Vector3): boolean
	local index, itemId = InventoryService.getSelected(player)
	local root = CharacterService.getCFrame(player)
	if itemId ~= "PortableShield" or not root then
		return false
	end
	local look, offset = root.LookVector, from - root.Position
	if not Perception.isInFieldOfView(look.X, look.Z, offset.X, offset.Z, EquipmentConfig.Shield.BlockAngle) then
		return false
	end
	local remaining = InventoryService.getCharge(player, index) - 1
	if remaining > 0 then
		InventoryService.setCharge(player, index, remaining)
		Network.send(player, "Notify", "ShieldBlocked")
	else
		InventoryService.take(player, itemId)
		Network.send(player, "Notify", "ShieldBroken")
	end
	return true
end

-- O próprio jogador está bloqueando, ou um Segurança experiente bloqueia ao lado dele?
local function isGuarded(player: Player): boolean
	local position = CharacterService.getPosition(player)
	local reach = ClassConfig.Classes.Security.Ability.Range :: ClassConfig.Values
	for _, guard in Players:GetPlayers() do
		if not position or not ClassStats.isAbilityActive(guard, "Security") or CharacterService.isDowned(guard) then
			continue
		end
		local _, level = ClassStats.getClass(guard)
		local guardPosition = CharacterService.getPosition(guard)
		if guard == player or (guardPosition and (guardPosition - position).Magnitude <= (reach[level] or 0)) then
			return true
		end
	end
	return false
end

-- Aplica um golpe vindo de from. Retorna true se ele foi bloqueado.
function DefenseService.strike(player: Player, amount: number, from: Vector3): boolean
	-- O bloqueio primeiro: enquanto ele dura, o escudo não se gasta.
	if isGuarded(player) then
		Network.send(player, "Notify", "BlockHeld")
		return true
	elseif block(player, from) then
		return true
	end
	CharacterService.damage(player, amount * ClassStats.get(player, "DamageTaken"))
	return false
end

return DefenseService
