# Fotografa a janela de teste deste projeto em cada cena de um percurso, quando "vista: cena" aparece no
# registro do Studio. Rode junto com uma variante de percurso, como crawlertour ou tour.
# Uso: tools\studio-capture.ps1 'cena 1','cena 2' -Out build\fotos
param([Parameter(Mandatory)][string[]]$Scenes, [int]$Seconds = 300, [double]$Delay = 1, [string]$Out = "$PSScriptRoot\..\build\fotos")
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class TestWindow {
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  public struct RECT { public int L, T, R, B; }
}
'@
[void][TestWindow]::SetProcessDPIAware()
New-Item -ItemType Directory -Force $Out | Out-Null
$since = Get-Date
$end = $since.AddSeconds($Seconds)
foreach ($scene in $Scenes) {
	$seen = $false
	while (-not $seen -and (Get-Date) -lt $end) {
		foreach ($file in Get-ChildItem "$env:LOCALAPPDATA\Roblox\logs\*Studio*" | Where-Object { $_.LastWriteTime -gt $since }) {
			$stream = [IO.File]::Open($file.FullName, 'Open', 'Read', 'ReadWrite')
			$text = (New-Object IO.StreamReader($stream, [Text.Encoding]::UTF8)).ReadToEnd(); $stream.Close()
			if ($text.Contains("vista: $scene")) { $seen = $true }
		}
		if (-not $seen) { Start-Sleep -Milliseconds 400 }
	}
	if (-not $seen) { "nao apareceu: $scene"; continue }
	Start-Sleep -Milliseconds ([int]($Delay * 1000))
	$ids = Get-CimInstance Win32_Process -Filter "Name='RobloxStudioBeta.exe'" | Where-Object { $_.CommandLine -match 'Laboratorio 404\\build' } | ForEach-Object { $_.ProcessId }
	foreach ($id in $ids) {
		$handle = (Get-Process -Id $id).MainWindowHandle
		if ($handle -eq [IntPtr]::Zero) { continue }
		# Minimizada, a janela nao desenha: volta sem tomar o foco.
		if ([TestWindow]::IsIconic($handle)) { [void][TestWindow]::ShowWindow($handle, 4); Start-Sleep 3 }
		$rect = New-Object TestWindow+RECT; [void][TestWindow]::GetWindowRect($handle, [ref]$rect)
		$image = New-Object Drawing.Bitmap(($rect.R - $rect.L), ($rect.B - $rect.T))
		$graphics = [Drawing.Graphics]::FromImage($image); $dc = $graphics.GetHdc()
		[void][TestWindow]::PrintWindow($handle, $dc, 2); $graphics.ReleaseHdc($dc)
		$name = ($scene -replace '\W+', '-') + '.png'
		$image.Save((Join-Path $Out $name)); $graphics.Dispose(); $image.Dispose()
		$name
	}
}
