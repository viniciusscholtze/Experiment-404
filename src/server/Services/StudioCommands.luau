--!strict
--[[
	Comandos de chat para testar sem esperar o sorteio nem juntar recursos. Só existem no Studio.

	  /evento apagao | fuga | alarme | vazamento | bloqueio   começa um agora
	  /evento pular                                           do aviso ao efeito, ou do efeito ao fim
	  /evento fim                                             encerra os que estão ativos

	  /classe seguranca | cientista | engenheiro | medico | explorador [1 a 5]
	  /creditos 1000   /xp 500   /dados 10
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local TextChatService = game:GetService("TextChatService")

local ClassConfig = require(ReplicatedStorage.Configurations.ClassConfig)
local EconomyService = require(ServerScriptService.Services.EconomyService)
local EventService = require(ServerScriptService.Services.EventService)
local Log = require(ReplicatedStorage.Modules.Log)
local ProfileService = require(ServerScriptService.Services.ProfileService)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)

local KINDS: { [string]: string } = {
	apagao = "Blackout",
	["apagão"] = "Blackout",
	fuga = "ContainmentBreach",
	alarme = "FalseAlarm",
	vazamento = "ChemicalLeak",
	bloqueio = "Lockdown",
}

local CLASSES: { [string]: string } = {
	seguranca = "Security",
	["segurança"] = "Security",
	cientista = "Scientist",
	engenheiro = "Engineer",
	medico = "Medic",
	["médico"] = "Medic",
	explorador = "Explorer",
}
-- Créditos, XP e dados que cada comando multiplica pela quantia pedida.
local GRANTS: { [string]: { number } } = {
	["/creditos"] = { 1, 0, 0 },
	["/xp"] = { 0, 1, 0 },
	["/dados"] = { 0, 0, 1 },
}

local StudioCommands = {}

local log = Log.new("StudioCommands")

-- Executa o texto de um comando. Retorna o que aconteceu.
function StudioCommands.run(text: string): string
	local argument = string.lower(string.match(text, "^/%a+%s+(%S+)") or "")
	if argument == "fim" then
		EventService.stopAll()
		return "encerrados"
	elseif argument == "pular" then
		EventService.skipPhase()
		return "fase pulada"
	end
	local kind = KINDS[argument]
	if not kind then
		return "use: /evento apagao, fuga, alarme, vazamento, bloqueio, pular ou fim"
	end
	local refusal = EventService.start(kind, true)
	return if refusal then `{kind} não pode começar agora: {refusal}` else `{kind} começou`
end

-- Troca a classe na hora, mesmo durante a missão, e deixa a habilidade pronta.
function StudioCommands.setClass(player: Player, text: string): string
	local name, levelText = string.match(string.lower(text), "^/%a+%s+(%S+)%s*(%d*)")
	local classId = CLASSES[name or ""]
	local level = math.clamp(tonumber(levelText) or 1, 1, #ClassConfig.Levels)
	if not classId then
		return "use: /classe seguranca, cientista, engenheiro, medico ou explorador, e o nível de 1 a 5"
	end
	local refusal = ProfileService.change(player, function(profile)
		profile.Classes[classId] = level
		profile.SelectedClass = classId
		return nil
	end)
	player:SetAttribute(SessionAttributes.AbilityReadyAt, nil)
	return refusal or `{classId}, nível {level}`
end

function StudioCommands.grant(player: Player, text: string): string
	local alias, amountText = string.match(string.lower(text), "^(/%a+)%s+(%d+)")
	local grant, amount = GRANTS[alias or ""], tonumber(amountText)
	if not grant or not amount or amount > 1e6 then
		return "use: /creditos 1000, /xp 500 ou /dados 10"
	end
	return EconomyService.grant(player, grant[1] * amount, grant[2] * amount, grant[3] * amount) or `{alias} {amount}`
end

local function register(alias: string, run: (player: Player, text: string) -> string)
	local command = Instance.new("TextChatCommand")
	command.Name = `Studio{alias}`
	command.PrimaryAlias = alias
	command.Triggered:Connect(function(source, text)
		local player = Players:GetPlayerByUserId(source.UserId)
		if player then
			log.info(run(player, text))
		end
	end)
	command.Parent = TextChatService
end

function StudioCommands.Start()
	if not RunService:IsStudio() then
		return
	end
	register("/evento", function(_, text)
		return StudioCommands.run(text)
	end)
	register("/classe", StudioCommands.setClass)
	for alias in GRANTS do
		register(alias, StudioCommands.grant)
	end
end

return StudioCommands
