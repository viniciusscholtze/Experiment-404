--!strict
--[[
	Dono da vida, energia, contaminação e velocidade de cada personagem.

	O cliente só informa se quer correr (SetSprinting). O servidor simula a energia, define a
	velocidade e confere o deslocamento. Os valores são publicados em atributos do Player.

	Outros serviços alteram o personagem somente pelas funções deste módulo.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local CharacterConfig = require(ReplicatedStorage.Configurations.CharacterConfig)
local ClassStats = require(ReplicatedStorage.Modules.ClassStats)
local ContaminationRules = require(ServerScriptService.Rules.ContaminationRules)
local EnergyModel = require(ServerScriptService.Rules.EnergyModel)
local Log = require(ReplicatedStorage.Modules.Log)
local Modifiers = require(ServerScriptService.Rules.Modifiers)
local MovementAudit = require(ServerScriptService.Rules.MovementAudit)
local Network = require(ServerScriptService.Core.Network)
local RateLimiter = require(ReplicatedStorage.Modules.RateLimiter)
local NoiseConfig = require(ReplicatedStorage.Configurations.NoiseConfig)
local NoiseService = require(ServerScriptService.Services.NoiseService)
local Signal = require(ReplicatedStorage.Modules.Signal)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)

-- Abaixo disto, em studs por segundo, o personagem conta como parado.
local MOVING_SPEED = 2
-- O motor ainda posiciona o personagem no ponto de surgimento logo depois de criá-lo.
local SPAWN_SETTLE_SECONDS = 0.5
-- Do centro da raiz aos olhos.
local EYE_OFFSET = Vector3.new(0, 1.5, 0)
-- Em avatares maiores ou menores, a câmera sobe ou desce com a raiz.
local STANDARD_ROOT_HEIGHT = 2

type State = {
	Humanoid: Humanoid,
	Root: BasePart,
	Energy: EnergyModel.State,
	Contamination: number,
	Modifiers: Modifiers.Modifiers,
	Audit: MovementAudit.MovementAudit,
	-- Última posição aceita pela conferência de deslocamento.
	LastPosition: Vector3,
	-- Para onde o personagem volta se um deslocamento for recusado.
	SafeCFrame: CFrame,
	-- Velocidade horizontal medida na última atualização.
	Speed: number,
	FootstepIn: number,
	-- Velocidade de quem foi derrubado e rasteja; nil para quem está de pé.
	CrawlSpeed: number?,
	-- Até quando nada o fere, em os.clock().
	ProtectedUntil: number,
}

local CharacterService = {
	-- O personagem surgiu e já pode ser alterado. (player: Player)
	CharacterReady = Signal.new(),
	-- O personagem morreu ou saiu do jogo. (player: Player, where: CFrame)
	CharacterLost = Signal.new(),
	-- O personagem morreu, e não apenas saiu. (player: Player)
	CharacterDied = Signal.new(),
}

local log = Log.new("CharacterService")
local correctionLog = RateLimiter.new({ Max = 3, Seconds = 30 })
local states: { [Player]: State } = {}
local sprintRequests: { [Player]: boolean } = {}
-- Consultado antes de um golpe fatal; retorna true se assumiu o destino do jogador.
local onLethal: ((player: Player) -> boolean)? = nil

local function getSpeed(state: State, isRunning: boolean): number
	if state.CrawlSpeed then
		return state.CrawlSpeed
	end
	local base = if isRunning then CharacterConfig.SprintSpeed else CharacterConfig.WalkSpeed
	return base * state.Modifiers:get("Speed")
end

local function release(player: Player)
	local state = states[player]
	if state then
		states[player] = nil
		player:SetAttribute(SessionAttributes.IsSprinting, false)
		CharacterService.CharacterLost:fire(player, state.SafeCFrame)
	end
end

-- Atributos iguais não replicam de novo; o arredondamento reduz as mudanças.
local function publish(player: Player, state: State, energyLimit: number, isSprinting: boolean)
	player:SetAttribute(SessionAttributes.Energy, math.round(state.Energy.Value))
	player:SetAttribute(SessionAttributes.EnergyLimit, math.round(energyLimit))
	player:SetAttribute(SessionAttributes.IsExhausted, state.Energy.IsExhausted)
	player:SetAttribute(SessionAttributes.IsSprinting, isSprinting)
	player:SetAttribute(SessionAttributes.Contamination, math.round(state.Contamination))
end

-- Retorna a distância horizontal aceita desde a última atualização.
local function auditMovement(player: Player, state: State, seconds: number): number
	local position = state.Root.Position
	-- Usa a velocidade que o próprio servidor definiu na última atualização.
	local verdict = state.Audit:step(position.X, position.Z, seconds, state.Humanoid.WalkSpeed)
	if verdict == "Refused" then
		state.Root.AssemblyLinearVelocity = Vector3.zero
		state.Root.CFrame = state.SafeCFrame
		state.LastPosition = state.SafeCFrame.Position
		if correctionLog:allow(player.UserId) then
			log.warn(`deslocamento impossível de {player.Name}; personagem devolvido`)
		end
		return 0
	end
	local moved = (position - state.LastPosition) * Vector3.new(1, 0, 1)
	state.LastPosition = position
	if verdict == "Normal" then
		state.SafeCFrame = state.Root.CFrame
	end
	return moved.Magnitude
end

local function update(player: Player, state: State, seconds: number)
	local distance = auditMovement(player, state, seconds)
	state.Speed = distance / seconds
	-- Passos fazem barulho; correndo, muito mais.
	state.FootstepIn -= seconds
	if state.Speed > MOVING_SPEED and state.FootstepIn <= 0 and not state.CrawlSpeed then
		state.FootstepIn = NoiseConfig.FootstepSeconds
		NoiseService.emit(
			state.Root.Position,
			if player:GetAttribute(SessionAttributes.IsSprinting) then "Sprint" else "Walk",
			nil,
			ClassStats.get(player, "StepNoise")
		)
	end
	local limitFactor, regenFactor =
		ContaminationRules.getEnergyFactors(state.Contamination, CharacterConfig.Contamination)
	local energyLimit = CharacterConfig.Energy.Max * limitFactor
	local wantsSprint = sprintRequests[player] == true and not state.CrawlSpeed
	local isSprinting = EnergyModel.step(state.Energy, {
		Seconds = seconds,
		WantsSprint = wantsSprint,
		IsMoving = distance / seconds > MOVING_SPEED,
		Limit = energyLimit,
		DrainMultiplier = state.Modifiers:get("EnergyDrain"),
		RegenMultiplier = state.Modifiers:get("EnergyRegen") * regenFactor,
	}, CharacterConfig.Energy)
	state.Humanoid.WalkSpeed = getSpeed(state, wantsSprint and not state.Energy.IsExhausted)
	publish(player, state, energyLimit, isSprinting)
end

local function onCharacterAdded(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not humanoid or not root then
		return
	end

	humanoid.MaxHealth = CharacterConfig.MaxHealth
	humanoid.Health = CharacterConfig.MaxHealth
	humanoid.WalkSpeed = CharacterConfig.WalkSpeed
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = CharacterConfig.JumpHeight
	-- A vida dos colegas está na lista da equipe; sobre a cabeça fica só o nome.
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff

	local function publishHealth()
		player:SetAttribute(SessionAttributes.Health, math.ceil(humanoid.Health))
	end
	player:SetAttribute(SessionAttributes.MaxHealth, CharacterConfig.MaxHealth)
	publishHealth()
	humanoid.HealthChanged:Connect(publishHealth)

	task.wait(SPAWN_SETTLE_SECONDS)
	if player.Character ~= character or not character:IsDescendantOf(workspace) or humanoid.Health <= 0 then
		return
	end
	local state: State = {
		Humanoid = humanoid,
		Root = root,
		Energy = EnergyModel.new(CharacterConfig.Energy),
		Contamination = CharacterConfig.Contamination.Initial,
		Modifiers = Modifiers.new(),
		Audit = MovementAudit.new(CharacterConfig.MovementAudit, root.Position.X, root.Position.Z),
		LastPosition = root.Position,
		SafeCFrame = root.CFrame,
		Speed = 0,
		FootstepIn = 0,
		CrawlSpeed = nil,
		ProtectedUntil = 0,
	}
	states[player] = state
	CharacterService.CharacterReady:fire(player)
	humanoid.Died:Once(function()
		if states[player] == state then
			release(player)
			CharacterService.CharacterDied:fire(player)
		end
	end)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	player.CharacterRemoving:Connect(function()
		release(player)
	end)
	if player.Character then
		onCharacterAdded(player, player.Character)
	end
end

local function assertAmount(amount: number)
	assert(amount >= 0 and amount < math.huge, `quantidade inválida: {amount}`)
end

function CharacterService.Init()
	Network.onEvent("SetSprinting", function(player, isRequested)
		sprintRequests[player] = isRequested
	end)
end

function CharacterService.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		release(player)
		sprintRequests[player] = nil
		correctionLog:forget(player.UserId)
	end)

	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < CharacterConfig.TickSeconds then
			return
		end
		for player, state in states do
			update(player, state, elapsed)
		end
		elapsed = 0
	end)
end

-- As funções abaixo não fazem nada, e retornam false ou nil, se o jogador não tiver um
-- personagem vivo.

function CharacterService.getPosition(player: Player): Vector3?
	local state = states[player]
	return if state then state.Root.Position else nil
end

function CharacterService.getCFrame(player: Player): CFrame?
	local state = states[player]
	return if state then state.Root.CFrame else nil
end

-- De onde o jogador enxerga e dispara.
function CharacterService.getEyePosition(player: Player): Vector3?
	local state = states[player]
	if not state then
		return nil
	end
	-- O ponto que a câmera em primeira pessoa segue, e não a cabeça: a animação a tira do lugar, e o
	-- disparo sairia abaixo da mira.
	local root = state.Root
	return root.Position + EYE_OFFSET + Vector3.new(0, (root.Size.Y - STANDARD_ROOT_HEIGHT) / 2, 0)
end

-- Velocidade horizontal, em studs por segundo, medida pelo servidor.
function CharacterService.getSpeed(player: Player): number
	local state = states[player]
	return if state then state.Speed else 0
end

function CharacterService.isHealthFull(player: Player): boolean
	local state = states[player]
	return state ~= nil and state.Humanoid.Health >= state.Humanoid.MaxHealth
end

function CharacterService.getContamination(player: Player): number
	local state = states[player]
	return if state then state.Contamination else 0
end

function CharacterService.damage(player: Player, amount: number): boolean
	assertAmount(amount)
	local state = states[player]
	if not state or state.CrawlSpeed or os.clock() < state.ProtectedUntil then
		return false
	end
	if state.Humanoid.Health - amount <= 0 and onLethal and onLethal(player) then
		return true
	end
	state.Humanoid.Health -= amount
	return true
end

function CharacterService.setLethalHandler(handler: (player: Player) -> boolean)
	assert(not onLethal, "o golpe fatal já tem um tratador")
	onLethal = handler
end

-- Derruba o jogador: rasteja, não pula nem corre, e nada mais o fere.
function CharacterService.lay(player: Player, crawlSpeed: number): boolean
	local state = states[player]
	if not state then
		return false
	end
	state.CrawlSpeed = crawlSpeed
	state.Humanoid.Health = 1
	state.Humanoid.JumpHeight = 0
	-- O marcador de quem caiu já mostra o nome.
	state.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	-- O cliente ainda desliza um instante na velocidade anterior.
	state.Audit:moveTo(state.Root.Position.X, state.Root.Position.Z)
	return true
end

function CharacterService.raise(player: Player, health: number, protectionSeconds: number): boolean
	local state = states[player]
	if not state then
		return false
	end
	state.CrawlSpeed = nil
	state.ProtectedUntil = os.clock() + protectionSeconds
	state.Humanoid.Health = health
	state.Humanoid.JumpHeight = CharacterConfig.JumpHeight
	state.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	return true
end

function CharacterService.isDowned(player: Player): boolean
	local state = states[player]
	return state ~= nil and state.CrawlSpeed ~= nil
end

-- Mata sem passar pelo estado de derrubado.
function CharacterService.kill(player: Player)
	local state = states[player]
	if state then
		state.Humanoid.Health = 0
	end
end

function CharacterService.heal(player: Player, amount: number): boolean
	assertAmount(amount)
	local state = states[player]
	if not state or state.CrawlSpeed then
		return false
	end
	state.Humanoid.Health = math.min(state.Humanoid.MaxHealth, state.Humanoid.Health + amount)
	return true
end

-- Uma quantidade negativa trata a contaminação.
function CharacterService.addContamination(player: Player, amount: number): boolean
	assertAmount(math.abs(amount))
	local state = states[player]
	if not state then
		return false
	end
	state.Contamination = math.clamp(state.Contamination + amount, 0, CharacterConfig.Contamination.Max)
	return true
end

-- Multiplicador temporário, identificado por quem o aplica; nil o retira. Some com a morte.
function CharacterService.setModifier(
	player: Player,
	stat: Modifiers.Stat,
	source: string,
	multiplier: number?
): boolean
	local state = states[player]
	if not state then
		return false
	end
	state.Modifiers:set(stat, source, multiplier)
	return true
end

-- Único jeito permitido de mover um personagem; de outro modo, a conferência o traria de volta.
function CharacterService.teleport(player: Player, destination: CFrame): boolean
	local state = states[player]
	if not state then
		return false
	end
	state.Root.AssemblyLinearVelocity = Vector3.zero
	state.Root.CFrame = destination
	state.LastPosition = destination.Position
	state.SafeCFrame = destination
	state.Audit:moveTo(destination.Position.X, destination.Position.Z)
	return true
end

return CharacterService
