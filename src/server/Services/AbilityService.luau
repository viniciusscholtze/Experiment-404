--!strict
--[[
	Habilidades das classes. O cliente só pede; o servidor confere a classe, o estado do jogador e a espera,
	e executa. Publica AbilityReadyAt e AbilityEndsAt em atributos do Player.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Abilities = ServerScriptService.Abilities
local AbilityTypes = require(Abilities.AbilityTypes)
local CharacterService = require(ServerScriptService.Services.CharacterService)
local ClassConfig = require(ReplicatedStorage.Configurations.ClassConfig)
local ClassStats = require(ReplicatedStorage.Modules.ClassStats)
local Network = require(ServerScriptService.Core.Network)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Signal = require(ReplicatedStorage.Modules.Signal)

local AbilityService = {
	-- Uma habilidade ajudou colegas. (player: Player, count: number)
	Helped = Signal.new(),
}

local handlers: { [string]: AbilityTypes.Use } = {
	Security = require(Abilities.DefensiveBlock),
	Scientist = require(Abilities.BioScan),
	Engineer = require(Abilities.FastRepair),
	Medic = require(Abilities.EmergencyCare),
	Explorer = require(Abilities.TrackingPulse),
}

local function use(player: Player)
	if not CharacterService.getPosition(player) or CharacterService.isDowned(player) then
		return
	end
	local classId, level = ClassStats.getClass(player)
	if not classId or level < 1 then
		Network.send(player, "Notify", "NoClass")
		return
	end
	local now = workspace:GetServerTimeNow()
	if now < ((player:GetAttribute(SessionAttributes.AbilityReadyAt) :: number?) or 0) then
		return
	end
	local ability = ClassConfig.Classes[classId].Ability
	local outcome = handlers[classId](player, ability, level)
	if outcome.Refusal then
		Network.send(player, "Notify", outcome.Refusal)
		return
	end
	player:SetAttribute(SessionAttributes.AbilityReadyAt, now + ability.Cooldown[level])
	player:SetAttribute(SessionAttributes.AbilityEndsAt, now + ability.Seconds[level])
	Network.broadcast("AbilityUsed", player.UserId, classId)
	if outcome.Helped and outcome.Helped > 0 then
		AbilityService.Helped:fire(player, outcome.Helped)
	end
end

-- Todos começam a missão com a habilidade pronta.
function AbilityService.reset()
	for _, player in Players:GetPlayers() do
		player:SetAttribute(SessionAttributes.AbilityReadyAt, nil)
		player:SetAttribute(SessionAttributes.AbilityEndsAt, nil)
	end
end

function AbilityService.Init()
	Network.onEvent("UseAbility", use)
end

return AbilityService
