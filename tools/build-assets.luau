--[[
	Gera os modelos do jogo em assets. Uso: lune run tools/build-assets
	tools/check.sh já faz isso. Os arquivos gerados não devem ser editados à mão.
]]
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local Modules = require("./map/Modules")

local OUTPUTS = {
	["assets/Items.rbxm"] = require("./map/Items"),
	["assets/Hands.rbxm"] = require("./map/Hands"),
	["assets/Crawler.rbxm"] = require("./map/Crawler"),
	["assets/Lobby.rbxm"] = require("./map/Base"),
	["assets/Experiments.rbxm"] = require("./map/Experiments"),
	["assets/TestGround.rbxm"] = require("./map/TestGround"),
	["assets/MapModules.rbxm"] = Modules.build,
	["assets/MissionAssets.rbxm"] = Modules.buildFittings,
}

for path, build in OUTPUTS do
	fs.writeFile(path, roblox.serializeModel({ build() }))
	print(`{path} pronto`)
end
