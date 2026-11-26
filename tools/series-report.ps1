<#
  Compares sweep runs made by series.ps1 (one configuration per launch, same plan and locations), e.g. DLSS models.
  Per run and location:
    - baseline frame time from sweep.txt (CET onUpdate): median of the baseline blocks' p50 / p95
    - PresentMon inside the same blocks: median ms between presents, GPU busy, CPU busy (needs presentmon.csv with
      --qpc_time_ms; QPC is mapped to wall time with this machine's current QPC offset, valid until a reboot)
    - each plan variant's paired delta (variant block minus the baseline block before it), median over passes
  Usage: .\series-report.ps1 -Runs <dir1>,<dir2>,... -Labels T1,L,... [-OutFile report.md]
#>
param([Parameter(Mandatory)][string[]]$Runs, [string[]]$Labels, [string]$OutFile, [int]$MeasureS = 10)
$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture
if (-not $Labels) { $Labels = $Runs | ForEach-Object { Split-Path $_ -Leaf } }
# QPC (ms) -> local wall time: offset = now - QPC now
$qpcNowMs = [Diagnostics.Stopwatch]::GetTimestamp() * 1000.0 / [Diagnostics.Stopwatch]::Frequency
$wallMinusQpc = [DateTime]::Now.AddMilliseconds(-$qpcNowMs)
function Get-Median([double[]]$x) { if (-not $x -or $x.Count -eq 0) { return [double]::NaN }; $s = $x | Sort-Object; if ($s.Count % 2) { $s[[int][math]::Floor($s.Count / 2)] } else { ($s[$s.Count / 2 - 1] + $s[$s.Count / 2]) / 2 } }
function Get-Pct([double[]]$x, [double]$p) { if (-not $x -or $x.Count -eq 0) { return [double]::NaN }; $s = $x | Sort-Object; $s[[math]::Min($s.Count - 1, [int][math]::Ceiling($p * $s.Count) - 1)] }
$f = { param($x, $fmt = '0.00') if ($x -eq $null -or [double]::IsNaN([double]$x)) { '-' } else { ([double]$x).ToString($fmt, $inv) } }

$rows = @()
for ($i = 0; $i -lt $Runs.Count; $i++) {
  $d = $Runs[$i]
  $sw = @(Get-Content (Join-Path $d 'sweep.txt') | Where-Object { $_ -match '^\d+\|' } | ForEach-Object {
      $c = $_.Split('|'); [pscustomobject]@{ Block = [int]$c[0]; Pass = [int]$c[1]; Idx = [int]$c[2]; Name = $c[4]; State = $c[5]; Actual = $c[6]; P50 = [double]::Parse($c[9], $inv); P95 = [double]::Parse($c[10], $inv); P99 = [double]::Parse($c[11], $inv); H50 = [int]$c[15]; Loc = $c[17] } })
  # block start times from the timeline ("measuring <tag>"), in order; sweep.txt blocks are in the same order
  $starts = @(Get-Content (Join-Path $d 'timeline.txt') | ForEach-Object { $q = $_.Split('|', 2); if ($q.Count -eq 2 -and $q[1] -cmatch '^\S+ measuring (L\d+_)?p\d+_') { [datetime]::Parse($q[0], $inv) } })
  $pm = @()
  $pmf = Join-Path $d 'presentmon.csv'
  if (Test-Path $pmf) {
    $pm = @(Import-Csv $pmf | Where-Object Application -eq 'Cyberpunk2077.exe' | ForEach-Object {
        [pscustomobject]@{ T = $wallMinusQpc.AddMilliseconds([double]::Parse($_.CPUStartQPCTimeInMs, $inv)); Ft = [double]::Parse($_.MsBetweenPresents, $inv); Gpu = [double]::Parse($_.MsGPUBusy, $inv); Cpu = [double]::Parse($_.MsCPUBusy, $inv) } })
  }
  for ($b = 0; $b -lt $sw.Count; $b++) {
    $blk = $sw[$b]
    if ($b -lt $starts.Count -and $pm.Count) {
      $t0 = $starts[$b]; $t1 = $t0.AddSeconds($MeasureS)
      $w = @($pm | Where-Object { $_.T -ge $t0 -and $_.T -lt $t1 })
      $blk | Add-Member PmN $w.Count; $blk | Add-Member PmFt (Get-Median ($w | ForEach-Object Ft)); $blk | Add-Member PmFt95 (Get-Pct ($w | ForEach-Object Ft) 0.95)
      $blk | Add-Member PmGpu (Get-Median ($w | ForEach-Object Gpu)); $blk | Add-Member PmCpu (Get-Median ($w | ForEach-Object Cpu))
    } else { $blk | Add-Member PmN 0; $blk | Add-Member PmFt ([double]::NaN); $blk | Add-Member PmFt95 ([double]::NaN); $blk | Add-Member PmGpu ([double]::NaN); $blk | Add-Member PmCpu ([double]::NaN) }
    $blk | Add-Member Run $Labels[$i]
  }
  $rows += $sw
}
$md = New-Object System.Collections.Generic.List[string]
$md.Add('# Series report'); $md.Add('')
$md.Add('Runs: ' + (($Runs | ForEach-Object { Split-Path $_ -Leaf }) -join ', ') + "; labels: $($Labels -join ', ')."); $md.Add('')
# launch conditions: relaunch A/B has no in-session drift cancellation, so compare the launches' conditions first
$md.Add('## Launch conditions (relaunch A/B: check these match before comparing configurations)'); $md.Add('')
$md.Add('| config | run | GPU core MHz (median, busy) | GPU temp C (median / max) | board W (median) | rain intensity (min-max over blocks) | game time (first block) |'); $md.Add('|---|---|---:|---|---:|---|---|')
for ($i = 0; $i -lt $Runs.Count; $i++) {
  $gpu = @(Import-Csv (Join-Path $Runs[$i] 'gpu.csv') -ErrorAction SilentlyContinue | Where-Object { $_.util_pct -and [double]$_.util_pct -gt 90 })
  $core = Get-Median ([double[]]@($gpu | ForEach-Object { [double]$_.core_mhz })); $temp = [double[]]@($gpu | ForEach-Object { [double]$_.temp_c }); $pw = Get-Median ([double[]]@($gpu | ForEach-Object { [double]$_.power_w }))
  $sw = @(Get-Content (Join-Path $Runs[$i] 'sweep.txt') | Where-Object { $_ -match '^\d+\|' } | ForEach-Object { , ($_.Split('|')) })
  $rain = [double[]]@($sw | ForEach-Object { $x = 0.0; if ([double]::TryParse($_[13], [Globalization.NumberStyles]::Float, $inv, [ref]$x)) { $x } })
  $md.Add(('| {0} | {1} | {2} | {3} / {4} | {5} | {6} | {7} |' -f $Labels[$i], (Split-Path $Runs[$i] -Leaf), (& $f $core '0'), (& $f (Get-Median $temp) '0'), (& $f (($temp | Measure-Object -Maximum).Maximum) '0'), (& $f $pw '0.0'), $(if ($rain.Count) { "$((& $f (($rain | Measure-Object -Minimum).Minimum) '0.000'))-$((& $f (($rain | Measure-Object -Maximum).Maximum) '0.000'))" } else { '-' }), $(if ($sw.Count) { $sw[0][14] } else { '-' })))
}
$md.Add('')
$md.Add('## Baseline per configuration and location (baseline blocks only)'); $md.Add('')
$md.Add('| config | location | blocks | CET p50 ms | fps | CET p95 ms | PresentMon frame ms | PM p95 ms | GPU busy ms | CPU busy ms | frames > 50 ms |'); $md.Add('|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|')
foreach ($g in ($rows | Where-Object State -eq 'baseline' | Group-Object Run, Loc)) {
  $x = $g.Group; $p50 = Get-Median ($x | ForEach-Object P50)
  $md.Add(('| {0} | {1} | {2} | {3} | {4} | {5} | {6} | {7} | {8} | {9} | {10} |' -f $x[0].Run, $x[0].Loc, $x.Count, (& $f $p50), (& $f (1000 / $p50) '0.0'), (& $f (Get-Median ($x | ForEach-Object P95))), (& $f (Get-Median ($x | ForEach-Object PmFt))), (& $f (Get-Median ($x | ForEach-Object PmFt95))), (& $f (Get-Median ($x | ForEach-Object PmGpu))), (& $f (Get-Median ($x | ForEach-Object PmCpu))), (($x | Measure-Object H50 -Sum).Sum)))
}
$md.Add(''); $md.Add('## Plan variants: paired delta (variant minus the baseline block before it), median over passes'); $md.Add('')
$md.Add('| config | location | variant | readback | CET p50 delta ms | PM GPU-busy delta ms | PM CPU-busy delta ms | pairs |'); $md.Add('|---|---|---|---|---:|---:|---:|---:|')
foreach ($g in ($rows | Where-Object State -eq 'variant' | Group-Object Run, Loc, Name)) {
  $dd = @(); $dg = @(); $dc = @(); $rb = ''
  foreach ($v in $g.Group) {
    $base = $rows | Where-Object { $_.Run -eq $v.Run -and $_.Block -eq ($v.Block - 1) -and $_.State -eq 'baseline' } | Select-Object -First 1
    if (-not $base) { continue }
    $dd += $v.P50 - $base.P50; $dg += $v.PmGpu - $base.PmGpu; $dc += $v.PmCpu - $base.PmCpu; $rb = "$($base.Actual) -> $($v.Actual)"
  }
  $md.Add(('| {0} | {1} | {2} | {3} | {4} | {5} | {6} | {7} |' -f $g.Group[0].Run, $g.Group[0].Loc, $g.Group[0].Name, $rb, (& $f (Get-Median $dd)), (& $f (Get-Median $dg)), (& $f (Get-Median $dc)), $dd.Count))
}
$md.Add(''); $md.Add('- Frame time target (owner): 16.7 ms (60 fps) in crowded areas. GPU busy close to the frame time means GPU-bound; CPU busy close to it means CPU-bound.')
if ($OutFile) { $md | Set-Content $OutFile -Encoding utf8; "written: $OutFile" }
$md -join "`n"
