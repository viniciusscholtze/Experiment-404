--!strict
--[[
	Corpo de um experimento no mundo: monta o que ele percebe, pede a decisão ao AIBrain e a executa.
	Anda por caminhos do PathfindingService, abre portas no caminho e causa dano. Algumas criaturas também
	viajam por dutos (DuctTravel) e fogem da luz (GlareService).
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
local CreatureRigs = require(ReplicatedStorage.Modules.CreatureRigs)
local DoorService = require(ServerScriptService.Services.DoorService)
local DuctRules = require(ServerScriptService.Rules.DuctRules)
local DuctTravel = require(ServerScriptService.AI.DuctTravel)
local EquipmentConfig = require(ReplicatedStorage.Configurations.EquipmentConfig)
local ExperimentConfig = require(ReplicatedStorage.Configurations.ExperimentConfig)
local GlareRules = require(ServerScriptService.Rules.GlareRules)
local GlareService = require(ServerScriptService.Services.GlareService)
local MapIndex = require(ServerScriptService.Services.MapIndex)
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
-- Uma porta está no caminho se o percurso até algum dos próximos pontos passa a menos disto dela.
local WAYPOINTS_AHEAD = 4
local DOOR_ON_PATH = 3.5
-- Estados recentes, guardados no modelo para quem investiga um comportamento estranho.
local HISTORY_SIZE = 8
-- Caída, começa a se levantar quando falta isto para acordar.
local RISE_SECONDS = 1.8
-- O olho do servidor acompanha a postura quando se afasta mais que isto de onde ela o põe.
local EYE_TOLERANCE = 0.3
-- A esta distância da frente de um duto, entra nele.
local DUCT_REACH = 3.6
-- Quem está a menos disto da saída de um duto a faz escolher outra.
local BLOCKED_EXIT = 7
-- Parada, escolhe para onde olhar entre tantas direções, medindo a vista até este alcance, e fica este
-- tempo em cada uma.
local LOOKOUT_DIRECTIONS, LOOKOUT_RANGE, LOOKOUT_HEIGHT = 16, 120, 2
local LOOKOUT_SECONDS = 1.6
-- Estados em que um duto serve de atalho. Perseguindo, ela vem pelo chão, à vista.
local DUCT_STATES = { Patrolling = true, Investigating = true, Returning = true }
-- Recolhida, some se ninguém estiver a menos disto; e, de todo modo, depois deste tempo.
local LEAVE_DISTANCE, LEAVE_SECONDS = 50, 45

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

type Plan = { Entry: CFrame, Exit: CFrame?, Goal: Vector3 }

local ExperimentAgent = {}
ExperimentAgent.__index = ExperimentAgent

export type Agent = typeof(setmetatable(
	{} :: {
		Model: Model,
		Profile: ExperimentConfig.Profile,
		Memory: AIBrain.Memory,
		_humanoid: Humanoid,
		_root: BasePart,
		-- Só nas que têm um olho aceso.
		_eye: BasePart?,
		_eyeWeld: Weld?,
		-- A mesma postura que os clientes mostram.
		_rig: CreatureRigs.Rig,
		_body: CreatureRigs.Body,
		_bodyAt: number,
		_pose: string,
		_poseSince: number,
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
		-- Viagem em andamento, e a planejada: o duto a que ela está indo, e por onde sair.
		_trip: DuctTravel.Trip?,
		_plan: Plan?,
		-- A porta que está forçando, e desde quando.
		_door: Instance?,
		_doorSince: number,
		-- Para onde olha enquanto vigia.
		_lookouts: { Vector3 },
		_glare: GlareRules.State,
		_isDazzled: boolean,
		-- Foi recolhida: está indo embora. IsGone: já pode ser retirada do mapa.
		LeavingSince: number?,
		IsGone: boolean,
	},
	ExperimentAgent
))

-- darkPreference: quantas vezes mais chance têm os pontos sem luz.
local function choosePatrolPoint(except: Vector3?, darkPreference: number?): Vector3
	local points: { Vector3 }, weights: { number }, total = {}, {}, 0
	for _, point in MapIndex.getTagged(Tags.ExperimentPoint) do
		if point:IsA("BasePart") and (not except or (point.Position - except).Magnitude > 10) then
			local weight = if darkPreference and not PowerService.isLitAt(point.Position) then darkPreference else 1
			table.insert(points, point.Position)
			table.insert(weights, weight)
			total += weight
		end
	end
	local left = math.random() * total
	for index, weight in weights do
		left -= weight
		if left <= 0 then
			return points[index]
		end
	end
	return points[#points] or except or Vector3.zero
end

local function getDucts(): { CFrame }
	local ducts = {}
	for _, duct in MapIndex.getTagged(Tags.Duct) do
		if duct:IsA("BasePart") then
			table.insert(ducts, duct.CFrame)
		end
	end
	return ducts
end

-- Onde está cada jogador de pé.
local function getPeople(): { Vector3 }
	local people = {}
	for _, player in Players:GetPlayers() do
		local position = CharacterService.getPosition(player)
		if position and not CharacterService.isDowned(player) then
			table.insert(people, position)
		end
	end
	return people
end

function ExperimentAgent.new(model: Model, profile: ExperimentConfig.Profile, home: Vector3, now: number): Agent
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model.PrimaryPart :: BasePart
	local rig = CreatureRigs[profile.Model]
	local self = setmetatable({
		Model = model,
		Profile = profile,
		Memory = AIBrain.new(now, profile),
		_humanoid = humanoid,
		_root = root,
		_eye = model:FindFirstChild("Eye") :: BasePart?,
		_eyeWeld = model:FindFirstChild("EyeWeld") :: Weld?,
		_rig = rig,
		_body = rig.new(),
		_bodyAt = now,
		_pose = "Sleeping",
		_poseSince = now,
		_home = home,
		_patrolPoint = choosePatrolPoint(home, profile.DarkPreference),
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
		_trip = nil :: DuctTravel.Trip?,
		_plan = nil :: Plan?,
		_door = nil :: Instance?,
		_doorSince = 0,
		_lookouts = {} :: { Vector3 },
		_glare = GlareRules.new(),
		_isDazzled = false,
		LeavingSince = nil :: number?,
		IsGone = false,
	}, ExperimentAgent)
	-- O servidor controla a criatura; nenhum cliente pode mover o corpo dela.
	root:SetNetworkOwner(nil)
	return self
end

-- O chão sob a criatura, virado para onde ela olha: a origem das posturas.
local function getFloor(self: Agent): CFrame
	if self._trip then
		return DuctTravel.getFloor(self._trip, os.clock())
	end
	return self._root.CFrame * CFrame.new(0, -(self._humanoid.HipHeight + self._root.Size.Y / 2), 0)
end

-- Leva o corpo até o instante atual e diz onde está cada osso.
local function solveBody(self: Agent): CreatureRigs.Frames
	local now = os.clock()
	self._rig.step(self._body, {
		Pose = self._pose,
		Elapsed = now - self._poseSince,
		Clock = workspace:GetServerTimeNow(),
		Speed = self:getSpeed(),
	}, math.max(0, now - self._bodyAt))
	self._bodyAt = now
	return self._rig.solve(self._body)
end

-- De onde ela vê. A cabeça vai à frente do corpo: encostada a uma parede, ela não vê do outro lado.
local function getSightPosition(self: Agent, params: RaycastParams): Vector3
	local eye = (getFloor(self) * self._rig.getEye(solveBody(self))).Position
	local neck = Vector3.new(self._root.Position.X, eye.Y, self._root.Position.Z)
	local wall = workspace:Raycast(neck, eye - neck, params)
	return if wall then neck + (eye - neck).Unit * math.max(0, wall.Distance - 0.2) else eye
end

local function getPose(self: Agent, now: number): string
	if self.IsDown then
		return if self.Memory.StunnedUntil - now < RISE_SECONDS then "Rising" else "Down"
	elseif self._trip then
		return self._trip.Phase
	end
	return if self._isDazzled then "Dazzled" else self.Memory.State
end

-- Avisa os clientes da postura nova e põe o olho do servidor no lugar.
local function updatePose(self: Agent, now: number)
	local pose = getPose(self, now)
	if self._pose ~= pose or self.Model:GetAttribute("Pose") == nil then
		self._pose, self._poseSince = pose, now
		self.Model:SetAttribute("Pose", pose)
		self.Model:SetAttribute("PoseAt", workspace:GetServerTimeNow())
	end
	local weld = self._eyeWeld
	if not weld then
		return
	end
	local place = self._root.CFrame:ToObjectSpace(getFloor(self) * solveBody(self).Head)
	if (place.Position - weld.C0.Position).Magnitude > EYE_TOLERANCE then
		weld.C0 = place
	end
end

-- Vê o corpo ou só a cabeça: um móvel baixo no meio não esconde quem está de pé.
local function canSee(player: Player, eye: Vector3, position: Vector3, params: RaycastParams): boolean
	if workspace:Raycast(eye, position - eye, params) == nil then
		return true
	end
	local head = CharacterService.getEyePosition(player)
	return head ~= nil and workspace:Raycast(eye, head - eye, params) == nil
end

-- Só o cenário bloqueia a visão da criatura e a luz que chega a ela.
local function getSightParams(self: Agent): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignored: { Instance } = { self.Model, workspace.DynamicObjects }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignored, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignored
	return params
end

-- Quem a criatura poderia perceber, com o que ela vê de cada um.
local function sense(self: Agent, now: number, params: RaycastParams): AIBrain.Senses
	local look = self._root.CFrame.LookVector
	local fieldOfView = if ALERT_STATES[self.Memory.State] then self.Profile.AlertFieldOfView else self.Profile.FieldOfView
	local hasLight = PowerService.isPoweredAt(self._root.Position)
	local range = if hasLight then self.Profile.VisionRange else self.Profile.DarkVisionRange
	local eye = getSightPosition(self, params)

	local targets: { AIBrain.Target } = {}
	for _, player in Players:GetPlayers() do
		local position = CharacterService.getPosition(player)
		-- Quem já caiu deixa de interessar: é a chance de um colega chegar até ele.
		if not position or CharacterService.isDowned(player) or player:GetAttribute(SessionAttributes.IsExtracted) then
			continue
		end
		local offset = position - self._root.Position
		local distance = (offset * Vector3.new(1, 0, 1)).Magnitude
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
		Noises = NoiseService.hear(eye, self.Model, self.Profile.HearingFactor),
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

-- A porta fica no trecho do caminho que vem a seguir? Conta o percurso entre os pontos, e não só eles: em
-- linha reta, sem rota calculada, há um ponto só, do outro lado.
local function isOnPath(self: Agent, position: Vector3): boolean
	local flat = Vector3.new(1, 0, 1)
	local door, from = position * flat, self._root.Position * flat
	for index = self._waypointIndex, math.min(self._waypointIndex + WAYPOINTS_AHEAD, #self._waypoints) do
		local to = self._waypoints[index] * flat
		local along = to - from
		local through = if along.Magnitude > 0.01 then math.clamp((door - from):Dot(along) / along:Dot(along), 0, 1) else 0
		-- Com a porta já atrás dela, o trecho mais próximo é o começo: não conta.
		if through > 0.01 and (from + along * through - door).Magnitude <= DOOR_ON_PATH then
			return true
		end
		from = to
	end
	return false
end

-- Larga a porta que estava forçando. Também quando ela sai do mapa ou muda de ideia: senão, a porta
-- continuaria tremendo.
local function releaseDoor(self: Agent)
	if self._door then
		self._door:SetAttribute("Forced", nil)
		self._door = nil
	end
end

-- Força só as portas por onde o caminho passa; as do lado ficam como estão. A porta treme, e abre
-- depois de DoorForceSeconds.
local function forceDoorsAhead(self: Agent, now: number)
	local target: Instance?, nearest = nil, math.huge
	for _, door in CollectionService:GetTagged(Tags.Door) do
		if
			door:IsDescendantOf(workspace)
			and door:GetAttribute("Open") ~= true
			and not door:GetAttribute("Locked")
			and not door:GetAttribute("Lockdown")
			-- A passagem secreta continua secreta.
			and not door:GetAttribute("MaxDistance")
		then
			local position = (door :: Model):GetPivot().Position
			local distance = ((position - self._root.Position) * Vector3.new(1, 0, 1)).Magnitude
			if distance <= ExperimentConfig.DoorReach and distance < nearest and isOnPath(self, position) then
				target, nearest = door, distance
			end
		end
	end
	if self._door ~= target then
		releaseDoor(self)
		self._door, self._doorSince = target, now
		if target then
			target:SetAttribute("Forced", true)
		end
	elseif target and now - self._doorSince >= ExperimentConfig.DoorForceSeconds then
		releaseDoor(self)
		DoorService.setOpen(target, true, self.Model)
	end
end

type View = { Point: Vector3, Distance: number }

-- Os lados para onde vale a pena olhar deste lugar: os que têm a vista mais longa, do maior ao menor.
local function getLookouts(self: Agent, params: RaycastParams): { Vector3 }
	local from = self._root.Position + Vector3.new(0, LOOKOUT_HEIGHT, 0)
	local views: { View } = {}
	for index = 0, LOOKOUT_DIRECTIONS - 1 do
		local angle = 2 * math.pi * index / LOOKOUT_DIRECTIONS
		local direction = Vector3.new(math.sin(angle), 0, math.cos(angle))
		local wall = workspace:Raycast(from, direction * LOOKOUT_RANGE, params)
		table.insert(views, { Point = from + direction * 20, Distance = if wall then wall.Distance else LOOKOUT_RANGE })
	end
	table.sort(views, function(a: View, b: View)
		return a.Distance > b.Distance
	end)
	local points: { Vector3 } = {}
	for _, view in views do
		local isApart = true
		for _, point in points do
			isApart = isApart and (point - view.Point).Magnitude > 24
		end
		-- Duas direções vizinhas mostram o mesmo corredor.
		if isApart and #points < 3 and (#points == 0 or view.Distance > 12) then
			table.insert(points, view.Point)
		end
	end
	return points
end

local function move(self: Agent, goal: Vector3?, speed: number, now: number)
	local humanoid = self._humanoid
	-- Já está lá: não há o que andar.
	if goal and ((goal - self._root.Position) * Vector3.new(1, 0, 1)).Magnitude < WAYPOINT_REACH then
		goal = nil
	end
	if not goal then
		self._waypoints = {}
		forceDoorsAhead(self, now)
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
				self._patrolPoint = choosePatrolPoint(self._patrolPoint, self.Profile.DarkPreference)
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
	forceDoorsAhead(self, now)
end

local function face(self: Agent, point: Vector3)
	local position = self._root.Position
	local flat = Vector3.new(point.X, position.Y, point.Z)
	if (flat - position).Magnitude > 0.5 then
		self._root.CFrame = CFrame.lookAt(position, flat)
	end
end

-- Põe a raiz onde a viagem manda, fora do alcance da física, ou a devolve ao chão na saída.
local function placeForTrip(self: Agent, trip: DuctTravel.Trip?, floor: CFrame)
	local root = self._root
	root.Anchored = trip ~= nil
	root.CanCollide = trip == nil
	root.CFrame = floor * CFrame.new(0, self._humanoid.HipHeight + root.Size.Y / 2, 0)
	if not trip then
		root.AssemblyLinearVelocity = Vector3.zero
		root:SetNetworkOwner(nil)
	end
	self.Model:SetAttribute("Duct", if trip then DuctTravel.getMouth(trip) else nil)
end

local function startTrip(self: Agent, trip: DuctTravel.Trip, now: number)
	self._trip, self._plan = trip, nil
	releaseDoor(self)
	self._isDazzled = false
	self._humanoid:Move(Vector3.zero)
	self._waypoints = {}
	placeForTrip(self, trip, DuctTravel.getFloor(trip, now))
end

local function stepTrip(self: Agent, trip: DuctTravel.Trip, now: number)
	local phase = trip.Phase
	local isTraveling = DuctTravel.step(trip, now, function(planned)
		local people = getPeople()
		for _, person in people do
			if planned and ((person - planned.Position) * Vector3.new(1, 0, 1)).Magnitude < BLOCKED_EXIT then
				planned = nil
			end
		end
		local ducts = getDucts()
		local far = DuctRules.chooseFar(ducts, people, DuctRules.EXIT_CLEARANCE, math.random())
		return planned or (if far then ducts[far] else trip.Entry)
	end)
	if self.LeavingSince and trip.Phase == "Hidden" then
		self.IsGone = true
	end
	if isTraveling then
		-- Passando pela grade, a raiz não precisa acompanhar: cada cliente calcula onde o corpo está.
		if trip.Phase ~= phase or trip.Phase == "Hidden" then
			placeForTrip(self, trip, DuctTravel.getFloor(trip, now))
		end
	else
		self._trip = nil
		placeForTrip(self, nil, DuctTravel.getFront(DuctTravel.getMouth(trip)))
		self._lastProgress, self._lastProgressAt = self._root.Position, now
	end
end

-- Foge para o duto mais seguro ou, sem um, para um canto escuro longe de todos.
local function flee(self: Agent, now: number, seconds: number)
	local people, ducts = getPeople(), getDucts()
	local position = self._root.Position
	local hideout = if self.Profile.DuctSpeed then DuctRules.chooseHideout(ducts, position, people) else nil
	if hideout then
		local entry = ducts[hideout]
		self._plan = { Entry = entry, Exit = nil, Goal = DuctTravel.getFront(entry).Position }
		AIBrain.repel(self.Memory, now, DuctTravel.getFront(entry).Position, seconds)
		return
	end
	local best, bestScore = position, -math.huge
	for _, point in MapIndex.getTagged(Tags.ExperimentPoint) do
		if point:IsA("BasePart") then
			local score = -(point.Position - position).Magnitude * 0.5
			for _, person in people do
				score += math.min(60, (point.Position - person).Magnitude) / #people
			end
			if score > bestScore then
				best, bestScore = point.Position, score
			end
		end
	end
	self._plan = nil
	AIBrain.repel(self.Memory, now, best, seconds)
end

-- Troca o destino pelo duto que leva até lá, se for um bom atalho, e entra nele ao chegar.
local function routeThroughDucts(self: Agent, wanted: Vector3?, now: number): Vector3?
	local speed = self.Profile.DuctSpeed
	local state = self.Memory.State
	-- Fugindo, já ao lado do duto, não há mais para onde andar, mas falta entrar.
	local goal = if state == "Fleeing" and self._plan then self._plan.Goal else wanted
	if not speed or not goal or not (DUCT_STATES[state] or state == "Fleeing") then
		self._plan = nil
		return goal
	end
	local plan: Plan? = self._plan
	if plan and (plan.Goal - goal).Magnitude > ExperimentConfig.RepathDistance then
		plan = nil
	end
	if not plan and state ~= "Fleeing" then
		local ducts = getDucts()
		local entry, exit = DuctRules.chooseRoute(ducts, self._root.Position, goal, getPeople())
		if entry and exit then
			plan = { Entry = ducts[entry], Exit = ducts[exit], Goal = goal }
		end
	end
	self._plan = plan :: any
	if not plan then
		return goal
	end
	local front = DuctTravel.getFront(plan.Entry).Position
	if ((front - self._root.Position) * Vector3.new(1, 0, 1)).Magnitude < DUCT_REACH then
		startTrip(self, DuctTravel.enter(plan.Entry, plan.Exit, speed, self.Memory.FleeUntil - now, now), now)
	end
	return front
end

-- A luz das lanternas: encolhe-se e, depois de um tempo, foge.
local function feelGlare(self: Agent, params: RaycastParams, dt: number, now: number)
	local config = self.Profile.Glare
	if not config then
		return
	end
	local state = self.Memory.State
	local isExposed = state ~= "Stunned" and state ~= "Fleeing"
	local lighters = if isExposed then GlareService.getLighters(self._root.Position, config, params) else {}
	self._isDazzled = #lighters > 0
	if GlareRules.step(self._glare, #lighters, dt, now, config) then
		self._isDazzled = false
		GlareService.spend(lighters, config.BatteryCost)
		flee(self, now, config.FleeSeconds)
	end
end

-- Cor do olho, postura, estado e histórico, para os clientes.
local function publish(self: Agent, now: number)
	local eye = self._eye
	local color = if self.IsDown then DOWN_COLOR else EYE_COLORS[self.Memory.State] or EYE_COLORS.Patrolling
	if eye and eye.Color ~= color then
		eye.Color = color
		local gaze = eye:FindFirstChild("Gaze", true)
		if gaze and gaze:IsA("Light") then
			gaze.Color = color
			gaze.Enabled = not self.IsDown
		end
	end
	updatePose(self, now)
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

local function leave(self: Agent, since: number, now: number)
	local state = self.Memory.State
	if state ~= "Fleeing" and state ~= "Stunned" then
		flee(self, now, LEAVE_SECONDS)
	end
	if now - since > 6 then
		local nearest = math.huge
		for _, person in getPeople() do
			nearest = math.min(nearest, (person - self._root.Position).Magnitude)
		end
		self.IsGone = nearest > LEAVE_DISTANCE or now - since > LEAVE_SECONDS
	end
end

function ExperimentAgent.step(self: Agent, dt: number, now: number)
	if not self.Model.Parent or self._humanoid.Health <= 0 then
		return
	end
	if self._trip then
		stepTrip(self, self._trip, now)
		publish(self, now)
		return
	end
	if self.LeavingSince then
		leave(self, self.LeavingSince, now)
	end
	local params = getSightParams(self)
	feelGlare(self, params, dt, now)
	local senses = sense(self, now, params)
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
			self._patrolPoint = choosePatrolPoint(self._patrolPoint, self.Profile.DarkPreference)
		else
			local watch = self.Profile.WatchSeconds
			self.HoldUntil = now + watch[1] + math.random() * (watch[2] - watch[1])
			self._lookouts = getLookouts(self, params)
		end
	end
	-- Parado, vigia um corredor de cada vez, em vez de encarar a parede a que chegou.
	if now < self.HoldUntil and self.Memory.State == "Patrolling" and #self._lookouts > 0 then
		local left = self.HoldUntil - now
		decision.MoveTo = nil
		decision.FaceTo = self._lookouts[math.floor(left / LOOKOUT_SECONDS) % #self._lookouts + 1]
	end
	local goal = routeThroughDucts(self, decision.MoveTo, now)
	if self._trip then
		publish(self, now)
		return
	end
	local speed = decision.Speed
	if self.Profile.LitSpeedFactor and PowerService.isLitAt(self._root.Position) then
		speed *= self.Profile.LitSpeedFactor
	end
	if self._isDazzled and self.Profile.Glare then
		speed *= self.Profile.Glare.SlowFactor
	end
	move(self, goal, speed, now)
	if not goal and decision.FaceTo then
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
	publish(self, now)
end

-- Surge de dentro de um duto, com o aviso da grade.
function ExperimentAgent.emerge(self: Agent, duct: CFrame, now: number)
	startTrip(self, DuctTravel.arrive(duct, now), now)
	publish(self, now)
end

-- Vai embora: foge até um duto e some. Quem conduz as criaturas a retira quando IsGone.
function ExperimentAgent.recall(self: Agent, now: number)
	self.LeavingSince = self.LeavingSince or now
end

-- Em viagem pelos dutos, nada a alcança.
function ExperimentAgent.isHidden(self: Agent): boolean
	local trip = self._trip
	return trip ~= nil and (trip.Phase == "Hidden" or trip.Phase == "Rattling")
end

-- Tira a criatura do mapa.
function ExperimentAgent.destroy(self: Agent)
	releaseDoor(self)
	self.Model:Destroy()
end

function ExperimentAgent.stun(self: Agent, seconds: number, now: number)
	AIBrain.stun(self.Memory, now, seconds * self.Profile.StunFactor)
end

function ExperimentAgent.getPosition(self: Agent): Vector3
	return self._root.Position
end

function ExperimentAgent.getSpeed(self: Agent): number
	local trip = self._trip
	if trip then
		return if DuctTravel.isMoving(trip) then self.Profile.DuctSpeed or 0 else 0
	end
	return (self._root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
end

-- O corpo que os disparos podem acertar.
function ExperimentAgent.getBody(self: Agent): CombatRules.Body
	if self:isHidden() then
		return { Capsules = {}, WeakSpot = self._root.Position, WeakRadius = 0 }
	end
	local floor, frames = getFloor(self), solveBody(self)
	local capsules = self._rig.getCapsules(frames)
	for _, capsule in capsules do
		capsule.A, capsule.B = floor * capsule.A, floor * capsule.B
	end
	return {
		Capsules = capsules,
		WeakSpot = (floor * self._rig.getEye(frames)).Position,
		WeakRadius = self.Profile.WeakRadius,
	}
end

-- Recebe um disparo. Retorna true se ele a derrubou.
function ExperimentAgent.takeHit(self: Agent, impact: Impact, now: number): boolean
	-- Caída, nada mais a afeta até se levantar; passando por uma grade, também não.
	if self.IsDown or self._trip then
		return false
	end
	self.Health -= impact.Damage
	-- Cada novo valor faz o corpo se encolher, aqui e nos clientes.
	self._rig.flinch(self._body)
	self.Model:SetAttribute("Hits", ((self.Model:GetAttribute("Hits") :: number?) or 0) + 1)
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
