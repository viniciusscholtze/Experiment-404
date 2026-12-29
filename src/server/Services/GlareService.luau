--!strict
-- Lanternas apontadas para uma criatura. A direção é a do corpo de cada jogador, que em primeira
-- pessoa acompanha a câmera: o cliente não informa nada.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CharacterService = require(ServerScriptService.Services.CharacterService)
local ExperimentConfig = require(ReplicatedStorage.Configurations.ExperimentConfig)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local Perception = require(ServerScriptService.Rules.Perception)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)

local GlareService = {}

-- Quem ilumina o ponto dado. params deixa de fora pessoas e criaturas.
function GlareService.getLighters(target: Vector3, config: ExperimentConfig.Glare, params: RaycastParams): { Player }
	local found = {}
	for _, player in Players:GetPlayers() do
		if player:GetAttribute(SessionAttributes.IsFlashlightOn) ~= true or CharacterService.isDowned(player) then
			continue
		end
		local eye, root = CharacterService.getEyePosition(player), CharacterService.getCFrame(player)
		if not eye or not root then
			continue
		end
		local offset, look = target - eye, root.LookVector
		if
			offset.Magnitude <= config.Range
			and Perception.isInFieldOfView(look.X, look.Z, offset.X, offset.Z, config.Angle)
			and workspace:Raycast(eye, offset, params) == nil
		then
			table.insert(found, player)
		end
	end
	return found
end

-- Espantar uma criatura gasta a bateria de quem a iluminou.
function GlareService.spend(players: { Player }, cost: number)
	for _, player in players do
		local index = InventoryService.find(player, "Flashlight")
		if index then
			InventoryService.setCharge(player, index, math.max(0, InventoryService.getCharge(player, index) - cost))
		end
	end
end

return GlareService
