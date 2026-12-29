--!strict
--[[
	Derrubado, revivido e eliminado, só durante a missão. Um golpe fatal derruba em vez de matar; o
	derrubado rasteja, sem usar as mãos, até ser socorrido com um kit de revivificação ou o tempo
	acabar. Na base, morrer continua levando ao renascimento comum.

	O registro é por UserId, e não por Player: sair e voltar não devolve quedas nem a vida.
	Publica LifeState e BleedLeft em atributos do Player.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CharacterService = require(ServerScriptService.Services.CharacterService)
local ClassStats = require(ReplicatedStorage.Modules.ClassStats)
local InteractionService = require(ServerScriptService.Services.InteractionService)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local LifeConfig = require(ReplicatedStorage.Configurations.LifeConfig)
local LifeRules = require(ServerScriptService.Rules.LifeRules)
local Network = require(ServerScriptService.Core.Network)
local ReviveTarget = require(ServerScriptService.Services.ReviveTarget)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Signal = require(ReplicatedStorage.Modules.Signal)
local Texts = require(ReplicatedStorage.Configurations.Texts)

local TICK_SECONDS = 0.25
local PLAYING_PHASES = { InProgress = true, Extracting = true, Boarding = true }

local LifeService = {
	-- Ninguém da equipe pode mais concluir a missão.
	TeamLost = Signal.new(),
}

local state = ReplicatedStorage.SessionState
local lives: { [number]: LifeRules.Life } = {}
-- O alvo do socorro de cada derrubado.
local targets: { [Player]: Model } = {}
-- Desde quando ninguém pode continuar.
local lostFor = 0
local isLost = false

local function getPhase(): string?
	return state:GetAttribute(SessionAttributes.MissionPhase) :: string?
end

local function isPlaying(): boolean
	return PLAYING_PHASES[getPhase() or ""] == true
end

local function getLife(player: Player): LifeRules.Life
	local life = lives[player.UserId]
	if not life then
		life = LifeRules.new()
		lives[player.UserId] = life
	end
	return life
end

local function publish(player: Player)
	local life = lives[player.UserId]
	player:SetAttribute(SessionAttributes.LifeState, if life then life.State else nil)
	player:SetAttribute(
		SessionAttributes.BleedLeft,
		if life and life.State == "Downed" then math.ceil(life.BleedLeft) else nil
	)
end

local function tellOthers(player: Player, key: string)
	for _, other in Players:GetPlayers() do
		if other ~= player then
			Network.send(other, "Notify", key, player.DisplayName)
		end
	end
end

-- Há outro jogador de pé, que poderia prestar socorro?
local function hasHelper(player: Player): boolean
	for _, other in Players:GetPlayers() do
		if other ~= player and CharacterService.getPosition(other) and getLife(other).State == "Alive" then
			return true
		end
	end
	return false
end

local function standUp(player: Player, health: number)
	targets[player] = nil
	local character = player.Character
	if character then
		ReviveTarget.remove(character)
	end
	CharacterService.raise(player, health, LifeConfig.ProtectionSeconds)
	InventoryService.setHandsBusy(player, false)
end

-- Chamado antes de um golpe fatal. Retorna true se o jogador caiu, em vez de morrer.
local function knockDown(player: Player): boolean
	local character = player.Character
	if not isPlaying() or not character or not LifeRules.knockDown(getLife(player), LifeConfig) then
		return false
	end
	CharacterService.lay(player, LifeConfig.CrawlSpeed)
	InventoryService.setHandsBusy(player, true)
	targets[player] = ReviveTarget.add(character)
	publish(player)
	tellOthers(player, "TeammateDown")
	return true
end

-- healthFactor: o de quem socorre.
local function revive(player: Player, healthFactor: number?): boolean
	if not LifeRules.revive(getLife(player)) then
		return false
	end
	standUp(player, LifeConfig.ReviveHealth * (healthFactor or 1))
	publish(player)
	return true
end

local function assist(helper: Player, target: Instance)
	local downed = Players:GetPlayerFromCharacter(target.Parent :: Model)
	if not downed or downed == helper or getLife(downed).State ~= "Downed" then
		return
	end
	-- Vale o kit de quem socorre ou o do próprio derrubado.
	local kit = LifeConfig.ReviveItem
	if not InventoryService.take(helper, kit) and not InventoryService.take(downed, kit) then
		Network.send(helper, "Notify", "NoRevivalKit")
		return
	end
	if revive(downed, ClassStats.get(helper, "ReviveHealth")) then
		getLife(helper).Revives += 1
		Network.send(downed, "Notify", "RevivedBy", helper.DisplayName)
	end
end

-- Quem não tem ninguém de pé por perto pode usar o próprio kit.
local function reviveSelf(player: Player): string?
	if getLife(player).State ~= "Downed" then
		return "NotDowned"
	elseif hasHelper(player) then
		return "WaitForHelp"
	end
	revive(player)
	return nil
end

local function onDied(player: Player)
	if not isPlaying() then
		return
	end
	targets[player] = nil
	LifeRules.eliminate(getLife(player))
	InventoryService.setHandsBusy(player, false)
	publish(player)
	tellOthers(player, "TeammateLost")
end

-- Saiu do mundo sem morrer: quem embarcou derrubado está a salvo.
local function onCharacterLost(player: Player)
	if player:GetAttribute(SessionAttributes.IsExtracted) and LifeRules.revive(getLife(player)) then
		targets[player] = nil
		InventoryService.setHandsBusy(player, false)
		publish(player)
	end
end

local function updateBleeding(seconds: number)
	local helpers: { [Player]: boolean } = {}
	for _, player in Players:GetPlayers() do
		local life = getLife(player)
		local target = targets[player]
		local helper = if life.State == "Downed" and target then InteractionService.getHolder(target) else nil
		player:SetAttribute(SessionAttributes.IsBeingHelped, if helper then true else nil)
		if helper then
			helpers[helper] = true
		end
		if life.State ~= "Downed" then
			continue
		end
		local hasRunOut = LifeRules.bleed(life, seconds, helper ~= nil)
		publish(player)
		if hasRunOut then
			CharacterService.kill(player)
		end
	end
	-- Só para o visual: quem socorre aparece ajoelhado.
	for _, player in Players:GetPlayers() do
		player:SetAttribute(SessionAttributes.IsHelping, helpers[player])
	end
end

local function updateTeam(seconds: number)
	local members: { LifeRules.Member } = {}
	for _, player in Players:GetPlayers() do
		-- Com alguém a bordo, a retirada parte por conta própria.
		if player:GetAttribute(SessionAttributes.IsExtracted) then
			lostFor = 0
			return
		end
		table.insert(members, {
			State = getLife(player).State,
			HasKit = InventoryService.find(player, LifeConfig.ReviveItem) ~= nil,
		})
	end
	if not LifeRules.isTeamLost(members, getPhase() ~= "InProgress") then
		lostFor = 0
		return
	end
	lostFor += seconds
	if lostFor >= LifeConfig.TeamLostSeconds and not isLost then
		isLost = true
		LifeService.TeamLost:fire()
	end
end

-- O colega que um espectador acompanha: o Roblox carrega o mapa em volta dele.
local function spectate(player: Player, userId: number)
	if not (player:GetAttribute(SessionAttributes.IsExtracted) or getLife(player).State == "Eliminated") then
		return
	end
	local target = Players:GetPlayerByUserId(userId)
	local character = target and CharacterService.getPosition(target) and target.Character
	if character then
		player.ReplicationFocus = character.PrimaryPart :: any
	end
end

function LifeService.getState(player: Player): LifeRules.State
	return getLife(player).State
end

function LifeService.getRevives(player: Player): number
	return getLife(player).Revives
end

-- Esquece a partida anterior.
function LifeService.reset()
	lives = {}
	table.clear(targets)
	lostFor, isLost = 0, false
	for _, player in Players:GetPlayers() do
		InventoryService.setHandsBusy(player, false)
		player.ReplicationFocus = nil :: any
		player:SetAttribute(SessionAttributes.IsBeingHelped, nil)
		player:SetAttribute(SessionAttributes.IsHelping, nil)
		publish(player)
	end
end

function LifeService.Init()
	InteractionService.registerHandler("Revive", {
		getActionText = function()
			return Texts.Actions.Revive
		end,
		getObjectText = function(target)
			local downed = Players:GetPlayerFromCharacter(target.Parent :: Model)
			return if downed then downed.DisplayName else ""
		end,
		interact = assist,
	})
	InventoryService.registerEffect("Revive", reviveSelf)
	CharacterService.setLethalHandler(knockDown)
	CharacterService.CharacterDied:connect(onDied)
	CharacterService.CharacterLost:connect(onCharacterLost)
	CharacterService.CharacterReady:connect(function(player: Player)
		player.ReplicationFocus = nil :: any
	end)
	Network.onEvent("CallForHelp", function(player)
		if getLife(player).State == "Downed" then
			for _, other in Players:GetPlayers() do
				if other ~= player then
					Network.send(other, "HelpRequested", player.UserId)
				end
			end
		end
	end)
	Network.onEvent("Spectate", spectate)

	-- Antes de o SpawnService criar o personagem: quem volta eliminado não renasce.
	Players.PlayerAdded:Connect(function(player)
		if isPlaying() then
			publish(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		targets[player] = nil
		local life = lives[player.UserId]
		if life and life.State == "Downed" then
			LifeRules.eliminate(life)
		end
	end)
end

function LifeService.Start()
	while true do
		local seconds = task.wait(TICK_SECONDS)
		if isPlaying() then
			updateBleeding(seconds)
			updateTeam(seconds)
		end
	end
end

return LifeService
