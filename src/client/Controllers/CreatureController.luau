--!strict
--[[
	Dá movimento às criaturas (tag Experiment). O servidor só anda com a raiz e avisa a postura, nos
	atributos Pose, PoseAt e Hits; cada cliente calcula os ossos e os aplica à malha e às peças soldadas
	que têm o atributo Bone, como o olho. O corpo do Rastejante é só deste cliente (CrawlerPuppet).
]]
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CrawlerPuppet = require(script.Parent.CrawlerPuppet)
local CreatureRigs = require(ReplicatedStorage.Modules.CreatureRigs)
local ObserverPose = require(ReplicatedStorage.Modules.ObserverPose)
local Session = require(script.Parent.Parent.Core.Session)
local Tags = require(ReplicatedStorage.Shared.Tags)

-- Mais longe que isto da câmera, ela fica na última postura.
local ACTIVE_RADIUS = 180
-- Depois de uma travada, ou de voltar ao alcance, o corpo não tenta recuperar o tempo perdido.
local MAX_STEP = 0.25
-- Depois de o personagem surgir, por quanto tempo a tela de carregamento certamente ainda cobre tudo.
local COVERED_SECONDS = 3
-- A sombra é o que mais pesa: a malha é desenhada de novo para cada luz. Só a criatura mais próxima da
-- câmera a tem, e só até esta distância; mais longe, também não se vê o movimento dos dedos.
local DETAIL_RADIUS = 45
local DETAIL_SECONDS = 0.25
-- Segundos entre duas respirações, em cada postura; nas outras, vale Default. Ofegante ao
-- perseguir, quase parada ao dormir.
local BREATH_SECONDS: { [string]: number } = { Sleeping = 4.5, Chasing = 1, AttackWindup = 0.8, Stunned = 1.4, Default = 2.8 }
local BREATH_PARTICLES = 7
-- Abaixo desta velocidade, os pés não levantam poeira.
local DUST_SPEED = 12
local DUST_STUDS = 4
-- Velocidade das pernas ao passar por uma grade.
local PASS_SPEED = 8

type Joint = {
	Bone: Bone,
	Name: string?,
	-- Índice do osso de que depende; nil se for a própria malha.
	Parent: number?,
	-- Do quadro da postura ao do osso, que pode ter outra orientação.
	Offset: CFrame,
	Rest: CFrame,
}

type Creature = {
	Model: Model,
	Rig: CreatureRigs.Rig,
	Body: CreatureRigs.Body,
	Puppet: CrawlerPuppet.Puppet?,
	Hits: number,
	NextBreath: number,
	-- Ausente antes da primeira escolha.
	HasShadow: boolean?,
	-- Studs corridos desde a última poeira.
	Run: number,
	Root: BasePart?,
	-- Da raiz ao chão, entre os pés.
	Floor: CFrame,
	Welds: { Weld },
	-- Da malha ao chão, e os ossos dela, cada um depois do osso de que depende.
	MeshFloor: CFrame,
	Joints: { Joint },
	-- Faltam peças, que ainda chegam pelo streaming.
	IsStale: boolean,
	Connections: { RBXScriptConnection },
}

local CreatureController = {}

local creatures: { [Instance]: Creature } = {}
local nextChoice = 0

local function addJoints(creature: Creature, parent: Instance, parentIndex: number?, parentRest: CFrame)
	for _, bone in parent:GetChildren() do
		if not bone:IsA("Bone") then
			continue
		end
		local inMesh = parentRest * bone.CFrame
		local rest = ObserverPose.Rest[bone.Name]
		table.insert(creature.Joints, {
			Bone = bone,
			Name = if rest then bone.Name else nil,
			Parent = parentIndex,
			Offset = if rest then (creature.MeshFloor * CFrame.new(rest)):Inverse() * inMesh else CFrame.identity,
			Rest = bone.CFrame,
		})
		addJoints(creature, bone, #creature.Joints, inMesh)
	end
end

local function collect(creature: Creature)
	creature.IsStale = false
	-- Peças novas chegam com sombra.
	creature.HasShadow = nil
	table.clear(creature.Welds)
	table.clear(creature.Joints)
	local model = creature.Model
	local root = model:FindFirstChild("HumanoidRootPart")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not (root and root:IsA("BasePart") and humanoid) then
		creature.Root = nil
		return
	end
	creature.Root = root
	creature.Floor = CFrame.new(0, -(humanoid.HipHeight + root.Size.Y / 2), 0)
	for _, weld in model:GetChildren() do
		if not weld:IsA("Weld") then
			continue
		end
		if weld:GetAttribute("Bone") then
			table.insert(creature.Welds, weld)
		elseif weld.Part1 and weld.Part1:IsA("MeshPart") then
			creature.MeshFloor = (weld.C0 * weld.C1:Inverse()):Inverse() * creature.Floor
			addJoints(creature, weld.Part1, nil, CFrame.identity)
		end
	end
end

local function onAdded(model: Instance)
	-- GetTagged também devolve modelos guardados fora do mundo.
	local rig = CreatureRigs[model.Name] or CreatureRigs.Observer
	if not model:IsA("Model") or creatures[model] or not model:IsDescendantOf(workspace) then
		return
	end
	local creature: Creature = {
		Model = model,
		Rig = rig,
		Body = rig.new(),
		Puppet = if rig == CreatureRigs.Crawler then CrawlerPuppet.new() else nil,
		Hits = (model:GetAttribute("Hits") :: number?) or 0,
		NextBreath = 0,
		HasShadow = nil,
		Run = 0,
		Root = nil,
		Floor = CFrame.identity,
		Welds = {},
		MeshFloor = CFrame.identity,
		Joints = {},
		IsStale = true,
		Connections = {},
	}
	local function markStale()
		creature.IsStale = true
	end
	creature.Connections = { model.DescendantAdded:Connect(markStale), model.DescendantRemoving:Connect(markStale) }
	creatures[model] = creature
end

local function onRemoved(model: Instance)
	local creature = creatures[model]
	if creature then
		for _, connection in creature.Connections do
			connection:Disconnect()
		end
		if creature.Puppet then
			CrawlerPuppet.destroy(creature.Puppet)
		end
		creatures[model] = nil
	end
end

local function apply(creature: Creature, frames: ObserverPose.Frames)
	for _, weld in creature.Welds do
		local frame = frames[weld:GetAttribute("Bone") :: string]
		if frame then
			weld.C0 = creature.Floor * frame
		end
	end
	local posed: { CFrame } = {}
	for index, joint in creature.Joints do
		local base = if joint.Parent then posed[joint.Parent] * joint.Rest else joint.Rest
		local frame = joint.Name and frames[joint.Name]
		if frame then
			posed[index] = creature.MeshFloor * frame * joint.Offset
			joint.Bone.Transform = base:Inverse() * posed[index]
		else
			posed[index] = base
		end
	end
end

local function setShadow(creature: Creature, hasShadow: boolean)
	if creature.HasShadow == hasShadow then
		return
	end
	creature.HasShadow = hasShadow
	if creature.Puppet then
		CrawlerPuppet.setShadow(creature.Puppet, hasShadow)
		return
	end
	local body, gaze = creature.Model:FindFirstChild("Body"), creature.Model:FindFirstChild("Gaze", true)
	if body and body:IsA("BasePart") then
		body.CastShadow = hasShadow
	end
	if gaze and gaze:IsA("Light") then
		gaze.Shadows = hasShadow
	end
end

local function chooseShadow(eye: Vector3)
	local nearest: Creature?, nearestDistance = nil, DETAIL_RADIUS
	for _, creature in creatures do
		local distance = if creature.Root then (creature.Root.Position - eye).Magnitude else math.huge
		if distance < nearestDistance then
			nearest, nearestDistance = creature, distance
		end
	end
	for _, creature in creatures do
		setShadow(creature, creature == nearest)
	end
end

local function emit(creature: Creature, name: string, count: number)
	local emitter = creature.Model:FindFirstChild(name, true)
	if emitter and emitter:IsA("ParticleEmitter") then
		emitter:Emit(count)
	end
end

local function updateEffects(creature: Creature, pose: string, clock: number, speed: number, dt: number)
	if clock >= creature.NextBreath then
		creature.NextBreath = clock + (BREATH_SECONDS[pose] or BREATH_SECONDS.Default)
		if pose ~= "Down" then
			emit(creature, "Breath", BREATH_PARTICLES)
		end
	end
	creature.Run = if speed > DUST_SPEED then creature.Run + speed * dt else 0
	if creature.Run > DUST_STUDS then
		creature.Run = 0
		emit(creature, "Footfall", 3)
	end
end

local function update(dt: number)
	local camera = workspace.CurrentCamera
	local clock = workspace:GetServerTimeNow()
	if camera and os.clock() >= nextChoice then
		nextChoice = os.clock() + DETAIL_SECONDS
		chooseShadow(camera.CFrame.Position)
	end
	for model, creature in creatures do
		if creature.IsStale then
			collect(creature)
		end
		local root = creature.Root
		local distance = if root and camera then (root.Position - camera.CFrame.Position).Magnitude else math.huge
		if not root or distance > ACTIVE_RADIUS then
			continue
		end
		local hits = (model:GetAttribute("Hits") :: number?) or 0
		if hits ~= creature.Hits then
			creature.Hits = hits
			creature.Rig.flinch(creature.Body)
			emit(creature, "Impact", 12)
		end
		local pose = (model:GetAttribute("Pose") :: string?) or "Sleeping"
		local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		local elapsed = clock - ((model:GetAttribute("PoseAt") :: number?) or clock)
		local duct = model:GetAttribute("Duct") :: CFrame?
		-- Passando por uma grade, a raiz está ancorada, mas as pernas se mexem.
		speed = if duct then PASS_SPEED else speed
		creature.Rig.step(creature.Body, {
			Pose = pose,
			Elapsed = elapsed,
			Clock = clock,
			Speed = speed,
		}, math.min(dt, MAX_STEP))
		local frames = creature.Rig.solve(creature.Body, #creature.Joints > 0 and distance < DETAIL_RADIUS)
		if creature.Puppet then
			local state = (model:GetAttribute("State") :: string?) or "Sleeping"
			CrawlerPuppet.update(creature.Puppet, frames, root.CFrame * creature.Floor, state, pose, elapsed, duct)
			if duct then
				continue
			end
		else
			apply(creature, frames)
		end
		updateEffects(creature, pose, clock, speed, dt)
	end
end

-- O primeiro desenho de uma criatura trava o jogo por meio segundo, mesmo com tudo já baixado. Aqui
-- ele acontece atrás da tela de carregamento, com cópias que só este cliente vê.
local function warmUp()
	local bodies = ReplicatedStorage.Assets.Creatures:GetChildren()
	local character = Players.LocalPlayer.Character or Players.LocalPlayer.CharacterAdded:Wait()
	local spawned = os.clock()
	ContentProvider:PreloadAsync(bodies)
	local copies: { BasePart } = {}
	for _, body in bodies do
		-- As peças do Rastejante são simples e não travam.
		if not body:IsA("BasePart") then
			continue
		end
		local copy = body:Clone() :: BasePart
		copy.Anchored = true
		copy.Size *= 0.3
		table.insert(copies, copy)
	end
	while character.Parent and os.clock() - spawned < COVERED_SECONDS do
		local camera = workspace.CurrentCamera
		for _, copy in copies do
			if camera then
				copy.CFrame = camera.CFrame * CFrame.new(0, 0, -4)
				copy.Parent = camera
			end
		end
		RunService.RenderStepped:Wait()
	end
	for _, copy in copies do
		copy:Destroy()
	end
end

function CreatureController.Start()
	if Session.getRole() ~= "Lobby" then
		task.spawn(warmUp)
	end
	CollectionService:GetInstanceAddedSignal(Tags.Experiment):Connect(onAdded)
	CollectionService:GetInstanceRemovedSignal(Tags.Experiment):Connect(onRemoved)
	for _, model in CollectionService:GetTagged(Tags.Experiment) do
		onAdded(model)
	end
	RunService.RenderStepped:Connect(update)
end

return CreatureController
