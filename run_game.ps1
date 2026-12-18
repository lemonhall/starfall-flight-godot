[CmdletBinding(PositionalBinding = $false)]
param(
    [string]$Godot = $env:GODOT_BIN,
    [string[]]$GameArgs,
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$ExtraArgs
)

$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($Godot)) {
    $Godot = "E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
}
if (-not (Test-Path -LiteralPath $Godot)) {
    throw "找不到 Godot 4.7.2：$Godot。请把它加入 PATH、设置 GODOT_BIN，或用 -Godot 指定完整路径。"
}

$arguments = @("--path", $PSScriptRoot)
if ($null -ne $ExtraArgs) {
    $arguments += $ExtraArgs
}
if ($null -ne $GameArgs -and $GameArgs.Count -gt 0) {
    $arguments += "--"
    $arguments += $GameArgs
}
& $Godot @arguments
exit $LASTEXITCODE
