<#
  Hands-free benchmark run.

  Launches Cyberpunk 2077, lets the `autobench` CET mod open Settings and start the built-in
  benchmark, waits for the results, quits the game, restores anything it changed, and appends
  the result (+ GPU power/clocks/VRAM) to data\autobench-runs.csv.

  Usage:
    .\autobench.ps1 -Label "current settings"
    .\autobench.ps1 -Label "DLSS Balanced"  -Settings @{ ... }      # menu settings, this run only
    .\autobench.ps1 -Label "no distant fog" -EngineOptions @{ 'Developer/FeatureToggles/DistantFog' = $false }
    .\autobench.ps1 ... -Keep                                         # keep settings / engine options afterwards

  Notes:
    - Refuses to start if the game is already running (someone may be playing).
    - -Settings uses set-settings.ps1 (string_list / bool options only; FG, V-Sync, DLSS mode are menu-only).
    - -EngineOptions writes <game>\engine\config\platform\pc\zz_autobench.ini for the run; keys are
      checked against data\gameoptions-2.5.txt.
#>
param(
  [Parameter(Mandatory)][string]$Label,
  [hashtable]$Settings,
  [hashtable]$EngineOptions,
  [switch]$Keep,
  [int]$TimeoutMinutes = 10,
  [switch]$Shots,                       # save screenshots at fixed points of the fly-through (logs\shots\)
  [int[]]$ShotsAt = @(45, 70, 95),      # seconds after the run folder appears (measured pass ~30-95 s)
  [string]$Batch = '',                  # batch id (set by autobench-batch.ps1) to group repeated runs
  [string]$Inject,                      # JSON array of experimental option definitions to insert into options.json (this run only)
  [string]$InjectGroup = '/graphics/advanced',
  [switch]$PressContinue,               # legacy: simulate Space at "PRESS SPACE TO CONTINUE" (not needed with Load Begone)
  [switch]$Watchdog                     # abort (close the game) on any user keyboard/mouse input or a blocked game starting
)
if (-not ('PresenceIdle' -as [type])) { Add-Type @"
using System; using System.Runtime.InteropServices;
public static class PresenceIdle {
  [StructLayout(LayoutKind.Sequential)] struct LASTINPUTINFO { public uint cbSize; public uint dwTime; }
  [DllImport("user32.dll")] static extern bool GetLastInputInfo(ref LASTINPUTINFO p);
  public static uint LastInputTick() { var l = new LASTINPUTINFO(); l.cbSize = (uint)Marshal.SizeOf(l); GetLastInputInfo(ref l); return l.dwTime; }
  public static double IdleSeconds() { return ((uint)Environment.TickCount - LastInputTick()) / 1000.0; }
}
"@ }
$watchBlocked = @('VALORANT-Win64-Shipping', 'VALORANT', 'LeagueClient', 'cs2', 'FortniteClient-Win64-Shipping', 'r5apex', 'GTA5', 'eldenring', 'Overwatch', 'destiny2', 'RainbowSix')
$ErrorActionPreference = 'Stop'

$root      = Split-Path $PSScriptRoot -Parent
$game      = 'C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077'
$exe       = Join-Path $game 'bin\x64\Cyberpunk2077.exe'
$abDir     = Join-Path $game 'bin\x64\plugins\cyber_engine_tweaks\mods\autobench'
$plState   = Join-Path $game 'bin\x64\plugins\cyber_engine_tweaks\mods\perf_lab\state.txt'
$iniPath   = Join-Path $game 'engine\config\platform\pc\zz_autobench.ini'
$benchRoot = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'CD Projekt Red\Cyberpunk 2077\benchmarkResults'
$us        = "$env:LOCALAPPDATA\CD Projekt Red\Cyberpunk 2077\UserSettings.json"
$runsCsv   = Join-Path $root 'data\autobench-runs.csv'
$optsFile  = Join-Path $root 'data\gameoptions-2.5.txt'

function Say([string]$m) { Write-Output ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m) }
function Test-Game { [bool](Get-Process -Name Cyberpunk2077 -ErrorAction SilentlyContinue) }
# After the benchmark world loads, the game waits for "PRESS [Space] TO CONTINUE"
# (input action skip_loading / UI_Skip = Space in r6\config\inputUserMappings.xml).
if (-not ('AbKeys' -as [type])) { Add-Type @"
using System; using System.Runtime.InteropServices;
public static class AbKeys {
  [DllImport("user32.dll")] static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  public static uint ForegroundPid() { uint pid; GetWindowThreadProcessId(GetForegroundWindow(), out pid); return pid; }
  public static void Space() {                         // scan-code input: games read raw keyboard input
    keybd_event(0x20, 0x39, 0x0008, UIntPtr.Zero);
    System.Threading.Thread.Sleep(60);
    keybd_event(0x20, 0x39, 0x0008 | 0x0002, UIntPtr.Zero);
  }
}
"@ }
function Send-ContinueKey {
  $p = Get-Process -Name Cyberpunk2077 -ErrorAction SilentlyContinue | Select-Object -First 1
  if (-not $p) { return 'no-game' }
  if ([AbKeys]::ForegroundPid() -ne [uint32]$p.Id) { return 'not-foreground' }   # never type into another app
  [AbKeys]::Space(); return 'sent'
}

# Everything needed to reproduce / compare a run: builds, versions, commit, and the menu settings in effect.
function Get-RunManifest {
  $exeItem = Get-Item $exe
  $cetAsi  = Join-Path $game 'bin\x64\plugins\cyber_engine_tweaks.asi'
  $commit  = (& git -C $root rev-parse --short HEAD 2>$null)
  $dirty   = @(& git -C $root status --porcelain 2>$null).Count
  $gpu     = (& nvidia-smi --query-gpu=name,driver_version --format=csv,noheader 2>$null) -split ',\s*'
  $menu = [ordered]@{}
  try {
    $j = Get-Content $us -Raw | ConvertFrom-Json
    foreach ($grp in $j.data) {
      if ($grp.group_name -match '^/graphics/|^/video/display$') {
        foreach ($o in $grp.options) {
          if ($o.name -notmatch 'Odyssey|HDR|Brightness|PaperWhite|Tonemapping|Saturation|Gamma|UNSUPPORTED') { $menu["$($grp.group_name)/$($o.name)"] = "$($o.value)" }
        }
      }
    }
  } catch { $menu['error'] = $_.Exception.Message }
  $ps = $null
  try {
    $ps = [ordered]@{
      OperationMode = (Get-ItemProperty HKLM:\SOFTWARE\OEM\PredatorSense\Overclock -ErrorAction Stop).CurrentOperationMode
      FanMode       = (Get-ItemProperty HKLM:\SOFTWARE\OEM\PredatorSense\FanControl -ErrorAction Stop).CurrentFanMode
      Note          = 'registry is not a reliable record of the mode; use MemMHz/GpuW from the GPU log'
    }
  } catch { }
  [ordered]@{
    runId         = $runId
    label         = $Label
    batch         = $Batch
    gameExe       = [ordered]@{
      fixedVersion   = '{0}.{1}.{2}.{3}' -f $exeItem.VersionInfo.FileMajorPart, $exeItem.VersionInfo.FileMinorPart, $exeItem.VersionInfo.FileBuildPart, $exeItem.VersionInfo.FilePrivatePart   # what RED4ext / the community quote
      fileVersion    = $exeItem.VersionInfo.FileVersion      # string-table version
      productVersion = $exeItem.VersionInfo.ProductVersion
      size           = $exeItem.Length
      modified       = $exeItem.LastWriteTime.ToString('s')
    }
    gpu           = if ($gpu.Count -ge 2) { [ordered]@{ name = $gpu[0]; driver = $gpu[1] } } else { $null }
    cet           = if (Test-Path $cetAsi) { [ordered]@{ fileVersion = (Get-Item $cetAsi).VersionInfo.FileVersion; size = (Get-Item $cetAsi).Length } } else { $null }
    sandevistan   = [ordered]@{ commit = $commit; uncommittedFiles = $dirty }
    settings      = $Settings
    engineOptions = $EngineOptions
    inject        = if ($Inject) { [ordered]@{ file = (Split-Path $Inject -Leaf); group = $InjectGroup; definitions = (Get-Content $Inject -Raw | ConvertFrom-Json) } } else { $null }
    perfLabState  = if (Test-Path $plState) { @(Get-Content $plState) } else { @() }
    menuSettings  = $menu
    predatorSense = $ps
  }
}

function Save-Screen([string]$path) {
  Add-Type -AssemblyName System.Windows.Forms, System.Drawing
  $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
  $gfx = [System.Drawing.Graphics]::FromImage($bmp)
  try {
    $gfx.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Jpeg)
  } finally { $gfx.Dispose(); $bmp.Dispose() }
}

# ---------------- preconditions (nothing changed yet) ----------------
if (Test-Game) { throw "Cyberpunk 2077 is already running - not touching it (someone may be playing)." }
if (-not (Get-Process -Name steam -ErrorAction SilentlyContinue)) { throw "Steam is not running." }
if (-not (Test-Path (Join-Path $abDir 'init.lua'))) { throw "autobench CET mod is not installed ($abDir)." }
if (Test-Path $iniPath) { throw "Leftover $iniPath from an earlier run - inspect and remove it first." }

$iniLines = @()
if ($EngineOptions) {
  $known = @{}
  Get-Content $optsFile | Select-Object -Skip 1 | ForEach-Object { $k = ($_ -split ' = ', 2)[0]; $known[$k] = $true }
  $byCat = [ordered]@{}
  foreach ($k in $EngineOptions.Keys) {
    if (-not $known.ContainsKey($k)) { throw "Engine option '$k' is not in $optsFile - it would do nothing." }
    $i = $k.LastIndexOf('/'); $cat = $k.Substring(0, $i); $key = $k.Substring($i + 1)
    $v = $EngineOptions[$k]; if ($v -is [bool]) { $v = $v.ToString().ToLower() }
    if (-not $byCat.Contains($cat)) { $byCat[$cat] = New-Object System.Collections.ArrayList }
    [void]$byCat[$cat].Add("$key = $v")
  }
  $iniLines += "; temporary - written by tools/autobench.ps1, removed after the run"
  foreach ($cat in $byCat.Keys) { $iniLines += ""; $iniLines += "[$cat]"; $iniLines += $byCat[$cat] }
}

$runId    = Get-Date -Format 'yyyyMMdd-HHmmss'
$optionsJson = Join-Path $game 'r6\config\settings\platform\pc\options.json'
$optBackup   = $null
$usBackup = $null
$logger   = $null
$newRun   = $null

try {
  # ---------------- apply per-run changes ----------------
  if ($Settings) {
    New-Item -ItemType Directory -Force (Join-Path $root 'backups') | Out-Null
    $usBackup = Join-Path $root "backups\UserSettings.autobench-$runId.json"
    Copy-Item $us $usBackup
    & (Join-Path $PSScriptRoot 'set-settings.ps1') -Set $Settings -BackupDir (Join-Path $root 'backups') | ForEach-Object { Say "settings: $_" }
  }
  if ($iniLines) {
    [IO.File]::WriteAllLines($iniPath, [string[]]$iniLines, (New-Object System.Text.UTF8Encoding($false)))
    Say "engine options: wrote $iniPath"
  }
  if ($Inject) {
    # The game saves every registered var into UserSettings.json on exit, and a later launch without the
    # definition could assert on the unknown var -> always restore BOTH files after an injection run.
    New-Item -ItemType Directory -Force (Join-Path $root 'backups') | Out-Null
    if (-not $usBackup) { $usBackup = Join-Path $root "backups\UserSettings.autobench-$runId.json"; Copy-Item $us $usBackup }
    $optBackup = Join-Path $root "backups\options.json.autobench-$runId"
    Copy-Item $optionsJson $optBackup
    $raw  = [IO.File]::ReadAllText($optionsJson)
    $defs = (Get-Content $Inject -Raw).Trim()
    $defsParsed = ConvertFrom-Json $defs
    if (-not ($defs.StartsWith('[') -and $defs.EndsWith(']'))) { throw "$Inject must contain a JSON array" }
    $m = [regex]::Match($raw, '"group_name"\s*:\s*"' + [regex]::Escape($InjectGroup) + '"\s*,\s*"options"\s*:\s*\[')
    if (-not $m.Success) { throw "group $InjectGroup not found in options.json" }
    $at  = $m.Index + $m.Length
    $raw = $raw.Substring(0, $at) + "`n" + $defs.Substring(1, $defs.Length - 2).Trim() + ",`n" + $raw.Substring($at)
    $null = ConvertFrom-Json $raw
    [IO.File]::WriteAllText($optionsJson, $raw, (New-Object System.Text.UTF8Encoding($false)))
    Say ("inject: {0} definition(s) from {1} into {2}" -f @($defsParsed).Count, (Split-Path $Inject -Leaf), $InjectGroup)
  }

  # ---------------- manifest (after per-run changes, before launch) ----------------
  $manifestPath = Join-Path $root "data\runs\$runId.json"
  New-Item -ItemType Directory -Force (Split-Path $manifestPath) | Out-Null
  (Get-RunManifest | ConvertTo-Json -Depth 6) | Set-Content $manifestPath -Encoding UTF8

  # ---------------- arm autobench, start logger, launch ----------------
  Remove-Item (Join-Path $abDir 'status.txt') -ErrorAction SilentlyContinue
  [IO.File]::WriteAllText((Join-Path $abDir 'request.txt'), "run=$runId`r`nexit=1`r`n")
  $before = @(Get-ChildItem $benchRoot -Directory -ErrorAction SilentlyContinue | ForEach-Object Name)

  $logger = Start-Process powershell -WindowStyle Hidden -PassThru -ArgumentList @(
    '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $PSScriptRoot 'gpu-logger.ps1'), '-Minutes', ($TimeoutMinutes + 2))

  Say "launching game ($Label)"
  Start-Process -FilePath $exe -WorkingDirectory (Split-Path $exe) -ArgumentList '--launcher-skip', '-skipStartScreen'

  # ---------------- wait for results ----------------
  $deadline   = (Get-Date).AddMinutes($TimeoutMinutes)
  $lastStatus = ''
  $seen       = $false
  $goneSince  = $null
  $folderSeen = $null
  $shotsTaken = @()
  $shotDir    = Join-Path $root "logs\shots\$runId"
  $benchStarted = $false
  $benchRequestedAt = $null
  $lastPress    = Get-Date '2000-01-01'
  $pressCount   = 0
  $lastPressResult = ''
  $watchInputTick = [PresenceIdle]::LastInputTick()
  while ((Get-Date) -lt $deadline) {
    Start-Sleep -Seconds 1
    if ($Watchdog) {
      if ([PresenceIdle]::LastInputTick() -ne $watchInputTick) { throw "ABORTED: user keyboard/mouse input during the run (watchdog)" }
      $bp = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -in $watchBlocked } | Select-Object -First 1
      if ($bp) { throw "ABORTED: $($bp.ProcessName) started during the run (watchdog)" }
    }

    # the run folder appears once the measured benchmark actually begins
    if (-not $folderSeen) {
      $f = Get-ChildItem $benchRoot -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -notin $before } | Select-Object -First 1
      if ($f) { $folderSeen = Get-Date; Say "run folder appeared: $($f.Name)" }
    }
    # ground-truth start check: no run folder within 120 s of the start request -> fail cleanly
    if ($benchRequestedAt -and -not $folderSeen -and ((Get-Date) - $benchRequestedAt).TotalSeconds -gt 120) {
      throw "Benchmark did not start: no results folder 120 s after the start request (nothing was pressed for you; check autobench status / CET log)."
    }
    # legacy fallback only: Load Begone (skipPrompts) passes "PRESS SPACE TO CONTINUE" without input
    if ($PressContinue -and $benchStarted -and -not $folderSeen -and ((Get-Date) - $lastPress).TotalSeconds -ge 3) {
      $res = Send-ContinueKey; $lastPress = Get-Date
      if ($res -eq 'sent') { $pressCount++ }
      if ($res -ne $lastPressResult) { Say "continue key: $res"; $lastPressResult = $res }
    }
    if ($Shots -and $folderSeen) {
      if ($true) {
        $el = ((Get-Date) - $folderSeen).TotalSeconds
        foreach ($t in $ShotsAt) {
          if ($el -ge $t -and $t -notin $shotsTaken) {
            New-Item -ItemType Directory -Force $shotDir | Out-Null
            $p = Join-Path $shotDir ("t{0:D3}.jpg" -f $t)
            try { Save-Screen $p; Say "screenshot: $p" } catch { Say "screenshot failed: $($_.Exception.Message)" }
            $shotsTaken += $t
          }
        }
      }
    }
    $st = Join-Path $abDir 'status.txt'
    if (Test-Path $st) {
      $s = Get-Content $st -Tail 1
      if ($s -and $s -ne $lastStatus) {
        Say "autobench: $s"; $lastStatus = $s
        if ($s -match 'ERROR') { throw "autobench reported: $s" }
      }
      $stAll = Get-Content $st
      if (-not $benchRequestedAt -and ($stAll -match 'benchmark_requested|benchmark_started')) { $benchRequestedAt = Get-Date }
      if (-not $benchStarted -and ($stAll -match 'benchmark_started')) { $benchStarted = $true }
    }
    $cand = Get-ChildItem $benchRoot -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -notin $before -and (Test-Path (Join-Path $_.FullName 'summary.json')) } |
            Select-Object -First 1
    if ($cand) { $newRun = $cand.Name; Say "results: $newRun"; break }

    if (Test-Game) { $seen = $true; $goneSince = $null }
    elseif ($seen) {
      if (-not $goneSince) { $goneSince = Get-Date }
      elseif (((Get-Date) - $goneSince).TotalSeconds -gt 30) { throw "Game exited before producing results (crash or relaunch failure)." }
    }
  }
  if (-not $newRun) { throw "Timed out after $TimeoutMinutes min without benchmark results (last autobench status: '$lastStatus')." }

  # ---------------- wait for the game to quit ----------------
  $exitDeadline = (Get-Date).AddSeconds(90)
  while ((Test-Game) -and (Get-Date) -lt $exitDeadline) { Start-Sleep -Seconds 2 }
  if (Test-Game) { Say "game did not exit by itself - closing it"; Stop-Process -Name Cyberpunk2077 -Force; Start-Sleep -Seconds 3 }
  Say "game closed"
}
finally {
  if (Test-Game) { Say "cleanup: closing game"; Stop-Process -Name Cyberpunk2077 -Force -ErrorAction SilentlyContinue; Start-Sleep -Seconds 3 }
  Remove-Item (Join-Path $abDir 'request.txt') -ErrorAction SilentlyContinue
  if ($logger -and -not $logger.HasExited) { Stop-Process -Id $logger.Id -Force -ErrorAction SilentlyContinue }
  if ($optBackup) { Copy-Item $optBackup $optionsJson -Force; Say "cleanup: restored options.json" }
  if ($Inject -and $usBackup) { Copy-Item $usBackup $us -Force; Say "cleanup: restored UserSettings.json (inject run)" }
  if (-not $Keep) {
    if (Test-Path $iniPath) { Remove-Item $iniPath; Say "cleanup: removed zz_autobench.ini" }
    if ($usBackup -and -not $Inject) { Copy-Item $usBackup $us -Force; Say "cleanup: restored UserSettings.json" }
  } elseif ($iniLines) {
    Say "kept engine options in $iniPath (rename it to make it permanent)"
  }
}

# ---------------- record ----------------
$r = & (Join-Path $PSScriptRoot 'bench-report.ps1') -Run $newRun -PassThru
$plChanged = if (Test-Path $plState) { (Get-Content $plState | Where-Object { $_ -notmatch '^hud\|' }) -join '; ' } else { '' }
$rec = [pscustomobject][ordered]@{
  When          = Get-Date -Format 'yyyy-MM-dd HH:mm'
  Label         = $Label
  Run           = $newRun
  AvgFps        = $r.AvgFps
  Low1          = $r.Low1
  Low01         = $r.Low01
  Stutters      = $r.Stutters
  GpuW          = $r.GpuW
  CoreMHz       = $r.CoreMHz
  MemMHz        = $r.MemMHz
  VramMiB       = $r.VramMiB
  Power         = if ($r.MemMHz -is [double] -or $r.MemMHz -is [int] -or $r.MemMHz -is [long]) { if ($r.MemMHz -ge 7000) { 'turbo' } else { 'stock' } } else { '?' }
  Settings      = ((@(if ($Settings) { $Settings.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" } }) + @(if ($Inject) { "inject:$(Split-Path $Inject -Leaf)" })) -join '; ')
  EngineOptions = if ($EngineOptions) { ($EngineOptions.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join '; ' } else { '' }
  PerfLabState  = $plChanged
  Kept          = [bool]$Keep
  Shots         = if ($Shots) { "logs\shots\$runId" } else { '' }
  Batch         = $Batch
  Manifest      = "data\runs\$runId.json"
}
New-Item -ItemType Directory -Force (Split-Path $runsCsv) | Out-Null
$rec | Export-Csv $runsCsv -Append -NoTypeInformation -Encoding UTF8
Say "recorded in data\autobench-runs.csv"
$rec | Format-List
