--!strict
--[[
	Energia da instalação. Sem o gerador, as salas ficam só com a luz de emergência e os consoles não
	funcionam; corredores, entrada e extração têm alimentação própria. Um apagão derruba também a de
	alguns módulos, até ser desfeito.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local MapIndex = require(ServerScriptService.Services.MapIndex)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Tags = require(ReplicatedStorage.Shared.Tags)

local PowerService = {}

local state = ReplicatedStorage.SessionState
-- Módulos no apagão.
local blackout: { [Model]: boolean } = {}
-- Módulos com ao menos uma luz comum acesa.
local lit: { [Model]: boolean } = {}

local function hasPower(entry: MapIndex.Entry): boolean
	local needsGenerator = entry.Category == "Room" or entry.Category == "Secret"
	return not blackout[entry.Model] and (not needsGenerator or PowerService.isPowered())
end

local function apply()
	table.clear(lit)
	local hasEmergency: { [Model]: boolean } = {}
	local fixtures: { { Fixture: Instance, Entry: MapIndex.Entry } } = {}
	for _, fixture in MapIndex.getTagged(Tags.LightFixture) do
		local panel = fixture:FindFirstChild("Panel")
		local entry = if panel and panel:IsA("BasePart") then MapIndex.getAt(panel.Position) else nil
		if entry then
			table.insert(fixtures, { Fixture = fixture, Entry = entry })
			if fixture:GetAttribute("Emergency") then
				hasEmergency[entry.Model] = true
			end
		end
	end
	for _, item in fixtures do
		local fixture, entry = item.Fixture, item.Entry
		local isPowered = hasPower(entry)
		-- Uma luz de emergência por módulo, para ninguém ficar no escuro completo.
		if not isPowered and not hasEmergency[entry.Model] and fixture:GetAttribute("Mode") ~= "Off" then
			hasEmergency[entry.Model] = true
			fixture:SetAttribute("Emergency", true)
		end
		fixture:SetAttribute("Powered", isPowered)
		if isPowered and fixture:GetAttribute("Mode") ~= "Off" then
			lit[entry.Model] = true
		end
	end
end

function PowerService.setPowered(isPowered: boolean)
	state:SetAttribute(SessionAttributes.IsPowered, isPowered)
	apply()
end

function PowerService.isPowered(): boolean
	return state:GetAttribute(SessionAttributes.IsPowered) == true
end

-- Derruba ou devolve a energia dos módulos dados.
function PowerService.setBlackout(modules: { Model }, isOut: boolean)
	for _, module in modules do
		blackout[module] = if isOut then true else nil :: any
	end
	apply()
end

function PowerService.isBlackoutAt(position: Vector3): boolean
	local entry = MapIndex.getAt(position)
	return entry ~= nil and blackout[entry.Model] == true
end

-- Os equipamentos deste lugar funcionam?
function PowerService.isPoweredAt(position: Vector3): boolean
	return PowerService.isPowered() and not PowerService.isBlackoutAt(position)
end

-- Há luz comum neste lugar? A de emergência não conta.
function PowerService.isLitAt(position: Vector3): boolean
	local entry = MapIndex.getAt(position)
	return entry ~= nil and lit[entry.Model] == true
end

function PowerService.clear()
	table.clear(blackout)
	table.clear(lit)
end

return PowerService
