<#
  Turns a sweep run folder (data\sweeps\<runId>: sweep.txt, timeline.txt, gpu.csv) into report.md + results.csv.

  Method
  - Paired design: every variant block is compared with the baseline block measured right before it
    (same pass), so slow drift (NPCs, traffic, weather) cancels. delta = variant - baseline (ms).
    saved_ms = -delta: how much frame time the variant removes (negative = it costs more).
  - Engine readback: the 'actual' column is read back from the engine in each block. If a variant's actual
    equals its baseline's, the change did not take -> flagged NOT APPLIED (or a placebo, by design).
  - Noise floor: placebo variants (value == current value) measure the false-positive spread.
    A result is REAL only if |median delta| > max(3 x placebo SD, 0.3 ms) and every pass has the same sign.
  - GPU: nvidia-smi samples (1 s) inside each block's measuring window -> GPU utilisation, power, clock.
  - Storm guard: a pair whose baseline or variant block has more than -StormH50 frames over 50 ms is excluded from
    the deltas (a stall episode is not the variant's cost); storm blocks are listed with the change that preceded them.
#>
param([Parameter(Mandatory)][string]$RunDir, [string]$ShotRel, [int]$StormH50 = 5)
$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture
$sweepFile = Join-Path $RunDir 'sweep.txt'
if (-not (Test-Path $sweepFile)) { throw "no sweep.txt in $RunDir" }
$raw = @(Get-Content $sweepFile)
$hdr = $raw | Where-Object { $_ -like '# t0=*' } | Select-Object -First 1
$measure = 8; if ($hdr -match 'measure=(\d+)') { $measure = [int]$Matches[1] }
$rows = foreach ($l in $raw) {
  if ($l -like '#*' -or $l -like 'block|*' -or -not $l.Trim()) { continue }
  $c = $l.Split('|')
  $name = $c[4]; $key = 'final'
  if ($name -match '^[a-z]+:([^=]+)=') { $key = $Matches[1] }
  [pscustomobject]@{ Block = [int]$c[0]; Pass = [int]$c[1]; Idx = [int]$c[2]; Kind = $c[3]; Name = $name; Key = $key; State = $c[5]; Actual = $c[6]
    Frames = [int]$c[7]; Mean = [double]::Parse($c[8], $inv); P50 = [double]::Parse($c[9], $inv); P95 = [double]::Parse($c[10], $inv)
    P99 = [double]::Parse($c[11], $inv); Max = [double]::Parse($c[12], $inv); Rain = $c[13]; GameTime = $c[14]
    H50 = $(if ($c.Count -gt 15) { [int]$c[15] } else { $null }); H100 = $(if ($c.Count -gt 16) { [int]$c[16] } else { $null })
    Loc = $(if ($c.Count -gt 17) { $c[17] } else { 'save' })
    LocalMB = $(if ($c.Count -gt 18 -and $c[18] -match '^\d+;([\d.]+);([\d.]+);([\d.]+);') { [double]::Parse($Matches[1], $inv) } else { $null })
    BudgetMB = $(if ($c.Count -gt 18 -and $c[18] -match '^\d+;([\d.]+);([\d.]+);([\d.]+);') { [double]::Parse($Matches[2], $inv) } else { $null })
    NonLocalMB = $(if ($c.Count -gt 18 -and $c[18] -match '^\d+;([\d.]+);([\d.]+);([\d.]+);') { [double]::Parse($Matches[3], $inv) } else { $null })
    Tag = ('p{0}_{1:000}_{2}_{3}' -f [int]$c[1], [int]$c[2], $c[5], $key) }
}
$rows = @($rows)
$traverse = [bool]($hdr -match 'traverse=true')
# several locations: screenshot/timeline tags are prefixed L<index> (index = order of first appearance)
$locNames = @($rows | ForEach-Object { $_.Loc } | Select-Object -Unique)
$hdrLocs = 1; if ($hdr -match 'locations=(\d+)') { $hdrLocs = [int]$Matches[1] }
$allLocs = @(Get-Content (Join-Path $RunDir 'sweep.raw.txt') -ErrorAction SilentlyContinue | Where-Object { $_ -match '^\d' } | ForEach-Object { $_.Split('|')[17] } | Select-Object -Unique)
if ($allLocs.Count -gt 0) { $locNames = $allLocs }
if ($hdrLocs -gt 1) { foreach ($r in $rows) { $r.Tag = 'L{0}_{1}' -f ([array]::IndexOf($locNames, $r.Loc) + 1), $r.Tag } }

# --- GPU join ---
$gpu = @()
$gpuFile = Join-Path $RunDir 'gpu.csv'
if (Test-Path $gpuFile) {
  $gpu = @(Import-Csv $gpuFile | ForEach-Object {
    try { [pscustomobject]@{ T = [datetime]::ParseExact($_.timestamp.Trim(), 'yyyy/MM/dd HH:mm:ss.fff', $inv); Util = [double]$_.util_pct; Power = [double]$_.power_w; Core = [double]$_.core_mhz; Mem = [double]$_.mem_mhz; Vram = [double]$_.vram_mib } } catch { }
  })
}
$starts = @{}; $ends = @{}; $lastTag = $null
$tl = Join-Path $RunDir 'timeline.txt'
if (Test-Path $tl) {
  foreach ($l in Get-Content $tl) {
    $p = $l.Split('|', 2)
    $t = [datetime]::ParseExact($p[0], 'yyyy-MM-ddTHH:mm:ss.fff', $inv)
    if ($lastTag -and -not $ends.ContainsKey($lastTag)) { $ends[$lastTag] = $t }   # traversal blocks end at the next status line
    $lastTag = $null
    if ($p[1] -cmatch '^\S+ measuring (\S+)') { $starts[$Matches[1]] = $t; $lastTag = $Matches[1] }
  }
}
foreach ($r in $rows) {
  $r | Add-Member Util $null; $r | Add-Member Power $null; $r | Add-Member Core $null; $r | Add-Member VramMax $null
  if ($starts.ContainsKey($r.Tag) -and $gpu.Count) {
    $t0 = $starts[$r.Tag].AddSeconds(1.0); $t1 = $starts[$r.Tag].AddSeconds($measure - 1.0)   # nvidia-smi is 1 Hz: drop the edge second on each side
    if ($traverse -and $ends.ContainsKey($r.Tag)) { $t1 = $ends[$r.Tag] }
    $s = @($gpu | Where-Object { $_.T -ge $t0 -and $_.T -le $t1 })
    if ($s.Count) {
      $r.Util = ($s | Measure-Object Util -Average).Average; $r.Power = ($s | Measure-Object Power -Average).Average; $r.Core = ($s | Measure-Object Core -Average).Average
      $r.VramMax = ($s | Measure-Object Vram -Maximum).Maximum
    }
  }
}

function Median([double[]]$x) { if (-not $x.Count) { return [double]::NaN }; $s = $x | Sort-Object; $n = $s.Count; if ($n % 2) { $s[($n - 1) / 2] } else { ($s[$n / 2 - 1] + $s[$n / 2]) / 2 } }
function SD([double[]]$x) { if ($x.Count -lt 2) { return [double]::NaN }; $m = ($x | Measure-Object -Average).Average; [math]::Sqrt((($x | ForEach-Object { ($_ - $m) * ($_ - $m) }) | Measure-Object -Sum).Sum / ($x.Count - 1)) }

# --- cycle-normalised delta and paired 95 % interval (outside review, 2026-11-26) ---
# Under the 80 W cap the clock moves in 15 MHz boost bins (~1.1 % = ~0.22 ms of a 20 ms frame). frame_ms x core_MHz / C_ref
# removes that clock noise from a block, so a change in GPU work shows up even when a bin jump hides it in raw ms.
# Raw ms stays the player-facing number.
$cRef = Median ([double[]]@($rows | Where-Object { $_.Core } | ForEach-Object { [double]$_.Core }))
function Get-Cyc($blk) { if ($blk.Core -and -not [double]::IsNaN($cRef)) { $blk.P50 * $blk.Core / $cRef } else { [double]::NaN } }
$tTab = @{ 2 = 12.71; 3 = 4.30; 4 = 3.18; 5 = 2.78; 6 = 2.57; 7 = 2.45; 8 = 2.36; 9 = 2.31; 10 = 2.26 }
# Get-Ci: at n < 4 a t-interval is too wide to mean anything (t = 12.7 at n = 2), so it is left blank
function Get-Ci([double[]]$x) { if ($x.Count -lt 4) { return $null }; [double]$mean = ($x | Measure-Object -Average).Average; [double]$tq = 2.0; if ($tTab.ContainsKey([int]$x.Count)) { $tq = [double]$tTab[[int]$x.Count] }; [double]$sdv = @(SD $x)[0]; [double]$half = $tq * $sdv / [math]::Sqrt($x.Count); @(($mean - $half), ($mean + $half)) }

# --- pair up ---
$results = foreach ($g in ($rows | Where-Object { $_.Idx -gt 0 } | Group-Object Loc, Idx)) {
  $pairs = foreach ($pg in ($g.Group | Group-Object Pass)) {
    $b = $pg.Group | Where-Object State -eq 'baseline' | Select-Object -First 1
    $v = $pg.Group | Where-Object State -eq 'variant' | Select-Object -First 1
    if ($b -and $v) { [pscustomobject]@{ Pass = [int]$pg.Name; B = $b; V = $v; D = $v.P50 - $b.P50; DMean = $v.Mean - $b.Mean; D95 = $v.P95 - $b.P95 } }
  }
  $pairs = @($pairs | Sort-Object Pass)
  if (-not $pairs.Count) { continue }
  # storm guard: a pair whose baseline or variant block has > $StormH50 frames over 50 ms measures a stall episode
  # (e.g. the ~10 s stall after CascadeShadows is re-enabled), not the variant's cost. Exclude it from the deltas.
  $allPairs = $pairs
  $pairs = @($pairs | Where-Object { [int]$_.B.H50 -le $StormH50 -and [int]$_.V.H50 -le $StormH50 })
  $stormed = $allPairs.Count - $pairs.Count
  if (-not $pairs.Count) {
    [pscustomobject]@{ Loc = $g.Group[0].Loc; Idx = [int]$g.Group[0].Idx; Name = $allPairs[0].V.Name; Kind = $allPairs[0].V.Kind; From = $allPairs[0].B.Actual; To = $allPairs[0].V.Actual
      Applied = ($allPairs[0].V.Actual -ne $allPairs[0].B.Actual); Passes = 0; Stormed = $stormed; Deltas = [double[]]@(); MedD = [double]::NaN; MedD95 = [double]::NaN; SameSign = $false
      BaseMs = $null; VarMs = $null; BaseUtil = $null; VarUtil = $null; BasePow = $null; VarPow = $null; BaseLocal = $null; VarLocal = $null
      BaseH50 = (Median ([double[]]@($allPairs | ForEach-Object { [double]$_.B.H50 }))); VarH50 = (Median ([double[]]@($allPairs | ForEach-Object { [double]$_.V.H50 })))
      BaseVram = $null; VarVram = $null; Tag = $allPairs[0].V.Tag }
    continue
  }
  $first = $pairs[0]
  $applied = $first.V.Actual -ne $first.B.Actual
  $d = [double[]]@($pairs.D)
  $dc = [double[]]@($pairs | ForEach-Object { (Get-Cyc $_.V) - (Get-Cyc $_.B) } | Where-Object { -not [double]::IsNaN($_) })
  $ci = Get-Ci $d
  [pscustomobject]@{
    MedDC = (Median $dc); CiLo = $(if ($ci) { $ci[0] } else { $null }); CiHi = $(if ($ci) { $ci[1] } else { $null });
    Loc = $g.Group[0].Loc; Idx = [int]$g.Group[0].Idx; Name = $first.V.Name; Kind = $first.V.Kind; From = $first.B.Actual; To = $first.V.Actual; Applied = $applied
    Passes = $pairs.Count; Stormed = $stormed; Deltas = $d; MedD = (Median $d); MedD95 = (Median ([double[]]@($pairs.D95)))
    SameSign = (@($d | Where-Object { $_ -gt 0 }).Count -eq $d.Count) -or (@($d | Where-Object { $_ -lt 0 }).Count -eq $d.Count)
    BaseMs = (Median ([double[]]@($pairs | ForEach-Object { $_.B.P50 }))); VarMs = (Median ([double[]]@($pairs | ForEach-Object { $_.V.P50 })))
    BaseUtil = (($pairs | ForEach-Object { $_.B.Util } | Where-Object { $_ -ne $null } | Measure-Object -Average).Average)
    VarUtil = (($pairs | ForEach-Object { $_.V.Util } | Where-Object { $_ -ne $null } | Measure-Object -Average).Average)
    BasePow = (($pairs | ForEach-Object { $_.B.Power } | Where-Object { $_ -ne $null } | Measure-Object -Average).Average)
    VarPow = (($pairs | ForEach-Object { $_.V.Power } | Where-Object { $_ -ne $null } | Measure-Object -Average).Average)
    BaseLocal = (($pairs | ForEach-Object { $_.B.LocalMB } | Where-Object { $_ -ne $null } | Measure-Object -Average).Average)
    VarLocal = (($pairs | ForEach-Object { $_.V.LocalMB } | Where-Object { $_ -ne $null } | Measure-Object -Average).Average)
    BaseH50 = (Median ([double[]]@($pairs | ForEach-Object { [double]$_.B.H50 }))); VarH50 = (Median ([double[]]@($pairs | ForEach-Object { [double]$_.V.H50 })))
    BaseVram = (($pairs | ForEach-Object { $_.B.VramMax } | Where-Object { $_ -ne $null } | Measure-Object -Maximum).Maximum)
    VarVram = (($pairs | ForEach-Object { $_.V.VramMax } | Where-Object { $_ -ne $null } | Measure-Object -Maximum).Maximum)
    Tag = $allPairs[0].V.Tag
  }
}
$results = @($results)
# visual cost (tools/flip-score.ps1 -> flip.csv, keyed by the pass-1 variant screenshot tag)
$flipMap = @{}
$flipFile = Join-Path $RunDir 'flip.csv'
if (Test-Path $flipFile) { foreach ($x in Import-Csv $flipFile) { $flipMap[$x.Tag] = [double]::Parse($x.FlipMean, $inv) } }
foreach ($r in $results) { $r | Add-Member Flip $(if ($flipMap.ContainsKey($r.Tag)) { $flipMap[$r.Tag] } else { $null }) }

# --- noise floor from placebos / not-applied variants ---
# noise floor from deliberate placebos only (a toggle set to the value it already has); an accidental NOT APPLIED can carry
# side effects or a readback fault, so it is only used when a run has no placebo at all (and the report says so)
$placeboD = [double[]]@($results | Where-Object { -not $_.Applied -and $_.Kind -eq 'toggle' -and $_.Name -match '=true$' } | ForEach-Object { $_.Deltas })
$noiseSource = 'placebo variants'
if ($placeboD.Count -lt 2) { $placeboD = [double[]]@($results | Where-Object { -not $_.Applied } | ForEach-Object { $_.Deltas }); $noiseSource = 'NOT-APPLIED variants (no placebo in this run: weaker control)' }
$noiseSD = SD $placeboD
$thr = 0.3; if (-not [double]::IsNaN($noiseSD)) { $thr = [math]::Max(0.3, 3 * $noiseSD) }
foreach ($r in $results) {
  $verdict = if ($r.Passes -eq 0) { 'storm (all pairs excluded)' }
             elseif (-not $r.Applied) { if ($r.Name -match '=true$' -and $r.Kind -eq 'toggle') { 'placebo' } else { 'NOT APPLIED' } }
             elseif ($r.Passes -lt 2) { if ([math]::Abs($r.MedD) -gt $thr) { 'likely (1 pass)' } else { 'below noise (1 pass)' } }
             elseif ([math]::Abs($r.MedD) -gt $thr -and $r.SameSign) { 'REAL' }
             elseif ([math]::Abs($r.MedD) -gt $thr) { 'inconsistent' } else { 'below noise' }
  if ($r.Stormed -gt 0 -and $r.Passes -gt 0) { $verdict += " ($($r.Stormed) pair storm-excluded)" }
  $r | Add-Member Verdict $verdict
}

# --- write ---
$base = @($rows | Where-Object State -eq 'baseline')
$baseMs = Median ([double[]]@($base.Mean))
$baseUtil = ($base | Where-Object { $_.Util -ne $null } | Measure-Object Util -Average).Average
$basePow = ($base | Where-Object { $_.Power -ne $null } | Measure-Object Power -Average).Average
$results | Select-Object Loc, Idx, Name, From, To, Applied, Passes, @{n = 'Deltas'; e = { ($_.Deltas | ForEach-Object { $_.ToString('0.000', $inv) }) -join ';' } }, MedD, MedD95, BaseMs, VarMs, BaseUtil, VarUtil, BasePow, VarPow, BaseH50, VarH50, BaseVram, VarVram, BaseLocal, VarLocal, Flip, Verdict |
  Export-Csv (Join-Path $RunDir 'results.csv') -NoTypeInformation

$f = { param($x, $fmt = '0.00') if ($x -eq $null -or ($x -is [double] -and [double]::IsNaN($x))) { '-' } else { ([double]$x).ToString($fmt, $inv) } }
$md = New-Object System.Collections.Generic.List[string]
$md.Add("# Sweep $(Split-Path $RunDir -Leaf)")
$md.Add('')
$md.Add("- Blocks: $($rows.Count) ($measure s measured each), variants: $($results.Count), passes: $(($results | Measure-Object Passes -Maximum).Maximum)")
$md.Add("- Baseline: median **$(& $f $baseMs) ms** (= $(& $f (1000 / $baseMs) '0.0') fps), GPU utilisation $(& $f $baseUtil '0')%, board power $(& $f $basePow '0.0') W")
$bdrift = SD ([double[]]@($base.Mean))
$md.Add("- Baseline spread over the whole run (drift + noise): SD $(& $f $bdrift) ms; min $(& $f ($base.Mean | Measure-Object -Minimum).Minimum) / max $(& $f ($base.Mean | Measure-Object -Maximum).Maximum) ms")
$md.Add("- Noise floor (from $noiseSource): paired-delta SD = $(& $f $noiseSD '0.000') ms over $($placeboD.Count) samples -> REAL threshold |median delta| > $(& $f $thr '0.00') ms with a consistent sign in every pass")
$md.Add('')
$md.Add('saved ms = MEDIAN (p50) frame time the variant removes (robust to hitch frames; mean differences can be dominated by a few 100 ms hitches) vs the baseline right before it (negative = the variant costs more). p95 = 95th-percentile frame time (stutter side).')
$md.Add('')
$md.Add('FLIP = perceptual difference of the pass-1 screenshots (placebo pairs = noise level). hitches = frames > 50 ms per block (median over passes). VRAM = peak MiB in the block.')
foreach ($ln in ($results | ForEach-Object { $_.Loc } | Select-Object -Unique)) {
$md.Add('')
if ($locNames.Count -gt 1) { $md.Add("## Location: $ln"); $md.Add('') }
$md.Add('| Variant | engine readback | saved ms (median) | per pass | saved ms, clock-normalised | 95 % CI of mean delta | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |')
$md.Add('|---|---|---:|---|---:|---|---|---:|---|---|---|---|---:|---|')
foreach ($r in ($results | Where-Object Loc -eq $ln | Sort-Object { $_.MedD })) {
  $shot = $r.Name
  if ($ShotRel) { $ext = if (Test-Path (Join-Path $RunDir "$ShotRel/$($r.Tag).png")) { "png" } else { "jpg" }; $shot = "[$($r.Name)]($ShotRel/$($r.Tag).$ext)" }
  $per = ($r.Deltas | ForEach-Object { (-$_).ToString('0.00', $inv) }) -join ', '
  $ciTxt = if ($r.CiLo -ne $null) { "[{0}, {1}]" -f (& $f $r.CiLo), (& $f $r.CiHi) } else { '-' }
  $md.Add(('| {0} | {1} -> {2} | **{3}** | {4} | {18} | {19} | {5} -> {6} | {7} | {8}/{9} | {10}/{11} | {12}/{13} | {14}/{15} | {16} | {17} |' -f $shot, $r.From, $r.To, (& $f (-$r.MedD)), $per,
      $(if ($r.BaseMs) { & $f (1000 / $r.BaseMs) '0.0' } else { '-' }), $(if ($r.VarMs) { & $f (1000 / $r.VarMs) '0.0' } else { '-' }), (& $f (-$r.MedD95)), (& $f $r.BaseUtil '0'), (& $f $r.VarUtil '0'), (& $f $r.BasePow '0'), (& $f $r.VarPow '0'),
      (& $f $r.BaseH50 '0'), (& $f $r.VarH50 '0'), (& $f $r.BaseLocal '0'), (& $f $r.VarLocal '0'), (& $f $r.Flip '0.000'), $r.Verdict, (& $f (-$r.MedDC)), $ciTxt))
}
}
# --- stall episodes: blocks with more than $StormH50 frames over 50 ms, and the change applied just before each ---
$storms = for ($i = 0; $i -lt $rows.Count; $i++) {
  $r = $rows[$i]; if ($r.H50 -eq $null -or $r.H50 -le $StormH50) { continue }
  $prev = if ($i -gt 0) { $rows[$i - 1] } else { $null }
  $change = if (-not $prev -or $prev.Loc -ne $r.Loc) { 'first block at this location' }
            elseif ($prev.State -eq 'variant') { "$($prev.Key) restored (after its variant block)" }
            elseif ($r.State -eq 'variant') { "$($r.Key) variant applied" } else { "baseline after $($prev.Key) baseline" }
  [pscustomobject]@{ Loc = $r.Loc; Tag = $r.Tag; P50 = $r.P50; H50 = $r.H50; H100 = $r.H100; Change = $change }
}
$storms = @($storms)
$md.Add(''); $md.Add("## Stall episodes (blocks with > $StormH50 frames over 50 ms)"); $md.Add('')
if (-not $storms.Count) { $md.Add('- none') } else {
  $md.Add('| location | block | p50 ms | frames > 50 / > 100 ms | change just before |'); $md.Add('|---|---|---:|---|---|')
  foreach ($x in $storms) { $md.Add(('| {0} | {1} | {2} | {3} / {4} | {5} |' -f $x.Loc, $x.Tag, (& $f $x.P50 '0.0'), $x.H50, $x.H100, $x.Change)) }
  $md.Add('')
  foreach ($g in ($storms | Group-Object Change | Sort-Object Count -Descending)) { $md.Add("- $($g.Count) x after: $($g.Name)") }
}
$md | Set-Content (Join-Path $RunDir 'report.md') -Encoding utf8
"report: $(Join-Path $RunDir 'report.md')  (variants $($results.Count), REAL $(@($results | Where-Object Verdict -eq 'REAL').Count), not applied $(@($results | Where-Object Verdict -eq 'NOT APPLIED').Count), noise SD $(& $f $noiseSD '0.000') ms)"

# --- hitch vs VRAM-budget test: is a >50 ms frame more likely when the game is near its DXGI budget? ---
$hf = Join-Path $RunDir 'hitches.txt'
$vcsv = Get-ChildItem $RunDir -Filter 'vram_*.csv' -ErrorAction SilentlyContinue | Select-Object -First 1
if ((Test-Path $hf) -and $vcsv) {
  $hits = @(Get-Content $hf | Select-Object -Skip 1 | ForEach-Object {
    $p = $_.Split('|'); if ($p.Count -ge 4 -and $p[3] -match '^\d+;([\d.]+);([\d.]+);([\d.]+);') {
      [pscustomobject]@{ Tag = $p[1]; Ms = [double]::Parse($p[2], $inv); Local = [double]::Parse($Matches[1], $inv); Budget = [double]::Parse($Matches[2], $inv); NonLocal = [double]::Parse($Matches[3], $inv) } } })
  $samples = @(Import-Csv $vcsv.FullName | Where-Object { [double]$_.local_budget_mb -gt 0 -and [double]$_.local_usage_mb -gt 1000 })
  $near = 0.95
  $pAll = if ($samples.Count) { @($samples | Where-Object { [double]$_.local_usage_mb / [double]$_.local_budget_mb -ge $near }).Count / $samples.Count } else { [double]::NaN }
  $pHit = if ($hits.Count) { @($hits | Where-Object { $_.Local / $_.Budget -ge $near }).Count / $hits.Count } else { [double]::NaN }
  $stormTags = @{}; foreach ($x in $storms) { $stormTags[$x.Tag] = $true }
  $calm = @($hits | Where-Object { -not $stormTags.ContainsKey($_.Tag) })
  $pCalm = if ($calm.Count) { @($calm | Where-Object { $_.Local / $_.Budget -ge $near }).Count / $calm.Count } else { [double]::NaN }
  $md = New-Object System.Collections.Generic.List[string]
  $md.Add(''); $md.Add('## Hitches vs VRAM budget (sdv_vram)'); $md.Add('')
  $md.Add("- Frames > 50 ms in measured blocks: **$($hits.Count)** (worst $(& $f (($hits | Measure-Object Ms -Maximum).Maximum) '0') ms)")
  $md.Add("- Share of hitches with game VRAM >= 95 % of the DXGI budget: **$(& $f (100 * $pHit) '0') %**, against **$(& $f (100 * $pAll) '0') %** of all 10 Hz samples in the run ($($samples.Count) samples; loading screens included)")
  $md.Add("- Excluding stall-episode blocks: **$($calm.Count)** hitches remain; $(& $f (100 * $pCalm) '0') % of them near the budget")
  $md.Add("- Budget seen: $(& $f (($samples | ForEach-Object { [double]$_.local_budget_mb } | Measure-Object -Minimum).Minimum) '0')-$(& $f (($samples | ForEach-Object { [double]$_.local_budget_mb } | Measure-Object -Maximum).Maximum) '0') MB; peak game usage $(& $f (($samples | ForEach-Object { [double]$_.local_usage_mb } | Measure-Object -Maximum).Maximum) '0') MB; non-local (system memory) $(& $f (($samples | ForEach-Object { [double]$_.nonlocal_usage_mb } | Measure-Object -Minimum).Minimum) '0')-$(& $f (($samples | ForEach-Object { [double]$_.nonlocal_usage_mb } | Measure-Object -Maximum).Maximum) '0') MB")
  $md.Add('- Reading: if hitches sit near the budget far more often than the baseline share, VRAM pressure is a likely cause. If the shares are similar, look elsewhere (streaming, CPU, BLAS). Correlation only; non-local also includes normal upload heaps.')
  $byLoc = $hits | Group-Object { if ($_.Tag -match '^L(\d+)_') { $Matches[1] } else { '1' } } | Sort-Object { [int]$_.Name }
  foreach ($g in $byLoc) { $md.Add(("  - location L{0}: {1} hitches, median {2} ms, VRAM {3}/{4} MB" -f $g.Name, $g.Count, (& $f (Median ([double[]]@($g.Group.Ms))) '0'), (& $f (Median ([double[]]@($g.Group.Local))) '0'), (& $f (Median ([double[]]@($g.Group.Budget))) '0'))) }
  $md | Add-Content (Join-Path $RunDir 'report.md') -Encoding utf8
  "hitch test: hits $($hits.Count), near-budget share hits $(& $f (100*$pHit) '0')% vs samples $(& $f (100*$pAll) '0')%"
}
