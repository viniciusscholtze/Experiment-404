--!strict
-- Carga de um equipamento a bateria: gasta ligado, recupera desligado.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EquipmentConfig = require(ReplicatedStorage.Configurations.EquipmentConfig)

local BatteryRules = {}

-- Retorna a nova carga e se o equipamento continua ligado.
function BatteryRules.step(
	charge: number,
	isOn: boolean,
	seconds: number,
	max: number,
	battery: EquipmentConfig.Battery
): (number, boolean)
	if isOn then
		local remaining = math.max(0, charge - battery.DrainPerSecond * seconds)
		return remaining, remaining > 0
	end
	return math.min(max, charge + battery.RechargePerSecond * seconds), false
end

function BatteryRules.canStart(charge: number, battery: EquipmentConfig.Battery): boolean
	return charge >= battery.MinToStart
end

return BatteryRules
