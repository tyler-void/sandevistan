<#
  In-session render-pass / settings cost sweep (autobench CET mod, mode=sweep, see src\autobench\sweep.lua).

  Launches the game, the mod loads -Save, waits for the world to settle, then measures every plan variant
  interleaved with baselines (A/B/A/B), -Passes times (even passes reversed). Captures a screenshot of each
  pass-1 state, logs GPU telemetry, then closes the game and restores UserSettings.json.

  Usage:
    .\sweep.ps1 -Plan ..\data\sweeps\plan-full.txt                       # gated (waits for idle) + watchdog
    .\sweep.ps1 -Plan ..\data\sweeps\plan-validate.txt -Passes 1 -NoGate  # supervised validation
  Output: data\sweeps\<runId>\ (sweep.txt, timeline.txt, gpu.csv, plan.txt) and logs\sweeps\<runId>\*.jpg
#>
param(
  [Parameter(Mandatory)][string]$Plan,
  [string]$Save = 'ManualSave-3',
  [int]$Passes = 3,
  [int]$Measure = 8,
  [int]$Settle = 3,
  [int]$WorldSettle = 30,
  [int]$TimeoutMinutes = 120,
  [switch]$NoGate,                      # supervised run: skip presence gate and watchdog
  [switch]$WaitForGate,                 # poll the presence gate every 60 s until CLEAR (HALT -> exit)
  [int]$IdleMinutes = 10,              # gate idle requirement (0 = start now; watchdog still active)
  [string]$Locations,                   # locations file (name|x|y|z|yaw|source); default = the save's own spot
  [int]$LocSettle = 45,                 # seconds after each teleport before measuring
  [switch]$Traverse,                    # each block = an out-and-back trip along a raycast-probed street route
  [double]$Speed = 6,                   # traversal speed m/s (walk ~1.5, sprint ~6, drive ~15)
  [int]$MaxDist = 300,                  # traversal route length cap (m)
  [switch]$HopMeasure,                  # measure frames/hitches during each hop between locations (streaming load test)
  [int]$HopSpeed = 40,                  # hop travel speed (m/s); 20 ~ city driving
  [switch]$Creep,                       # VRAM creep test: open/close hub menus N cycles (no plan blocks)
  [int]$Cycles = 12,
  [string]$Menus = 'world_map,inventory_screen',
  [int]$Combat = 0,                     # dense-combat test: wanted level 1-5 at each -Locations spot (V invulnerable), windows of -Measure s
  [string]$SaveRequestAt,              # checkpoint requests at fixed times after the sweep begins: '<s>[:forced],...' (e.g. '100,160:forced')
  [int]$Windows = 6,                     # combat windows per location (after the calm windows)
  [int]$CalmWindows = 2,                 # heat-0 windows before the wanted level is raised
  [switch]$SaveStall,                   # autosave stall test: stand still, request a checkpoint save every -SaveGap s, -Cycles times (no plan blocks)
  [int]$SaveGap = 20,
  [switch]$Stress,                      # savestall: hop between -Locations during the saves (world and streaming changing)
  [switch]$FixAB,                       # savestall: fix A off/off/on/on/off/on via SdvSaveFix (needs -SaveFix)
  [double]$Dilate = 0,                  # savestall: time dilation during the run (e.g. 0.01) for near-identical consecutive saves
  [int]$Reps = 2,                       # savestall with a plan: baseline/variant save pairs per variant
  [switch]$Stall,                       # enable the sdv_stall stack sampler (red4ext plugin) for this run; dumps -> <run>\stall\
  [int]$StallWorkersAfter = 0,          # with -Stall: also sample worker-thread stacks once a frame is older than this (ms; plugin default 35)
  [int]$StallThreshold = 50,            # with -Stall: dump the main-thread samples of every frame longer than this (ms)
  [switch]$SaveTrace,
  [string]$SaveFix,                     # sdv_savefix mode for this run: contents of savefix.enable (e.g. 'observe=1'); logs -> <run>\savefix\                   # with -Stall: time every game-system save hook (vtable wrappers) -> <run>\stall\savetrace.txt
  [switch]$PresentMon,
  [string]$KeysInWorld,                # owner-approved key chord sent once the world is loaded, e.g. 'Alt+R' (NVIDIA overlay); lib-input.ps1 SendInput
  [int]$KeysDelay = 5,                  # seconds after "in_world" before sending
  [switch]$NsightTrace,                 # launch the game through Nsight Graphics (ngfx, elevated) and take one GPU Trace -> <run>\nsight\
  [int]$TraceAfterMs = 200000,          # trace start, ms after Nsight data collection is ready (time it to land inside a measured block)
  [int]$TraceFrames = 3,
  [string]$Hold,                        # plan lines (;-separated) applied once for the whole session, e.g. 'toggle|Developer/FeatureToggles|VolumetricFog|false'
  [switch]$TraceProfiler,               # GPU Trace with the SM shader profiler and Ampere GA10x "1-Throughput Metrics" + multi-pass counters (flags from ngfx --help-all, 2026.4)
  [ValidateSet('unaltered', 'base', 'boost')][string]$TraceClocks = 'unaltered',                  # PresentMon capture of Cyberpunk2077.exe (GPU busy per frame) -> <run>\presentmon.csv (needs Performance Log Users)
  [hashtable]$Settings,                 # menu settings applied BEFORE launch via set-settings.ps1 (restored after); never live
  [string]$RuntimeValues = (Join-Path (Split-Path $PSScriptRoot -Parent) 'data\dlss-values.txt')   # runtime-populated lists (DLSS mode) as the game reported them
)
$ErrorActionPreference = 'Stop'
$root   = Split-Path $PSScriptRoot -Parent
$game   = 'C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077'
$abDir  = Join-Path $game 'bin\x64\plugins\cyber_engine_tweaks\mods\autobench'
$us     = "$env:LOCALAPPDATA\CD Projekt Red\Cyberpunk 2077\UserSettings.json"
$runId  = 'sweep-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
$outDir = Join-Path $root "data\sweeps\$runId"
$shotDir = Join-Path $root "logs\sweeps\$runId"
function Say([string]$m) { Write-Output ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m) }
function Test-Game { [bool](Get-Process -Name Cyberpunk2077 -ErrorAction SilentlyContinue) }
. (Join-Path $PSScriptRoot 'lib-screen.ps1')
# Windows Firewall prompt for the game (the owner asked for Allow to be chosen automatically):
# press its Allow button through UI Automation, only for a 'Windows Security' window that names Cyberpunk 2077
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
function Invoke-FirewallAllow {
  $rootEl = [Windows.Automation.AutomationElement]::RootElement
  foreach ($w in $rootEl.FindAll([Windows.Automation.TreeScope]::Children, [Windows.Automation.Condition]::TrueCondition)) {
    if ($w.Current.Name -notmatch 'Windows Security') { continue }
    $texts = $w.FindAll([Windows.Automation.TreeScope]::Descendants, [Windows.Automation.Condition]::TrueCondition) | ForEach-Object { $_.Current.Name }
    if (-not ($texts -match 'Cyberpunk 2077')) { continue }
    $btn = $w.FindFirst([Windows.Automation.TreeScope]::Descendants, (New-Object Windows.Automation.AndCondition((New-Object Windows.Automation.PropertyCondition([Windows.Automation.AutomationElement]::ControlTypeProperty, [Windows.Automation.ControlType]::Button)), (New-Object Windows.Automation.PropertyCondition([Windows.Automation.AutomationElement]::NameProperty, 'Allow')))))
    if (-not $btn) { return 'firewall prompt found, no Allow button' }
    try { $btn.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke(); return 'firewall prompt: Allow pressed' } catch { return "firewall prompt: Allow failed ($($_.Exception.Message))" }
  }
  $null
}
if ($KeysInWorld) { . (Join-Path $PSScriptRoot 'lib-input.ps1') }

if (-not $NoGate) {
  while ($true) {
    $g = & (Join-Path $PSScriptRoot 'presence.ps1') -IdleMinutes $IdleMinutes
    if ($LASTEXITCODE -eq 0) { Say "gate: $g"; break }
    if (-not $WaitForGate -or "$g" -match 'HALT') { "RESULT gate $g"; exit 2 }
    Start-Sleep -Seconds 60
  }
}
if (Test-Game) { throw "Cyberpunk 2077 is already running - not touching it." }
if (-not ('PresenceIdle' -as [type])) { & (Join-Path $PSScriptRoot 'presence.ps1') -IdleMinutes 0 | Out-Null }

# save: must exist; modded saves load through LoadModdedSave (as the vanilla Load menu does)
$saveDir = Join-Path "$env:USERPROFILE\Saved Games\CD Projekt Red\Cyberpunk 2077" $Save
$meta = Get-ChildItem $saveDir -Filter 'metadata*.json' -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $meta) { throw "save $Save not found" }
$modded = [bool](Get-Content $meta.FullName -Raw | ConvertFrom-Json).Data.metadata.isModded

# keep the display on for the duration (display-off / screensaver could occlude the game and skew frame times)
if (-not ('ExecState' -as [type])) {
  Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public static class ExecState { [DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint f); }'
}
[void][ExecState]::SetThreadExecutionState([uint32]'0x80000003')   # ES_CONTINUOUS | ES_SYSTEM_REQUIRED | ES_DISPLAY_REQUIRED

New-Item -ItemType Directory -Force $outDir, $shotDir | Out-Null
$usBackup = Join-Path $root "backups\UserSettings.$runId.json"
New-Item -ItemType Directory -Force (Split-Path $usBackup) | Out-Null
# External-rewrite guard (incident 2026-11-26 15:38:47: NVIDIA App "optimal settings" replaced the owner's settings with a
# low preset after a run). The game writes floats in shortest form (0.5); NVIDIA App's writer uses 6 decimals (0.500000).
function Test-ExternalRewrite([string]$path) { ([regex]::Matches((Get-Content $path -Raw), '"value":\s*-?\d+\.\d{6}\b')).Count -gt 0 }
if (Test-ExternalRewrite $us) {
  $good = Get-ChildItem (Split-Path $usBackup) -Filter 'UserSettings.sweep-*.json' | Sort-Object LastWriteTime, Name -Descending | Where-Object { -not (Test-ExternalRewrite $_.FullName) } | Select-Object -First 1
  if (-not $good) { "RESULT failed: UserSettings was rewritten by another program and no game-written backup exists"; exit 3 }
  Copy-Item $us (Join-Path (Split-Path $usBackup) "UserSettings.external-rewrite-$runId.json")
  Copy-Item $good.FullName $us -Force
  Say "WARNING: UserSettings had been rewritten by another program (NVIDIA App style); kept a copy and restored $($good.Name)"
}
Copy-Item $us $usBackup
if ($Settings) {
  Say "applying menu settings before launch: $(($Settings.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ', ')"
  try { & (Join-Path $PSScriptRoot 'set-settings.ps1') -Set $Settings -RuntimeValues $RuntimeValues | ForEach-Object { Say "  $_"; if ("$_" -match 'MISMATCH') { throw "settings verify failed: $_" } } }
  catch { Copy-Item $usBackup $us -Force; Say "settings could not be applied, UserSettings restored: $($_.Exception.Message)"; "RESULT failed: settings $($_.Exception.Message)"; exit 3 }
  ($Settings.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) | Set-Content (Join-Path $outDir 'settings.txt')
}
Copy-Item $Plan (Join-Path $outDir 'plan.txt')
Copy-Item $Plan (Join-Path $abDir 'plan.txt') -Force
$extra = ''
if ($Locations) { Copy-Item $Locations (Join-Path $abDir 'locations.txt') -Force; Copy-Item $Locations (Join-Path $outDir 'locations.txt'); $extra += "locations=locations.txt`r`nlocsettle=$LocSettle`r`n" }
if ($Traverse) { $extra += "traverse=1`r`nspeed=$Speed`r`nmaxdist=$MaxDist`r`n" }
$extra += "hopspeed=$HopSpeed`r`n"; if ($HopMeasure) { $extra += "hopmeasure=1`r`n" }
if ($Hold) { $extra += "hold=$Hold`r`n" }
if ($SaveRequestAt) { $extra += "savereq=$SaveRequestAt`r`n" }
if ($Combat -gt 0) { $extra += "combat=$Combat`r`nwindows=$Windows`r`ncalmwindows=$CalmWindows`r`n" }
if ($Creep) { $extra += "creep=1`r`ncycles=$Cycles`r`nmenus=$Menus`r`n" }
if ($SaveStall) { $extra += "savestall=1`r`ncycles=$Cycles`r`nsavegap=$SaveGap`r`nreps=$Reps`r`n"; if ($FixAB) { $extra += "fixab=1`r`n" }; if ($Stress) { $extra += "stress=1`r`n" }; if ($Dilate -gt 0) { $extra += "dilate=$($Dilate.ToString([Globalization.CultureInfo]::InvariantCulture))`r`n" } }
Remove-Item (Join-Path $abDir 'dlss-values.txt') -ErrorAction SilentlyContinue
Remove-Item (Join-Path $abDir 'status.txt'), (Join-Path $abDir 'sweep.txt'), (Join-Path $abDir 'hitches.txt'), (Join-Path $abDir 'creep.txt'), (Join-Path $abDir 'hops.txt'), (Join-Path $abDir 'savestall.txt'), (Join-Path $abDir 'combat.txt') -ErrorAction SilentlyContinue
[IO.File]::WriteAllText((Join-Path $abDir 'request.txt'),
  "run=$runId`r`nmode=sweep`r`nsave=$Save`r`nmodded=$($modded.ToString().ToLower())`r`npasses=$Passes`r`nmeasure=$Measure`r`nsettle=$Settle`r`nworldsettle=$WorldSettle`r`n" + $extra)

$vramDir = Join-Path $game 'red4ext\plugins\sdv_vram'
if (Test-Path $vramDir) { New-Item -ItemType File -Force (Join-Path $vramDir 'log.enable') | Out-Null }
$fixDir = Join-Path $game 'red4ext\plugins\sdv_savefix'
if ($SaveFix) {
  if (-not (Test-Path (Join-Path $fixDir 'sdv_savefix.dll'))) { throw 'sdv_savefix is not installed' }
  Remove-Item (Join-Path $fixDir 'savefix-log.txt'), (Join-Path $fixDir 'savefix-hooks.txt') -ErrorAction SilentlyContinue
  # the owner's play configuration (savefix.enable present before the run) is kept and restored afterwards
$fixPlay = Join-Path $fixDir 'savefix.enable.play-backup'
if (Test-Path (Join-Path $fixDir 'savefix.enable')) { Copy-Item (Join-Path $fixDir 'savefix.enable') $fixPlay -Force }
Set-Content (Join-Path $fixDir 'savefix.enable') ($SaveFix -split ';') -Encoding ascii
}
$stallDir = Join-Path $game 'red4ext\plugins\sdv_stall'
if ($Stall) {
  if (-not (Test-Path (Join-Path $stallDir 'sdv_stall.dll'))) { throw 'sdv_stall is not installed' }
  Remove-Item (Join-Path $stallDir 'dumps') -Recurse -Force -ErrorAction SilentlyContinue
  Remove-Item (Join-Path $stallDir 'systems.txt'), (Join-Path $stallDir 'marks.txt') -ErrorAction SilentlyContinue
  Set-Content (Join-Path $stallDir 'stall.enable') (@("threshold_ms=$StallThreshold") + @(if ($StallWorkersAfter -gt 0) { "workers_after_ms=$StallWorkersAfter" }) + @(if ($SaveTrace) { 'savetrace=1' })) -Encoding ascii
  Remove-Item (Join-Path $stallDir 'savetrace.txt') -ErrorAction SilentlyContinue
}
$gpuLog = Join-Path $outDir 'gpu.csv'
$logger = Start-Process powershell -WindowStyle Hidden -PassThru -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $PSScriptRoot 'gpu-logger.ps1'), '-Minutes', ($TimeoutMinutes + 5), '-Out', $gpuLog)
$pmProc = $null
if ($PresentMon) {
  $pmExe = "$env:USERPROFILE\Tools\PresentMon-2.6.0\PresentMon-2.6.0-x64.exe"
  if (-not (Test-Path $pmExe)) { throw "PresentMon not found" }
  $pmProc = Start-Process $pmExe -WindowStyle Hidden -PassThru -ArgumentList @('--session_name', 'sdv_sweep', '--stop_existing_session', '--process_name', 'Cyberpunk2077.exe', '--output_file', (Join-Path $outDir 'presentmon.csv'), '--no_console_stats', '--qpc_time_ms', '--terminate_on_proc_exit')
}
$timeline = Join-Path $outDir 'timeline.txt'
$result = 'unknown'
try {
  $launchTime = Get-Date
  Say "launching game for $runId (save $Save, plan $(Split-Path $Plan -Leaf), passes $Passes)"
  $ngfxProc = $null
  if ($NsightTrace) {
    # Nsight Graphics GPU Trace (ngfx --help-all, 2026.4): starts after a delay (no input), limited to N frames, exports metrics.
    # Elevated, so GPU performance counters are readable (NVIDIA ERR_NVGPUCTRPERM page: "Run as administrator").
    $ngfx = 'C:\Program Files\NVIDIA Corporation\Nsight Graphics 2026.4.0\host\windows-desktop-nomad-x64\ngfx.exe'
    if (-not (Test-Path $ngfx)) { throw 'Nsight Graphics ngfx.exe not found' }
    $nsDir = Join-Path $outDir 'nsight'; New-Item -ItemType Directory -Force $nsDir | Out-Null
    $nargs = @('--activity', '"GPU Trace Profiler"', '--exe', ('"' + (Join-Path $game 'bin\x64\Cyberpunk2077.exe') + '"'), '--dir', ('"' + (Join-Path $game 'bin\x64') + '"'),
      '--args', '"--launcher-skip -skipStartScreen"', '--start-after-ms', $TraceAfterMs, '--limit-to-frames', $TraceFrames, '--max-duration-ms', '1000',
      '--set-gpu-clocks', $TraceClocks, '--auto-export', '--output-dir', ('"' + $nsDir + '"'), '--no-timeout')
  if ($TraceProfiler) { $nargs += @('--architecture', '"Ampere GA10x"', '--metric-set-id', '1', '--real-time-shader-profiler', '--multi-pass-metrics') }
    Set-Content (Join-Path $nsDir 'ngfx-args.txt') (($nargs -join ' ').Replace($env:USERPROFILE, '%USERPROFILE%'))   # no user name in committed files
    $ngfxProc = Start-Process -FilePath $ngfx -ArgumentList $nargs -Verb RunAs -PassThru
    Say "Nsight GPU Trace: trace at +$TraceAfterMs ms, $TraceFrames frames, clocks $TraceClocks"
  } else {
    Start-Process -FilePath (Join-Path $game 'bin\x64\Cyberpunk2077.exe') -WorkingDirectory (Join-Path $game 'bin\x64') -ArgumentList '--launcher-skip', '-skipStartScreen'
  }
  $deadline = (Get-Date).AddMinutes($TimeoutMinutes)
  $seenLines = 0; $seen = $false; $goneSince = $null
  $watchTick = [PresenceIdle]::LastInputTick()
  $keysAt = $null; $keysDone = $false; $fwCheck = Get-Date
  while ((Get-Date) -lt $deadline) {
    Start-Sleep -Milliseconds 400
    if (-not $NoGate) {
      if ([PresenceIdle]::LastInputTick() -ne $watchTick) { throw "ABORTED: user input during the sweep (watchdog)" }
      $bp = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '^(VALORANT|VALORANT-Win64-Shipping|LeagueClient|cs2|r5apex|GTA5|eldenring|Overwatch|destiny2|RainbowSix)$' } | Select-Object -First 1
      if ($bp) { throw "ABORTED: $($bp.ProcessName) started (watchdog)" }
    }
    $st = Join-Path $abDir 'status.txt'
    if (Test-Path $st) {
      $lines = @(Get-Content $st)
      for ($i = $seenLines; $i -lt $lines.Count; $i++) {
        $l = $lines[$i]
        Add-Content $timeline ("{0}|{1}" -f (Get-Date -Format 'yyyy-MM-ddTHH:mm:ss.fff'), $l)
        # status lines are "<t> <stage> <detail>"; match the stage exactly (notes may contain any words)
        if ($l -cmatch '^\S+ shot (\S+)') {
          $p = Join-Path $shotDir ("{0}.png" -f $Matches[1])
          try { Save-Screen $p } catch { Say "screenshot failed: $($_.Exception.Message)" }
        } elseif ($l -cnotmatch '^\S+ measuring ') { Say "mod: $l" }
        if ($l -cmatch '^\S+ ERROR') { throw "mod reported: $l" }
        if ($KeysInWorld -and -not $keysAt -and $l -cmatch '^\S+ in_world') { $keysAt = (Get-Date).AddSeconds($KeysDelay) }
        if ($l -cmatch '^\S+ sweep_done') { $result = 'done' }
      }
      $seenLines = $lines.Count
    }
    if ((Get-Date) -ge $fwCheck) {
      $fwCheck = (Get-Date).AddSeconds(2)
      try { $fw = Invoke-FirewallAllow; if ($fw) { Add-Content $timeline ("{0}|{1}" -f (Get-Date -Format 'yyyy-MM-ddTHH:mm:ss.fff'), $fw); Say $fw; $watchTick = [PresenceIdle]::LastInputTick() } } catch { }
    }
    if ($KeysInWorld -and $keysAt -and -not $keysDone -and (Get-Date) -ge $keysAt) {
      $keysDone = $true
      try { [void](Set-ForegroundProcess 'Cyberpunk2077'); Start-Sleep -Milliseconds 300; $r = Send-KeyChord $KeysInWorld; Add-Content $timeline ("{0}|keys {1}" -f (Get-Date -Format 'yyyy-MM-ddTHH:mm:ss.fff'), $r); Say "keys: $r" }
      catch { Say "keys failed: $($_.Exception.Message)" }
      Start-Sleep -Milliseconds 200; $watchTick = [PresenceIdle]::LastInputTick()   # our own synthetic input must not trip the watchdog
    }
    if ($result -eq 'done') { break }
    if (Test-Game) { $seen = $true; $goneSince = $null }
    elseif ($seen) { if (-not $goneSince) { $goneSince = Get-Date } elseif (((Get-Date) - $goneSince).TotalSeconds -gt 20) { throw "game exited/crashed during the sweep" } }
  }
  if ($result -ne 'done') { throw "timed out after $TimeoutMinutes min" }
  Say "sweep complete"
}
catch { $result = "failed: $($_.Exception.Message)"; Say $result }
finally {
  if (Test-Game) { Stop-Process -Name Cyberpunk2077 -Force -ErrorAction SilentlyContinue; Start-Sleep -Seconds 4 }
  if (Test-Game) {   # an elevated game (e.g. launched by Nsight) cannot be stopped from this shell: elevated taskkill
    Start-Process taskkill.exe -ArgumentList '/F', '/IM', 'Cyberpunk2077.exe' -Verb RunAs -Wait -WindowStyle Hidden -ErrorAction SilentlyContinue; Start-Sleep -Seconds 4
  }
  if (Test-Game) { Say "WARNING: could not close the game" }
  Remove-Item (Join-Path $abDir 'request.txt') -ErrorAction SilentlyContinue
  if ($logger -and -not $logger.HasExited) { Stop-Process -Id $logger.Id -Force -ErrorAction SilentlyContinue }
  if ($ngfxProc -and -not $ngfxProc.HasExited) { if (-not $ngfxProc.WaitForExit(15000)) { Stop-Process -Id $ngfxProc.Id -Force -ErrorAction SilentlyContinue } }
  if ($pmProc -and -not $pmProc.WaitForExit(8000)) {
    Stop-Process -Id $pmProc.Id -Force -ErrorAction SilentlyContinue
    # make sure the ETW session is closed. PresentMon prints a warning on stderr here; with ErrorActionPreference 'Stop'
    # Windows PowerShell turns that into a terminating error, which once ended the script before this cleanup finished
    # (2026-11-27: results left uncopied, the stack sampler left armed). The stop command must never be fatal.
    $eapSaved = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { & "$env:USERPROFILE\Tools\PresentMon-2.6.0\PresentMon-2.6.0-x64.exe" --session_name sdv_sweep --stop_existing_session --timed 1 --terminate_after_timed --output_file (Join-Path $env:TEMP 'pm-stop.csv') --no_console_stats 2>$null | Out-Null } catch { }
    finally { $ErrorActionPreference = $eapSaved }
  }
  Copy-Item $usBackup $us -Force
  # NVIDIA App rewrote the file ~17 s after the game exited once: re-check after a delay and restore again if needed
  Start-Sleep -Seconds 45
  if ((Get-FileHash $us).Hash -ne (Get-FileHash $usBackup).Hash) {
    Copy-Item $us (Join-Path (Split-Path $usBackup) "UserSettings.external-rewrite-$runId.json") -Force
    Copy-Item $usBackup $us -Force
    Say "WARNING: UserSettings was rewritten after the run by another program; restored the pre-run settings (copy kept)"
  }
  [void][ExecState]::SetThreadExecutionState([uint32]'0x80000000')   # release display hold
  if (Test-Path $vramDir) {
    Remove-Item (Join-Path $vramDir 'log.enable') -ErrorAction SilentlyContinue
    Get-ChildItem $vramDir -Filter 'vram_*.csv' | Where-Object { $_.LastWriteTime -ge $launchTime } | ForEach-Object { Move-Item $_.FullName (Join-Path $outDir $_.Name) -Force }
  }
  if ($Stall -and (Test-Path $stallDir)) {
    Remove-Item (Join-Path $stallDir 'stall.enable') -ErrorAction SilentlyContinue
    $sd = Join-Path $outDir 'stall'; New-Item -ItemType Directory -Force $sd | Out-Null
    foreach ($x in 'systems.txt', 'marks.txt', 'savetrace.txt') { if (Test-Path (Join-Path $stallDir $x)) { Move-Item (Join-Path $stallDir $x) (Join-Path $sd $x) -Force } }
    if (Test-Path (Join-Path $stallDir 'dumps')) { Get-ChildItem (Join-Path $stallDir 'dumps') -File | ForEach-Object { Move-Item $_.FullName (Join-Path $sd $_.Name) -Force } }
  }
  if ($SaveFix -and (Test-Path $fixDir)) {
    Remove-Item (Join-Path $fixDir 'savefix.enable') -ErrorAction SilentlyContinue
  if (Test-Path $fixPlay) { Move-Item $fixPlay (Join-Path $fixDir 'savefix.enable') -Force }   # back to the owner's play mode
    $fd = Join-Path $outDir 'savefix'; New-Item -ItemType Directory -Force $fd | Out-Null
    foreach ($x in 'savefix-log.txt', 'savefix-hooks.txt') { if (Test-Path (Join-Path $fixDir $x)) { Move-Item (Join-Path $fixDir $x) (Join-Path $fd $x) -Force } }
  }
  # save-folder write times (folder names and times only), to tie stalls to the save writes
  Get-ChildItem "$env:USERPROFILE\Saved Games\CD Projekt Red\Cyberpunk 2077" -Directory -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -ge $launchTime } |
    ForEach-Object { $d = $_; Get-ChildItem $d.FullName -File | ForEach-Object { '{0}|{1}|{2}|{3}' -f $d.Name, $_.Name, $_.Length, ([DateTimeOffset]$_.LastWriteTime).ToUnixTimeMilliseconds() } } |
    Set-Content (Join-Path $outDir 'save-writes.txt')
  foreach ($f in 'sweep.txt', 'status.txt', 'hitches.txt', 'creep.txt', 'hops.txt', 'savestall.txt', 'combat.txt', 'dlss-values.txt') { if (Test-Path (Join-Path $abDir $f)) { Copy-Item (Join-Path $abDir $f) (Join-Path $outDir $f) -Force } }
  Say "cleanup done (UserSettings restored, game closed); output: $outDir"
}
"RESULT $result $runId"
