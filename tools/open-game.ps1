# Abre o jogo no Roblox Studio: -Place Laboratorio ou -Place Experiment404 (a base).
# O Studio muda de pasta a cada atualizacao; por isso o caminho e procurado na hora.
param([string]$Place = 'Experiment404')
$file = Join-Path $PSScriptRoot "..\build\$Place.rbxl"
$studio = Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\*\RobloxStudioBeta.exe" -ErrorAction SilentlyContinue |
	Sort-Object LastWriteTime -Descending | Select-Object -First 1

$problem = if (-not (Test-Path $file)) { "Arquivo do jogo nao encontrado:`n$file" }
elseif (-not $studio) { 'O Roblox Studio nao foi encontrado neste computador.' }
if ($problem) {
	Add-Type -AssemblyName System.Windows.Forms
	[void][System.Windows.Forms.MessageBox]::Show($problem, 'Experiment 404')
	exit 1
}
Start-Process $studio.FullName -ArgumentList "`"$((Resolve-Path $file).Path)`""
