--!strict
-- Console da sala de segurança: mostra as portas do complexo e as abre ou fecha à distância.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CharacterService = require(ServerScriptService.Services.CharacterService)
local DoorService = require(ServerScriptService.Services.DoorService)
local MissionConfig = require(ReplicatedStorage.Configurations.MissionConfig)
local Network = require(ServerScriptService.Core.Network)
local ObjectiveService = require(ServerScriptService.Services.ObjectiveService)
local PowerService = require(ServerScriptService.Services.PowerService)
local Tags = require(ReplicatedStorage.Shared.Tags)
local Texts = require(ReplicatedStorage.Configurations.Texts)

export type DoorEntry = { Id: number, Label: string, IsOpen: boolean }

local ConsoleService = {}

-- O console em que cada jogador está.
local users: { [Player]: BasePart } = {}

-- As portas comuns do mapa, pela ordem em que foram construídas. A passagem secreta não aparece.
local function listDoors(): ({ DoorEntry }, { [number]: Instance })
	local entries: { DoorEntry }, byId: { [number]: Instance } = {}, {}
	for _, door in CollectionService:GetTagged(Tags.Door) do
		local id = door:GetAttribute("DoorId") :: number?
		if id and door:IsDescendantOf(workspace) then
			byId[id] = door
			table.insert(entries, {
				Id = id,
				Label = door:GetAttribute("Label") :: string,
				IsOpen = door:GetAttribute("Open") == true,
			})
		end
	end
	table.sort(entries, function(a: DoorEntry, b: DoorEntry)
		return a.Id < b.Id
	end)
	return entries, byId
end

local function isAtConsole(player: Player): boolean
	local console, position = users[player], CharacterService.getPosition(player)
	return console ~= nil
		and console:IsDescendantOf(workspace)
		and position ~= nil
		and (position - console.Position).Magnitude <= MissionConfig.ConsoleReach
end

function ConsoleService.Init()
	ObjectiveService.registerKind("Console", {
		actionText = Texts.Actions.Access,
		interact = function(player, target)
			local anchor = target:FindFirstChild("PromptAnchor") :: BasePart
			if not PowerService.isPoweredAt(anchor.Position) then
				Network.send(player, "Notify", if PowerService.isPowered() then "SectorBlackout" else "NoPower")
				return
			end
			users[player] = anchor
			ObjectiveService.advance("AccessConsole")
			-- Antes da lista: o acesso encerra um bloqueio em andamento.
			ObjectiveService.EquipmentUsed:fire("Console")
			Network.send(player, "OpenConsole", (listDoors()))
		end,
	})

	Network.onRequest("SetConsoleDoor", function(player, id, isOpen)
		local _, byId = listDoors()
		if isAtConsole(player) and PowerService.isPowered() and byId[id] then
			DoorService.request(player, byId[id], isOpen)
		end
		return (listDoors())
	end)
end

function ConsoleService.Start()
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		users[player] = nil
	end)
end

return ConsoleService
