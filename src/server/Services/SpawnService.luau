--!strict
--[[
	Cria e retira os personagens. O Roblox não faz isso sozinho aqui (CharacterAutoLoads desligado),
	porque ninguém pode surgir antes de o mapa existir. Enquanto a entrada está fechada, quem chega
	espera; ao abrir, todos surgem.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)

local RESPAWN_SECONDS = 5

local SpawnService = {}

local isOpen = false

local function load(player: Player)
	if
		not isOpen
		or not player:IsDescendantOf(Players)
		or player:GetAttribute(SessionAttributes.IsExtracted)
		or player:GetAttribute(SessionAttributes.LifeState) == "Eliminated"
	then
		return
	end
	local ok, err = pcall(player.LoadCharacterAsync, player)
	if not ok and player:IsDescendantOf(Players) then
		warn(`[SpawnService] personagem de {player.Name}: {err}`)
	end
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
		if humanoid then
			humanoid.Died:Once(function()
				task.wait(RESPAWN_SECONDS)
				-- Pode ter havido troca de mapa durante a espera.
				if player.Character ~= character then
					return
				elseif player:GetAttribute(SessionAttributes.LifeState) == "Eliminated" then
					SpawnService.remove(player)
				else
					load(player)
				end
			end)
		end
	end)
	load(player)
end

function SpawnService.remove(player: Player)
	local character = player.Character
	player.Character = nil
	if character then
		character:Destroy()
	end
end

function SpawnService.open()
	isOpen = true
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
end

-- Retira todos do mundo e segura quem chegar.
function SpawnService.close()
	isOpen = false
	for _, player in Players:GetPlayers() do
		SpawnService.remove(player)
	end
end

function SpawnService.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return SpawnService
