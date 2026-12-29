# Roda varias variantes de teste no Studio, uma por vez, e resume cada relatorio.
# Uso, depois de tools/check.sh: tools\studio-suite.ps1 mission,creature,combat
# Sem variantes, roda todas. Espera o Studio ficar livre: outra janela de teste pesaria demais.
param([string[]]$Variants = @('mission', 'creature', 'crawler', 'events', 'sound', 'combat', 'flow', 'solo', 'life', 'multi', 'lobby', 'generation', 'progress', 'classes', 'shop'))
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$limits = @{ life = 580; solo = 540; flow = 590; multi = 570; generation = 540; lobby = 540; progress = 590; shop = 560; classes = 570 }
function Test-Busy { [bool](Get-CimInstance Win32_Process -Filter "Name='RobloxStudioBeta.exe'" | Where-Object { $_.CommandLine -match 'localPlaceFile|-task Start' }) }
foreach ($variant in $Variants) {
	$end = (Get-Date).AddMinutes(40)
	# Outra sessao pode esperar pelo mesmo momento: confere de novo, para nao abrirem juntas.
	do {
		while ((Test-Busy) -and (Get-Date) -lt $end) { Start-Sleep -Milliseconds 800 }
		Start-Sleep -Milliseconds (Get-Random -Minimum 200 -Maximum 2500)
	} while ((Test-Busy) -and (Get-Date) -lt $end)
	$limit = if ($limits[$variant]) { $limits[$variant] } else { 420 }
	$at = Get-Date
	$lines = & "$PSScriptRoot\studio-test.ps1" $variant -TimeoutSeconds $limit | ForEach-Object { "$_" }
	"== $variant ($([int]((Get-Date) - $at).TotalSeconds) s)"
	$lines | Where-Object { $_ -match 'FALHA|repete|fim:|IA:|NAO|encerrando' } | ForEach-Object { $_.Substring(0, [Math]::Min(460, $_.Length)) }
}
