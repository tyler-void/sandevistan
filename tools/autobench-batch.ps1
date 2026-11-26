<#
  Repeated, interleaved autobench runs + statistics.

  Runs [baseline, variant1, variant2, ...] x Repeats in interleaved order (A B C A B C ...), so slow
  drift (heat, background load) hits every variant equally. Then summarizes each variant:
  median / min / max of avg fps, 1% low, 0.1% low, stutters, run-to-run spread, and the change vs the
  baseline median, marked "within noise" when it is smaller than the baseline's own spread.

  Usage:
    # noise floor: 5 identical baseline runs
    .\autobench-batch.ps1 -Name noise -Repeats 5

    # A/B: baseline is added automatically
    .\autobench-batch.ps1 -Name distant-fog -Repeats 3 -Shots -Variants @(
        @{ Label = 'DistantFog off'; EngineOptions = @{ 'Developer/FeatureToggles/DistantFog' = $false } }
    )

    # summarize an existing batch (no game launch)
    .\autobench-batch.ps1 -ReportOnly -BatchId noise-20261126-1900

  Variant keys: Label (required), Settings (menu, see set-settings.ps1), EngineOptions (engine ini keys).
#>
param(
  [string]$Name = 'batch',
  [int]$Repeats = 3,
  [object[]]$Variants = @(),
  [switch]$NoBaseline,
  [switch]$Shots,
  [switch]$ReportOnly,
  [switch]$Watchdog,
  [string]$BatchId,
  [string]$RunsCsv = (Join-Path $PSScriptRoot '..\data\autobench-runs.csv')
)
$ErrorActionPreference = 'Stop'

function Get-Median([double[]]$x) {
  $s = $x | Sort-Object; $n = $s.Count
  if ($n -eq 0) { return $null }
  if ($n % 2) { return $s[[int][math]::Floor($n / 2)] }
  return ($s[$n / 2 - 1] + $s[$n / 2]) / 2
}

function Show-BatchSummary([string]$id) {
  $rows = @(Import-Csv $RunsCsv | Where-Object { $_.Batch -eq $id })
  if (-not $rows) { "No runs recorded for batch '$id'."; return }

  $powers = @($rows | Group-Object Power)
  if ($powers.Length -gt 1) { "WARNING: mixed power modes in this batch ($(($powers | ForEach-Object { "$($_.Name) x$($_.Count)" }) -join ', ')) - results are not comparable." }

  $stats = foreach ($g in ($rows | Group-Object Label)) {
    $avg = [double[]]($g.Group | ForEach-Object { [double]$_.AvgFps })
    $l1  = [double[]]($g.Group | ForEach-Object { [double]$_.Low1 })
    $l01 = [double[]]($g.Group | ForEach-Object { [double]$_.Low01 })
    $st  = [double[]]($g.Group | ForEach-Object { [double]$_.Stutters })
    $med = Get-Median $avg
    [pscustomobject][ordered]@{
      Label     = $g.Name
      Runs      = $g.Count
      AvgMedian = [math]::Round($med, 1)
      AvgMin    = [math]::Round(($avg | Measure-Object -Minimum).Minimum, 1)
      AvgMax    = [math]::Round(($avg | Measure-Object -Maximum).Maximum, 1)
      SpreadPct = if ($med) { [math]::Round(100 * ((($avg | Measure-Object -Maximum).Maximum) - (($avg | Measure-Object -Minimum).Minimum)) / $med, 1) } else { $null }
      Low1Med   = [math]::Round((Get-Median $l1), 1)
      Low01Med  = [math]::Round((Get-Median $l01), 1)
      StutMed   = Get-Median $st
    }
  }

  $base = $stats | Where-Object Label -eq 'baseline' | Select-Object -First 1
  $out = foreach ($s in $stats) {
    $vs = ''; $verdict = ''
    if ($base -and $s.Label -ne 'baseline') {
      $d = 100 * ($s.AvgMedian - $base.AvgMedian) / $base.AvgMedian
      $d1 = 100 * ($s.Low1Med - $base.Low1Med) / $base.Low1Med
      $vs = '{0:+0.0;-0.0}% avg, {1:+0.0;-0.0}% 1%low' -f $d, $d1
      $noise = [math]::Max([double]$base.SpreadPct, [double]$s.SpreadPct)
      $verdict = if ([math]::Abs($d) -le $noise) { "within noise (+/-$noise%)" } else { 'beyond noise' }
      if ($base.Runs -lt 3 -or $s.Runs -lt 3) { $verdict += ', <3 runs: low confidence' }
    }
    $s | Add-Member -NotePropertyName VsBaseline -NotePropertyValue $vs -PassThru |
         Add-Member -NotePropertyName Verdict -NotePropertyValue $verdict -PassThru
  }
  "Batch $id"
  $out | Format-Table Label, Runs, AvgMedian, AvgMin, AvgMax, SpreadPct, Low1Med, Low01Med, StutMed, VsBaseline, Verdict -AutoSize
}

if ($ReportOnly) {
  if (-not $BatchId) { throw "-ReportOnly needs -BatchId" }
  Show-BatchSummary $BatchId
  return
}

# ---------------- run ----------------
if (Get-Process -Name Cyberpunk2077 -ErrorAction SilentlyContinue) { throw "Cyberpunk 2077 is already running - not starting a batch (someone may be playing)." }
foreach ($v in $Variants) { if (-not $v.Label) { throw "every variant needs a Label" }; if ($v.Label -eq 'baseline') { throw "'baseline' is reserved" } }

$id = if ($BatchId) { $BatchId } else { "$Name-" + (Get-Date -Format 'yyyyMMdd-HHmm') }
$list = @()
if (-not $NoBaseline) { $list += @{ Label = 'baseline' } }
$list += $Variants
$total = $list.Count * $Repeats
"Batch $id : $($list.Count) variant(s) x $Repeats = $total runs (~$([math]::Ceiling($total * 3.2)) min)"

$ab = Join-Path $PSScriptRoot 'autobench.ps1'
$i = 0
:outer for ($rep = 1; $rep -le $Repeats; $rep++) {
  foreach ($v in $list) {
    $i++
    "---- [$i/$total] rep $rep : $($v.Label) ----"
    $abArgs = @{ Label = $v.Label; Batch = $id; TimeoutMinutes = 8 }
    if ($Watchdog) { $abArgs.Watchdog = $true }
    if ($v.Settings)      { $abArgs.Settings = $v.Settings }
    if ($v.EngineOptions) { $abArgs.EngineOptions = $v.EngineOptions }
    if ($v.Inject)        { $abArgs.Inject = $v.Inject }
    if ($Shots)           { $abArgs.Shots = $true }
    try {
      & $ab @abArgs | Where-Object { $_ -is [string] -and $_ -match '^\[\d\d:\d\d:\d\d\] (results|recorded|autobench: .*ERROR|continue key|game closed)' }
    } catch {
      "STOPPED at run ${i}: $($_.Exception.Message)"
      break outer
    }
    Start-Sleep -Seconds 5
  }
}

""
Show-BatchSummary $id
