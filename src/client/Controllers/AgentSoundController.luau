--!strict
-- Os sons de cada agente, o deste jogador e os dos colegas: passos, lanterna, recarga, disparos, dor
-- e habilidades.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Audio = require(script.Parent.Parent.Core.Audio)
local Network = require(script.Parent.Parent.Core.Network)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)

-- Studs entre dois passos, andando e correndo.
local WALK_STRIDE, SPRINT_STRIDE = 5, 7
local CRAWL_STRIDE = 3
local STEP_SPEED = 2
local MAX_MOVE = 6
-- Os próprios passos, mais baixos que os dos outros: o jogador precisa ouvir em volta.
local OWN_STEP = 0.5
local SPRINT_STEP = 1.7
local CRAWL_STEP = 0.5
local HURT_SECONDS = 0.35
-- O som da habilidade de cada classe.
local ABILITIES: { [string]: string } = {
	Security = "AbilitySecurity",
	Scientist = "AbilityScientist",
	Engineer = "AbilityEngineer",
	Medic = "AbilityMedic",
	Explorer = "AbilityExplorer",
}

type Agent = { LastPosition: Vector3?, Walked: number, Health: number, NextHurt: number, WasInAir: boolean, Connections: { RBXScriptConnection } }

local AgentSoundController = {}

local localPlayer = Players.LocalPlayer
local agents: { [Player]: Agent } = {}

local function getRoot(player: Player): BasePart?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- O próprio jogador se ouve de dentro, sem direção; os outros, de onde estão.
local function playFrom(player: Player, name: string, volume: number?)
	local root = getRoot(player)
	if root then
		Audio.play(name, if player == localPlayer then nil else root, { Volume = volume })
	end
end

local function onAdded(player: Player)
	if agents[player] then
		return
	end
	local agent: Agent = {
		LastPosition = nil,
		Walked = 0,
		Health = (player:GetAttribute(SessionAttributes.Health) :: number?) or 100,
		NextHurt = 0,
		WasInAir = false,
		Connections = {},
	}
	agents[player] = agent
	local function on(name: string, run: () -> ())
		table.insert(agent.Connections, player:GetAttributeChangedSignal(name):Connect(run))
	end
	on(SessionAttributes.IsFlashlightOn, function()
		playFrom(player, "FlashlightClick")
	end)
	on(SessionAttributes.IsReloading, function()
		if player:GetAttribute(SessionAttributes.IsReloading) then
			playFrom(player, "Reload")
		end
	end)
	on(SessionAttributes.Health, function()
		local health = (player:GetAttribute(SessionAttributes.Health) :: number?) or 0
		local lost = agent.Health - health
		agent.Health = health
		if lost >= 4 and os.clock() >= agent.NextHurt then
			agent.NextHurt = os.clock() + HURT_SECONDS
			playFrom(player, "AgentHurt", math.clamp(lost / 25, 0.6, 1.4))
		end
	end)
	on(SessionAttributes.LifeState, function()
		if player:GetAttribute(SessionAttributes.LifeState) == "Downed" then
			playFrom(player, "AgentFall")
		end
	end)
end

local function onRemoved(player: Player)
	local agent = agents[player]
	if agent then
		agents[player] = nil
		for _, connection in agent.Connections do
			connection:Disconnect()
		end
	end
end

local function step()
	for player, agent in agents do
		local root = getRoot(player)
		local humanoid = root and (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
		if not root or not humanoid then
			agent.LastPosition = nil
			continue
		end
		local position = root.Position * Vector3.new(1, 0, 1)
		local moved = if agent.LastPosition then (position - agent.LastPosition).Magnitude else 0
		agent.LastPosition = position
		local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		-- Só o próprio personagem sabe em que piso está; os outros contam como no chão.
		local isInAir = player == localPlayer and humanoid.FloorMaterial == Enum.Material.Air
		if agent.WasInAir and not isInAir then
			playFrom(player, "Step", SPRINT_STEP * OWN_STEP)
			agent.Walked = 0
		end
		agent.WasInAir = isInAir
		if isInAir or speed < STEP_SPEED or moved > MAX_MOVE then
			continue
		end
		agent.Walked += moved
		local isDowned = player:GetAttribute(SessionAttributes.LifeState) == "Downed"
		local isSprinting = player:GetAttribute(SessionAttributes.IsSprinting) == true
		local stride = if isDowned then CRAWL_STRIDE elseif isSprinting then SPRINT_STRIDE else WALK_STRIDE
		if agent.Walked >= stride then
			agent.Walked = 0
			local volume = if isDowned then CRAWL_STEP elseif isSprinting then SPRINT_STEP else 1
			playFrom(player, "Step", volume * (if player == localPlayer then OWN_STEP else 1))
		end
	end
end

function AgentSoundController.Start()
	Players.PlayerAdded:Connect(onAdded)
	Players.PlayerRemoving:Connect(onRemoved)
	for _, player in Players:GetPlayers() do
		onAdded(player)
	end
	RunService.Heartbeat:Connect(step)

	Network.on("ShotFired", function(userId: number, itemId: string, finish: Vector3, kind: string)
		local shooter = Players:GetPlayerByUserId(userId)
		if shooter then
			playFrom(shooter, if itemId == "ExperimentalRifle" then "RifleShot" else "PistolShot")
		end
		if kind == "Wall" then
			Audio.play("ShotWall", finish)
		end
	end)
	Network.on("Notify", function(key: string)
		if key == "ShieldBlocked" or key == "ShieldBroken" or key == "BlockHeld" then
			Audio.play("ShieldBlock", nil)
		elseif key == "ObjectiveDone" or key == "PrimaryDone" then
			Audio.play("ObjectiveDone", nil)
		end
	end)
	Network.on("AbilityUsed", function(userId: number, classId: string)
		local user = Players:GetPlayerByUserId(userId)
		if user and ABILITIES[classId] then
			playFrom(user, ABILITIES[classId])
		end
	end)
	Network.on("ShowDocument", function()
		Audio.play("Paper", nil)
	end)
	Network.on("OpenConsole", function()
		Audio.play("ConsoleBeep", nil)
	end)
	Network.on("DetectorPing", function(found: { Vector3 })
		Audio.play("DetectorPing", nil, { Speed = if #found > 0 then 1.3 else 0.8, Volume = if #found > 0 then 1 else 0.4 })
	end)
	-- Pegar um item: o inventário ganhou algo.
	local function count(): number
		local items = 0
		for _, slot in string.split((localPlayer:GetAttribute(SessionAttributes.Inventory) :: string?) or "", ",") do
			items += if slot ~= "" and slot ~= "+" then 1 else 0
		end
		return items
	end
	local carried = count()
	localPlayer:GetAttributeChangedSignal(SessionAttributes.Inventory):Connect(function()
		local now = count()
		if now > carried then
			Audio.play("PickUp", nil)
		end
		carried = now
	end)
end

return AgentSoundController
