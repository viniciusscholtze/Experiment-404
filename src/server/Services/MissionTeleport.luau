--!strict
--[[
	Viagens entre a base e as missões, no jogo publicado. Cada missão ganha um servidor reservado.

	O que a missão é fica em um MemoryStore, guardado com a chave do servidor reservado, e não nos
	dados de teletransporte, que passam pelo cliente e poderiam ser alterados.
]]
local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Log = require(ReplicatedStorage.Modules.Log)

local MAP_NAME = "Missions"
local EXPIRATION_SECONDS = 3600
local ATTEMPTS = 3
local RETRY_SECONDS = 2

-- TeamSize: quantos partiram da base; ausente quando não houve grupo.
export type MissionData = { MissionId: string, Size: string, Seed: number, TeamSize: number? }

local MissionTeleport = {}

local log = Log.new("MissionTeleport")
-- Quantas vezes o embarque de cada jogador já foi repetido.
local retries: { [Player]: number } = {}
local onGiveUp: ((Player) -> ())? = nil

-- Repete uma chamada de rede que pode falhar. Retorna se deu certo e o resultado.
local function attempt(description: string, call: () -> ...any): (boolean, ...any)
	for index = 1, ATTEMPTS do
		local results = table.pack(pcall(call))
		if results[1] then
			return table.unpack(results, 1, results.n)
		end
		log.warn(`{description}, tentativa {index}: {results[2]}`)
		if index < ATTEMPTS then
			task.wait(RETRY_SECONDS)
		end
	end
	return false
end

-- Reserva um servidor e envia o grupo. Retorna false se ninguém chegou a partir.
function MissionTeleport.sendToMission(players: { Player }, data: MissionData): boolean
	-- O servidor reservado nasce no primeiro teletransporte com este identificador, que lá aparece
	-- como game.PrivateServerId.
	local serverId = HttpService:GenerateGUID(false)
	local isStored = attempt("registro da missão", function()
		MemoryStoreService:GetHashMap(MAP_NAME):SetAsync(serverId, data, EXPIRATION_SECONDS)
	end)
	if not isStored then
		return false
	end
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = serverId
	return (attempt("teletransporte para a missão", function()
		return TeleportService:TeleportAsync(game.PlaceId, players, options)
	end))
end

-- A missão deste servidor reservado, ou nil se não foi possível lê-la.
function MissionTeleport.loadMission(): MissionData?
	local ok, data = attempt("leitura da missão", function()
		return MemoryStoreService:GetHashMap(MAP_NAME):GetAsync(game.PrivateServerId)
	end)
	if not ok or not data then
		log.warn("a missão escolhida pelo grupo não foi encontrada")
		return nil
	end
	return data
end

function MissionTeleport.sendToBase(players: { Player }): boolean
	local options = Instance.new("TeleportOptions")
	options.ForcePublicServer = true
	-- Só para a tela inicial não aparecer de novo: passa pelo cliente e não vale para mais nada.
	options:SetTeleportData({ IsReturning = true })
	return (attempt("teletransporte para a base", function()
		return TeleportService:TeleportAsync(game.PlaceId, players, options)
	end))
end

-- callback recebe quem não conseguiu viajar depois de todas as tentativas.
function MissionTeleport.setGiveUpHandler(callback: (Player) -> ())
	onGiveUp = callback
end

function MissionTeleport.Start()
	TeleportService.TeleportInitFailed:Connect(function(player, result, message, placeId, options)
		local count = (retries[player] or 0) + 1
		retries[player] = count
		log.warn(`{player.Name} não viajou ({result.Name}): {message}`)
		if count < ATTEMPTS then
			task.wait(RETRY_SECONDS)
			if player:IsDescendantOf(Players) then
				pcall(TeleportService.TeleportAsync, TeleportService, placeId, { player }, options)
			end
		else
			retries[player] = nil
			if onGiveUp then
				onGiveUp(player)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		retries[player] = nil
	end)
end

return MissionTeleport
