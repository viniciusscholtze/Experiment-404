--!strict
-- Regiões que contaminam ou tratam quem está dentro delas (tag ContaminationZone).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CharacterService = require(ServerScriptService.Services.CharacterService)
local Tags = require(ReplicatedStorage.Shared.Tags)

local CHECK_SECONDS = 0.25

local HazardService = {}

local function isInside(zone: BasePart, position: Vector3): boolean
	local offset = zone.CFrame:PointToObjectSpace(position)
	local half = zone.Size / 2
	return math.abs(offset.X) <= half.X and math.abs(offset.Y) <= half.Y and math.abs(offset.Z) <= half.Z
end

local function check(seconds: number)
	local zones = CollectionService:GetTagged(Tags.ContaminationZone)
	if #zones == 0 then
		return
	end
	for _, player in Players:GetPlayers() do
		local position = CharacterService.getPosition(player)
		if not position then
			continue
		end
		local rate = 0
		for _, zone in zones do
			if zone:IsA("BasePart") and zone:IsDescendantOf(workspace) and isInside(zone, position) then
				rate += (zone:GetAttribute("ContaminationPerSecond") :: number?) or 0
			end
		end
		if rate ~= 0 then
			CharacterService.addContamination(player, rate * seconds)
		end
	end
end

function HazardService.Start()
	while true do
		check(task.wait(CHECK_SECONDS))
	end
end

return HazardService
