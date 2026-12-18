param(
    [string]$Godot = $env:GODOT_BIN,
    [switch]$SkipPlaythrough
)

$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($Godot)) {
    $Godot = "E:\Godot_v4.6-stable_win64.exe\Godot_v4.6-stable_win64_console.exe"
}
if (-not (Test-Path -LiteralPath $Godot)) {
    throw "找不到 Godot 4.6：$Godot。请设置 GODOT_BIN 或用 -Godot 指定。"
}

Write-Host "== Unit + scene integration tests =="
& $Godot --headless --path $PSScriptRoot --script "res://tests/run_tests.gd"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

if (-not $SkipPlaythrough) {
    Write-Host "== Bot-piloted full sortie =="
    & $Godot --headless --fixed-fps 60 --path $PSScriptRoot --script "res://tests/playthrough.gd"
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}
exit 0
