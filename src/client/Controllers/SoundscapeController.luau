--!strict
--[[
	O clima da missão: o fundo grave que nunca para, estalos distantes e a tensão, que cresce com a
	criatura mais próxima até virar batimento e perseguição.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Audio = require(script.Parent.Parent.Core.Audio)
local Session = require(script.Parent.Parent.Core.Session)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local SoundConfig = require(ReplicatedStorage.Configurations.SoundConfig)
local Tags = require(ReplicatedStorage.Shared.Tags)
local Tension = require(ReplicatedStorage.Modules.Tension)

local TICK_SECONDS = 0.1
-- Estalos e pancadas de longe, em um ponto qualquer em volta.
local DISTANT_SECONDS = { 16, 42 }
local DISTANT_STUDS = { 35, 65 }
local SPOTTED_SECONDS = 20
-- A tensão sobe depressa e demora a passar.
local RISE, FALL = 2.4, 0.35

local SoundscapeController = {}

local localPlayer = Players.LocalPlayer
local state = ReplicatedStorage.SessionState
local random = Random.new()
local tension = 0

-- De 0 a 1. Publicada para os efeitos visuais.
function SoundscapeController.getTension(): number
	return tension
end

local function getThreats(eye: Vector3): { Tension.Threat }
	local threats: { Tension.Threat } = {}
	for _, model in CollectionService:GetTagged(Tags.Experiment) do
		local root = if model:IsDescendantOf(workspace) then model:FindFirstChild("HumanoidRootPart") else nil
		if root and root:IsA("BasePart") then
			table.insert(threats, {
				Distance = (root.Position - eye).Magnitude,
				State = (model:GetAttribute("State") :: string?) or "Sleeping",
			})
		end
	end
	return threats
end

local function run(loops: { [string]: Sound })
	local nextDistant = os.clock() + random:NextNumber(DISTANT_SECONDS[1], DISTANT_SECONDS[2])
	local nextBeat, nextSpotted, wasHunted = 0, 0, false
	while state:GetAttribute(SessionAttributes.ServerRole) == "Mission" do
		local dt = task.wait(TICK_SECONDS)
		local camera = workspace.CurrentCamera
		local now = os.clock()
		local phase = state:GetAttribute(SessionAttributes.MissionPhase)
		local isPlaying = phase == "InProgress" or phase == "Extracting" or phase == "Boarding"
		if not camera then
			continue
		end
		local eye = camera.CFrame.Position
		local target = if isPlaying then Tension.measure(getThreats(eye)) else 0
		tension += (target - tension) * (1 - math.exp(-(if target > tension then RISE else FALL) * dt))

		local isPowered = state:GetAttribute(SessionAttributes.IsPowered) == true
		Audio.fade(loops.Rumble, if isPlaying then 1 else 0.4, 2)
		Audio.fade(loops.Drone, if isPlaying then 0.35 + 0.65 * tension else 0, 1)
		Audio.fade(loops.Air, if isPlaying and isPowered then 1 else 0, 3)
		Audio.fade(loops.Chase, if tension > 0.7 then (tension - 0.7) / 0.3 else 0, 0.5)

		-- Uma criatura passou a caçar, e perto: um golpe de cordas, raro para não cansar.
		local isHunted = target >= Tension.HUNTED
		if isHunted and not wasHunted and now >= nextSpotted then
			nextSpotted = now + SPOTTED_SECONDS
			Audio.play("SpottedSting", nil)
		end
		wasHunted = isHunted

		local health = (localPlayer:GetAttribute(SessionAttributes.Health) :: number?) or 100
		local beat = Tension.getHeartbeat(tension, if isPlaying and localPlayer.Character then health else 100)
		if beat and now >= nextBeat then
			nextBeat = now + beat.Seconds
			Audio.play("Heartbeat", nil, { Volume = beat.Volume })
		end

		if isPlaying and now >= nextDistant then
			nextDistant = now + random:NextNumber(DISTANT_SECONDS[1], DISTANT_SECONDS[2])
			local angle = random:NextNumber(0, 2 * math.pi)
			local away = random:NextNumber(DISTANT_STUDS[1], DISTANT_STUDS[2])
			Audio.play("Distant", eye + Vector3.new(math.cos(angle) * away, random:NextNumber(0, 8), math.sin(angle) * away))
		end
	end
	tension = 0
end

function SoundscapeController.Start()
	while true do
		local isMission = Session.getRole() == "Mission"
		SoundService.AmbientReverb = if isMission then SoundConfig.Reverb.Mission else SoundConfig.Reverb.Lobby
		if isMission then
			local loops = {
				Rumble = Audio.loop("Rumble", nil),
				Drone = Audio.loop("Drone", nil, { Volume = 0 }),
				Air = Audio.loop("Air", nil, { Volume = 0 }),
				Chase = Audio.loop("Chase", nil, { Volume = 0 }),
			}
			run(loops)
			for _, sound in loops do
				Audio.stop(sound, 1)
			end
		else
			local air = Audio.loop("LobbyAir", nil)
			state:GetAttributeChangedSignal(SessionAttributes.ServerRole):Wait()
			Audio.stop(air, 1)
		end
	end
end

return SoundscapeController
