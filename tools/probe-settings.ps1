<#
  Asks the running game's settings system about specific settings vars (via the autobench CET mod),
  optionally after injecting experimental option definitions into options.json. Launches the game
  to the main menu, writes the answers, quits, and ALWAYS restores options.json afterwards.

  Usage:
    .\probe-settings.ps1 -Vars '/graphics/advanced/LocalShadowsQuality','/graphics/advanced/LocalShadowsResolution'
    .\probe-settings.ps1 -Vars ... -Inject ..\data\experiments\hidden-settings-int.json -Group /graphics/advanced

  -Inject: a JSON array of option objects (same shape as options.json entries). They are inserted as
           text at the start of the group's "options" array, so the rest of the file stays byte-identical.
#>
param(
  [Parameter(Mandatory)][string[]]$Vars,
  [string]$Inject,
  [string]$Group = '/graphics/advanced',
  [int]$TimeoutMinutes = 4
)
$ErrorActionPreference = 'Stop'
$root    = Split-Path $PSScriptRoot -Parent
$game    = 'C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077'
$abDir   = Join-Path $game 'bin\x64\plugins\cyber_engine_tweaks\mods\autobench'
$options = Join-Path $game 'r6\config\settings\platform\pc\options.json'

if (Get-Process -Name Cyberpunk2077 -ErrorAction SilentlyContinue) { throw "Cyberpunk 2077 is already running." }

$backup = $null
try {
  if ($Inject) {
    $backup = Join-Path $root ("backups\options.json." + (Get-Date -Format 'yyyyMMdd-HHmmss'))
    New-Item -ItemType Directory -Force (Split-Path $backup) | Out-Null
    Copy-Item $options $backup
    $raw = [IO.File]::ReadAllText($options)
    $defs = (Get-Content $Inject -Raw).Trim()
    if (-not ($defs.StartsWith('[') -and $defs.EndsWith(']'))) { throw "$Inject must contain a JSON array" }
    $null = $defs | ConvertFrom-Json                                   # validate
    $inner = $defs.Substring(1, $defs.Length - 2).Trim()
    $m = [regex]::Match($raw, '"group_name"\s*:\s*"' + [regex]::Escape($Group) + '"\s*,\s*"options"\s*:\s*\[')
    if (-not $m.Success) { throw "group $Group not found in options.json" }
    $at = $m.Index + $m.Length
    $raw = $raw.Substring(0, $at) + "`n" + $inner + ",`n" + $raw.Substring($at)
    $null = $raw | ConvertFrom-Json                                    # validate the patched file
    [IO.File]::WriteAllText($options, $raw, (New-Object System.Text.UTF8Encoding($false)))
    "injected $(@(ConvertFrom-Json $defs).Count) definition(s) into $Group (backup: $backup)"
  }

  Remove-Item (Join-Path $abDir 'status.txt'), (Join-Path $abDir 'probe.txt') -ErrorAction SilentlyContinue
  [IO.File]::WriteAllText((Join-Path $abDir 'request.txt'), "run=probe`r`nprobe=settings`r`nvars=$($Vars -join ',')`r`n")
  Start-Process -FilePath (Join-Path $game 'bin\x64\Cyberpunk2077.exe') -WorkingDirectory (Join-Path $game 'bin\x64') -ArgumentList '--launcher-skip', '-skipStartScreen'

  $deadline = (Get-Date).AddMinutes($TimeoutMinutes); $seen = $false; $exited = $false
  while ((Get-Date) -lt $deadline) {
    Start-Sleep -Seconds 2
    $running = [bool](Get-Process -Name Cyberpunk2077 -ErrorAction SilentlyContinue)
    if ($running) { $seen = $true }
    if ($seen -and -not $running) { $exited = $true; break }
  }
  if (-not $exited) { "game did not exit in time - closing it"; Stop-Process -Name Cyberpunk2077 -Force -ErrorAction SilentlyContinue; Start-Sleep -Seconds 3 }
}
finally {
  if (Get-Process -Name Cyberpunk2077 -ErrorAction SilentlyContinue) { Stop-Process -Name Cyberpunk2077 -Force -ErrorAction SilentlyContinue; Start-Sleep -Seconds 3 }
  Remove-Item (Join-Path $abDir 'request.txt') -ErrorAction SilentlyContinue
  if ($backup) { Copy-Item $backup $options -Force; "options.json restored" }
}

"--- status ---"; Get-Content (Join-Path $abDir 'status.txt') -ErrorAction SilentlyContinue
"--- probe ---";  Get-Content (Join-Path $abDir 'probe.txt') -ErrorAction SilentlyContinue
