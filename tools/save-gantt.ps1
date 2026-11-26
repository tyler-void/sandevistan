<#
  Gantt view of autosaves from sdv_stall's save trace (stall.enable with "savetrace=1"): every call of a game system's
  OnBeforeGameSave / OnGameSave / OnAfterGameSave (vtable slots 0x130/0x138/0x140, wrapped by pointer swap).
  Inputs in <Dir>: savetrace.txt (start_unix_ms|dur_ms|tid|wrapper|self) and systems.txt (I|instance|class and
  W|wrapper|slot|fn_rva lines).
  Per save (calls grouped by gaps > 1 s):
    - the wall span from first call to last return, and the sum of call durations per hook kind
    - the calls longer than -MinMs, in start order, with thread, class, hook, start offset and duration
    - per-thread busy time and the critical (longest) chain, to tell one straggler from many serial barriers
  Usage: .\save-gantt.ps1 -Dir data\sweeps\<run>\stall [-MinMs 0.5] [-OutFile gantt.md]
#>
param([Parameter(Mandatory)][string]$Dir, [double]$MinMs = 0.5, [string]$OutFile, [string]$MainTid)
$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture
$slotName = @{ '130' = 'OnBeforeGameSave'; '138' = 'OnGameSave'; '140' = 'OnAfterGameSave' }
$cls = @{}; $wslot = @{}
foreach ($l in Get-Content (Join-Path $Dir 'systems.txt')) {
  $c = $l.Split('|')
  if ($c[0] -eq 'I') { $cls[$c[1]] = $c[2] }
  elseif ($c[0] -eq 'W') { $wslot[$c[1]] = $slotName[$c[2]] }
}
$ev = @(Get-Content (Join-Path $Dir 'savetrace.txt') | Select-Object -Skip 1 | ForEach-Object {
    $c = $_.Split('|'); [pscustomobject]@{ T = [double]::Parse($c[0], $inv); D = [double]::Parse($c[1], $inv); Tid = $c[2]; Hook = $wslot[$c[3]]; Cls = $(if ($cls.ContainsKey($c[4])) { $cls[$c[4]] } else { "obj $($c[4])" }) } } | Sort-Object T)
if (-not $ev.Count) { throw 'no save-trace events' }
if (-not $MainTid) { $MainTid = ($ev | Where-Object Hook -eq 'OnBeforeGameSave' | Group-Object Tid | Sort-Object Count -Descending | Select-Object -First 1).Name }
# group into saves
$saves = @(); $cur = @(); $last = $null
foreach ($e in $ev) { if ($last -ne $null -and $e.T - $last -gt 1000) { $saves += , $cur; $cur = @() }; $cur += $e; $last = [math]::Max($e.T + $e.D, $(if ($last) { $last } else { 0 })) }
if ($cur.Count) { $saves += , $cur }
$md = New-Object System.Collections.Generic.List[string]
$md.Add('# Autosave Gantt (sdv_stall save trace)'); $md.Add('')
$md.Add("$($ev.Count) hook calls in $($saves.Count) save(s). Main thread (most OnBeforeGameSave calls): tid $MainTid."); $md.Add('')
$n = 0
foreach ($s in $saves) {
  $n++; $t0 = ($s | Measure-Object T -Minimum).Minimum; $t1 = ($s | ForEach-Object { $_.T + $_.D } | Measure-Object -Maximum).Maximum
  $md.Add("## Save $n at $(([DateTimeOffset]::FromUnixTimeMilliseconds([long]$t0)).ToLocalTime().ToString('HH:mm:ss.fff')): span $(([double]($t1 - $t0)).ToString('0.0', $inv)) ms, $($s.Count) calls"); $md.Add('')
  $byHook = $s | Group-Object Hook | ForEach-Object { "$($_.Name) $((($_.Group | Measure-Object D -Sum).Sum).ToString('0.0', $inv)) ms over $($_.Count) calls" }
  $md.Add('- time inside hooks, by kind: ' + ($byHook -join '; '))
  $byThr = $s | Group-Object Tid | ForEach-Object { $nm = if ($_.Name -eq $MainTid) { 'main' } else { "tid $($_.Name)" }; [pscustomobject]@{ N = $nm; Busy = ($_.Group | Measure-Object D -Sum).Sum; C = $_.Count } } | Sort-Object Busy -Descending
  $md.Add('- busy per thread: ' + (($byThr | Select-Object -First 8 | ForEach-Object { "$($_.N) $($_.Busy.ToString('0.0', $inv)) ms ($($_.C) calls)" }) -join ', '))
  $sum = ($s | Measure-Object D -Sum).Sum
  $md.Add("- sum of all hook time $($sum.ToString('0.0', $inv)) ms vs span $(([double]($t1 - $t0)).ToString('0.0', $inv)) ms: " + $(if ($sum -gt 1.3 * ($t1 - $t0)) { 'hooks overlap (parallel)' } elseif ($sum -gt 0.7 * ($t1 - $t0)) { 'hooks fill the span (mostly serial)' } else { 'gaps between hooks: time is spent outside the wrapped hooks (jobs they start, serializer, write)' }))
  $md.Add(''); $md.Add('| start ms | dur ms | thread | system | hook |'); $md.Add('|---:|---:|---|---|---|')
  foreach ($e in ($s | Where-Object D -ge $MinMs)) { $md.Add(('| {0} | {1} | {2} | {3} | {4} |' -f ($e.T - $t0).ToString('0.0', $inv), $e.D.ToString('0.00', $inv), $(if ($e.Tid -eq $MainTid) { 'main' } else { $e.Tid }), $e.Cls, $e.Hook)) }
  $md.Add('')
}
if ($OutFile) { $md | Set-Content $OutFile -Encoding utf8; "written: $OutFile" }
$md -join "`n"
