--!strict
--[[
	Grupos da base. As regras estão em PartyRules; aqui ficam os pedidos dos jogadores, a publicação
	do estado em ReplicatedStorage.Parties e a partida para a missão.

	Cada grupo é um Configuration com os atributos Members e Ready (UserIds separados por vírgula, o
	primeiro membro é o líder), MissionId, Size e IsStarting.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local InteractionService = require(ServerScriptService.Services.InteractionService)
local MissionService = require(ServerScriptService.Services.MissionService)
local MissionTeleport = require(ServerScriptService.Services.MissionTeleport)
local Network = require(ServerScriptService.Core.Network)
local PartyRules = require(ServerScriptService.Rules.PartyRules)
local SessionService = require(ServerScriptService.Services.SessionService)
local Texts = require(ReplicatedStorage.Configurations.Texts)

local PartyService = {}

local parties = PartyRules.new()
local folder = ReplicatedStorage.Parties

local function publish()
	for _, entry in folder:GetChildren() do
		if not parties.Parties[tonumber(entry.Name) :: number] then
			entry:Destroy()
		end
	end
	for id, party in parties.Parties do
		local ready = {}
		for _, member in party.Members do
			if party.Ready[member] then
				table.insert(ready, member)
			end
		end
		local entry = folder:FindFirstChild(tostring(id)) or Instance.new("Configuration")
		entry.Name = tostring(id)
		entry:SetAttribute("Members", table.concat(party.Members, ","))
		entry:SetAttribute("Ready", table.concat(ready, ","))
		entry:SetAttribute("MissionId", party.MissionId)
		entry:SetAttribute("Size", party.Size)
		entry:SetAttribute("IsStarting", party.IsStarting)
		entry.Parent = folder
	end
end

local function cancel(party: PartyRules.Party, reason: string)
	PartyRules.cancelStart(parties, party.Id)
	publish()
	for _, userId in party.Members do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			Network.send(player, "Notify", reason)
		end
	end
end

local function launch(party: PartyRules.Party)
	local data: MissionTeleport.MissionData = { MissionId = party.MissionId, Size = party.Size, Seed = MissionService.createSeed(), TeamSize = #party.Members }
	if RunService:IsStudio() then
		local refusal = MissionService.runLocally(data)
		if refusal then
			cancel(party, refusal)
		end
		return
	end
	local members: { Player } = {}
	for _, userId in party.Members do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			table.insert(members, player)
		end
	end
	if not MissionTeleport.sendToMission(members, data) then
		cancel(party, "TeleportFailed")
	end
end

-- Registra um pedido que só existe na base e responde com o motivo, se for recusado.
local function onRequest(name: string, action: (player: Player, ...any) -> string?)
	Network.onEvent(name, function(player, ...)
		if SessionService.getRole() ~= "Lobby" then
			return
		end
		local refusal = action(player, ...)
		if refusal then
			Network.send(player, "Notify", refusal)
		end
		publish()
	end)
end

function PartyService.Init()
	onRequest("CreateParty", function(player)
		return PartyRules.create(parties, player.UserId)
	end)
	onRequest("JoinParty", function(player, partyId)
		return PartyRules.join(parties, player.UserId, partyId)
	end)
	onRequest("LeaveParty", function(player)
		local party = PartyRules.getPartyOf(parties, player.UserId)
		if party and party.IsStarting then
			return "PartyStarting"
		end
		PartyRules.leave(parties, player.UserId)
		return nil
	end)
	onRequest("SetReady", function(player, isReady)
		return PartyRules.setReady(parties, player.UserId, isReady)
	end)
	onRequest("SelectMission", function(player, missionId, size)
		return PartyRules.select(parties, player.UserId, missionId, size)
	end)
	onRequest("StartMission", function(player)
		local refusal = PartyRules.start(parties, player.UserId)
		if not refusal then
			task.spawn(launch, PartyRules.getPartyOf(parties, player.UserId) :: PartyRules.Party)
		end
		return refusal
	end)

	InteractionService.registerHandler("Terminal", {
		getActionText = function()
			return Texts.Actions.ChooseMission
		end,
		getObjectText = function()
			return Texts.Objects.Terminal
		end,
		interact = function(player)
			Network.send(player, "OpenTerminal")
		end,
	})

	-- De volta à base, o mesmo grupo pode escolher outra missão.
	MissionService.ReturnedToBase:connect(function()
		for id in table.clone(parties.Parties) do
			PartyRules.cancelStart(parties, id)
		end
		publish()
	end)
	-- Quem não conseguiu viajar continua na base: o grupo dele volta a poder partir.
	MissionTeleport.setGiveUpHandler(function(player)
		local party = PartyRules.getPartyOf(parties, player.UserId)
		if party then
			cancel(party, "TeleportFailed")
		else
			Network.send(player, "Notify", "ReturnFailed")
		end
	end)
end

function PartyService.Start()
	Players.PlayerRemoving:Connect(function(player)
		PartyRules.leave(parties, player.UserId)
		publish()
	end)
end

return PartyService
