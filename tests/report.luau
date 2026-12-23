-- Contagem e impressão dos testes que rodam no Lune.
local process = require("@lune/process")

local Report = {}
local failures, total = 0, 0

function Report.test(name, body)
	total += 1
	local ok, err = pcall(body)
	if not ok then
		failures += 1
	end
	print(if ok then `ok    {name}` else `FALHA {name}\n      {err}`)
end

function Report.equal(actual, expected)
	if actual ~= expected then
		error(`esperado {expected}, obtido {actual}`, 2)
	end
end

function Report.throws(body, fragment)
	local ok, err = pcall(body)
	if ok then
		error("deveria ter falhado", 2)
	end
	if not string.find(tostring(err), fragment, 1, true) then
		error(`erro inesperado: {err}`, 2)
	end
end

function Report.finish()
	print(`{total - failures}/{total} passaram`)
	process.exit(if failures == 0 then 0 else 1)
end

return Report
