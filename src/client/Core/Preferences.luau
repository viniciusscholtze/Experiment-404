--!strict
--[[
	As opções deste jogador. Valem na hora e são guardadas com o progresso: o servidor só as recebe depois
	que ele carregou, e poucas por vez, porque arrastar um controle muda o valor muitas vezes.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Network = require(script.Parent.Network)
local Profile = require(script.Parent.Profile)
local Settings = require(ReplicatedStorage.Modules.Settings)
local SettingsConfig = require(ReplicatedStorage.Configurations.SettingsConfig)
local Signal = require(ReplicatedStorage.Modules.Signal)

local SEND_SECONDS = 0.5

local Preferences = {
	-- Uma opção mudou. (id: string)
	Changed = Signal.new(),
}

local values: Settings.Values = {}
-- Mudanças que o servidor ainda não recebeu.
local pending: Settings.Values = {}
local isLoaded, isScheduled = false, false

local function flush()
	isScheduled = false
	if not isLoaded then
		return
	end
	for id, value in pending do
		Network.fire("SetSetting", id, value)
	end
	table.clear(pending)
end

function Preferences.get(id: string): number
	return Settings.get(values, id)
end

function Preferences.isOn(id: string): boolean
	return Preferences.get(id) == 1
end

function Preferences.set(id: string, value: number)
	if not Settings.isValid(id, value) or value == Preferences.get(id) then
		return
	end
	values[id] = value
	pending[id] = value
	Preferences.Changed:fire(id)
	if not isScheduled then
		isScheduled = true
		task.delay(SEND_SECONDS, flush)
	end
end

function Preferences.reset()
	for _, setting in SettingsConfig.List do
		Preferences.set(setting.Id, setting.Default)
	end
end

-- O progresso só ensina as opções uma vez: depois disso, quem manda é este cliente.
local function load()
	local profile = Profile.get()
	if isLoaded or not profile then
		return
	end
	isLoaded = true
	for id, value in Settings.sanitize(profile.Settings) do
		if pending[id] == nil then
			values[id] = value
			Preferences.Changed:fire(id)
		end
	end
	flush()
end

function Preferences.Start()
	Profile.Changed:connect(load)
	load()
end

return Preferences
