<#
  Summarizes every Cyberpunk 2077 built-in benchmark run.
  Reads Documents\CD Projekt Red\Cyberpunk 2077\benchmarkResults\<run>\summary.json + frames.csv.

  Usage:
    .\bench-report.ps1                       # all runs
    .\bench-report.ps1 -Last 3               # newest 3 runs
    .\bench-report.ps1 -GpuLog <path.csv>    # also show GPU power/clock/temp during each run
                                             # (CSV from the nvidia-smi logger: timestamp,util_pct,core_mhz,mem_mhz,power_w,temp_c,vram_mib,...)
#>
param(
  [string]$Root = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'CD Projekt Red\Cyberpunk 2077\benchmarkResults'),
  [int]$Last = 0,
  [string]$GpuLog = (Join-Path $PSScriptRoot '..\logs\gpu_log.csv'),
  [string]$Run,          # only this run folder name (e.g. benchmark_2026-11-25_21-24-47)
  [switch]$PassThru      # return objects instead of printing tables
)

function Get-Pct([double[]]$sorted, [double]$p) {
  $i = [math]::Ceiling($p * $sorted.Count) - 1
  return $sorted[[math]::Max(0, [math]::Min($i, $sorted.Count - 1))]
}

$gpu = $null
if ($GpuLog -and (Test-Path $GpuLog)) {
  $gpu = Import-Csv $GpuLog | ForEach-Object {
    [pscustomobject]@{
      t     = [datetime]::ParseExact($_.timestamp.Trim(), 'yyyy/MM/dd HH:mm:ss.fff', $null)
      power = [double]$_.power_w
      core  = [double]$_.core_mhz
      mem   = [double]$_.mem_mhz
      temp  = [double]$_.temp_c
      vram  = [double]$_.vram_mib
    }
  }
}

$runs = Get-ChildItem $Root -Directory | Where-Object { Test-Path (Join-Path $_.FullName 'summary.json') } | Sort-Object Name
if ($Run) { $runs = $runs | Where-Object Name -eq $Run }
if ($Last -gt 0) { $runs = $runs | Select-Object -Last $Last }

$rows = foreach ($r in $runs) {
  $sumFile = Join-Path $r.FullName 'summary.json'
  $s = (Get-Content $sumFile -Raw | ConvertFrom-Json).Data

  # frames.csv: "Frame index, Frame time (ms), ..." -> take column 2
  $ft = [IO.File]::ReadAllLines((Join-Path $r.FullName 'frames.csv')) | Select-Object -Skip 1 |
        ForEach-Object { [double]($_.Split(',')[1]) } | Where-Object { $_ -gt 0 }
  $sorted = [double[]]($ft | Sort-Object)
  $total  = ($ft | Measure-Object -Sum).Sum
  $median = Get-Pct $sorted 0.5
  $stutters = @($ft | Where-Object { $_ -gt 2 * $median }).Count

  $upscaler = if ($s.DLSSEnabled) { "DLSS q$($s.DLSSQuality)" } elseif ($s.FSR4Enabled) { "FSR4 q$($s.FSR4Quality)" } elseif ($s.FSR3Enabled) { "FSR3 q$($s.FSR3Quality)" } elseif ($s.XeSSEnabled) { "XeSS q$($s.XeSSQuality)" } elseif ($s.DLAAEnabled) { 'DLAA' } else { 'native' }
  $fg = @(); if ($s.DLSSFrameGenEnabled) { $fg += 'DLSS' }; if ($s.FSR3FrameGenEnabled) { $fg += 'FSR' }; if ($s.XeSSFrameGenEnabled) { $fg += 'XeSS' }

  $row = [ordered]@{
    Run       = $r.Name -replace '^benchmark_', ''
    AvgFps    = [math]::Round($ft.Count / ($total / 1000), 1)
    Low1      = [math]::Round(1000 / (Get-Pct $sorted 0.99), 1)
    Low01     = [math]::Round(1000 / (Get-Pct $sorted 0.999), 1)
    Stutters  = $stutters
    Upscaler  = $upscaler
    FG        = if ($fg) { $fg -join '+' } else { '-' }
    RT        = if ($s.rayTracingEnabled) { 'on' } else { '-' }
    Res       = "$($s.renderWidth)x$($s.renderHeight)"
  }

  if ($gpu) {
    # summary.json is written when the measured pass ends; window = [end - duration, end]
    $end = (Get-Item $sumFile).LastWriteTime
    $start = $end.AddSeconds(-[double]$s.time)
    $win = @($gpu | Where-Object { $_.t -ge $start -and $_.t -le $end })
    if ($win.Count) {
      $row.GpuW    = [math]::Round(($win | Measure-Object power -Average).Average, 1)
      $row.GpuWMax = [math]::Round(($win | Measure-Object power -Maximum).Maximum, 1)
      $row.CoreMHz = [math]::Round(($win | Measure-Object core -Average).Average)
      $row.MemMHz  = [math]::Round(($win | Measure-Object mem -Average).Average)
      $row.TempC   = [math]::Round(($win | Measure-Object temp -Maximum).Maximum)
      $row.VramMiB = [math]::Round(($win | Measure-Object vram -Maximum).Maximum)
    } else { $row.GpuW = 'no log' }
  }
  [pscustomobject]$row
}

if ($PassThru) { return $rows }
$rows | Select-Object Run, AvgFps, Low1, Low01, Stutters, Upscaler, FG, RT, Res | Format-Table -AutoSize
if ($gpu) { $rows | Select-Object Run, GpuW, GpuWMax, CoreMHz, MemMHz, TempC, VramMiB | Format-Table -AutoSize }
"Low1 / Low01 = fps at the 99th / 99.9th percentile frame time. Stutters = frames > 2x median frame time."
