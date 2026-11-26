<#
  Names the compute pipelines a live toggle turns off (e.g. volumetric fog), from an sdv_barrier tally=1 run.
  Inputs: the run's timeline.txt (sweep block start times and states) and tally.txt (5 s windows: unix_ms|digest|dispatches|groups),
  plus the shader index (digest|bytes|api|...).
  Each tally window is assigned to the block it falls entirely inside (windows spanning a block change are dropped).
  Output per pipeline digest: dispatches/s and thread groups/s in baseline vs variant blocks; "gone" = runs in baseline,
  never in variant.
  Usage: .\tally-diff.ps1 -RunDir data\sweeps\<run> -Tally <tally.txt> -Index <index.txt> [-Top 30]
#>
param([Parameter(Mandatory)][string]$RunDir, [Parameter(Mandatory)][string]$Tally, [Parameter(Mandatory)][string]$Index, [int]$Top = 30)
$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture
# blocks: "2026-11-26T18:41:31.027|148.2 measuring p1_001_variant_VolumetricFog"
$blocks = @(Get-Content (Join-Path $RunDir 'timeline.txt') | ForEach-Object {
  if ($_ -match '^(\S+)\|\S+ measuring \S*_(baseline|variant)_') {
    [pscustomobject]@{ T = [DateTimeOffset]::new([datetime]::ParseExact($Matches[1], 'yyyy-MM-ddTHH:mm:ss.fff', $inv)).ToUnixTimeMilliseconds(); State = $Matches[2] }
  } elseif ($_ -match '^(\S+)\|\S+ (shot|sweep_done|measuring)') {
    [pscustomobject]@{ T = [DateTimeOffset]::new([datetime]::ParseExact($Matches[1], 'yyyy-MM-ddTHH:mm:ss.fff', $inv)).ToUnixTimeMilliseconds(); State = 'other' }
  } })
$idx = @{}; Get-Content $Index | ForEach-Object { $c = $_.Split('|'); $idx[$c[0]] = [int]$c[1] }
$rows = Get-Content $Tally | ForEach-Object { $c = $_.Split('|'); [pscustomobject]@{ T = [long]$c[0]; D = $c[1]; N = [double]$c[2]; G = [double]$c[3] } }
$wins = $rows | Group-Object T | Sort-Object { [long]$_.Name }
$acc = @{ baseline = @{}; variant = @{} }; $secs = @{ baseline = 0.0; variant = 0.0 }
$prevT = $null
foreach ($w in $wins) {
  $t1 = [long]$w.Name; if ($null -eq $prevT) { $prevT = $t1; continue }
  $t0 = $prevT; $prevT = $t1
  $b = $blocks | Where-Object { $_.T -le $t0 } | Select-Object -Last 1
  $nb = $blocks | Where-Object { $_.T -gt $t0 } | Select-Object -First 1
  if (-not $b -or $b.State -notin 'baseline', 'variant') { continue }
  if ($nb -and $nb.T -lt $t1) { continue }   # window crosses a block boundary
  $s = $b.State; $secs[$s] += ($t1 - $t0) / 1000.0
  foreach ($r in $w.Group) { if (-not $acc[$s].ContainsKey($r.D)) { $acc[$s][$r.D] = @(0.0, 0.0) }; $acc[$s][$r.D][0] += $r.N; $acc[$s][$r.D][1] += $r.G }
}
"windows used: baseline {0:0} s, variant {1:0} s" -f $secs.baseline, $secs.variant
$all = @($acc.baseline.Keys) + @($acc.variant.Keys) | Select-Object -Unique
$res = foreach ($d in $all) {
  $bb = if ($acc.baseline.ContainsKey($d)) { $acc.baseline[$d] } else { @(0.0, 0.0) }
  $vv = if ($acc.variant.ContainsKey($d)) { $acc.variant[$d] } else { @(0.0, 0.0) }
  [pscustomobject]@{ Digest = $d; Bytes = $idx[$d]; BaseDispPerS = $bb[0] / [math]::Max(1, $secs.baseline); VarDispPerS = $vv[0] / [math]::Max(1, $secs.variant)
                     BaseGroupsPerS = $bb[1] / [math]::Max(1, $secs.baseline); VarGroupsPerS = $vv[1] / [math]::Max(1, $secs.variant) }
}
"pipelines dispatched: $(@($res).Count)"
'--- gone in the variant (run in baseline, never in variant), by thread groups/s:'
$res | Where-Object { $_.BaseDispPerS -gt 0 -and $_.VarDispPerS -eq 0 } | Sort-Object BaseGroupsPerS -Descending | Select-Object -First $Top |
  ForEach-Object { '{0} {1,7} B  disp/s {2,7:0.0}  groups/s {3,12:0}' -f $_.Digest, $_.Bytes, $_.BaseDispPerS, $_.BaseGroupsPerS }
'--- largest drops among pipelines present in both:'
$res | Where-Object { $_.BaseDispPerS -gt 0 -and $_.VarDispPerS -gt 0 } | Sort-Object { $_.BaseGroupsPerS - $_.VarGroupsPerS } -Descending | Select-Object -First 8 |
  ForEach-Object { '{0} {1,7} B  groups/s {2,12:0} -> {3,12:0}' -f $_.Digest, $_.Bytes, $_.BaseGroupsPerS, $_.VarGroupsPerS }
