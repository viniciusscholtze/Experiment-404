--!strict
--[[
	O que a classe e as melhorias de um jogador mudam. Lê os atributos Class, ClassLevel, Upgrades e
	AbilityEndsAt do Player: no
	servidor, são os que ele mesmo publicou, e um cliente não consegue alterá-los lá.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClassConfig = require(ReplicatedStorage.Configurations.ClassConfig)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local ShopConfig = require(ReplicatedStorage.Configurations.ShopConfig)

-- Equipamentos em que o tempo de quem os aciona conta. Ler um documento ou entregar uma amostra, não.
local MACHINES = { Generator = true, Containment = true, Console = true, ExtractionPanel = true }

local ClassStats = {}

-- O valor de um nível. Sem classe, o neutro.
function ClassStats.getValue(classId: string?, level: number, stat: string): number
	local neutral = ClassConfig.Neutral[stat]
	assert(neutral, `característica desconhecida: {stat}`)
	local class = if classId then ClassConfig.Classes[classId] else nil
	local values = class and class.Stats[stat]
	return if values then values[level] or neutral else neutral
end

-- A classe do jogador e o nível dela.
function ClassStats.getClass(player: Player): (string?, number)
	return player:GetAttribute(SessionAttributes.Class) :: string?,
		(player:GetAttribute(SessionAttributes.ClassLevel) :: number?) or 0
end

-- Quanto as melhorias de uma lista separada por vírgulas multiplicam uma característica.
function ClassStats.getUpgradeFactor(upgrades: string?, stat: string): number
	local factor = 1
	for _, id in if upgrades then string.split(upgrades, ",") else {} do
		local product = ShopConfig.Products[id]
		if product and product.Stat == stat then
			factor *= product.Factor or 1
		end
	end
	return factor
end

function ClassStats.get(player: Player, stat: string): number
	local classId, level = ClassStats.getClass(player)
	return ClassStats.getValue(classId, level, stat)
		* ClassStats.getUpgradeFactor(player:GetAttribute(SessionAttributes.Upgrades) :: string?, stat)
end

-- A habilidade desta classe está fazendo efeito agora?
function ClassStats.isAbilityActive(player: Player, classId: string): boolean
	local endsAt = player:GetAttribute(SessionAttributes.AbilityEndsAt) :: number?
	return endsAt ~= nil
		and player:GetAttribute(SessionAttributes.Class) == classId
		and workspace:GetServerTimeNow() < endsAt
end

-- Multiplica o tempo segurando a tecla em um objeto. interactionType e kind são os atributos dele.
function ClassStats.getHoldFactor(player: Player, interactionType: string, kind: string?): number
	if interactionType == "Revive" then
		return ClassStats.get(player, "ReviveTime")
	elseif interactionType ~= "Button" and not (interactionType == "Objective" and MACHINES[kind or ""]) then
		return 1
	end
	local repair = if ClassStats.isAbilityActive(player, "Engineer") then ClassConfig.RepairTime else 1
	return ClassStats.get(player, "MachineTime") * repair
end

return ClassStats
