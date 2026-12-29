--!strict
--[[
	Objetivos da partida e os equipamentos ligados a eles.

	O progresso é publicado em ReplicatedStorage.Objectives, um Configuration por objetivo. Cada
	ponto do mapa (tag ObjectivePoint) vira um objeto interativo conforme o atributo Kind; quem
	cuida de um Kind registra seu comportamento com registerKind.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local CharacterService = require(ServerScriptService.Services.CharacterService)
local ClassStats = require(ReplicatedStorage.Modules.ClassStats)
local DocumentConfig = require(ReplicatedStorage.Configurations.DocumentConfig)
local InteractionService = require(ServerScriptService.Services.InteractionService)
local InventoryService = require(ServerScriptService.Services.InventoryService)
local MissionConfig = require(ReplicatedStorage.Configurations.MissionConfig)
local Network = require(ServerScriptService.Core.Network)
local NoiseService = require(ServerScriptService.Services.NoiseService)
local ObjectiveRules = require(ServerScriptService.Rules.ObjectiveRules)
local PowerService = require(ServerScriptService.Services.PowerService)
local SeededRandom = require(ReplicatedStorage.Modules.SeededRandom)
local Signal = require(ReplicatedStorage.Modules.Signal)
local Tags = require(ReplicatedStorage.Shared.Tags)
local Texts = require(ReplicatedStorage.Configurations.Texts)

local SAMPLE_ITEM = "BioSample"
-- Altura do aviso sobre o ponto, para ele não ficar dentro do móvel.
local ANCHOR_HEIGHT = { Generator = 3, Containment = 0.6, Console = 0.5, ExtractionPanel = 0.6 } :: { [string]: number }
-- Modelo, em ServerStorage.MissionAssets, posto no ponto. Os demais usam o móvel que já existe.
local MODELS = {
	ExtractionPanel = "ExtractionTerminal",
	SampleContainer = "SampleCase",
	Document = "Document",
} :: { [string]: string }
local SECRET_ROOM_CHECK_SECONDS = 0.5
local SECRET_ROOM_REACH = 11

export type KindHandler = {
	actionText: string,
	interact: (player: Player, target: Instance) -> (),
}

local ObjectiveService = {
	-- Um objetivo mudou. (id: string, isDone: boolean)
	Changed = Signal.new(),
	-- Alguém usou um equipamento que pode encerrar um acontecimento. (kind: string)
	EquipmentUsed = Signal.new(),
	-- Um jogador contribuiu com as próprias mãos. (player: Player, what: "Sample" | "Document")
	Contributed = Signal.new(),
	-- Um jogador abriu um documento, já lido por outros ou não. (player: Player, id: string)
	DocumentRead = Signal.new(),
}

-- O objetivo que cada equipamento cumpre.
local KIND_OBJECTIVES = {
	Generator = "RestorePower",
	Containment = "ReactivateContainment",
	Console = "AccessConsole",
	SampleContainer = "CollectSamples",
	Document = "FindDocuments",
} :: { [string]: string }

local folder = ReplicatedStorage.Objectives
local kinds: { [string]: KindHandler } = {}
-- Os objetos interativos desta partida, por Kind.
local equipment: { [string]: { Instance } } = {}
local states: { ObjectiveRules.State } = {}
-- Objetivos concluídos nesta partida, para os resultados.
local readDocuments: { [Instance]: boolean } = {}
local secretRoom: Model? = nil

local function publish(state: ObjectiveRules.State)
	local entry = folder:FindFirstChild(state.Id)
	if entry then
		entry:SetAttribute("Progress", state.Progress)
		entry:SetAttribute("IsDone", ObjectiveRules.isDone(state))
	end
end

function ObjectiveService.registerKind(kind: string, handler: KindHandler)
	assert(not kinds[kind], `equipamento já registrado: {kind}`)
	kinds[kind] = handler
end

function ObjectiveService.advance(id: string)
	if not ObjectiveRules.advance(states, id) then
		return
	end
	local state = ObjectiveRules.find(states, id) :: ObjectiveRules.State
	publish(state)
	local isDone = ObjectiveRules.isDone(state)
	if isDone then
		local isLastPrimary = state.IsPrimary and ObjectiveRules.arePrimaryDone(states)
		Network.broadcast("Notify", if isLastPrimary then "PrimaryDone" else "ObjectiveDone")
	end
	ObjectiveService.Changed:fire(id, isDone)
end

function ObjectiveService.arePrimaryDone(): boolean
	return ObjectiveRules.arePrimaryDone(states)
end

function ObjectiveService.getStates(): { ObjectiveRules.State }
	return states
end

-- Desliga o aviso de um equipamento que já cumpriu sua função.
function ObjectiveService.disable(target: Instance)
	InteractionService.setEnabled(target, false)
end

-- Liga ou desliga o aviso de todos os equipamentos de um Kind.
function ObjectiveService.setKindEnabled(kind: string, isEnabled: boolean)
	for _, target in equipment[kind] or {} do
		InteractionService.setEnabled(target, isEnabled)
	end
end

export type PendingPoint = { Kind: string, Position: Vector3 }

-- Onde ainda há o que fazer: equipamentos e documentos de objetivos incompletos e, com os principais
-- prontos, a retirada.
function ObjectiveService.getPending(): { PendingPoint }
	local points: { PendingPoint } = {}
	for kind, targets in equipment do
		local state = ObjectiveRules.find(states, KIND_OBJECTIVES[kind] or "")
		local isPending = if kind == "ExtractionPanel"
			then ObjectiveRules.arePrimaryDone(states)
			else state ~= nil and not ObjectiveRules.isDone(state)
		for _, target in if isPending then targets else {} do
			local anchor = target:FindFirstChild("PromptAnchor")
			if anchor and anchor:IsA("BasePart") and not readDocuments[target] then
				table.insert(points, { Kind = kind, Position = anchor.Position })
			end
		end
	end
	return points
end

-- Cria o objeto interativo de um ponto.
local function equip(point: BasePart, kind: string, documentId: string?): Model
	local target: Model
	local modelName = MODELS[kind]
	if modelName then
		local template = ServerStorage.MissionAssets:FindFirstChild(modelName)
		assert(template and template:IsA("Model"), `modelo ausente: {modelName}`)
		target = template:Clone()
		-- O centro do ponto fica 0,2 acima do apoio; a origem do modelo é a base dele.
		target:PivotTo(point.CFrame * CFrame.new(0, -0.2, 0))
	else
		target = Instance.new("Model")
		local anchor = Instance.new("Part")
		anchor.Name = "PromptAnchor"
		anchor.Size = Vector3.one * 0.4
		anchor.Transparency = 1
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.CFrame = point.CFrame * CFrame.new(0, ANCHOR_HEIGHT[kind] or 0, 0)
		anchor.Parent = target
	end
	target.Name = kind
	target:SetAttribute("InteractionType", "Objective")
	target:SetAttribute("Kind", kind)
	target:SetAttribute("HoldSeconds", (MissionConfig.HoldSeconds :: any)[kind])
	target:SetAttribute("DocumentId", documentId)
	target:AddTag(Tags.Interactable)
	target.Parent = point.Parent
	equipment[kind] = equipment[kind] or {}
	table.insert(equipment[kind], target)
	return target
end

-- Documentos diferentes em cada ponto, sorteados pela semente.
local function placeDocuments(points: { BasePart }, seed: number, isSecret: boolean)
	local ids: { string } = {}
	for id, document in DocumentConfig do
		if (document.IsSecret == true) == isSecret then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	SeededRandom.new(seed + 3):shuffle(ids)
	for index, point in points do
		equip(point, "Document", ids[(index - 1) % #ids + 1])
	end
end

export type MapContent = {
	Documents: { BasePart },
	SecretDocuments: { BasePart },
	SecretRoom: Model?,
}

-- Quantas amostras e documentos o mapa precisa ter para esta missão.
function ObjectiveService.getNeeds(missionId: string, seed: number): { Samples: number, Documents: number }
	local planned = ObjectiveRules.create(missionId, seed)
	local samples = ObjectiveRules.find(planned, "CollectSamples")
	local documents = ObjectiveRules.find(planned, "FindDocuments")
	return {
		Samples = if samples then samples.Goal else 0,
		Documents = if documents then documents.Goal else 0,
	}
end

-- Prepara os objetivos sobre um mapa já construído.
function ObjectiveService.setup(missionId: string, seed: number, content: MapContent)
	ObjectiveService.clear()
	states = ObjectiveRules.create(missionId, seed)
	secretRoom = content.SecretRoom
	for index, state in states do
		local entry = Instance.new("Configuration")
		entry.Name = state.Id
		entry:SetAttribute("Order", index)
		entry:SetAttribute("IsPrimary", state.IsPrimary)
		entry:SetAttribute("Goal", state.Goal)
		entry.Parent = folder
		publish(state)
	end
	for _, point in CollectionService:GetTagged(Tags.ObjectivePoint) do
		local kind = point:GetAttribute("Kind") :: string
		if point:IsA("BasePart") and point:IsDescendantOf(workspace.ActiveMission) and kinds[kind] and kind ~= "Document" then
			if kind ~= "SampleContainer" or ObjectiveRules.find(states, "CollectSamples") then
				equip(point, kind)
			end
		end
	end
	placeDocuments(content.Documents, seed, false)
	placeDocuments(content.SecretDocuments, seed, true)
end

function ObjectiveService.clear()
	states = {}
	secretRoom = nil
	table.clear(readDocuments)
	table.clear(equipment)
	folder:ClearAllChildren()
end

local function watchSecretRoom()
	while true do
		task.wait(SECRET_ROOM_CHECK_SECONDS)
		local room = secretRoom
		local state = ObjectiveRules.find(states, "FindSecretRoom")
		if not room or not state or ObjectiveRules.isDone(state) then
			continue
		end
		local center = room:GetPivot().Position
		for _, player in game:GetService("Players"):GetPlayers() do
			local position = CharacterService.getPosition(player)
			local offset = position and position - center
			if
				offset
				and math.abs(offset.X) < SECRET_ROOM_REACH
				and math.abs(offset.Z) < SECRET_ROOM_REACH
			then
				ObjectiveService.advance("FindSecretRoom")
				break
			end
		end
	end
end

function ObjectiveService.Init()
	InteractionService.registerHandler("Objective", {
		getActionText = function(target)
			return kinds[target:GetAttribute("Kind") :: string].actionText
		end,
		getObjectText = function(target)
			return (Texts.Objects :: any)[target:GetAttribute("Kind")]
		end,
		interact = function(player, target)
			kinds[target:GetAttribute("Kind") :: string].interact(player, target)
		end,
	})

	ObjectiveService.registerKind("Generator", {
		actionText = Texts.Actions.Restart,
		interact = function(player, target)
			NoiseService.emit(
				(target:FindFirstChild("PromptAnchor") :: BasePart).Position,
				"Generator",
				nil,
				ClassStats.get(player, "MachineNoise")
			)
			ObjectiveService.disable(target)
			-- Já ligado, religar serve para desfazer um apagão.
			if not PowerService.isPowered() then
				PowerService.setPowered(true)
				ObjectiveService.advance("RestorePower")
			end
			ObjectiveService.EquipmentUsed:fire("Generator")
		end,
	})
	ObjectiveService.registerKind("Containment", {
		actionText = Texts.Actions.Reactivate,
		interact = function(player, target)
			if not PowerService.isPoweredAt((target:FindFirstChild("PromptAnchor") :: BasePart).Position) then
				Network.send(player, "Notify", if PowerService.isPowered() then "SectorBlackout" else "NoPower")
				return
			end
			ObjectiveService.disable(target)
			ObjectiveService.advance("ReactivateContainment")
			ObjectiveService.EquipmentUsed:fire("Containment")
		end,
	})
	ObjectiveService.registerKind("SampleContainer", {
		actionText = Texts.Actions.Deliver,
		interact = function(player)
			if InventoryService.take(player, SAMPLE_ITEM) then
				ObjectiveService.advance("CollectSamples")
				ObjectiveService.Contributed:fire(player, "Sample")
			else
				Network.send(player, "Notify", "NoSample")
			end
		end,
	})
	ObjectiveService.registerKind("Document", {
		actionText = Texts.Actions.Read,
		interact = function(player, target)
			Network.send(player, "ShowDocument", target:GetAttribute("DocumentId"))
			ObjectiveService.DocumentRead:fire(player, target:GetAttribute("DocumentId"))
			if not readDocuments[target] then
				readDocuments[target] = true
				ObjectiveService.advance("FindDocuments")
				ObjectiveService.Contributed:fire(player, "Document")
			end
		end,
	})
end

function ObjectiveService.Start()
	watchSecretRoom()
end

return ObjectiveService
