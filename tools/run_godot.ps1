param(
    [string]$ProjectDir = "",
    [string]$GodotExe = "",
    [string]$GodotArgs = "",
    [int]$TimeoutSec = 120,
    [string]$LogPath = "",
    [switch]$Headless
)

# Timeout-safe Windows launcher, adapted from the godot-procedural-arpg skill.
# - Uses the console exe and redirects stdout/stderr to files (never an open pipe).
# - Kills the full process tree on timeout and exits with 124.
# - Engine flags go before the literal --, user arguments go after it.
$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($ProjectDir)) {
    $ProjectDir = Split-Path -Parent $PSScriptRoot
}
if ([string]::IsNullOrWhiteSpace($GodotExe)) {
    if (-not [string]::IsNullOrWhiteSpace($env:GODOT_BIN)) {
        $GodotExe = $env:GODOT_BIN
    } else {
        $GodotExe = "E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
    }
}
if (-not (Test-Path -LiteralPath $GodotExe)) { throw "Godot console exe not found: $GodotExe" }
if (-not (Test-Path -LiteralPath (Join-Path $ProjectDir "project.godot"))) {
    throw "No project.godot under ProjectDir: $ProjectDir"
}
$ProjectDir = (Resolve-Path -LiteralPath $ProjectDir).Path
if ([string]::IsNullOrWhiteSpace($LogPath)) {
    $LogPath = Join-Path $ProjectDir "tests\logs\run.log"
}
$logDir = Split-Path -Parent $LogPath
if (-not [string]::IsNullOrWhiteSpace($logDir) -and -not (Test-Path -LiteralPath $logDir)) {
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
}
$errLog = $LogPath + ".err"
Remove-Item -LiteralPath $LogPath -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $errLog -Force -ErrorAction SilentlyContinue

$tokens = New-Object System.Collections.Generic.List[string]
if ($Headless) { $tokens.Add("--headless") }
$tokens.Add("--path")
$tokens.Add($ProjectDir)
if (-not [string]::IsNullOrWhiteSpace($GodotArgs)) {
    foreach ($token in ($GodotArgs.Trim() -split "\s+")) {
        if ($token -ne "") { $tokens.Add($token.Trim('"')) }
    }
}
$argString = ($tokens | ForEach-Object { if ($_ -match "\s") { '"' + $_ + '"' } else { $_ } }) -join " "

$process = Start-Process -FilePath $GodotExe -ArgumentList $argString -PassThru `
    -RedirectStandardOutput $LogPath -RedirectStandardError $errLog -WindowStyle Hidden -ErrorAction Stop
$exited = $process.WaitForExit($TimeoutSec * 1000)
if (-not $exited) {
    try { $process.Kill($true) } catch { try { Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue } catch {} }
    Write-Output "TIMEOUT after $TimeoutSec s - killed process $($process.Id)"
    Write-Output "LOG: $LogPath"
    Write-Output "ERR: $errLog"
    exit 124
}
Start-Sleep -Milliseconds 120
Write-Output "EXIT $($process.ExitCode)"
Write-Output "LOG: $LogPath"
Write-Output "ERR: $errLog"
exit $process.ExitCode
