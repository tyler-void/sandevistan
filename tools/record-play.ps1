<#
  Record the owner's own play sessions, hands-free and passive: nothing is launched and no game setting is touched.
  Waits for Cyberpunk2077.exe to start, then records into data\play\play-<time>\ until the game exits:
    - presentmon.csv  every frame shown (PresentMon, own ETW session "sdv_play"; generated frames included)
    - gpu.csv         GPU utilisation, clocks, power, temperature, VRAM, once a second (gpu-logger.ps1)
    - vram.csv        the game's own VRAM usage against its DXGI budget (sdv_vram plugin; armed before the game starts)
    - UserSettings-at-start.json / -at-exit.json
  then writes summary.md + timeline.csv (tools\py\play_session.py) and waits for the next session.

    - stall\          with -Stall: main- and worker-thread stacks of every frame over -StallThreshold ms (sdv_stall),
                     summarised into stall-summary.md (tools\stall-report.ps1)

  Usage: .\record-play.ps1 [-Sessions 1] [-WaitHours 12] [-Stall] [-StallThreshold 50]
  The VRAM log only starts if the game is launched after this script armed it (the plugin reads its switch at load).
#>
param([int]$Sessions = 1, [int]$WaitHours = 12, [switch]$Stall, [int]$StallThreshold = 50)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$game = 'C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077'
$vd = Join-Path $game 'red4ext\plugins\sdv_vram'
$sdir = Join-Path $game 'red4ext\plugins\sdv_stall'
$us = Join-Path $env:LOCALAPPDATA 'CD Projekt Red\Cyberpunk 2077\UserSettings.json'
$pmExe = Join-Path $env:USERPROFILE 'Tools\PresentMon-2.6.0\PresentMon-2.6.0-x64.exe'
function Say([string]$m) { Write-Output ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m) }

for ($s = 1; $s -le $Sessions; $s++) {
  if (-not (Get-Process Cyberpunk2077 -ErrorAction SilentlyContinue)) {
    Set-Content (Join-Path $vd 'log.enable') '' -Encoding ascii          # armed before the game starts
    if ($Stall) {
      Remove-Item (Join-Path $sdir 'dumps') -Recurse -Force -ErrorAction SilentlyContinue
      Remove-Item (Join-Path $sdir 'systems.txt'), (Join-Path $sdir 'marks.txt') -ErrorAction SilentlyContinue
      Set-Content (Join-Path $sdir 'stall.enable') "threshold_ms=$StallThreshold" -Encoding ascii
    }
    Say "waiting for the game (session $s of $Sessions)"
    $deadline = (Get-Date).AddHours($WaitHours)
    while (-not (Get-Process Cyberpunk2077 -ErrorAction SilentlyContinue)) {
      if ((Get-Date) -gt $deadline) { Remove-Item (Join-Path $vd 'log.enable'), (Join-Path $sdir 'stall.enable') -ErrorAction SilentlyContinue; Say 'no game started: stop'; exit 0 }
      Start-Sleep -Seconds 3
    }
  } else { Say 'game already running: recording without the VRAM log (it is armed only at game start)' }
  $started = Get-Date
  $d = Join-Path $root ("data\play\play-{0}" -f ($started.ToString('yyyyMMdd-HHmmss')))
  New-Item -ItemType Directory -Force $d | Out-Null
  Copy-Item $us (Join-Path $d 'UserSettings-at-start.json')
  $pm = Start-Process $pmExe -WindowStyle Hidden -PassThru -ArgumentList @('--session_name', 'sdv_play', '--stop_existing_session', '--process_name', 'Cyberpunk2077.exe',
    '--output_file', (Join-Path $d 'presentmon.csv'), '--no_console_stats', '--qpc_time_ms', '--terminate_on_proc_exit')
  $gl = Start-Process powershell -WindowStyle Hidden -PassThru -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $PSScriptRoot 'gpu-logger.ps1'), '-Minutes', '600', '-Out', (Join-Path $d 'gpu.csv'))
  "{0}|{1}" -f $pm.Id, $gl.Id | Set-Content (Join-Path $d 'recorder-pids.txt')
  Say "recording into $d"
  while (Get-Process Cyberpunk2077 -ErrorAction SilentlyContinue) { Start-Sleep -Seconds 3 }
  Say 'game exited'
  Start-Sleep -Seconds 5                                                  # the game writes UserSettings on exit
  if (-not $pm.WaitForExit(15000)) { Stop-Process -Id $pm.Id -Force -ErrorAction SilentlyContinue }
  Stop-Process -Id $gl.Id -Force -ErrorAction SilentlyContinue
  Copy-Item $us (Join-Path $d 'UserSettings-at-exit.json')
  $v = Get-ChildItem $vd -Filter 'vram_*.csv' | Where-Object { $_.LastWriteTime -ge $started } | Sort-Object LastWriteTime | Select-Object -Last 1
  if ($v) { Move-Item $v.FullName (Join-Path $d 'vram.csv') -Force }
  Remove-Item (Join-Path $vd 'log.enable') -ErrorAction SilentlyContinue
  if ($Stall -and (Test-Path (Join-Path $sdir 'stall.enable'))) {
    Remove-Item (Join-Path $sdir 'stall.enable') -ErrorAction SilentlyContinue
    $sd = Join-Path $d 'stall'; New-Item -ItemType Directory -Force $sd | Out-Null
    foreach ($x in 'systems.txt', 'marks.txt') { if (Test-Path (Join-Path $sdir $x)) { Move-Item (Join-Path $sdir $x) (Join-Path $sd $x) -Force } }
    if (Test-Path (Join-Path $sdir 'dumps')) { Get-ChildItem (Join-Path $sdir 'dumps') -File | ForEach-Object { Move-Item $_.FullName (Join-Path $sd $_.Name) -Force } }
    try { & (Join-Path $PSScriptRoot 'stall-report.ps1') -Dir $sd -MinMs $StallThreshold -SummaryOnly -OutFile (Join-Path $d 'stall-summary.md') | Out-Null } catch { Say "stall summary failed: $($_.Exception.Message)" }
  }
  try { & uv run (Join-Path $root 'tools\py\play_session.py') $d | Select-Object -First 16 } catch { Say "analysis failed: $($_.Exception.Message)" }
}
Remove-Item (Join-Path $vd 'log.enable'), (Join-Path $sdir 'stall.enable') -ErrorAction SilentlyContinue
Say 'done'
