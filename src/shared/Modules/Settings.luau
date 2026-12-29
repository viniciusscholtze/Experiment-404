--!strict
-- Regras das opções do jogador, iguais no cliente e no servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SettingsConfig = require(ReplicatedStorage.Configurations.SettingsConfig)

export type Values = { [string]: number }

local Settings = {}

function Settings.isValid(id: any, value: any): boolean
	local setting = if type(id) == "string" then SettingsConfig.ById[id] else nil
	return setting ~= nil
		and type(value) == "number"
		and value >= setting.Min
		and value <= setting.Max
		and (value - setting.Min) % setting.Step == 0
end

-- Só o que difere do padrão é guardado: mudar um padrão alcança quem nunca mexeu nele.
function Settings.sanitize(raw: any): Values
	local values: Values = {}
	if type(raw) == "table" then
		for id, setting in SettingsConfig.ById do
			local value = raw[id]
			if Settings.isValid(id, value) and value ~= setting.Default then
				values[id] = value
			end
		end
	end
	return values
end

function Settings.get(values: Values, id: string): number
	local setting = SettingsConfig.ById[id]
	assert(setting, `opção desconhecida: {id}`)
	return values[id] or setting.Default
end

return Settings
