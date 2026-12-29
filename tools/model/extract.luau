--[[
	Guarda no projeto a malha que o importador do Studio enviou à conta: lê o lugar salvo depois da
	importação e escreve só o MeshPart, com os ossos e os endereços da malha e das texturas.
	Uso: lune run tools/model/extract LUGAR.rbxl NOME_DO_MODELO assets/models/NOME.rbxm
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local place, name, output = process.args[1], process.args[2], process.args[3]
assert(output, "uso: lune run tools/model/extract LUGAR.rbxl NOME_DO_MODELO SAIDA.rbxm")

local game = roblox.deserializePlace(fs.readFile(place))
local model = assert(game:GetService("Workspace"):FindFirstChild(name), `{name} não está no Workspace de {place}`)
local mesh = assert(model:FindFirstChildWhichIsA("MeshPart"), `{name} não tem MeshPart`)
assert(mesh.MeshId ~= "", "a malha não foi enviada: falta o MeshId")

-- As texturas não têm partes metálicas; sem o mapa, o Roblox já usa zero e poupa memória.
local surface = mesh:FindFirstChildOfClass("SurfaceAppearance")
if surface then
	surface.MetalnessMap = ""
end
mesh.Parent = nil
fs.writeFile(output, roblox.serializeModel({ mesh }))
print(`{output} pronto: {mesh.MeshId}`)
