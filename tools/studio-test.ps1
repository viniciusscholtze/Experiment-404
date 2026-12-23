# Roda uma variante de teste no Studio, sem precisar de cliques, e mostra o relatorio.
# Uso, depois de tools/check.sh: tools\studio-test.ps1 lobby|flow|creature|creaturetour|missiontour|mission|generation|multi|preview|tour
# Com "multi", -Players define quantos jogadores abrir.
# -Focus mantem a janela do Studio na frente: sem foco, ele limita os quadros por segundo e os
# numeros de desempenho nao valem.
# Sai com codigo 1 se algum teste falhar ou se a sessao nao chegar ao fim.
param([Parameter(Mandatory)][string]$Variant, [int]$Players = 2, [int]$TimeoutSeconds = 300, [switch]$Focus)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path

Push-Location $root
$output = & "$root\.tools\lune\lune.exe" run tools/build-variant $Variant $Players
$built = $LASTEXITCODE
Pop-Location
if ($built -ne 0) { exit 1 }

$place = Join-Path $root ([regex]::Match("$output", 'build/\S+\.rbxl').Value)
$log = [IO.Path]::ChangeExtension($place, '.log')
if (Test-Path $log) { Remove-Item $log }

$studio = Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\*\RobloxStudioBeta.exe" |
	Sort-Object LastWriteTime -Descending | Select-Object -First 1
$arguments = "-task RunScript -localPlaceFile `"$place`" -runScriptFile `"$root\tools\studio-session.luau`" -outputFile `"$log`" -quitAfterExecution"
$process = Start-Process $studio.FullName -ArgumentList $arguments -PassThru
# Com pouca memoria livre, o Studio pergunta se deve continuar e espera um clique. So os avisos do
# Studio aberto por este script, e dos processos que ele abre, sao respondidos.
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
function Confirm-LowResources([int]$ProcessId) {
	$root = [Windows.Automation.AutomationElement]::RootElement
	$mine = New-Object Windows.Automation.PropertyCondition([Windows.Automation.AutomationElement]::ProcessIdProperty, $ProcessId)
	foreach ($window in $root.FindAll([Windows.Automation.TreeScope]::Children, $mine)) {
		$buttons = $window.FindAll([Windows.Automation.TreeScope]::Descendants, [Windows.Automation.Condition]::TrueCondition)
		foreach ($button in $buttons) {
			if ($button.Current.Name -in @('Continuar', 'Continue') -and $button.Current.ControlType -eq [Windows.Automation.ControlType]::Button) {
				$button.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke()
				Write-Output 'aviso de pouca memoria respondido'
			}
		}
	}
}

$shell = New-Object -ComObject WScript.Shell
$deadline = (Get-Date).AddSeconds($TimeoutSeconds)
while (-not $process.WaitForExit(4000) -and (Get-Date) -lt $deadline) {
	# No teste com varios jogadores, cada um e um processo aberto, direta ou indiretamente, pelo
	# Studio deste script.
	$all = Get-CimInstance Win32_Process -Filter "Name='RobloxStudioBeta.exe'"
	$ids = @($process.Id)
	do {
		$found = @($all | Where-Object { $ids -contains $_.ParentProcessId -and $ids -notcontains $_.ProcessId } | ForEach-Object { $_.ProcessId })
		$ids += $found
	} while ($found.Count -gt 0)
	foreach ($id in $ids) { try { Confirm-LowResources $id } catch { } }
	if ($Focus) { [void]$shell.AppActivate($process.Id) }
}
if (-not $process.HasExited) {
	Write-Output "passou de $TimeoutSeconds s; encerrando"
	Stop-Process -Id $process.Id -Confirm:$false
}

$lines = if (Test-Path $log) { Get-Content $log -Encoding UTF8 } else { @() }
$lines | Select-String '^\[|^(Players|ServerScriptService|ReplicatedStorage)\.' | ForEach-Object { $_.Line }
if (-not ($lines -match '^\[TESTE\] fim: \d+ passaram, 0 falharam')) {
	Write-Output 'TESTE NAO PASSOU'
	exit 1
}
