--!strict
--[[
	Energia da instalação. Sem ela, as salas ficam só com a luz de emergência e os consoles não
	funcionam; corredores, entrada e extração têm alimentação própria.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ModuleCatalog = require(ServerScriptService.Rules.ModuleCatalog)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Tags = require(ReplicatedStorage.Shared.Tags)

local PowerService = {}

local state = ReplicatedStorage.SessionState

-- O módulo do mapa a que a luminária pertence.
local function getModule(fixture: Instance): Instance?
	local ancestor: Instance? = fixture
	while ancestor and ancestor.Parent ~= workspace.ActiveMission do
		ancestor = ancestor.Parent
	end
	return ancestor
end

function PowerService.setPowered(isPowered: boolean)
	state:SetAttribute(SessionAttributes.IsPowered, isPowered)
	local hasEmergency: { [Instance]: boolean } = {}
	for _, fixture in CollectionService:GetTagged(Tags.LightFixture) do
		local module = getModule(fixture)
		local name = module and string.match(module.Name, "^(%a+)_%d+$")
		local category = name and ModuleCatalog.Modules[name] and ModuleCatalog.Modules[name].Category
		if module and (category == "Room" or category == "Secret") then
			-- Uma luz de emergência por sala, para ninguém ficar no escuro completo.
			if not hasEmergency[module] and fixture:GetAttribute("Mode") ~= "Off" then
				hasEmergency[module] = true
				fixture:SetAttribute("Emergency", true)
			end
			fixture:SetAttribute("Powered", isPowered)
		end
	end
end

function PowerService.isPowered(): boolean
	return state:GetAttribute(SessionAttributes.IsPowered) == true
end

return PowerService
