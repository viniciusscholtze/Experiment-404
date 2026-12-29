--!strict
--[[
	A voz e os passos das criaturas. O que se ouve vem do que o servidor já publica: State, Hits, Pose e
	Duct. Cada mudança de estado tem um som, para o jogador saber, sem ver, o que ela percebeu.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Audio = require(script.Parent.Parent.Core.Audio)
local Tags = require(ReplicatedStorage.Shared.Tags)

type Voice = {
	-- Som de cada estado ao entrar nele.
	States: { [string]: string },
	-- De tempos em tempos, em estados calmos: é como se ouve que ela está por perto.
	Idle: string,
	IdleSeconds: { number },
	Hurt: string,
	Step: string,
	-- Studs entre dois passos, parado e por stud por segundo.
	Stride: { number },
}

local VOICES: { [string]: Voice } = {
	Observer = {
		States = {
			Suspicious = "ObserverNotice",
			Chasing = "ObserverRoar",
			Attacking = "ObserverAttack",
			Stunned = "ObserverHurt",
			Searching = "ObserverIdle",
		},
		Idle = "ObserverIdle",
		IdleSeconds = { 6, 13 },
		Hurt = "ObserverHurt",
		Step = "ObserverStep",
		Stride = { 1.45, 0.17 },
	},
	Crawler = {
		States = {
			Investigating = "CrawlerNotice",
			Suspicious = "CrawlerNotice",
			Chasing = "CrawlerScream",
			Attacking = "CrawlerAttack",
			Stunned = "CrawlerHurt",
			Fleeing = "CrawlerHurt",
		},
		Idle = "CrawlerIdle",
		IdleSeconds = { 4, 9 },
		Hurt = "CrawlerHurt",
		Step = "CrawlerStep",
		Stride = { 1.1, 0.05 },
	},
}
local CALM = { Patrolling = true, Investigating = true, Searching = true, Returning = true }
-- O mesmo som de estado não se repete antes disto: na luta, ela vai e volta entre perseguir e atacar.
local REPEAT_SECONDS: { [string]: number } = { Chasing = 9, Default = 3 }
-- De um passo a outro de lugar, um salto maior que isto é um transporte, e não uma caminhada.
local MAX_STRIDE = 6
local STEP_SPEED = 1.5
local RATTLE_SECONDS = 0.55

type Creature = {
	Model: Model,
	Voice: Voice,
	LastPosition: Vector3?,
	Walked: number,
	NextIdle: number,
	Played: { [string]: number },
	Hits: number,
	NextRattle: number,
	InDuct: Sound?,
	Connections: { RBXScriptConnection },
}

local CreatureSoundController = {}

local creatures: { [Instance]: Creature } = {}
local random = Random.new()

local function getRoot(creature: Creature): BasePart?
	local root = creature.Model:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function say(creature: Creature, name: string)
	local root = getRoot(creature)
	if root then
		Audio.play(name, root)
	end
end

local function onState(creature: Creature)
	local state = creature.Model:GetAttribute("State") :: string?
	local name = state and creature.Voice.States[state]
	if not state or not name then
		return
	end
	local now = os.clock()
	if now - (creature.Played[state] or -math.huge) >= (REPEAT_SECONDS[state] or REPEAT_SECONDS.Default) then
		creature.Played[state] = now
		creature.NextIdle = now + random:NextNumber(creature.Voice.IdleSeconds[1], creature.Voice.IdleSeconds[2])
		say(creature, name)
	end
end

local function onPose(creature: Creature)
	local pose = creature.Model:GetAttribute("Pose")
	local root = getRoot(creature)
	if pose == "Entering" or pose == "Emerging" then
		local duct = creature.Model:GetAttribute("Duct") :: CFrame?
		if duct then
			Audio.play("DuctOpen", duct.Position + Vector3.new(0, 1.5, 0))
		end
	elseif pose == "Down" then
		say(creature, "CreatureFall")
	end
	-- Correndo por cima do teto: o metal dos dutos geme por onde ela passa.
	if pose == "Hidden" and root and not creature.InDuct then
		creature.InDuct = Audio.loop("DuctMove", root)
	elseif pose ~= "Hidden" and creature.InDuct then
		Audio.stop(creature.InDuct, 0.6)
		creature.InDuct = nil
	end
end

local function onAdded(model: Instance)
	local voice = VOICES[model.Name]
	if not voice or not model:IsA("Model") or creatures[model] or not model:IsDescendantOf(workspace) then
		return
	end
	local creature: Creature = {
		Model = model,
		Voice = voice,
		LastPosition = nil,
		Walked = 0,
		NextIdle = os.clock() + random:NextNumber(voice.IdleSeconds[1], voice.IdleSeconds[2]),
		Played = {},
		Hits = (model:GetAttribute("Hits") :: number?) or 0,
		NextRattle = 0,
		InDuct = nil,
		Connections = {},
	}
	creatures[model] = creature
	creature.Connections = {
		model:GetAttributeChangedSignal("State"):Connect(function()
			onState(creature)
		end),
		model:GetAttributeChangedSignal("Pose"):Connect(function()
			onPose(creature)
		end),
		model:GetAttributeChangedSignal("Hits"):Connect(function()
			Audio.play("CreatureHit", getRoot(creature))
			say(creature, voice.Hurt)
		end),
	}
end

local function onRemoved(model: Instance)
	local creature = creatures[model]
	if creature then
		creatures[model] = nil
		for _, connection in creature.Connections do
			connection:Disconnect()
		end
		Audio.stop(creature.InDuct)
	end
end

local function step(dt: number)
	local now = os.clock()
	for model, creature in creatures do
		local root = getRoot(creature)
		if not root then
			creature.LastPosition = nil
			continue
		end
		local pose = model:GetAttribute("Pose")
		if pose == "Rattling" then
			local duct = model:GetAttribute("Duct") :: CFrame?
			if duct and now >= creature.NextRattle then
				creature.NextRattle = now + RATTLE_SECONDS
				Audio.play("DuctRattle", duct.Position + Vector3.new(0, 1.5, 0))
			end
		end
		local position = root.Position * Vector3.new(1, 0, 1)
		local moved = if creature.LastPosition then (position - creature.LastPosition).Magnitude else 0
		creature.LastPosition = position
		local speed = moved / math.max(dt, 1e-3)
		if model:GetAttribute("Duct") or speed < STEP_SPEED or moved > MAX_STRIDE then
			creature.Walked = 0
		else
			creature.Walked += moved
			if creature.Walked >= creature.Voice.Stride[1] + creature.Voice.Stride[2] * speed then
				creature.Walked = 0
				-- Correndo, pisa mais forte.
				Audio.play(creature.Voice.Step, root, { Volume = math.clamp(0.55 + speed / 28, 0.55, 1.4) })
			end
		end
		if now >= creature.NextIdle then
			creature.NextIdle = now + random:NextNumber(creature.Voice.IdleSeconds[1], creature.Voice.IdleSeconds[2])
			if CALM[model:GetAttribute("State") :: string] and not model:GetAttribute("Duct") then
				say(creature, creature.Voice.Idle)
			end
		end
	end
end

function CreatureSoundController.Start()
	CollectionService:GetInstanceAddedSignal(Tags.Experiment):Connect(onAdded)
	CollectionService:GetInstanceRemovedSignal(Tags.Experiment):Connect(onRemoved)
	for _, model in CollectionService:GetTagged(Tags.Experiment) do
		onAdded(model)
	end
	RunService.Heartbeat:Connect(step)
end

return CreatureSoundController
