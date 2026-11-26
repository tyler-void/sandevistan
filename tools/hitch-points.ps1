<#
  Places every hop hitch (frame > 50 ms during a measured hop, sweep.ps1 -HopMeasure) in world coordinates and
  clusters them across runs. A hop is a straight line from the previous location to the next at a fixed speed,
  so position = start + direction * min(length, speed * seconds since the hop began). Clock sources: timeline.txt
  (local time of "measuring L<n>_hop_*") and the hitch's sdv_vram unix-ms stamp. Error: a few metres (hop steps are
  capped at 0.1 s per frame, so a 180 ms frame advances 2 m instead of 3.6 m).
  A point seen in every run and loop is a deterministic world event, not noise.
#>
param([Parameter(Mandatory)][string[]]$Runs, [string[]]$Labels, [Parameter(Mandatory)][string]$Locations, [double]$Speed = 20, [double]$Radius = 30, [string]$OutCsv)
$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture
if (-not $Labels) { $Labels = $Runs | ForEach-Object { Split-Path $_ -Leaf } }
$order = @(); $xy = @{}
foreach ($l in Get-Content $Locations) { if ($l -match '^\w+\|') { $c = $l.Split('|'); $order += $c[0]; $xy[$c[0]] = @([double]::Parse($c[1], $inv), [double]::Parse($c[2], $inv)) } }
$all = for ($i = 0; $i -lt $Runs.Count; $i++) {
  $d = $Runs[$i]; $t0 = @{}
  foreach ($l in Get-Content (Join-Path $d 'timeline.txt')) { $q = $l.Split('|', 2); if ($q.Count -eq 2 -and $q[1] -cmatch ' measuring L(\d+)_hop_') { $t0[[int]$Matches[1]] = [DateTimeOffset]::new([datetime]::Parse($q[0], $inv)).ToUnixTimeMilliseconds() } }
  foreach ($l in (Get-Content (Join-Path $d 'hitches.txt') | Select-Object -Skip 1)) {
    $p = $l.Split('|'); if ($p.Count -lt 4 -or $p[1] -notmatch '^L(\d+)_hop_') { continue }
    $li = [int]$Matches[1]; if ($li -lt 2 -or -not $t0.ContainsKey($li)) { continue }
    $from = $order[$li - 2]; $to = $order[$li - 1]; $a = $xy[$from]; $b = $xy[$to]
    $v = $p[3].Split(';'); $tt = ([long]$v[0] - $t0[$li]) / 1000.0
    $L = [math]::Sqrt(($b[0] - $a[0]) * ($b[0] - $a[0]) + ($b[1] - $a[1]) * ($b[1] - $a[1])); $dd = [math]::Max(0, [math]::Min($L, $Speed * $tt))
    [pscustomobject]@{ Run = $Labels[$i]; Hop = ($from -replace '_2$', '') + '->' + ($to -replace '_2$', ''); Li = $li; T = $tt; Ms = [double]::Parse($p[2], $inv)
      X = $a[0] + ($b[0] - $a[0]) * $dd / $L; Y = $a[1] + ($b[1] - $a[1]) * $dd / $L; VramMB = [double]::Parse($v[1], $inv) }
  }
}
$clusters = New-Object System.Collections.Generic.List[object]
foreach ($h in $all) {
  $c = $null; foreach ($k in $clusters) { if ([math]::Sqrt(($k.X - $h.X) * ($k.X - $h.X) + ($k.Y - $h.Y) * ($k.Y - $h.Y)) -lt $Radius) { $c = $k; break } }
  if ($c) { $c.Hits.Add($h) } else { $n = [pscustomobject]@{ X = $h.X; Y = $h.Y; Hits = (New-Object System.Collections.Generic.List[object]) }; $n.Hits.Add($h); $clusters.Add($n) }
}
$passes = @($all | ForEach-Object { "$($_.Run)/$($_.Li)" } | Select-Object -Unique)
$rows = foreach ($c in $clusters) {
  $h = $c.Hits
  [pscustomobject]@{ x = [math]::Round($c.X); y = [math]::Round($c.Y); hop = $h[0].Hop; seen = $h.Count
    runs = (($h | ForEach-Object Run | Select-Object -Unique) -join '+'); hop_ids = (($h | ForEach-Object { "$($_.Run):L$($_.Li)" }) -join ' ')
    ms_min = [math]::Round(($h | Measure-Object Ms -Minimum).Minimum); ms_max = [math]::Round(($h | Measure-Object Ms -Maximum).Maximum)
    vram_min = [math]::Round(($h | Measure-Object VramMB -Minimum).Minimum); vram_max = [math]::Round(($h | Measure-Object VramMB -Maximum).Maximum) }
}
$rows = @($rows | Sort-Object @{ e = 'seen'; Descending = $true }, @{ e = 'ms_max'; Descending = $true })
if ($OutCsv) { $rows | Export-Csv $OutCsv -NoTypeInformation }
$rows | Format-Table -AutoSize | Out-String -Width 250
