-- Compila os testes que rodam dentro do jogo: um erro de sintaxe só apareceria lá, depois de abrir
-- o Studio. Uso, na raiz do projeto: lune run tests/syntax
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")

local FOLDER = "tests/ingame"

local failed = false
for _, name in fs.readDir(FOLDER) do
	local ok, err = pcall(luau.compile, fs.readFile(`{FOLDER}/{name}`))
	if not ok then
		failed = true
		print(`FALHA {FOLDER}/{name}: {err}`)
	end
end
if failed then
	process.exit(1)
end
print("ok    todos compilam")
