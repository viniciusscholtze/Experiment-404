--!strict
-- Aplica a iluminação geral do tipo de servidor. As propriedades replicam para os clientes.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AmbienceConfig = require(ReplicatedStorage.Configurations.AmbienceConfig)
local SessionService = require(ServerScriptService.Services.SessionService)

local AmbienceService = {}

local function apply(target: Instance, properties: { [string]: any })
	for name, value in properties do
		(target :: any)[name] = value
	end
end

local function update()
	local ambience = if SessionService.getRole() == "Mission" then AmbienceConfig.Mission else AmbienceConfig.Lobby
	apply(Lighting, ambience.Lighting :: any)
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	apply(atmosphere, ambience.Atmosphere :: any)
	atmosphere.Parent = Lighting
end

function AmbienceService.Init()
	SessionService.RoleChanged:connect(update)
	update()
end

return AmbienceService
