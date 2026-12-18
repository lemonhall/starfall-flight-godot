param(
    [string]$Godot = $env:GODOT_BIN,
    [switch]$SkipPlaythrough
)

$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($Godot)) {
    $Godot = "E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
}
if (-not (Test-Path -LiteralPath $Godot)) {
    throw "找不到 Godot 4.7.2：$Godot。请设置 GODOT_BIN 或用 -Godot 指定。"
}

$runner = Join-Path $PSScriptRoot "tools\run_godot.ps1"
$logs = Join-Path $PSScriptRoot "tests\logs"

# Register class_name scripts on a clean checkout.
& $runner -ProjectDir $PSScriptRoot -GodotExe $Godot -Headless -GodotArgs "--import" -TimeoutSec 180 -LogPath (Join-Path $logs "import.log")
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
$importLog = Join-Path $logs "import.log"
if (Select-String -Path @($importLog, "$importLog.err") -Pattern "SCRIPT ERROR|Parse Error|Compile Error|ERROR:" -Quiet) {
    throw "Import log contains errors. Inspect tests/logs/import.log and import.log.err"
}

Write-Host "== Unit + scene integration tests =="
& $runner -ProjectDir $PSScriptRoot -GodotExe $Godot -Headless -GodotArgs "--fixed-fps 60 --script res://tests/run_tests.gd" -TimeoutSec 180 -LogPath (Join-Path $logs "tests.log")
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
$testLog = Join-Path $logs "tests.log"
if (Select-String -Path @($testLog, "$testLog.err") -Pattern "SCRIPT ERROR|Parse Error|Compile Error|ERROR:" -Quiet) {
    throw "Godot log contains errors. Inspect tests/logs/tests.log and tests.log.err"
}
Get-Content $testLog | Select-Object -Last 1

if (-not $SkipPlaythrough) {
    Write-Host "== Bot-piloted full sortie =="
    & $runner -ProjectDir $PSScriptRoot -GodotExe $Godot -Headless -GodotArgs "--fixed-fps 60 --script res://tests/playthrough.gd" -TimeoutSec 180 -LogPath (Join-Path $logs "playthrough.log")
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    $playLog = Join-Path $logs "playthrough.log"
    if (Select-String -Path @($playLog, "$playLog.err") -Pattern "SCRIPT ERROR|Parse Error|Compile Error|ERROR:" -Quiet) {
        throw "Godot log contains errors. Inspect tests/logs/playthrough.log and playthrough.log.err"
    }
    Get-Content $playLog | Select-String -Pattern "PLAYTHROUGH_RESULT"
}
exit 0
