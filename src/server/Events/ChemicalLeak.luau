--!strict
-- Vazamento químico: uma sala ou corredor contamina quem estiver dentro.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local EventConfig = require(ReplicatedStorage.Configurations.EventConfig)
local EventTypes = require(ServerScriptService.Events.EventTypes)
local ModuleCatalog = require(ServerScriptService.Rules.ModuleCatalog)

-- Transparência da camada de névoa no aviso e com o efeito: é ela que mostra até onde o perigo vai, mesmo
-- com a qualidade gráfica baixa, que corta as partículas.
local WARNING_FOG, ACTIVE_FOG = 0.88, 0.6
local FOG_FADE = TweenInfo.new(2)
-- Afastamento das paredes, para a nuvem não aparecer na sala ao lado.
local MARGIN = 2

local function setEnabled(model: Model, names: { [string]: boolean })
	for _, descendant in model:GetDescendants() do
		local isEnabled = names[descendant.Name]
		if isEnabled ~= nil and (descendant:IsA("ParticleEmitter") or descendant:IsA("Light")) then
			descendant.Enabled = isEnabled
		end
	end
end

local function fadeFog(model: Model, transparency: number)
	TweenService:Create(model:FindFirstChild("Cloud") :: BasePart, FOG_FADE, { Transparency = transparency }):Play()
end

local ChemicalLeak: EventTypes.Event = {
	prepare = function(place)
		return { Place = place.Label, Modules = { place.Center } }
	end,
	warn = function(plan)
		local entry = plan.Modules[1]
		local template = ServerStorage.MissionAssets:FindFirstChild("ChemicalLeak")
		assert(template and template:IsA("Model"), "modelo ausente: ChemicalLeak")
		local model = template:Clone()
		local module = ModuleCatalog.Modules[entry.Name]
		local width, depth = module.Width * ModuleCatalog.CELL - MARGIN, module.Depth * ModuleCatalog.CELL - MARGIN
		-- Um corredor é estreito: a névoa que passasse das paredes não seria vista, só desenhada.
		local cloudWidth = if entry.Category == "Corridor" then 9 else width - MARGIN
		local zone, cloud = model:FindFirstChild("Zone") :: BasePart, model:FindFirstChild("Cloud") :: BasePart
		zone.Size = Vector3.new(width, zone.Size.Y, depth)
		cloud.Size = Vector3.new(cloudWidth, cloud.Size.Y, depth - MARGIN)
		model:PivotTo(entry.Model:GetPivot())
		setEnabled(model, { Hiss = true })
		model.Parent = entry.Model
		fadeFog(model, WARNING_FOG)
		plan.Leak = model
	end,
	start = function(plan)
		setEnabled(plan.Leak, { Fog = true, Glow = true })
		fadeFog(plan.Leak, ACTIVE_FOG)
		plan.Leak.Zone:SetAttribute("ContaminationPerSecond", EventConfig.LeakContaminationPerSecond)
	end,
	stop = function(plan)
		local model = plan.Leak
		if model then
			plan.Leak = nil
			-- A zona some já; a névoa que resta se dissipa.
			model.Zone:Destroy()
			setEnabled(model, { Hiss = false, Fog = false, Glow = false })
			fadeFog(model, 1)
			task.delay(5, function()
				model:Destroy()
			end)
		end
	end,
}

return ChemicalLeak
