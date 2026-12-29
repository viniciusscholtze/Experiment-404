#!/usr/bin/env bash
# Monta o jogo e roda todas as verificações que não dependem do Studio.
# Uso (Git Bash, na raiz do projeto): bash tools/check.sh
set -euo pipefail
cd "$(dirname "$0")/.."

rojo=.tools/rojo/rojo.exe
lune=.tools/lune/lune.exe
luau_lsp=.tools/luau-lsp/luau-lsp.exe

mkdir -p build
"$lune" run tools/build-assets
"$rojo" sourcemap default.project.json --include-non-scripts -o sourcemap.json
"$rojo" build default.project.json -o build/Experiment404.rbxl

# As verificações só leem o que foi montado: rodam juntas, e os relatórios saem na ordem.
logs=$(mktemp -d)
trap 'rm -rf "$logs"' EXIT
names=()
pids=()
check() {
	names+=("$1")
	"${@:2}" >"$logs/$1" 2>&1 &
	pids+=($!)
}
check "Tipos e lint" "$luau_lsp" analyze --platform=roblox --sourcemap=sourcemap.json \
	--definitions=.tools/types/globalTypes.d.luau src
check "Sintaxe dos testes" "$lune" run tests/syntax
check "Unidade" "$lune" run tests/unit
check "Posturas" "$lune" run tests/poses
check "Eventos e Rastejante" "$lune" run tests/events
check "Som e luz" "$lune" run tests/atmosphere
check "Progressão" "$lune" run tests/progression
check "Loja e opções" "$lune" run tests/shop
check "Arquivo do jogo" "$lune" run tests/place
check "Módulos do mapa" "$lune" run tests/modules
check "Geração de mapas" "$lune" run tests/generation

failed=0
for index in "${!names[@]}"; do
	status=0
	wait "${pids[$index]}" || status=$?
	echo "== ${names[$index]}"
	cat "$logs/${names[$index]}"
	if [ "$status" -ne 0 ]; then
		echo "FALHA: ${names[$index]}"
		failed=1
	fi
done
[ "$failed" -eq 0 ] || exit 1

"$lune" run tools/build-variant lab
