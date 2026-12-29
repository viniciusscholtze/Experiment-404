--!strict
--[[
	Sinalizar: o jogador aponta e a equipe inteira vê a marca. O cliente manda só a direção; o ponto e o que
	há nele são achados aqui.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CharacterService = require(ServerScriptService.Services.CharacterService)
local ExperimentService = require(ServerScriptService.Services.ExperimentService)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local Network = require(ServerScriptService.Core.Network)
local PingConfig = require(ReplicatedStorage.Configurations.PingConfig)
local SessionService = require(ServerScriptService.Services.SessionService)
local Sight = require(ReplicatedStorage.Modules.Sight)
local Tags = require(ReplicatedStorage.Shared.Tags)
local Texts = require(ReplicatedStorage.Configurations.Texts)

type Mark = { Position: Vector3, Kind: string, Label: string }

local PingService = {}

-- Uma criatura à vista e perto da mira vale mais que a parede atrás dela.
local function findCreature(eye: Vector3, direction: Vector3): Mark?
	local best: Vector3?, bestAlong = nil, PingConfig.Range
	for _, agent in ExperimentService.getAgents() do
		local position = agent:getPosition()
		local offset = position - eye
		-- Até onde a mira vai quando passa mais perto dela, e por quanto erra.
		local along = offset:Dot(direction)
		local miss = offset - direction * along
		local side = Vector3.new(miss.X, 0, miss.Z).Magnitude
		if
			not agent:isHidden()
			and along > 0
			and along < bestAlong
			and side <= PingConfig.CreatureReach + along * PingConfig.CreatureSpread
			and math.abs(miss.Y) <= PingConfig.CreatureHeight
			and Sight.isClear(eye, position, agent.Model)
		then
			best, bestAlong = position, along
		end
	end
	return if best then { Position = best + Vector3.new(0, 3, 0), Kind = "Creature", Label = Texts.Ping.Danger } else nil
end

-- O item ou equipamento apontado: o mais próximo da linha entre o olho e o que a mira acertou.
local function findObject(eye: Vector3, direction: Vector3, hit: RaycastResult): Mark?
	local best: Mark?, bestMiss = nil, PingConfig.ObjectReach
	for _, target in CollectionService:GetTagged(Tags.Interactable) do
		if not target:IsA("Model") or not target:IsDescendantOf(workspace) then
			continue
		end
		local item = ItemConfig[(target:GetAttribute("ItemId") :: string?) or ""]
		local object = (Texts.Objects :: any)[target:GetAttribute("Kind") or ""]
		if not item and not object then
			continue
		end
		-- O aviso fica onde o jogador olha para usar o objeto; o corpo dele pode estar bem abaixo.
		local anchor = target:FindFirstChild("PromptAnchor")
		local position = if anchor and anchor:IsA("BasePart") then anchor.Position else target:GetPivot().Position
		local along = math.clamp((position - eye):Dot(direction), 0, hit.Distance)
		local miss = if hit.Instance:IsDescendantOf(target) then 0 else (eye + direction * along - position).Magnitude
		if miss < bestMiss then
			bestMiss = miss
			best = { Position = position, Kind = if item then "Item" else "Objective", Label = if item then item.Name else object }
		end
	end
	return best
end

local function find(player: Player, direction: Vector3): Mark?
	local eye = CharacterService.getEyePosition(player)
	if not eye then
		return nil
	end
	local creature = findCreature(eye, direction)
	if creature then
		return creature
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character :: Instance }
	local hit = workspace:Raycast(eye, direction * PingConfig.Range, params)
	if not hit then
		return nil
	end
	return findObject(eye, direction, hit) or { Position = hit.Position + hit.Normal * 0.4, Kind = "Ping", Label = Texts.Ping.Here }
end

function PingService.Init()
	Network.onEvent("Ping", function(player, direction)
		if SessionService.getRole() ~= "Mission" then
			return
		end
		local mark = find(player, direction.Unit)
		if mark then
			mark.Label = `{player.DisplayName}: {mark.Label}`
			Network.broadcast("Reveal", `{PingConfig.Source}{player.UserId}`, { mark }, PingConfig.Seconds)
		end
	end)
end

return PingService
