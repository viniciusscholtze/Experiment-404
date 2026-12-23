--!strict
-- Coleta: coloca itens nos pontos do mapa (tag ItemSpawn) e os entrega a quem os pega.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local InteractionService = require(ServerScriptService.Services.InteractionService)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local ItemSpawner = require(ServerScriptService.Services.ItemSpawner)
local Network = require(ServerScriptService.Core.Network)
local Tags = require(ReplicatedStorage.Shared.Tags)
local Texts = require(ReplicatedStorage.Configurations.Texts)

local SUPPORT_SEARCH = 3

local PickupService = {}

local function pickUp(player: Player, item: Instance)
	-- Nada aqui espera: entre conferir e destruir, nenhum outro pedido é atendido. Por isso dois
	-- jogadores nunca recebem o mesmo item.
	if not item:IsDescendantOf(workspace) then
		return
	end
	if InventoryService.give(player, item:GetAttribute("ItemId") :: string, item:GetAttribute("Charge") :: number?) then
		item:Destroy()
	else
		Network.send(player, "Notify", "InventoryFull")
	end
end

local function spawnAt(point: Instance)
	if point:IsA("BasePart") and point:IsDescendantOf(workspace) then
		-- O item se apoia no que houver logo abaixo do ponto.
		local top = point.Position + Vector3.new(0, point.Size.Y / 2 + 0.1, 0)
		local support = workspace:Raycast(top, Vector3.new(0, -SUPPORT_SEARCH, 0))
		local _, yaw = point.CFrame:ToEulerAnglesYXZ()
		ItemSpawner.spawn(point:GetAttribute("ItemId") :: string, if support then support.Position else top, yaw)
	end
end

function PickupService.Init()
	InteractionService.registerHandler("Item", {
		getActionText = function()
			return Texts.Actions.PickUp
		end,
		getObjectText = function(item)
			return ItemConfig[item:GetAttribute("ItemId") :: string].Name
		end,
		interact = pickUp,
	})
end

function PickupService.Start()
	CollectionService:GetInstanceAddedSignal(Tags.ItemSpawn):Connect(spawnAt)
	for _, point in CollectionService:GetTagged(Tags.ItemSpawn) do
		spawnAt(point)
	end
end

return PickupService
