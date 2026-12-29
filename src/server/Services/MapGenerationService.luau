--!strict
--[[
	Prepara o mapa de uma missão: sorteia a planta, constrói, distribui o conteúdo e confere os
	caminhos. Quem conduz a partida é o MissionService, que só depois solta os jogadores.

	Se um mapa for reprovado, tenta a semente seguinte; se várias falharem, usa a planta fixa, que é
	testada à parte. A semente usada fica em SessionState, para reproduzir um problema relatado.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ContentRules = require(ServerScriptService.Rules.ContentRules)
local EventRules = require(ServerScriptService.Rules.EventRules)
local FixedLayout = require(ServerScriptService.Rules.FixedLayout)
local GenerationConfig = require(ReplicatedStorage.Configurations.GenerationConfig)
local LayoutGenerator = require(ServerScriptService.Rules.LayoutGenerator)
local Log = require(ReplicatedStorage.Modules.Log)
local MapAssembler = require(ServerScriptService.Services.MapAssembler)
local ModuleCatalog = require(ServerScriptService.Rules.ModuleCatalog)
local NavigationCheck = require(ServerScriptService.Services.NavigationCheck)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Tags = require(ReplicatedStorage.Shared.Tags)

local MAX_REJECTED_MAPS = 3
local FIXED = "Fixed"
local SAMPLE_ITEM = "BioSample"

export type Report = {
	Seed: number,
	Size: string,
	Modules: number,
	-- Módulos a que não se chega a pé.
	Unreachable: { string },
	Content: Content,
}

-- O que os objetivos precisam saber do mapa.
export type Content = { Documents: { BasePart }, SecretDocuments: { BasePart }, SecretRoom: Model? }

type Points = {
	Resources: { BasePart },
	Samples: { BasePart },
	Documents: { BasePart },
	Experiments: { BasePart },
}
type Built = { Models: { Model }, Content: Content }

local MapGenerationService = {}

local log = Log.new("MapGenerationService")
-- Do mapa atual.
local passages: MapAssembler.Passages = { Links = {}, Doors = {} }

local function getPoints(module: Model): Points
	local points: Points = { Resources = {}, Samples = {}, Documents = {}, Experiments = {} }
	-- A ordem é a do modelo, igual em todas as cópias.
	for _, descendant in module:GetDescendants() do
		if not descendant:IsA("BasePart") then
			continue
		elseif descendant:HasTag(Tags.ResourcePoint) then
			table.insert(points.Resources, descendant)
		elseif descendant:HasTag(Tags.ExperimentPoint) then
			table.insert(points.Experiments, descendant)
		elseif descendant:HasTag(Tags.ObjectivePoint) and descendant:GetAttribute("Kind") == "Sample" then
			table.insert(points.Samples, descendant)
		elseif descendant:HasTag(Tags.ObjectivePoint) and descendant:GetAttribute("Kind") == "Document" then
			table.insert(points.Documents, descendant)
		end
	end
	return points
end

local function placeItem(point: BasePart, itemId: string)
	point:SetAttribute("ItemId", itemId)
	CollectionService:AddTag(point, Tags.ItemSpawn)
end

function MapGenerationService.clear()
	workspace.ActiveMission:ClearAllChildren()
	workspace.DynamicObjects:ClearAllChildren()
	passages = { Links = {}, Doors = {} }
end

-- Que módulos se ligam a pé, pelo número deles na planta, e as portas pelo número da ligação.
function MapGenerationService.getLinks(): ({ EventRules.Link }, { [number]: Instance })
	return passages.Links, passages.Doors
end

-- Constrói a planta fixa, com o conteúdo definido nela.
local function buildFixed(needs: ContentRules.Needs): Built
	local models: { Model }
	models, passages = MapAssembler.build(FixedLayout :: any)
	local content: Content = { Documents = {}, SecretDocuments = {} }
	local sampleCount = 0
	for index, placement in FixedLayout do
		local points = getPoints(models[index])
		for position, itemId in placement.Items or {} do
			placeItem(points.Resources[position], itemId)
		end
		if placement.IsContaminated then
			MapAssembler.contaminate(models[index])
		end
		for _, point in points.Experiments do
			CollectionService:AddTag(point, Tags.ExperimentSpawn)
		end
		for _, point in points.Samples do
			if sampleCount < needs.Samples then
				sampleCount += 1
				placeItem(point, SAMPLE_ITEM)
			end
		end
		local isSecret = ModuleCatalog.Modules[placement.Module].Category == "Secret"
		if isSecret then
			content.SecretRoom = models[index]
		end
		for _, point in points.Documents do
			if isSecret then
				table.insert(content.SecretDocuments, point)
			elseif #content.Documents < needs.Documents then
				table.insert(content.Documents, point)
			end
		end
	end
	return { Models = models, Content = content }
end

-- Retorna nil se a semente não gerar um mapa.
local function buildRandom(seed: number, sizeName: string, needs: ContentRules.Needs): Built?
	local result = LayoutGenerator.generate(seed, sizeName)
	if not result then
		return nil
	end
	local models: { Model }
	models, passages = MapAssembler.build(result.Layout)
	local points: { Points } = {}
	local summaries: { ContentRules.ModuleSummary } = {}
	for index, placement in result.Layout do
		points[index] = getPoints(models[index])
		summaries[index] = {
			Category = ModuleCatalog.Modules[placement.Module].Category,
			Distance = result.Distances[index],
			ResourcePoints = #points[index].Resources,
			SamplePoints = #points[index].Samples,
			DocumentPoints = #points[index].Documents,
			ExperimentPoints = #points[index].Experiments,
		}
	end
	local plan = ContentRules.plan(summaries, seed, GenerationConfig.Sizes[sizeName], needs)
	for _, item in plan.Items do
		placeItem(points[item.Module].Resources[item.Point], item.ItemId)
	end
	for _, sample in plan.Samples do
		placeItem(points[sample.Module].Samples[sample.Point], SAMPLE_ITEM)
	end
	for _, spot in plan.Experiments do
		CollectionService:AddTag(points[spot.Module].Experiments[spot.Point], Tags.ExperimentSpawn)
	end
	for _, index in plan.ContaminatedModules do
		MapAssembler.contaminate(models[index])
	end

	for index, mode in plan.Lamps do
		for _, descendant in models[index]:GetDescendants() do
			if descendant:HasTag(Tags.LightFixture) and descendant:GetAttribute("Mode") ~= "Off" then
				descendant:SetAttribute("Mode", mode)
			end
		end
	end

	local content: Content = { Documents = {}, SecretDocuments = {} }
	for _, spot in plan.Documents do
		table.insert(content.Documents, points[spot.Module].Documents[spot.Point])
	end
	for _, spot in plan.SecretDocuments do
		table.insert(content.SecretDocuments, points[spot.Module].Documents[spot.Point])
	end
	for index, summary in summaries do
		if summary.Category == "Secret" then
			content.SecretRoom = models[index]
		end
	end
	return { Models = models, Content = content }
end

-- Um lugar livre de cada módulo: seu ponto de experimento ou, sem um, o próprio centro. A entrada,
-- que é a primeira, fica de fora: é dela que os caminhos partem.
local function getGoals(models: { Model }): { NavigationCheck.Goal }
	local goals = {}
	for index = 2, #models do
		local point = getPoints(models[index]).Experiments[1]
		local position = if point then point.Position else models[index]:GetPivot().Position
		table.insert(goals, { Name = models[index].Name, Position = position + Vector3.new(0, 1, 0) })
	end
	return goals
end

-- Troca o mapa atual pelo da semente dada e o confere. Retorna nil se a semente não gerar um mapa.
function MapGenerationService.generate(seed: number, sizeName: string, needs: ContentRules.Needs): Report?
	local startedAt = os.clock()
	MapGenerationService.clear()
	local built = if sizeName == FIXED then buildFixed(needs) else buildRandom(seed, sizeName, needs)
	if not built then
		return nil
	end
	local models = built.Models
	local builtAt = os.clock()
	-- O primeiro módulo é sempre a entrada.
	local entrance = models[1]:GetPivot().Position + Vector3.new(0, 1, 0)
	local unreachable = NavigationCheck.findUnreachable(entrance, getGoals(models))
	log.info(
		`semente {seed}, {sizeName}: {#models} módulos em {math.round((builtAt - startedAt) * 1000)} ms, `
			.. `caminhos em {math.round((os.clock() - builtAt) * 1000)} ms, sem acesso: {if #unreachable > 0 then table.concat(unreachable, ", ") else "nenhum"}`
	)
	return {
		Seed = seed,
		Size = sizeName,
		Modules = #models,
		Unreachable = unreachable,
		Content = built.Content,
	}
end

-- Entrega um mapa aprovado, mesmo que precise trocar de semente ou usar a planta fixa.
function MapGenerationService.prepare(seed: number, sizeName: string, needs: ContentRules.Needs): Report
	local report: Report? = nil
	for offset = 0, MAX_REJECTED_MAPS - 1 do
		local candidate = MapGenerationService.generate(seed + offset, sizeName, needs)
		if candidate and #candidate.Unreachable == 0 then
			report = candidate
			break
		end
		log.warn(`o mapa da semente {seed + offset} ({sizeName}) foi reprovado`)
	end
	local approved = report or MapGenerationService.generate(seed, FIXED, needs) :: Report
	local state = ReplicatedStorage.SessionState
	state:SetAttribute(SessionAttributes.MapSeed, approved.Seed)
	state:SetAttribute(SessionAttributes.MapSize, approved.Size)
	return approved
end

return MapGenerationService
