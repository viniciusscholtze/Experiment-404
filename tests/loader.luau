--[[
	Carrega módulos do jogo no Lune, fora do Studio. Traduz caminhos como
	ReplicatedStorage.Modules.X para o arquivo correspondente em src.
	Serve para módulos puros: do `game`, só os serviços abaixo existem, e apenas para require.
]]
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local task = require("@lune/task")

local ROOTS = {
	ReplicatedStorage = {
		Modules = "src/shared/Modules",
		Shared = "src/shared/Shared",
		Configurations = "src/shared/Configurations",
	},
	ServerScriptService = {
		Abilities = "src/server/Abilities",
		AI = "src/server/AI",
		Core = "src/server/Core",
		Events = "src/server/Events",
		Rules = "src/server/Rules",
		Services = "src/server/Services",
	},
}

local function folderNode(folder)
	return setmetatable({}, {
		__index = function(_, name)
			return { Path = `{folder}/{name}.luau` }
		end,
	})
end

local services = {}
for service, folders in ROOTS do
	services[service] = {}
	for name, folder in folders do
		services[service][name] = folderNode(folder)
	end
end

local fakeGame = {
	GetService = function(_, name)
		return assert(services[name], `o serviço {name} não existe fora do Studio`)
	end,
}

local cache = {}

local function load(path)
	if cache[path] == nil then
		local folder = string.match(path, "^(.*)/[^/]+$")
		cache[path] = luau.load(fs.readFile(path), {
			debugName = path,
			injectGlobals = true,
			environment = {
				game = fakeGame,
				script = { Parent = folderNode(folder) },
				task = task,
				Vector3 = roblox.Vector3,
				CFrame = roblox.CFrame,
				Color3 = roblox.Color3,
				require = function(node)
					return load(node.Path)
				end,
			},
		})()
	end
	return cache[path]
end

return load
