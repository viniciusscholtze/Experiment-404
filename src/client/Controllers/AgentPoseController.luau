--!strict
--[[
	Aplica as posturas do AgentPose ao corpo dos jogadores, por cima da animação do Roblox: rastejar,
	ser socorrido, socorrer e levantar. Escreve as juntas a cada quadro, depois da animação e antes da
	física: é o modo indicado pelo Roblox, que recalcula as juntas e não replica esta mudança.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AgentPose = require(ReplicatedStorage.Modules.AgentPose)
local Life = require(script.Parent.Parent.Core.Life)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)

-- Quanto se anda, em studs, a cada braço que puxa.
local STUDS_PER_PULL = 1.7
local CRAWL_SPEED = 2.5
-- Rapidez com que chega à postura e com que volta à animação comum.
local ENTER_RESPONSE = 9
local CHANGE_RESPONSE = 7
local LEAVE_RESPONSE = 6
-- De joelho no chão, antes de ficar de pé.
local RISING_SECONDS = 0.7

type Track = {
	Character: Model,
	GetPose: () -> string?,
	-- Os avatares atuais usam AnimationConstraint; os antigos, Motor6D.
	Joints: { [string]: any },
	Current: AgentPose.Joints,
	Weight: number,
	Phase: number,
	Moving: number,
	WasDown: boolean,
	RisingUntil: number,
}

local AgentPoseController = {}

local tracks: { [Model]: Track } = {}

local function damp(response: number, dt: number): number
	return 1 - math.exp(-response * dt)
end

local function findJoint(part: Instance?): any
	if part then
		for _, child in part:GetChildren() do
			if child:IsA("AnimationConstraint") or child:IsA("Motor6D") then
				return child
			end
		end
	end
	return nil
end

-- As partes podem ser trocadas quando a aparência carrega; por isso as juntas são conferidas sempre.
local function getJoint(track: Track, name: string): any
	local joint = track.Joints[name]
	if not joint or not joint:IsDescendantOf(track.Character) then
		joint = findJoint(track.Character:FindFirstChild(AgentPose.Parts[name]))
		track.Joints[name] = joint
	end
	return joint
end

local function update(track: Track, dt: number)
	local character = track.Character
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not (root and root:IsA("BasePart")) then
		return
	end
	local name = track.GetPose()
	local isDown = name == "Crawling" or name == "Helped"
	if track.WasDown and not isDown then
		track.RisingUntil = os.clock() + RISING_SECONDS
	end
	track.WasDown = isDown
	if not name and os.clock() < track.RisingUntil and humanoid.Health > 0 then
		name = "Rising"
	end
	if not name and track.Weight < 0.01 then
		track.Weight = 0
		return
	end
	local animator = humanoid:FindFirstChildOfClass("Animator") :: any
	-- Longe da câmera, o Roblox pula quadros da animação e a junta ainda guarda a pose anterior.
	if animator and animator.EvaluationThrottled then
		return
	end

	if name then
		local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		track.Phase += speed * dt / STUDS_PER_PULL
		track.Moving += (math.min(1, speed / CRAWL_SPEED) - track.Moving) * damp(8, dt)
		local target = AgentPose.get(name, {
			Phase = track.Phase,
			Moving = track.Moving,
			Clock = os.clock(),
			HipHeight = humanoid.HipHeight,
		})
		-- Vindo da animação comum, começa direto na postura: quem a traz aos poucos é o peso.
		local blend = if track.Weight == 0 then 1 else damp(CHANGE_RESPONSE, dt)
		for joint, frame in target do
			local current = track.Current[joint]
			track.Current[joint] = if current then current:Lerp(frame, blend) else frame
		end
		track.Weight += (1 - track.Weight) * damp(ENTER_RESPONSE, dt)
	else
		track.Weight -= track.Weight * damp(LEAVE_RESPONSE, dt)
	end
	for joint, frame in track.Current do
		local instance = getJoint(track, joint)
		if instance then
			instance.Transform = instance.Transform:Lerp(frame, track.Weight)
		end
	end
end

-- getPose diz, a cada quadro, a postura do personagem; nil é a animação comum.
function AgentPoseController.track(character: Model, getPose: () -> string?)
	tracks[character] = {
		Character = character,
		GetPose = getPose,
		Joints = {},
		Current = {},
		Weight = 0,
		Phase = 0,
		Moving = 0,
		WasDown = false,
		RisingUntil = 0,
	}
end

local function trackPlayer(player: Player, character: Model)
	AgentPoseController.track(character, function()
		if Life.isDowned(player) then
			return if player:GetAttribute(SessionAttributes.IsBeingHelped) then "Helped" else "Crawling"
		end
		return if player:GetAttribute(SessionAttributes.IsHelping) then "Helping" else nil
	end)
end

function AgentPoseController.Start()
	RunService.PreSimulation:Connect(function(dt)
		-- Com streaming, o personagem de um colega distante sai do mundo e volta sem avisos confiáveis.
		for _, player in Players:GetPlayers() do
			local character = player.Character
			if character and not tracks[character] then
				trackPlayer(player, character)
			end
		end
		for character, track in tracks do
			if character:IsDescendantOf(workspace) then
				update(track, dt)
			elseif not Players:GetPlayerFromCharacter(character) then
				tracks[character] = nil
			end
		end
	end)
end

return AgentPoseController
