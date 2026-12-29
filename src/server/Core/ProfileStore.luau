--!strict
--[[
	Lê e grava progressos com novas tentativas e um cadeado por servidor (ver ProfileRules).

	Não conhece o DataStore: recebe quem guarda (Backend), o relógio e a espera. Assim o mesmo código roda no
	jogo publicado, no Studio, com a memória, e nos testes, com um armazenamento que falha de propósito.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ProfileConfig = require(ReplicatedStorage.Configurations.ProfileConfig)
local ProfileRules = require(ServerScriptService.Rules.ProfileRules)

export type Backend = {
	-- Como DataStore:UpdateAsync: pode falhar, e um transform que retorna nil não grava nada.
	update: (key: string, transform: (stored: any) -> any?) -> (),
}

export type Environment = {
	Server: string,
	-- Segundos no relógio que todos os servidores compartilham.
	now: () -> number,
	wait: (seconds: number) -> (),
	warn: (message: string) -> (),
}

-- Lost: outro servidor assumiu o progresso, e este não pode mais gravar.
export type SaveStatus = "Saved" | "Lost" | "Failed"

local ProfileStore = {}
ProfileStore.__index = ProfileStore

export type ProfileStore = typeof(setmetatable({} :: { _backend: Backend, _environment: Environment }, ProfileStore))

function ProfileStore.new(backend: Backend, environment: Environment): ProfileStore
	return setmetatable({ _backend = backend, _environment = environment }, ProfileStore)
end

-- Assume o progresso de uma chave. Retorna nil se não foi possível lê-lo: quem chamou não deve gravar nada
-- por cima. Pode esperar vários segundos.
function ProfileStore.load(self: ProfileStore, key: string): ProfileRules.Profile?
	local environment = self._environment
	local wasRead = false
	for attempt = 1, ProfileConfig.LoadAttempts do
		-- Só na última tentativa, e só depois de ter lido e encontrado o cadeado.
		local isForced = wasRead and attempt == ProfileConfig.LoadAttempts
		local claimed: ProfileRules.Stored?, status: string = nil, "Failed"
		local ok, err = pcall(self._backend.update, key, function(stored)
			claimed, status = ProfileRules.claim(stored, environment.Server, environment.now(), isForced)
			return claimed
		end)
		if not ok then
			environment.warn(`leitura de {key}, tentativa {attempt}: {err}`)
		elseif status == "Newer" then
			environment.warn(`{key} foi gravado por uma versão mais nova do jogo`)
			return nil
		elseif claimed then
			if isForced then
				environment.warn(`{key} estava preso a outro servidor e foi assumido`)
			end
			return claimed.Data
		else
			wasRead = true
		end
		if attempt < ProfileConfig.LoadAttempts then
			environment.wait(ProfileConfig.RetrySeconds)
		end
	end
	return nil
end

-- isReleasing solta o cadeado: o jogador saiu deste servidor.
function ProfileStore.save(self: ProfileStore, key: string, profile: ProfileRules.Profile, isReleasing: boolean): SaveStatus
	local environment = self._environment
	for attempt = 1, ProfileConfig.SaveAttempts do
		local isOwner = false
		local ok, err = pcall(self._backend.update, key, function(stored)
			local committed = ProfileRules.commit(stored, profile, environment.Server, environment.now(), isReleasing)
			isOwner = committed ~= nil
			return committed
		end)
		if ok then
			return if isOwner then "Saved" else "Lost"
		end
		environment.warn(`gravação de {key}, tentativa {attempt}: {err}`)
		if attempt < ProfileConfig.SaveAttempts then
			environment.wait(ProfileConfig.RetrySeconds)
		end
	end
	return "Failed"
end

return ProfileStore
