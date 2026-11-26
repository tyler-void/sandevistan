<#
  Runs several sweep.ps1 launches in a row, one per configuration (for settings that must be set before launch, e.g.
  the DLSS model: a live DLSS change once crashed the D3D12 device). Every launch goes through the presence gate and
  watchdog as usual; a failed launch stops the series.

  A running Ghidra analysis makes the series refuse to start (memory rule, 2026-11-26): suspending the JVM would keep
  its heap resident next to the game.

  Usage:
    .\series.ps1 -Configs @(
        @{ Label = 'T';  Settings = @{} },
        @{ Label = 'L';  Settings = @{ DLSS_BackendPreset = 'Legacy' } }) -SweepArgs @{ Plan = '..\data\sweeps\plan-crowd.txt'; ... }
  Output: data\sweeps\series-<time>.txt (label -> run id, result)
#>
param([Parameter(Mandatory)][object[]]$Configs, [Parameter(Mandatory)][hashtable]$SweepArgs)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$log = Join-Path $root ("data\sweeps\series-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.txt')
if (-not ('ProcPause' -as [type])) {
  Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public static class ProcPause {
  [DllImport("ntdll.dll")] public static extern int NtSuspendProcess(IntPtr h);
  [DllImport("ntdll.dll")] public static extern int NtResumeProcess(IntPtr h);
}
'@
}
function Get-GhidraJava { @(Get-CimInstance Win32_Process -Filter "Name='java.exe'" | Where-Object { $_.CommandLine -match '(?i)ghidra' } | ForEach-Object { Get-Process -Id $_.ProcessId -ErrorAction SilentlyContinue }) }
$paused = @()
try {
  # never overlap a Ghidra analysis with game runs (2026-11-26 memory incident: a suspended JVM keeps its RAM)
  if (@(Get-GhidraJava).Count) { Add-Content $log 'refused: a Ghidra analysis is running; run the series after it finishes'; throw 'a Ghidra analysis is running: not starting game launches (memory rule)' }
  foreach ($c in $Configs) {
    $a = @{} + $SweepArgs
    if ($c.Settings -and $c.Settings.Count) { $a.Settings = $c.Settings }
    if ($c.Sweep) { foreach ($k in $c.Sweep.Keys) { $a[$k] = $c.Sweep[$k] } }   # per-launch extra sweep.ps1 arguments
    Add-Content $log ("{0} start {1} settings: {2}" -f (Get-Date -Format 'HH:mm:ss'), $c.Label, (($c.Settings.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ', '))
    $out = & (Join-Path $PSScriptRoot 'sweep.ps1') @a
    $res = $out | Where-Object { $_ -match '^RESULT ' } | Select-Object -Last 1
    Add-Content $log ("{0} {1} -> {2}" -f (Get-Date -Format 'HH:mm:ss'), $c.Label, $res)
    $res
    if ($res -notmatch '^RESULT done ') { Add-Content $log 'series stopped: launch did not finish'; break }
  }
}
finally {
  foreach ($p in $paused) { try { [void][ProcPause]::NtResumeProcess($p.Handle); Add-Content $log "resumed ghidra java pid $($p.Id)" } catch { Add-Content $log "RESUME FAILED pid $($p.Id): $($_.Exception.Message)" } }
}
"series log: $log"
