#!/usr/bin/env bash
# Desenha posturas do Observador sobre o modelo, no Blender, para conferir sem abrir o Studio.
# Uso, na raiz do projeto: bash tools/model/preview.sh PASTA VISTAS COLUNAS POSTURAS [c]
#   VISTAS: f (frente), q (três quartos), s (lado), b (costas), separadas por vírgula. c mostra a área de acerto.
#   POSTURAS: [["rótulo","Chasing",19,[0.1,0.3],"postura anterior"], ...], com a velocidade e os instantes.
set -euo pipefail
mkdir -p "$1"
blender=$(ls -d "/c/Program Files/Blender Foundation/Blender "*/blender.exe | tail -1)
.tools/lune/lune.exe run tools/model/dump-poses "$1/poses.json" "$4"
"$blender" -b --python-exit-code 1 -P tools/model/preview_poses.py -- tools/model assets/models/Observer.glb "$1/poses.json" "$1" "$2" "$3" 330 400 "${5:-n}" 2>&1 | grep -E "olho|fora da|Error|line"
echo "$1/sheet.png"
