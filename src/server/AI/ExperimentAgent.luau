--!strict
--[[
	Corpo de um experimento no mundo: monta o que ele percebe, pede a decisão ao AIBrain e a executa.
	Anda por caminhos do PathfindingService, abre portas no caminho e causa dano.
]]
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AIBrain = require(ServerScriptService.Rules.AIBrain)
local CharacterService = require(ServerScriptService.Services.CharacterService)
local CombatRules = require(ServerScriptService.Rules.CombatRules)
local DefenseService = require(ServerScriptService.Services.DefenseService)
local DoorService = require(ServerScriptService.Services.DoorService)
local EquipmentConfig = require(ReplicatedStorage.Configurations.EquipmentConfig)
local ExperimentConfig = require(ReplicatedStorage.Configurations.ExperimentConfig)
local NavigationAgent = require(ServerScriptService.Rules.NavigationAgent)
local NoiseService = require(ServerScriptService.Services.NoiseService)
local Perception = require(ServerScriptService.Rules.Perception)
local PowerService = require(ServerScriptService.Services.PowerService)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Tags = require(ReplicatedStorage.Shared.Tags)

-- Abaixo disto, em studs por segundo, o jogador conta como parado.
local MOVING_SPEED = 2
local WAYPOINT_REACH = 3
local PATROL_REACH = 5
-- Sem avançar isto em STUCK_SECONDS, o caminho é refeito.
local STUCK_DISTANCE = 1
local STUCK_SECONDS = 2.5
-- Uma porta está no caminho se algum dos próximos pontos passa a menos disto dela.
local WAYPOINTS_AHEAD = 4
local DOOR_ON_PATH = 3.5
-- Estados recentes, guardados no modelo para quem investiga um comportamento estranho.
local HISTORY_SIZE = 8

local EYE_COLORS: { [string]: Color3 } = {
	Sleeping = Color3.fromRGB(70, 74, 72),
	Patrolling = Color3.fromRGB(236, 240, 232),
	Returning = Color3.fromRGB(236, 240, 232),
	Searching = Color3.fromRGB(236, 240, 232),
	Investigating = Color3.fromRGB(236, 222, 170),
	Suspicious = Color3.fromRGB(240, 186, 70),
	Chasing = Color3.fromRGB(232, 64, 48),
	Attacking = Color3.fromRGB(232, 64, 48),
	Stunned = Color3.fromRGB(110, 150, 220),
}

-- Estados em que ele procura em volta, com o campo de visão maior.
local ALERT_STATES = { Chasing = true, Attacking = true, Searching = true }

-- Caída: o olho apagado a distingue de uma criatura só atordoada.
local DOWN_COLOR = Color3.fromRGB(24, 26, 28)

export type Impact = { Damage: number, StunSeconds: number, From: Vector3 }

local ExperimentAgent = {}
ExperimentAgent.__index = ExperimentAgent

export type Agent = typeof(setmetatable(
	{} :: {
		Model: Model,
		Profile: ExperimentConfig.Profile,
		Memory: AIBrain.Memory,
		_humanoid: Humanoid,
		_root: BasePart,
		_eye: BasePart,
		_home: Vector3,
		_patrolPoint: Vector3,
		_waypoints: { Vector3 },
		_waypointIndex: number,
		_pathGoal: Vector3?,
		_pathAt: number,
		_isComputing: boolean,
		_lastProgress: Vector3,
		_lastProgressAt: number,
		-- Até quando fica parado vigiando, no ponto de patrulha.
		HoldUntil: number,
		Health: number,
		IsDown: boolean,
	},
	ExperimentAgent
))

local function choosePatrolPoint(except: Vector3?): Vector3
	local points = {}
	for _, point in CollectionService:GetTagged(Tags.ExperimentPoint) do
		if point:IsA("BasePart") and point:IsDescendantOf(workspace.ActiveMission) then
			if not except or (point.Position - except).Magnitude > 10 then
				table.insert(points, point.Position)
			end
		end
	end
	return if #points > 0 then points[math.random(1, #points)] else except or Vector3.zero
end

function ExperimentAgent.new(model: Model, profile: ExperimentConfig.Profile, home: Vector3, now: number): Agent
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model.PrimaryPart :: BasePart
	local self = setmetatable({
		Model = model,
		Profile = profile,
		Memory = AIBrain.new(now, profile),
		_humanoid = humanoid,
		_root = root,
		_eye = model:FindFirstChild("Eye") :: BasePart,
		_home = home,
		_patrolPoint = choosePatrolPoint(home),
		_waypoints = {} :: { Vector3 },
		_waypointIndex = 1,
		_pathGoal = nil :: Vector3?,
		_pathAt = 0,
		_isComputing = false,
		_lastProgress = root.Position,
		_lastProgressAt = now,
		HoldUntil = 0,
		Health = profile.Health,
		IsDown = false,
	}, ExperimentAgent)
	-- O servidor controla a criatura; nenhum cliente pode mover o corpo dela.
	root:SetNetworkOwner(nil)
	return self
end

local function getEyePosition(self: Agent): Vector3
	return self._eye.Position
end

-- Vê o corpo ou só a cabeça: um móvel baixo no meio não esconde quem está de pé.
local function canSee(player: Player, eye: Vector3, position: Vector3, params: RaycastParams): boolean
	if workspace:Raycast(eye, position - eye, params) == nil then
		return true
	end
	local head = CharacterService.getEyePosition(player)
	return head ~= nil and workspace:Raycast(eye, head - eye, params) == nil
end

-- Quem a criatura poderia perceber, com o que ela vê de cada um.
local function sense(self: Agent, now: number): AIBrain.Senses
	local eye = getEyePosition(self)
	local look = self._root.CFrame.LookVector
	local fieldOfView = if ALERT_STATES[self.Memory.State] then self.Profile.AlertFieldOfView else self.Profile.FieldOfView
	local range = if PowerService.isPowered() then self.Profile.VisionRange else self.Profile.DarkVisionRange
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignored: { Instance } = { self.Model, workspace.DynamicObjects }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignored, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignored

	local targets: { AIBrain.Target } = {}
	for _, player in Players:GetPlayers() do
		local position = CharacterService.getPosition(player)
		-- Quem já caiu deixa de interessar: é a chance de um colega chegar até ele.
		if not position or CharacterService.isDowned(player) or player:GetAttribute(SessionAttributes.IsExtracted) then
			continue
		end
		local offset = position - eye
		local distance = ((position - self._root.Position) * Vector3.new(1, 0, 1)).Magnitude
		local isVisible = distance <= range
			and Perception.isInFieldOfView(look.X, look.Z, offset.X, offset.Z, fieldOfView)
			and canSee(player, eye, position, params)
		table.insert(targets, {
			Id = player.UserId,
			Position = position,
			Distance = distance,
			IsVisible = isVisible,
			IsMoving = CharacterService.getSpeed(player) > MOVING_SPEED,
		})
	end
	return {
		Now = now,
		Position = self._root.Position,
		Targets = targets,
		Noises = NoiseService.hear(eye, self.Model),
		PatrolPoint = self._patrolPoint,
		Home = self._home,
	}
end

local function computePath(self: Agent, goal: Vector3, now: number)
	self._isComputing = true
	self._pathGoal = goal
	self._pathAt = now
	task.spawn(function()
		local path = PathfindingService:CreatePath(NavigationAgent :: any)
		local ok = pcall(function()
			path:ComputeAsync(self._root.Position, goal)
		end)
		self._isComputing = false
		if not self.Model.Parent then
			return
		end
		local waypoints = {}
		if ok and path.Status == Enum.PathStatus.Success then
			for _, waypoint in path:GetWaypoints() do
				table.insert(waypoints, waypoint.Position)
			end
		else
			-- Sem caminho calculado, segue em linha reta.
			table.insert(waypoints, goal)
		end
		self._waypoints = waypoints
		self._waypointIndex = math.min(2, #waypoints)
	end)
end

-- A porta fica no trecho do caminho que vem a seguir?
local function isOnPath(self: Agent, position: Vector3): boolean
	for index = self._waypointIndex, math.min(self._waypointIndex + WAYPOINTS_AHEAD, #self._waypoints) do
		if ((self._waypoints[index] - position) * Vector3.new(1, 0, 1)).Magnitude <= DOOR_ON_PATH then
			return true
		end
	end
	return false
end

-- Abre só as portas por onde o caminho passa; as do lado ficam como estão.
local function openDoorsAhead(self: Agent)
	for _, door in CollectionService:GetTagged(Tags.Door) do
		if
			door:IsDescendantOf(workspace)
			and door:GetAttribute("Open") ~= true
			and not door:GetAttribute("Locked")
			-- A passagem secreta continua secreta.
			and not door:GetAttribute("MaxDistance")
		then
			local position = (door :: Model):GetPivot().Position
			local distance = ((position - self._root.Position) * Vector3.new(1, 0, 1)).Magnitude
			if distance <= ExperimentConfig.DoorReach and isOnPath(self, position) then
				DoorService.setOpen(door, true, self.Model)
			end
		end
	end
end

local function move(self: Agent, goal: Vector3?, speed: number, now: number)
	local humanoid = self._humanoid
	-- Já está lá: não há o que andar.
	if goal and ((goal - self._root.Position) * Vector3.new(1, 0, 1)).Magnitude < WAYPOINT_REACH then
		goal = nil
	end
	if not goal then
		self._waypoints = {}
		humanoid:Move(Vector3.zero)
		humanoid.WalkSpeed = 0
		self._lastProgress, self._lastProgressAt = self._root.Position, now
		return
	end
	humanoid.WalkSpeed = speed
	local isStale = not self._pathGoal
		or (goal - (self._pathGoal :: Vector3)).Magnitude > ExperimentConfig.RepathDistance
		or now - self._pathAt > ExperimentConfig.RepathSeconds
	local isStuck = (self._root.Position - self._lastProgress).Magnitude < STUCK_DISTANCE
		and now - self._lastProgressAt > STUCK_SECONDS
	if (isStale or isStuck or #self._waypoints == 0) and not self._isComputing then
		computePath(self, goal, now)
		if isStuck then
			self._lastProgress, self._lastProgressAt = self._root.Position, now
			if self.Memory.State == "Patrolling" then
				self._patrolPoint = choosePatrolPoint(self._patrolPoint)
			end
		end
	end
	if (self._root.Position - self._lastProgress).Magnitude >= STUCK_DISTANCE then
		self._lastProgress, self._lastProgressAt = self._root.Position, now
	end

	local waypoint = self._waypoints[self._waypointIndex]
	while waypoint and ((waypoint - self._root.Position) * Vector3.new(1, 0, 1)).Magnitude < WAYPOINT_REACH do
		self._waypointIndex += 1
		waypoint = self._waypoints[self._waypointIndex]
	end
	if waypoint then
		humanoid:MoveTo(waypoint)
	end
	openDoorsAhead(self)
end

local function face(self: Agent, point: Vector3)
	local position = self._root.Position
	local flat = Vector3.new(point.X, position.Y, point.Z)
	if (flat - position).Magnitude > 0.5 then
		self._root.CFrame = CFrame.lookAt(position, flat)
	end
end

function ExperimentAgent.step(self: Agent, dt: number, now: number)
	if not self.Model.Parent or self._humanoid.Health <= 0 then
		return
	end
	local senses = sense(self, now)
	-- Parado vigiando: o ponto de patrulha é onde ele está.
	if now < self.HoldUntil then
		senses.PatrolPoint = self._root.Position
	end
	local decision = AIBrain.step(self.Memory, senses, dt, self.Profile)

	if self.Memory.State ~= "Patrolling" then
		self.HoldUntil = 0
	elseif now >= self.HoldUntil and ((self._patrolPoint - self._root.Position) * Vector3.new(1, 0, 1)).Magnitude < PATROL_REACH then
		if self.HoldUntil > 0 then
			self.HoldUntil = 0
			self._patrolPoint = choosePatrolPoint(self._patrolPoint)
		else
			local watch = self.Profile.WatchSeconds
			self.HoldUntil = now + watch[1] + math.random() * (watch[2] - watch[1])
		end
	end
	move(self, decision.MoveTo, decision.Speed, now)
	if not decision.MoveTo and decision.FaceTo then
		face(self, decision.FaceTo)
	end

	if decision.HitTargetId then
		local player = Players:GetPlayerByUserId(decision.HitTargetId)
		if player then
			local isBlocked = DefenseService.strike(player, self.Profile.AttackDamage, self._root.Position)
			if isBlocked then
				self:stun(EquipmentConfig.Shield.StunSeconds, now)
			end
		end
	end

	if self.IsDown and self.Memory.State ~= "Stunned" then
		self.IsDown = false
	end
	local color = if self.IsDown then DOWN_COLOR else EYE_COLORS[self.Memory.State] or EYE_COLORS.Patrolling
	if self._eye.Color ~= color then
		self._eye.Color = color
		local gaze = self._eye:FindFirstChild("Gaze")
		if gaze and gaze:IsA("Light") then
			gaze.Color = color
			gaze.Enabled = not self.IsDown
		end
	end
	if self.Model:GetAttribute("State") ~= self.Memory.State then
		self.Model:SetAttribute("State", self.Memory.State)
		local history = string.split((self.Model:GetAttribute("History") :: string?) or "", " ")
		table.insert(history, self.Memory.State)
		while #history > HISTORY_SIZE do
			table.remove(history, 1)
		end
		self.Model:SetAttribute("History", table.concat(history, " "))
	end
end

function ExperimentAgent.stun(self: Agent, seconds: number, now: number)
	AIBrain.stun(self.Memory, now, seconds * self.Profile.StunFactor)
end

function ExperimentAgent.getPosition(self: Agent): Vector3
	return self._root.Position
end

function ExperimentAgent.getSpeed(self: Agent): number
	return (self._root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
end

-- O corpo que os disparos podem acertar.
function ExperimentAgent.getBody(self: Agent): CombatRules.Body
	return {
		Feet = self._root.Position - Vector3.new(0, self._humanoid.HipHeight + self._root.Size.Y / 2, 0),
		Height = self.Profile.BodyHeight,
		Radius = self.Profile.BodyRadius,
		WeakSpot = getEyePosition(self),
		WeakRadius = self.Profile.WeakRadius,
	}
end

-- Recebe um disparo. Retorna true se ele a derrubou.
function ExperimentAgent.takeHit(self: Agent, impact: Impact, now: number): boolean
	-- Caída, nada mais a afeta até se levantar.
	if self.IsDown then
		return false
	end
	self.Health -= impact.Damage
	if self.Health <= 0 then
		self.Health = self.Profile.Health
		self.IsDown = true
		AIBrain.knockDown(self.Memory, now, self.Profile.DownSeconds)
		return true
	end
	if impact.StunSeconds > 0 then
		self:stun(impact.StunSeconds, now)
	end
	AIBrain.alert(self.Memory, now, impact.From)
	return false
end

return ExperimentAgent
