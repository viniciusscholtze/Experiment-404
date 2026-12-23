-- Serviço acrescentado só às variantes de teste, por tools/build-variant.luau. Usa a rede do
-- jogo como qualquer outro serviço.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StudioTestService = game:GetService("StudioTestService")
local ServerScriptService = game:GetService("ServerScriptService")
local CollectionService = game:GetService("CollectionService")
local CharacterService = require(ServerScriptService.Services.CharacterService)
local DoorService = require(ServerScriptService.Services.DoorService)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local ItemSpawner = require(ServerScriptService.Services.ItemSpawner)
local ObjectiveService = require(ServerScriptService.Services.ObjectiveService)
local PowerService = require(ServerScriptService.Services.PowerService)
local LayoutGenerator = require(ServerScriptService.Rules.LayoutGenerator)
local MapGenerationService = require(ServerScriptService.Services.MapGenerationService)
local Network = require(ServerScriptService.Core.Network)

local TestService = {}

local function getDoor(index)
	for _, door in CollectionService:GetTagged("Door") do
		if door:GetAttribute("Label") == `Sala de treino {index}` then
			return door
		end
	end
	error("porta não encontrada")
end

local PathfindingService = game:GetService("PathfindingService")
local NavigationAgent = require(ServerScriptService.Rules.NavigationAgent)

local function getSpawnPosition()
	return workspace.ActiveMission:FindFirstChildWhichIsA("SpawnLocation", true).Position + Vector3.new(0, 1, 0)
end

local function getPath(goal)
	local path = PathfindingService:CreatePath(NavigationAgent)
	path:ComputeAsync(getSpawnPosition(), goal)
	return path
end

local function asPosition(target)
	return target:FindFirstChild("PromptAnchor").Position
end

-- Um ponto livre no chão, com visão do alvo, de onde um jogador o alcançaria.
local function findStand(target)
	local anchor = asPosition(target)
	local ignored = {}
	for _, player in game:GetService("Players"):GetPlayers() do
		table.insert(ignored, player.Character)
	end
	local overlap = OverlapParams.new()
	overlap.FilterDescendantsInstances = ignored
	local sight = RaycastParams.new()
	sight.FilterDescendantsInstances = { target, table.unpack(ignored) }
	for _, distance in { 4, 3, 5, 2.5, 6 } do
		for step = 0, 15 do
			local angle = step * math.pi / 8
			local spot = Vector3.new(anchor.X + math.cos(angle) * distance, 3, anchor.Z + math.sin(angle) * distance)
			local isFree = true
			for _, part in workspace:GetPartBoundsInBox(CFrame.new(spot), Vector3.new(2.4, 4.6, 2.4), overlap) do
				isFree = isFree and not part.CanCollide
			end
			local eye = spot + Vector3.new(0, 1.5, 0)
			local hasFloor = workspace:Raycast(spot, Vector3.new(0, -4, 0)) ~= nil
			if isFree and hasFloor and not workspace:Raycast(eye, anchor - eye, sight) then
				return spot
			end
		end
	end
	error(`nenhum lugar para alcançar {target:GetFullName()}`)
end

local function listInteractables(filter)
	local found = {}
	for _, target in CollectionService:GetTagged("Interactable") do
		if target:IsDescendantOf(workspace) and filter(target) then
			table.insert(found, target)
		end
	end
	return found
end

local COMMANDS = {
	-- Leva o jogador até o equipamento (Kind) ou item (ItemId) de número index. Retorna onde ele
	-- está, ou nil se não houver.
	GoTo = function(player, name, index)
		local targets = listInteractables(function(target)
			return target:GetAttribute("Kind") == name or target:GetAttribute("ItemId") == name
				or target:GetAttribute("InteractionType") == name
		end)
		local target = targets[index or 1]
		if not target then
			return nil
		end
		local spot = findStand(target)
		CharacterService.teleport(player, CFrame.new(spot))
		return asPosition(target)
	end,
	GoToModule = function(player, name)
		for _, module in workspace.ActiveMission:GetChildren() do
			if string.match(module.Name, "^(%a+)_") == name then
				local point = module:FindFirstChild("ExperimentPoint", true)
				local position = if point then point.Position else module:GetPivot().Position
				return CharacterService.teleport(player, CFrame.new(position.X, 3, position.Z))
			end
		end
		error(`módulo ausente: {name}`)
	end,
	AbortMission = function()
		require(ServerScriptService.Services.MissionService).abortLocally()
		return true
	end,
	-- Uma criatura no ponto dado, acordada, olhando para o ponto (lookX, lookZ) e parada ali.
	SpawnObserver = function(_, x, z)
		local ExperimentService = require(ServerScriptService.Services.ExperimentService)
		ExperimentService.clear()
		-- Barulhos de antes, como o de uma porta fechada pelo teste, não contam.
		require(ServerScriptService.Services.NoiseService).clear()
		local agent = ExperimentService.spawn("Observer", Vector3.new(x, 0, z))
		agent.Memory.WakeAt = 0
		agent.Memory.State = "Patrolling"
		agent._home = agent.Model:GetPivot().Position + Vector3.new(0, 3, 0)
		agent._patrolPoint = agent._home
		-- Vigia parado até o teste soltá-lo.
		agent.HoldUntil = math.huge
		return true
	end,
	FaceObserver = function(_, x, z)
		local agent = require(ServerScriptService.Services.ExperimentService).getAgents()[1]
		local root = agent.Model.PrimaryPart
		root.CFrame = CFrame.lookAt(root.Position, Vector3.new(x, root.Position.Y, z))
		return true
	end,
	-- Solta a criatura para patrulhar o mapa.
	ReleaseObserver = function()
		local agent = require(ServerScriptService.Services.ExperimentService).getAgents()[1]
		agent.HoldUntil = 0
		agent._patrolPoint = Vector3.new(48, 3, 96)
		return true
	end,
	-- Quanto o olhar da criatura aponta para o jogador: 1 de frente, -1 de costas.
	GetObserverFacing = function(player)
		local agent = require(ServerScriptService.Services.ExperimentService).getAgents()[1]
		local root = agent.Model.PrimaryPart
		local eye = agent.Model.Eye
		local toPlayer = ((player.Character.HumanoidRootPart.Position - root.Position) * Vector3.new(1, 0, 1)).Unit
		local eyeAhead = ((eye.Position - root.Position) * Vector3.new(1, 0, 1)).Unit
		return { Look = root.CFrame.LookVector:Dot(toPlayer), Eye = eyeAhead:Dot(toPlayer) }
	end,
	GetObserver = function()
		local ExperimentService = require(ServerScriptService.Services.ExperimentService)
		local agent = ExperimentService.getAgents()[1]
		if not agent then
			return nil
		end
		local position = agent.Model.PrimaryPart.Position
		local suspicion = 0
		for _, value in agent.Memory.Suspicion do
			suspicion = math.max(suspicion, value)
		end
		return {
			State = agent.Memory.State,
			X = position.X,
			Z = position.Z,
			Suspicion = suspicion,
			Count = #ExperimentService.getAgents(),
			EyeColor = agent.Model.Eye.Color:ToHex(),
			History = agent.Model:GetAttribute("History"),
		}
	end,
	-- Guarda um item, com a carga dada, se houver.
	GiveItem = function(player, itemId, charge)
		return InventoryService.give(player, itemId, charge)
	end,
	ClearInventory = function(player)
		for itemId in require(ReplicatedStorage.Configurations.ItemConfig) do
			while InventoryService.take(player, itemId) do
			end
		end
		return true
	end,
	GetObserverHealth = function()
		local agent = require(ServerScriptService.Services.ExperimentService).getAgents()[1]
		return { Health = agent.Health, IsDown = agent.IsDown, StunnedFor = agent.Memory.StunnedUntil - os.clock() }
	end,
	-- Encurta o atordoamento em andamento.
	WakeObserver = function(_, seconds)
		local agent = require(ServerScriptService.Services.ExperimentService).getAgents()[1]
		agent.Memory.StunnedUntil = os.clock() + seconds
		return true
	end,
	-- Um golpe vindo do ponto dado. Retorna se o escudo o segurou.
	StrikeFrom = function(player, x, z)
		return require(ServerScriptService.Services.DefenseService).strike(player, 10, Vector3.new(x, 3, z))
	end,
	SetCharge = function(player, slot, charge)
		InventoryService.setCharge(player, slot, charge)
		return true
	end,
	-- O que os outros jogadores veem na mão deste.
	GetHeldModel = function(player)
		local held = player.Character:FindFirstChild("HeldItem")
		if not held then
			return nil
		end
		local root = player.Character.HumanoidRootPart
		local hand = player.Character:FindFirstChild("RightHand")
		return {
			ItemId = held:GetAttribute("ItemId"),
			Distance = (held.PrimaryPart.Position - root.Position).Magnitude,
			HasArm = hand ~= nil and player.Character.Humanoid:FindFirstChildOfClass("IKControl") ~= nil,
		}
	end,
	StunObserver = function(_, seconds)
		local agent = require(ServerScriptService.Services.ExperimentService).getAgents()[1]
		agent:stun(seconds, os.clock())
		return true
	end,
	MakeNoise = function(_, x, z)
		require(ServerScriptService.Services.NoiseService).emit(Vector3.new(x, 3, z), "Sprint")
		return true
	end,
	SetPower = function(_, isOn)
		PowerService.setPowered(isOn == 1)
		return true
	end,
	SpawnForMission = function()
		local ExperimentService = require(ServerScriptService.Services.ExperimentService)
		ExperimentService.clear()
		ServerScriptService:SetAttribute("StudioExperiments", true)
		ExperimentService.spawnForMission("Fixed")
		ServerScriptService:SetAttribute("StudioExperiments", false)
		return true
	end,
	GetAIStats = function()
		return require(ServerScriptService.Services.ExperimentService).getStats()
	end,
	CloseDoorAt = function(_, x, z)
		for _, door in CollectionService:GetTagged("Door") do
			if door:IsDescendantOf(workspace) and (door:GetPivot().Position - Vector3.new(x, 0, z)).Magnitude < 1 then
				DoorService.setOpen(door, false)
				task.wait(1)
				return true
			end
		end
		error("porta não encontrada")
	end,
	IsDoorOpenAt = function(_, x, z)
		for _, door in CollectionService:GetTagged("Door") do
			if door:IsDescendantOf(workspace) and (door:GetPivot().Position - Vector3.new(x, 0, z)).Magnitude < 1 then
				return door:GetAttribute("Open")
			end
		end
		error("porta não encontrada")
	end,
	OpenTerminal = function(player)
		Network.send(player, "OpenTerminal")
		return true
	end,
	Advance = function(_, id, times)
		for _ = 1, times or 1 do
			ObjectiveService.advance(id)
		end
		return true
	end,
	PowerOn = function()
		PowerService.setPowered(true)
		return true
	end,
	ShowDocument = function(player, id)
		Network.send(player, "ShowDocument", id)
		return true
	end,
	CountOpenDoors = function()
		local count = 0
		for _, door in CollectionService:GetTagged("Door") do
			if door:IsDescendantOf(workspace) and door:GetAttribute("Open") then
				count += 1
			end
		end
		return count
	end,
	CountDarkRooms = function()
		local count = 0
		for _, fixture in CollectionService:GetTagged("LightFixture") do
			count += if fixture:IsDescendantOf(workspace) and fixture:GetAttribute("Powered") == false then 1 else 0
		end
		return count
	end,
	-- Quantos módulos, portas e itens o servidor montou.
	GetMapReport = function()
		local modules, doors = 0, 0
		for _, child in workspace.ActiveMission:GetChildren() do
			modules += if child:FindFirstChild("Shell") then 1 else 0
			doors += if child:HasTag("Door") then 1 else 0
		end
		return { Modules = modules, Doors = doors, HasLobby = workspace:FindFirstChild("Lobby") ~= nil }
	end,
	-- Troca o mapa pelo da semente e leva o jogador à nova entrada. Retorna um resumo e a
	-- assinatura da planta, calculada como em tests/generation.luau.
	Rebuild = function(player, seed)
		local root = player.Character.HumanoidRootPart
		root.Anchored = true
		local report = MapGenerationService.generate(seed, "Medium", { Samples = 3, Documents = 3 })
		CharacterService.teleport(player, CFrame.new(getSpawnPosition() + Vector3.new(0, 2, 0)))
		root.Anchored = false
		local hash = 0
		for _, placement in LayoutGenerator.generate(seed, "Medium").Layout do
			local text = `{placement.Module}{placement.X},{placement.Z},{placement.Rotation}`
			for _, byte in { string.byte(text, 1, -1) } do
				hash = (hash * 31 + byte) % 2 ^ 31
			end
		end
		return { Modules = report.Modules, Unreachable = #report.Unreachable, Hash = hash }
	end,
	CountLairs = function()
		return #CollectionService:GetTagged("ExperimentSpawn")
	end,
	OpenAllDoors = function()
		for _, door in CollectionService:GetTagged("Door") do
			DoorService.setOpen(door, true)
		end
		task.wait(3)
		return true
	end,
	-- Salas a que não se chega a pé, com as portas abertas.
	GetUnreachable = function()
		local unreachable, total = {}, 0
		for _, point in CollectionService:GetTagged("ExperimentPoint") do
			if point:IsDescendantOf(workspace) then
				total += 1
				-- A navegação leva um tempo para se refazer depois de as portas abrirem.
				local deadline = os.clock() + 15
				local isReachable = false
				repeat
					isReachable = getPath(point.Position).Status == Enum.PathStatus.Success
				until isReachable or os.clock() > deadline or not task.wait(1)
				if not isReachable then
					table.insert(unreachable, point.Parent.Parent.Name)
				end
			end
		end
		return { Total = total, Names = table.concat(unreachable, ", ") }
	end,
	GetPathToExit = function()
		for _, point in CollectionService:GetTagged("ObjectivePoint") do
			if point:IsDescendantOf(workspace) and point:GetAttribute("Kind") == "ExtractionPanel" then
				local module = point.Parent.Parent
				local goal = module:GetPivot().Position + Vector3.new(0, 1, 0)
				-- As portas acabaram de abrir, e a navegação demora a se refazer.
				local path = getPath(goal)
				for _ = 1, 20 do
					if path.Status == Enum.PathStatus.Success then
						break
					end
					task.wait(1)
					path = getPath(goal)
				end
				assert(path.Status == Enum.PathStatus.Success, path.Status.Name)
				local positions = {}
				for _, waypoint in path:GetWaypoints() do
					table.insert(positions, waypoint.Position)
				end
				return positions
			end
		end
		error("sem extração")
	end,
	-- Itens sem apoio logo abaixo.
	CountFloatingItems = function()
		local floating = 0
		for _, item in workspace.DynamicObjects:GetChildren() do
			local box = item:GetBoundingBox()
			local height = require(ReplicatedStorage.Modules.ItemModels).getBottom(item)
			local bottom = Vector3.new(box.Position.X, height + 0.1, box.Position.Z)
			if not workspace:Raycast(bottom, Vector3.new(0, -0.3, 0)) then
				floating += 1
			end
		end
		return floating
	end,
	-- index, 1 para abrir ou 0 para fechar. Retorna "" ou o motivo de não ter se movido.
	SetDoor = function(_, index, isOpen)
		return DoorService.setOpen(getDoor(index), isOpen == 1) or ""
	end,
	IsDoorOpen = function(_, index)
		return getDoor(index):GetAttribute("Open")
	end,
	SpawnKit = function(_, x, z)
		ItemSpawner.spawn("MedicalKit", Vector3.new(x, 0, z), 0)
		return true
	end,
	FillInventory = function(player)
		for _, itemId in { "MedicalKit", "Decontaminant", "BioSample" } do
			InventoryService.give(player, itemId)
		end
		return true
	end,
	CountItems = function()
		return #workspace.DynamicObjects:GetChildren()
	end,
	-- O que o servidor sabe do estado de vida do jogador.
	GetLife = function(player)
		local character = player.Character
		return {
			State = player:GetAttribute("LifeState"),
			IsDowned = CharacterService.isDowned(player),
			Health = if character then character.Humanoid.Health else 0,
			WalkSpeed = if character then character.Humanoid.WalkSpeed else 0,
			HasTarget = character ~= nil and character:FindFirstChild("ReviveTarget") ~= nil,
		}
	end,
	Damage = CharacterService.damage,
	Heal = CharacterService.heal,
	-- Levanta quem um teste anterior deixou derrubado, com a vida cheia e sem quedas contadas.
	Recover = function(player)
		require(ServerScriptService.Services.LifeService).reset()
		require(ServerScriptService.Services.ReviveTarget).remove(player.Character)
		return CharacterService.raise(player, 100, 0)
	end,
	Contaminate = CharacterService.addContamination,
	Teleport = function(player, x, z)
		return CharacterService.teleport(player, CFrame.new(x, 3, z))
	end,
	SlowDown = function(player, multiplier)
		return CharacterService.setModifier(player, "Speed", "Test", multiplier)
	end,
	-- O que o servidor enxerga, e não a cópia do cliente.
	GetServerX = function(player)
		return player.Character.HumanoidRootPart.Position.X
	end,
	GetServerHealth = function(player)
		return player.Character.Humanoid.Health
	end,
}

function TestService.Init()
	Network.onRequest("TestEcho", function(player, text, number)
		return player.UserId, text, number
	end)
	Network.onRequest("TestCrash", function()
		error("segredo do servidor")
	end)

	Network.onRequest("TestCommand", function(player, name, first, second)
		return COMMANDS[name](player, first, second)
	end)

	local pings = 0
	Network.onEvent("TestPing", function(player, text)
		pings += 1
		ReplicatedStorage:SetAttribute("TestPings", pings)
		Network.send(player, "TestPong", text)
	end)

	Network.onEvent("TestFinish", function(_, summary)
		-- Só funciona quando a sessão foi aberta por tools/studio-test.ps1; com F5, não faz nada.
		pcall(StudioTestService.EndTest, StudioTestService, summary)
	end)
end

return TestService
