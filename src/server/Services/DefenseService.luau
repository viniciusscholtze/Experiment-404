--!strict
-- Golpes das criaturas contra os jogadores: o escudo na mão segura os que vêm de frente.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CharacterService = require(ServerScriptService.Services.CharacterService)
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

-- Aplica um golpe vindo de from. Retorna true se ele foi bloqueado.
function DefenseService.strike(player: Player, amount: number, from: Vector3): boolean
	if block(player, from) then
		return true
	end
	CharacterService.damage(player, amount)
	return false
end

return DefenseService
