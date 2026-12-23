--!strict
--[[
	Estado geral deste servidor: papel, versão e quais jogadores terminaram de carregar.
	Publica tudo em atributos (ver SessionAttributes), que replicam para os clientes.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local GameConfig = require(ReplicatedStorage.Configurations.GameConfig)
local Network = require(ServerScriptService.Core.Network)
local ServerRole = require(ServerScriptService.Core.ServerRole)
local SessionAttributes = require(ReplicatedStorage.Shared.SessionAttributes)
local Signal = require(ReplicatedStorage.Modules.Signal)

local SessionService = {
	-- (role: string)
	RoleChanged = Signal.new(),
}

local state = ReplicatedStorage.SessionState
local role: ServerRole.Role

function SessionService.Init()
	role = ServerRole.resolve({
		IsStudio = RunService:IsStudio(),
		StudioRole = ServerScriptService:GetAttribute("StudioServerRole"),
		PrivateServerId = game.PrivateServerId,
		PrivateServerOwnerId = game.PrivateServerOwnerId,
	})
	state:SetAttribute(SessionAttributes.ServerRole, role)
	state:SetAttribute(SessionAttributes.Version, GameConfig.Version)

	Network.onEvent("ClientReady", function(player)
		player:SetAttribute(SessionAttributes.ClientReady, true)
	end)
end

function SessionService.getRole(): ServerRole.Role
	return role
end

-- Só muda no Studio, onde a mesma sessão alterna entre a base e uma missão.
function SessionService.setRole(newRole: ServerRole.Role)
	if role ~= newRole then
		role = newRole
		state:SetAttribute(SessionAttributes.ServerRole, role)
		SessionService.RoleChanged:fire(role)
	end
end

-- Libera os clientes. Chamado por Main quando todos os serviços já iniciaram.
function SessionService.markReady()
	state:SetAttribute(SessionAttributes.ServerReady, true)
end

return SessionService
