--[[
	Desenha no terminal o mapa de uma semente. Uso: lune run tools/show-map 123 Medium
	E entrada, X extração, letras minúsculas para as salas, linhas para os corredores.
]]
local process = require("@lune/process")
local load = require("../tests/loader")

local LayoutGenerator = load("src/server/Rules/LayoutGenerator.luau")
local LayoutRules = load("src/server/Rules/LayoutRules.luau")
local ModuleCatalog = load("src/server/Rules/ModuleCatalog.luau")

local SYMBOLS = {
	Entrance = "E",
	Extraction = "X",
	Office = "a",
	Storage = "s",
	Archive = "q",
	SecurityRoom = "v",
	GeneratorRoom = "g",
	Infirmary = "i",
	Laboratory = "l",
	Containment = "c",
	SecretRoom = "?",
}

local seed, size = tonumber(process.args[1]) or 1, process.args[2] or "Medium"
local result = LayoutGenerator.generate(seed, size)
assert(result, "a semente não gerou um mapa")

local canvas = {}
local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
local function put(x, z, symbol)
	canvas[`{x},{z}`] = symbol
	minX, maxX = math.min(minX, x), math.max(maxX, x)
	minZ, maxZ = math.min(minZ, z), math.max(maxZ, z)
end
-- Cada célula ocupa 2 posições, com as ligações entre elas.
for _, placement in result.Layout do
	local width, depth = LayoutRules.getFootprint(placement)
	local symbol = SYMBOLS[placement.Module] or "+"
	for x = 0, (width - 1) * 2 do
		for z = 0, (depth - 1) * 2 do
			put(placement.X * 2 + x, placement.Z * 2 + z, symbol)
		end
	end
end
for _, link in result.Resolved.Links do
	local step = LayoutRules.Steps[link.From.Side]
	put(link.From.X * 2 + step[1], link.From.Z * 2 + step[2], if step[1] == 0 then "|" else "-")
end
print(`semente {seed}, {size}: {#result.Layout} módulos, {result.Attempts} tentativas, {#result.Resolved.Seals} selos`)
for z = minZ, maxZ do
	local line = {}
	for x = minX, maxX do
		table.insert(line, canvas[`{x},{z}`] or " ")
	end
	print("  " .. table.concat(line, " "))
end
for name, symbol in SYMBOLS do
	for _, placement in result.Layout do
		if placement.Module == name then
			print(`  {symbol} {ModuleCatalog.Modules[name].Label}`)
			break
		end
	end
end
