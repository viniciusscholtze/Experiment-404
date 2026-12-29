--!strict
--[[
	O progresso de cada jogador neste servidor: carrega ao entrar, salva de tempos em tempos e ao sair, e
	publica o que muda. As regras estão em ProfileRules, e a gravação, em ProfileStore.

	Se o progresso não puder ser lido, o jogador joga com um provisório, que nunca é gravado: melhor perder
	uma partida que apagar tudo o que ele tinha.

	Publica Level, Class, ClassLevel, Upgrades e Suit em atributos do Player; o resto vai só para o dono, em ProfileChanged.
]]
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Log = require(ReplicatedStorage.Modules.Log)
local Network = require(ServerScriptService.Core.Network)
local ProfileConfig = require(ReplicatedStorage.Configurations.ProfileConfig)
local ProfileRules = require(ServerScriptService.Rules.ProfileRules)
local ProfileStore = require(ServerScriptService.Core.ProfileStore)
local Progression = require(ReplicatedStorage.Modules.Progression)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local ShopRules = require(ServerScriptService.Rules.ShopRules)

type Entry = {
	Key: string,
	-- nil enquanto carrega.
	Profile: ProfileRules.Profile?,
	-- Falso para um progresso provisório ou que outro servidor assumiu.
	CanSave: boolean,
	IsSaving: boolean,
	HasLeft: boolean,
}

local ProfileService = {}

local log = Log.new("ProfileService")
local entries: { [Player]: Entry } = {}
-- Gravações de saída em andamento, por chave: quem volta ao mesmo servidor espera a dele.
local closing: { [string]: boolean } = {}
local store: ProfileStore.ProfileStore

local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local new = {}
	for key, entry in value do
		new[key] = copy(entry)
	end
	return new
end

-- Só no Studio. Guarda cópias, como um DataStore: mexer no original não altera o que foi gravado.
local function createMemory(): ProfileStore.Backend
	local data: { [string]: any } = {}
	return {
		update = function(key, transform)
			local new = transform(copy(data[key]))
			if new ~= nil then
				data[key] = copy(new)
			end
		end,
	}
end

local function createDataStore(): ProfileStore.Backend
	local dataStore = DataStoreService:GetDataStore(ProfileConfig.StoreName)
	return {
		update = function(key, transform)
			dataStore:UpdateAsync(key, function(stored)
				local new = transform(stored)
				if new == nil then
					return nil :: any
				end
				-- A quem os dados pertencem, para pedidos de exclusão.
				return new, { tonumber(string.match(key, "%-?%d+")) :: number }
			end)
		end,
	}
end

local function publish(player: Player)
	local entry = entries[player]
	local profile = entry and entry.Profile
	if not entry or not profile then
		return
	end
	local classId = profile.SelectedClass
	player:SetAttribute(SessionAttributes.Level, Progression.getLevel(profile.XP))
	-- O nível primeiro: quem reage à classe já o encontra certo.
	player:SetAttribute(SessionAttributes.ClassLevel, if classId then profile.Classes[classId] else nil)
	player:SetAttribute(SessionAttributes.Class, classId)
	player:SetAttribute(SessionAttributes.Suit, profile.Suit)
	local upgrades = ShopRules.getUpgrades(profile)
	player:SetAttribute(SessionAttributes.Upgrades, if #upgrades > 0 then table.concat(upgrades, ",") else nil)
	if player:GetAttribute(SessionAttributes.ClientReady) then
		Network.send(player, "ProfileChanged", {
			XP = profile.XP,
			Credits = profile.Credits,
			ResearchData = profile.ResearchData,
			Classes = profile.Classes,
			SelectedClass = profile.SelectedClass,
			UnlockedEquipment = profile.UnlockedEquipment,
			Inventory = profile.Inventory,
			Loadout = profile.Loadout,
			Suit = profile.Suit,
			DiscoveredExperiments = profile.DiscoveredExperiments,
			DiscoveredDocuments = profile.DiscoveredDocuments,
			Settings = profile.Settings,
			Statistics = profile.Statistics,
			IsSaved = entry.CanSave,
		})
	end
end

local function save(entry: Entry, isReleasing: boolean): ProfileStore.SaveStatus
	while entry.IsSaving do
		task.wait()
	end
	local profile = entry.Profile
	if not profile or not entry.CanSave then
		return "Lost"
	end
	entry.IsSaving = true
	local status = store:save(entry.Key, profile, isReleasing)
	entry.IsSaving = false
	if isReleasing or status == "Lost" then
		entry.CanSave = false
	end
	return status
end

-- Carrega o progresso de quem entrou. Pode levar alguns segundos.
function ProfileService.load(player: Player)
	assert(not entries[player], `progresso já carregado: {player.Name}`)
	local entry: Entry = { Key = `Player_{player.UserId}`, Profile = nil, CanSave = false, IsSaving = false, HasLeft = false }
	entries[player] = entry
	while closing[entry.Key] do
		task.wait(0.1)
	end
	local profile = store:load(entry.Key)
	entry.CanSave = profile ~= nil
	entry.Profile = profile or ProfileRules.create()
	if entry.HasLeft then
		-- Saiu durante a leitura: devolve o cadeado.
		save(entry, true)
		return
	end
	if not profile then
		Network.send(player, "Notify", "ProfileTemporary")
	end
	publish(player)
end

-- Grava e solta o progresso de quem saiu.
function ProfileService.unload(player: Player)
	local entry = entries[player]
	if not entry then
		return
	end
	entries[player] = nil
	entry.HasLeft = true
	if entry.Profile then
		closing[entry.Key] = true
		if save(entry, true) == "Failed" then
			log.warn(`o progresso de {player.Name} não foi salvo na saída`)
		end
		closing[entry.Key] = nil
	end
end

-- O progresso, só para leitura; nil enquanto carrega.
function ProfileService.get(player: Player): ProfileRules.Profile?
	local entry = entries[player]
	return if entry then entry.Profile else nil
end

-- Espera o progresso terminar de carregar. nil se o jogador saiu antes.
function ProfileService.waitFor(player: Player): ProfileRules.Profile?
	while player:IsDescendantOf(Players) do
		local profile = ProfileService.get(player)
		if profile then
			return profile
		end
		task.wait(0.1)
	end
	return nil
end

-- Altera o progresso e publica. mutate retorna o motivo da recusa, se houver, e então não pode ter mudado
-- nada. Retorna o mesmo motivo.
function ProfileService.change(player: Player, mutate: (profile: ProfileRules.Profile) -> string?): string?
	local entry = entries[player]
	if not entry or not entry.Profile then
		return "ProfileLoading"
	end
	local refusal = mutate(entry.Profile)
	if not refusal then
		publish(player)
	end
	return refusal
end

-- Grava agora, sem esperar a próxima vez. Retorna se deu certo.
function ProfileService.save(player: Player): boolean
	local entry = entries[player]
	if not entry or not entry.CanSave then
		return false
	end
	local status = save(entry, false)
	if status == "Lost" and entries[player] == entry then
		log.warn(`o progresso de {player.Name} foi assumido por outro servidor`)
		Network.send(player, "Notify", "ProfileTemporary")
		publish(player)
	end
	return status == "Saved"
end

function ProfileService.Init()
	store = ProfileStore.new(if RunService:IsStudio() then createMemory() else createDataStore(), {
		Server = HttpService:GenerateGUID(false),
		now = function()
			return os.time()
		end,
		wait = function(seconds)
			task.wait(seconds)
		end,
		warn = log.warn,
	})
end

function ProfileService.Start()
	local function onPlayerAdded(player: Player)
		player:GetAttributeChangedSignal(SessionAttributes.ClientReady):Connect(function()
			publish(player)
		end)
		ProfileService.load(player)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(ProfileService.unload)
	game:BindToClose(function()
		local pending = 0
		for player in table.clone(entries) do
			pending += 1
			task.spawn(function()
				pcall(ProfileService.unload, player)
				pending -= 1
			end)
		end
		-- Inclui as saídas que já estavam em andamento.
		while pending > 0 or next(closing) do
			task.wait()
		end
	end)

	while true do
		task.wait(ProfileConfig.AutosaveSeconds)
		for player in table.clone(entries) do
			task.spawn(ProfileService.save, player)
		end
	end
end

return ProfileService
