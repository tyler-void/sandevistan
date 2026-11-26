<#
  Streaming load test report: compares measured hops (sweep.ps1 -HopMeasure -> hops.txt + hitches.txt) between runs,
  e.g. Texture High vs Medium. Hops are matched by destination name, so both runs must use the same
  locations file and hop speed.

  Per hop: frames over 50 / 100 ms per km, time spent in frames over 50 ms ("stall s"), p50/p99, game VRAM vs DXGI budget
  at the hitches, and GPU core clock/power during the hop (stall signature: clock up + power down at 100 % util).
  Paired verdict: for each hop pair, does run B have fewer hitch frames per km than run A? A clear result needs
  the same direction on most hops (sign test), not one large hop.
#>
param([Parameter(Mandatory)][string[]]$Runs, [string[]]$Labels, [string]$OutFile)
$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture
if (-not $Labels) { $Labels = $Runs | ForEach-Object { Split-Path $_ -Leaf } }

function Read-Run([string]$dir) {
  $hf = Join-Path $dir 'hops.txt'
  if (-not (Test-Path $hf)) { throw "no hops.txt in $dir" }
  $hops = @(Get-Content $hf | Select-Object -Skip 1 | Where-Object { $_.Trim() } | ForEach-Object {
    $c = $_.Split('|')
    $v0 = $c[13].Split(';'); $v1 = $c[14].Split(';')
    [pscustomobject]@{ Li = [int]$c[0]; To = $c[1]; Dist = [double]::Parse($c[2], $inv); Speed = [double]::Parse($c[3], $inv); Sec = [double]::Parse($c[4], $inv)
      Frames = [int]$c[5]; P50 = [double]::Parse($c[7], $inv); P99 = [double]::Parse($c[9], $inv); Max = [double]::Parse($c[10], $inv); H50 = [int]$c[11]; H100 = [int]$c[12]
      Vram0 = $(if ($v0.Count -ge 3) { [double]::Parse($v0[1], $inv) } else { $null }); Vram1 = $(if ($v1.Count -ge 3) { [double]::Parse($v1[1], $inv) } else { $null })
      Budget = $(if ($v1.Count -ge 3) { [double]::Parse($v1[2], $inv) } else { $null }); Ok = $c[15]; StallS = 0.0; NearBudget = $null; Core = $null; Power = $null; Util = $null }
  })
  # hitch frames per hop (tag L<li>_hop_<name>)
  $hits = @(Get-Content (Join-Path $dir 'hitches.txt') -ErrorAction SilentlyContinue | Select-Object -Skip 1 | ForEach-Object {
    $p = $_.Split('|'); if ($p.Count -ge 4 -and $p[1] -match '^L(\d+)_hop_') {
      $v = $p[3].Split(';'); [pscustomobject]@{ Li = [int]$Matches[1]; Ms = [double]::Parse($p[2], $inv); Local = $(if ($v.Count -ge 3) { [double]::Parse($v[1], $inv) } else { $null }); Budget = $(if ($v.Count -ge 3) { [double]::Parse($v[2], $inv) } else { $null }) } } })
  # GPU samples inside each hop window (timeline: "measuring L<li>_hop_<name>" .. the next "location" line, i.e. arrival)
  $gpu = @(); $gf = Join-Path $dir 'gpu.csv'
  if (Test-Path $gf) { $gpu = @(Import-Csv $gf | ForEach-Object { try { [pscustomobject]@{ T = [datetime]::ParseExact($_.timestamp.Trim(), 'yyyy/MM/dd HH:mm:ss.fff', $inv); Util = [double]$_.util_pct; Core = [double]$_.core_mhz; Power = [double]$_.power_w } } catch { } }) }
  $win = @{}; $open = $null
  foreach ($l in (Get-Content (Join-Path $dir 'timeline.txt') -ErrorAction SilentlyContinue)) {
    $q = $l.Split('|', 2); if ($q.Count -lt 2) { continue }
    $t = [datetime]::Parse($q[0], $inv)
    if ($open -and $q[1] -cmatch ' location \d+ ') { $win[$open] = @($win[$open][0], $t); $open = $null }
    if ($q[1] -cmatch '^\S+ measuring L(\d+)_hop_') { $open = [int]$Matches[1]; $win[$open] = @($t, $t) }
  }
  foreach ($h in $hops) {
    $hh = @($hits | Where-Object Li -eq $h.Li)
    $h.StallS = (($hh | Measure-Object Ms -Sum).Sum) / 1000
    $nb = @($hh | Where-Object { $_.Budget -gt 0 -and $_.Local / $_.Budget -ge 0.95 })
    if ($hh.Count) { $h.NearBudget = $nb.Count / $hh.Count }
    if ($win.ContainsKey($h.Li) -and $gpu.Count) {
      $s = @($gpu | Where-Object { $_.T -ge $win[$h.Li][0] -and $_.T -le $win[$h.Li][1] })
      if ($s.Count) { $h.Core = ($s | Measure-Object Core -Average).Average; $h.Power = ($s | Measure-Object Power -Average).Average; $h.Util = ($s | Measure-Object Util -Average).Average }
    }
  }
  $hops
}

$f = { param($x, $fmt = '0.0') if ($x -eq $null -or ($x -is [double] -and [double]::IsNaN($x))) { '-' } else { ([double]$x).ToString($fmt, $inv) } }
$md = New-Object System.Collections.Generic.List[string]
$md.Add('# Measured hops: streaming load test'); $md.Add('')
$data = @{}
for ($i = 0; $i -lt $Runs.Count; $i++) {
  $hops = @(Read-Run $Runs[$i]); $data[$i] = $hops
  $km = ($hops | Measure-Object Dist -Sum).Sum / 1000
  $md.Add("## $($Labels[$i]) ($(Split-Path $Runs[$i] -Leaf))"); $md.Add('')
  $md.Add(("- {0} hops, {1} km at {2} m/s; frames > 50 ms: **{3}** ({4} per km), > 100 ms: {5}; time in frames > 50 ms: **{6} s**" -f $hops.Count, (& $f $km), (& $f ($hops[0].Speed) '0'),
      ($hops | Measure-Object H50 -Sum).Sum, (& $f ((($hops | Measure-Object H50 -Sum).Sum) / $km) '0.00'), ($hops | Measure-Object H100 -Sum).Sum, (& $f (($hops | Measure-Object StallS -Sum).Sum) '0.0')))
  $md.Add(''); $md.Add('| # | to | km | s | p50 ms | p99 ms | max ms | >50 | >100 | stall s | VRAM start/end MB (budget) | hitches near budget | GPU core MHz / W / util | ok |')
  $md.Add('|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---:|---|---|')
  foreach ($h in $hops) {
    $md.Add(('| {0} | {1} | {2} | {3} | {4} | {5} | {6} | {7} | {8} | {9} | {10}/{11} ({12}) | {13} | {14} / {15} / {16} | {17} |' -f $h.Li, $h.To, (& $f ($h.Dist / 1000) '0.00'), (& $f $h.Sec '0'), (& $f $h.P50 '0.0'), (& $f $h.P99 '0.0'), (& $f $h.Max '0'),
        $h.H50, $h.H100, (& $f $h.StallS '0.0'), (& $f $h.Vram0 '0'), (& $f $h.Vram1 '0'), (& $f $h.Budget '0'), $(if ($h.NearBudget -ne $null) { (& $f (100 * $h.NearBudget) '0') + ' %' } else { '-' }),
        (& $f $h.Core '0'), (& $f $h.Power '0'), (& $f $h.Util '0'), $h.Ok))
  }
  $md.Add('')
}
if ($Runs.Count -ge 2) {
  $a = $data[0]; $b = $data[1]; $better = 0; $worse = 0; $same = 0; $rows = @()
  foreach ($ha in $a) {
    $hb = $b | Where-Object To -eq $ha.To | Select-Object -First 1
    if (-not $hb -or $ha.Ok -ne 'ok' -or $hb.Ok -ne 'ok') { continue }
    $ra = $ha.H50 / ($ha.Dist / 1000); $rb = $hb.H50 / ($hb.Dist / 1000)
    if ($rb -lt $ra) { $better++ } elseif ($rb -gt $ra) { $worse++ } else { $same++ }
    $rows += [pscustomobject]@{ To = $ha.To; A = $ra; B = $rb; SA = $ha.StallS; SB = $hb.StallS; P99A = $ha.P99; P99B = $hb.P99; VA = $ha.Vram1; VB = $hb.Vram1 }
  }
  $n = $better + $worse
  # two-sided sign test p-value (ties dropped)
  $k = [math]::Min($better, $worse); $pv = 0.0
  for ($j = 0; $j -le $k; $j++) { $c = 1.0; for ($q = 1; $q -le $j; $q++) { $c = $c * ($n - $q + 1) / $q }; $pv += $c * [math]::Pow(0.5, $n) }
  $pv = [math]::Min(1.0, 2 * $pv)
  $md.Add("## $($Labels[1]) vs $($Labels[0]), hop by hop"); $md.Add('')
  $md.Add('| to | >50 ms per km A/B | stall s A/B | p99 ms A/B | VRAM end MB A/B |'); $md.Add('|---|---|---|---|---|')
  foreach ($r in $rows) { $md.Add(('| {0} | {1} / {2} | {3} / {4} | {5} / {6} | {7} / {8} |' -f $r.To, (& $f $r.A '0.00'), (& $f $r.B '0.00'), (& $f $r.SA '0.0'), (& $f $r.SB '0.0'), (& $f $r.P99A '0.0'), (& $f $r.P99B '0.0'), (& $f $r.VA '0'), (& $f $r.VB '0'))) }
  $md.Add('')
  $md.Add("- $($Labels[1]) had fewer hitch frames per km on **$better** of $($better + $worse + $same) hops, more on $worse, equal on $same. Sign test (two-sided, ties dropped): p = $(& $f $pv '0.000').")
  $md.Add('- Reading: a VRAM-pressure cause predicts B (more headroom) better on nearly every hop. A split result means the hitches come from something that texture memory does not change (CPU-side streaming, PSO/shader work, BLAS builds).')
}
if ($OutFile) { $md | Set-Content $OutFile -Encoding utf8; "written: $OutFile" }
$md -join "`n"
