<#
  Symbolizes and aggregates sdv_stall dumps (src\sdv_stall): what the main thread and the busy threads were doing
  during frames longer than the threshold (e.g. the autosave freeze).

  Names, in order of precedence (all from shipped data or the live game, nothing guessed):
    1. game systems' vtable slots from systems.txt (class name + SDK slot name, e.g. gameAutoSaveSystem::OnGameSave@138)
    2. CDPR address database bin\x64\cyberpunk2077_addresses.json: nearest entry at or below the address. 84 entries
       carry a symbol; the rest are shown as fn#<hash> (stable across sessions of this build, so they still group)
    3. RED4ext.SDK AddressHashes.hpp names for those hashes
    4. DLL exports (nearest export at or below the address), from the DLL file on disk
  Usage: .\stall-report.ps1 -Dir data\sweeps\<run>\stall [-MinMs 100] [-OutFile report.md]
#>
param([Parameter(Mandatory)][string]$Dir, [double]$MinMs = 0, [double]$MaxMs = 1e9, [string]$OutFile, [int]$Top = 25, [switch]$SummaryOnly)
$ErrorActionPreference = 'Stop'
$game = 'C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077'
$inv = [Globalization.CultureInfo]::InvariantCulture

if (-not ('StallSym' -as [type])) {
  Add-Type -TypeDefinition @'
using System; using System.IO; using System.Collections.Generic; using System.Text.RegularExpressions;
public static class StallSym {
  static uint[] rvas; static string[] names;
  public static int LoadDb(string path, Dictionary<string,string> hashNames) {
    var text = File.ReadAllText(path);
    var cco = Regex.Match(text, "\"Code constant offset\":\\s*\"([0-9a-fA-F]+)\"");
    uint codeOff = cco.Success ? Convert.ToUInt32(cco.Groups[1].Value, 16) : 0x1000;
    var list = new List<KeyValuePair<uint,string>>();
    var re = new Regex("\\{\"hash\":\\s*\"(\\d+)\"[^}]*?(?:\"symbol\":\\s*\"([^\"]*)\",)?\\s*\"offset\":\\s*\"(\\d+):([0-9a-fA-F]+)\"\\}");
    foreach (Match m in re.Matches(text)) {
      if (m.Groups[3].Value != "0001") continue;               // code section only
      uint rva = codeOff + Convert.ToUInt32(m.Groups[4].Value, 16);
      string h = m.Groups[1].Value; string nm = m.Groups[2].Success ? m.Groups[2].Value : null;
      string alt; if (nm == null && hashNames.TryGetValue(h, out alt)) nm = alt + " [sdk]";
      list.Add(new KeyValuePair<uint,string>(rva, nm ?? ("fn#" + h)));
    }
    list.Sort((a, b) => a.Key.CompareTo(b.Key));
    // identical-code folding: several entries can share one address; keep one per address, a named one if any
    var r = new List<uint>(); var nmz = new List<string>();
    foreach (var kv in list) {
      if (r.Count > 0 && r[r.Count - 1] == kv.Key) { if (nmz[nmz.Count - 1].StartsWith("fn#") && !kv.Value.StartsWith("fn#")) nmz[nmz.Count - 1] = kv.Value; continue; }
      r.Add(kv.Key); nmz.Add(kv.Value);
    }
    rvas = r.ToArray(); names = nmz.ToArray();
    return rvas.Length;
  }
  public static string Exe(uint rva) {
    int lo = 0, hi = rvas.Length - 1, best = -1;
    while (lo <= hi) { int mid = (lo + hi) / 2; if (rvas[mid] <= rva) { best = mid; lo = mid + 1; } else hi = mid - 1; }
    return best < 0 ? null : names[best];
  }
  public static uint ExeStart(uint rva) {
    int lo = 0, hi = rvas.Length - 1, best = -1;
    while (lo <= hi) { int mid = (lo + hi) / 2; if (rvas[mid] <= rva) { best = mid; lo = mid + 1; } else hi = mid - 1; }
    return best < 0 ? 0 : rvas[best];
  }
  // exports of a PE file on disk: sorted (rva, name)
  public static KeyValuePair<uint,string>[] Exports(string file) {
    var res = new List<KeyValuePair<uint,string>>();
    try {
      var b = File.ReadAllBytes(file);
      int pe = BitConverter.ToInt32(b, 0x3C); int nsec = BitConverter.ToUInt16(b, pe + 6); int optSize = BitConverter.ToUInt16(b, pe + 20);
      int opt = pe + 24; uint expRva = BitConverter.ToUInt32(b, opt + 112); int secTab = opt + optSize;
      Func<uint,int> off = r => { for (int i = 0; i < nsec; i++) { int s = secTab + i * 40; uint va = BitConverter.ToUInt32(b, s + 12), sz = Math.Max(BitConverter.ToUInt32(b, s + 8), BitConverter.ToUInt32(b, s + 16)), raw = BitConverter.ToUInt32(b, s + 20); if (r >= va && r < va + sz) return (int)(r - va + raw); } return -1; };
      if (expRva == 0) return res.ToArray();
      int e = off(expRva); uint nNames = BitConverter.ToUInt32(b, e + 24); int fns = off(BitConverter.ToUInt32(b, e + 28)), nms = off(BitConverter.ToUInt32(b, e + 32)), ords = off(BitConverter.ToUInt32(b, e + 36));
      for (int i = 0; i < nNames; i++) {
        int no = off(BitConverter.ToUInt32(b, nms + i * 4)); int ord = BitConverter.ToUInt16(b, ords + i * 2); uint fr = BitConverter.ToUInt32(b, fns + ord * 4);
        int z = no; while (b[z] != 0) z++; res.Add(new KeyValuePair<uint,string>(fr, System.Text.Encoding.ASCII.GetString(b, no, z - no)));
      }
    } catch { }
    res.Sort((x, y) => x.Key.CompareTo(y.Key)); return res.ToArray();
  }
  public static string Nearest(KeyValuePair<uint,string>[] ex, uint rva) {
    int lo = 0, hi = ex.Length - 1, best = -1;
    while (lo <= hi) { int mid = (lo + hi) / 2; if (ex[mid].Key <= rva) { best = mid; lo = mid + 1; } else hi = mid - 1; }
    return best < 0 ? null : ex[best].Value;
  }
}
'@
}

# SDK address-hash names (RED4ext.SDK AddressHashes.hpp)
$hashNames = New-Object 'System.Collections.Generic.Dictionary[string,string]'
$ah = Get-ChildItem "$env:USERPROFILE\Tools\RED4ext.SDK-a34f0ad\include\RED4ext" -Recurse -Filter 'AddressHashes.hpp' | Select-Object -First 1
if ($ah) { foreach ($m in [regex]::Matches((Get-Content $ah.FullName -Raw), 'constexpr\s+std::uint32_t\s+(\w+)\s*=\s*(\d+)UL')) { $hashNames[$m.Groups[2].Value] = $m.Groups[1].Value } }
$n = [StallSym]::LoadDb((Join-Path $game 'bin\x64\cyberpunk2077_addresses.json'), $hashNames)
Write-Host "address db: $n code entries"

# vtable names from systems.txt: function rva -> "Class::Slot"
$slotNames = @{ 0x130 = 'OnBeforeGameSave'; 0x138 = 'OnGameSave'; 0x140 = 'OnAfterGameSave'; 0x148 = 'OnGameLoad'; 0x150 = 'OnGameRestored'; 0x170 = 'IsSavingLocked'; 0x110 = 'OnWorldAttached'; 0x1A0 = 'OnInitialize' }
$vt = @{}
$sysFile = Join-Path $Dir 'systems.txt'
if (Test-Path $sysFile) {
  foreach ($l in Get-Content $sysFile) {
    if ($l -notmatch '^Y\|') { continue }
    $c = $l.Split('|'); $cls = $c[1]
    for ($s = 0; $s -lt $c.Count - 3; $s++) {
      $off = $s * 8; if (-not $slotNames.ContainsKey($off)) { continue }
      $r64 = [Convert]::ToUInt64($c[3 + $s], 16); if ($r64 -gt 0x7FFFFFFF) { continue }; $r = [uint32]$r64   # slot points outside the exe (or past the vtable end)
      $start = [StallSym]::ExeStart($r)
      if ($start -eq $r) { if (-not $vt.ContainsKey($r)) { $vt[$r] = New-Object System.Collections.Generic.List[string] }; if (-not $vt[$r].Contains("$cls::$($slotNames[$off])")) { $vt[$r].Add("$cls::$($slotNames[$off])") } }
    }
  }
}
function Get-VtName([uint32]$start) { if ($vt.ContainsKey($start)) { $l = $vt[$start]; if ($l.Count -le 2) { return ($l -join ' / ') } else { return "$($l[0]) (+$($l.Count - 1) classes share it)" } }; $null }

$exports = @{}
function Get-Sym([string]$modName, [uint32]$rva) {
  if ($modName -ieq 'Cyberpunk2077.exe') {
    $start = [StallSym]::ExeStart($rva); $v = Get-VtName $start
    if ($v) { return "exe!$v" }
    return "exe!$([StallSym]::Exe($rva))"
  }
  if (-not $exports.ContainsKey($modName)) {
    $p = @((Join-Path $game "bin\x64\$modName"), (Join-Path $env:windir "System32\$modName")) | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $p) { $p = Get-ChildItem $game -Recurse -Filter $modName -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName }
    if (-not $p) { $p = Get-ChildItem "$env:windir\System32\DriverStore\FileRepository" -Recurse -Filter $modName -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName }
    $exports[$modName] = if ($p) { [StallSym]::Exports($p) } else { @() }
  }
  $ex = $exports[$modName]; $e = if ($ex -and $ex.Count) { [StallSym]::Nearest($ex, $rva) } else { $null }
  if ($e) { "$modName!$e" } else { "$modName+$('{0:x}' -f $rva)" }
}

$symCache = @{}
$dumps = @(Get-ChildItem $Dir -Filter 'stall_*.txt' | Sort-Object Name)
$md = New-Object System.Collections.Generic.List[string]
$md.Add("# sdv_stall report: $(Split-Path (Split-Path $Dir -Parent) -Leaf)"); $md.Add('')
$aggIncl = @{}; $aggTop = @{}; $aggMod = @{}; $aggThr = @{}; $aggMainN = 0; $used = 0; $script:hookAgg = @{}; $script:hookTotal = @{}; $script:wSite = @{}; $script:wTop = @{}; $script:wThr = @{}; $script:wN = 0; $script:wAll = 0; $script:mSite = @{}
foreach ($d in $dumps) {
  $mods = @{}; $samples = New-Object System.Collections.Generic.List[object]; $thr = New-Object System.Collections.Generic.List[object]; $marks = @(); $hdr = @{}
  foreach ($l in [IO.File]::ReadLines($d.FullName)) {
    if ($l -match '^(\w+)=(.*)$') { $hdr[$Matches[1]] = $Matches[2]; continue }
    $c = $l.Split('|')
    switch ($c[0]) {
      'M' { $mods[$c[1]] = $c[4] }
      'T' { $thr.Add([pscustomobject]@{ Tid = $c[1]; Cycles = [double]$c[2]; Name = $c[3] }) }
      'K' { $marks += "$($c[1]) ms: $($c[2])" }
      'S' { $samples.Add([pscustomobject]@{ T = [double]::Parse($c[1], $inv); Tid = $c[2]; Pcs = $c[3].Split(';') }) }
    }
  }
  $ms = [double]::Parse($hdr['frame_ms'], $inv); if ($ms -lt $MinMs -or $ms -gt $MaxMs) { continue }
  $used++
  $mainTid = $hdr['main_tid']
  $resolve = { param($pc) if ($symCache.ContainsKey($pc)) { return $symCache[$pc] }; $p = $pc.Split(':'); $s = if ($p[0] -eq '?') { "?" } else { Get-Sym $mods[$p[0]] ([Convert]::ToUInt32($p[1], 16)) }; $symCache[$pc] = $s; $s }
  # cache key must include the module name (indices differ between dumps)
  $main = @($samples | Where-Object Tid -eq $mainTid); $other = @($samples | Where-Object Tid -ne $mainTid)
  $md.Add("## $($d.Name): $([math]::Round($ms, 1)) ms frame, $($main.Count) main-thread samples, $($other.Count) other-thread samples"); $md.Add('')
  if ($marks.Count) { $md.Add("- marks: $($marks -join '; ')") }
  $incl = @{}; $topMap = @{}
  foreach ($s in $main) {
    $seen = @{}
    for ($i = 0; $i -lt $s.Pcs.Count; $i++) {
      $p = $s.Pcs[$i].Split(':'); $key = if ($p[0] -eq '?') { '?' } else { "$($mods[$p[0]]):$($p[1])" }
      if (-not $symCache.ContainsKey($key)) { $symCache[$key] = if ($p[0] -eq '?') { '?' } else { Get-Sym $mods[$p[0]] ([Convert]::ToUInt32($p[1], 16)) } }
      $nm = $symCache[$key]
      if ($i -eq 0) { $topMap[$nm] = 1 + [int]$topMap[$nm]; $aggTop[$nm] = 1 + [int]$aggTop[$nm]; $mn = $nm.Split('!')[0]; $aggMod[$mn] = 1 + [int]$aggMod[$mn] }
      if (-not $seen.ContainsKey($nm)) { $seen[$nm] = 1; $incl[$nm] = 1 + [int]$incl[$nm]; $aggIncl[$nm] = 1 + [int]$aggIncl[$nm] }
    }
  }
  $aggMainN += $main.Count
  if ($main.Count) {
    $md.Add(''); $md.Add('| main thread, inclusive | share | | top of stack | share |'); $md.Add('|---|---:|---|---|---:|')
    $a = @($incl.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 15); $b = @($topMap.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 15)
    for ($i = 0; $i -lt [math]::Max($a.Count, $b.Count); $i++) {
      $x = if ($i -lt $a.Count) { "| $($a[$i].Key) | $([math]::Round(100 * $a[$i].Value / $main.Count)) %" } else { '| | ' }
      $y = if ($i -lt $b.Count) { "| | $($b[$i].Key) | $([math]::Round(100 * $b[$i].Value / $main.Count)) % |" } else { '| | | |' }
      $md.Add("$x $y")
    }
  }
  $tot = ($thr | Measure-Object Cycles -Sum).Sum
  if ($thr.Count) {
    $md.Add(''); $md.Add("- busiest threads in the frame (CPU cycles, window $($hdr['cycle_window_ms']) ms): " + (($thr | Sort-Object Cycles -Descending | Select-Object -First 8 | ForEach-Object { $nm = if ($_.Name) { $_.Name } else { 'tid ' + $_.Tid }; if ($_.Tid -eq $mainTid) { $nm = "MAIN $nm" }; "$nm $([math]::Round($_.Cycles / 1e6)) Mcyc" }) -join ', '))
    foreach ($t in $thr) { $k = if ($t.Name) { $t.Name -replace '\d+$', '#' } else { 'unnamed' }; if ($t.Tid -eq $mainTid) { $k = 'MAIN' }; $aggThr[$k] = [double]$aggThr[$k] + $t.Cycles }
  }
  if ($other.Count) {
    $ot = @{}
    foreach ($s in $other) { $seen = @{}; foreach ($pc in ($s.Pcs | Select-Object -First 12)) { $p = $pc.Split(':'); $key = if ($p[0] -eq '?') { '?' } else { "$($mods[$p[0]]):$($p[1])" }; if (-not $symCache.ContainsKey($key)) { $symCache[$key] = if ($p[0] -eq '?') { '?' } else { Get-Sym $mods[$p[0]] ([Convert]::ToUInt32($p[1], 16)) } }; $nm = $symCache[$key]; if (-not $seen.ContainsKey($nm)) { $seen[$nm] = 1; $ot[$nm] = 1 + [int]$ot[$nm] } } }
    $md.Add("- other threads, functions in the top 12 frames of their samples: " + (($ot.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10 | ForEach-Object { "$($_.Key) ($($_.Value))" }) -join ', '))
  }
  # --- where the time goes: wait sites and busy work ---
  $nameOf = { param($pc) $p = $pc.Split(':'); $key = if ($p[0] -eq '?') { '?' } else { "$($mods[$p[0]]):$($p[1])" }
    if (-not $symCache.ContainsKey($key)) { $symCache[$key] = if ($p[0] -eq '?') { '?' } else { Get-Sym $mods[$p[0]] ([Convert]::ToUInt32($p[1], 16)) } }; $symCache[$key] }
  # engine call site: the first 3 exe frames below any OS/driver frames on top
  $siteOf = { param($s) $names = @(); foreach ($pc in $s.Pcs) { $nm = & $nameOf $pc; if ($nm -like 'exe!*') { $names += $nm.Substring(4); if ($names.Count -ge 3) { break } } elseif ($names.Count) { break } }; ($names -join ' < ') }
  $isIdle = { param($s) $t = & $nameOf $s.Pcs[0]; $t -match '!(Nt|Zw)(WaitFor|DelayExecution|YieldExecution|RemoveIoCompletion)|!(RtlDelayExecution|SleepEx|WaitForSingleObjectEx|WaitForMultipleObjectsEx|SleepConditionVariableSRW)' }
  # game-system save hooks anywhere on a busy stack (vtable names from systems.txt)
  foreach ($s in $samples) {
    if ($s.Tid -ne $mainTid -and (& $isIdle $s)) { continue }
    $hooks = @{}; foreach ($pc in $s.Pcs) { $nm = & $nameOf $pc; if ($nm -match '^exe!(\w+)::(OnBeforeGameSave|OnGameSave|OnAfterGameSave)\b(?!.*share it)') { $hooks["$($Matches[1])::$($Matches[2])"] = 1 } }
    $who = if ($s.Tid -eq $mainTid) { 'main' } else { 'workers' }
    $script:hookTotal[$who] = 1 + [int]$script:hookTotal[$who]
    foreach ($h in $hooks.Keys) { $k = "$h|$who"; $script:hookAgg[$k] = 1 + [int]$script:hookAgg[$k] }
  }
  if ($main.Count) {
    $ws = @{}; foreach ($s in $main) { $k = & $siteOf $s; $ws[$k] = 1 + [int]$ws[$k]; $script:mSite[$k] = 1 + [int]$script:mSite[$k] }
    $md.Add(''); $md.Add('| main thread: engine call site (innermost exe frames, inner < outer) | share |'); $md.Add('|---|---:|')
    $ws.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 8 | ForEach-Object { $md.Add("| $($_.Key) | $([math]::Round(100 * $_.Value / $main.Count)) % |") }
  }
  if ($other.Count -and $thr.Count) {
    $busyAll = @($other | Where-Object { -not (& $isIdle $_) })
    # all dumps together: worker busy samples by engine call site, top of stack and thread kind
    $script:wAll += $other.Count; $script:wN += $busyAll.Count
    foreach ($s in $busyAll) {
      $k = & $siteOf $s; $script:wSite[$k] = 1 + [int]$script:wSite[$k]
      $k2 = & $nameOf $s.Pcs[0]; $script:wTop[$k2] = 1 + [int]$script:wTop[$k2]
      $tn0 = ($thr | Where-Object Tid -eq $s.Tid | Select-Object -First 1).Name; $kind = if ($tn0) { $tn0 -replace '\d+$', '#' } else { 'unnamed' }
      $script:wThr[$kind] = 1 + [int]$script:wThr[$kind]
    }
    $md.Add(''); $md.Add("- other threads: $($busyAll.Count) of $($other.Count) samples busy (not in a wait/sleep/yield)")
    $mm = @{}; foreach ($s in $busyAll) { $mn = (& $nameOf $s.Pcs[0]).Split('!+')[0]; $mm[$mn] = 1 + [int]$mm[$mn] }
    $md.Add('- busy samples by top-of-stack module: ' + (($mm.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 8 | ForEach-Object { "$($_.Key) $([math]::Round(100 * $_.Value / [math]::Max(1, $busyAll.Count))) %" }) -join ', '))
    foreach ($t in @($thr | Where-Object Tid -ne $mainTid | Sort-Object Cycles -Descending | Select-Object -First 3)) {
      $ts = @($busyAll | Where-Object Tid -eq $t.Tid); if (-not $ts.Count) { continue }
      $tn = if ($t.Name) { $t.Name } else { "tid $($t.Tid)" }
      $span = ($ts | Measure-Object T -Minimum -Maximum)
      $md.Add(''); $md.Add("| $tn ($([math]::Round($t.Cycles / 1e6)) Mcyc; $($ts.Count) busy samples, $([math]::Round($span.Minimum)) to $([math]::Round($span.Maximum)) ms): engine call site | share |"); $md.Add('|---|---:|')
      $cs = @{}; foreach ($s in $ts) { $k = & $siteOf $s; $cs[$k] = 1 + [int]$cs[$k] }
      $cs.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 6 | ForEach-Object { $md.Add("| $($_.Key) | $([math]::Round(100 * $_.Value / $ts.Count)) % |") }
      $tt = @{}; foreach ($s in $ts) { $k = & $nameOf $s.Pcs[0]; $tt[$k] = 1 + [int]$tt[$k] }
      $md.Add("| top of stack: " + (($tt.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5 | ForEach-Object { "$($_.Key) $([math]::Round(100 * $_.Value / $ts.Count)) %" }) -join ', ') + ' | |')
    }
  }
  $md.Add('')
}
if ($SummaryOnly) { $md = New-Object System.Collections.Generic.List[string]; $md.Add("# sdv_stall summary: $(Split-Path (Split-Path $Dir -Parent) -Leaf)"); $md.Add(''); $md.Add(''); $md.Add('') }
$md.Insert(2, "Dumps: $used of $($dumps.Count) (frames $MinMs to $MaxMs ms). Main-thread samples in total: $aggMainN.")
$md.Insert(3, '')
if ($aggMainN) {
  $md.Add('## All stalls together (main thread)'); $md.Add('')
  $md.Add('| main thread: engine call site (innermost exe frames, inner < outer) | share |'); $md.Add('|---|---:|')
  $script:mSite.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 14 | ForEach-Object { $md.Add("| $($_.Key) | $([math]::Round(100 * $_.Value / $aggMainN, 1)) % |") }
  $md.Add('')
  if ($script:wN) {
    $md.Add("## All stalls together (worker threads): $($script:wN) busy samples of $($script:wAll)"); $md.Add('')
    $md.Add('- busy samples by thread kind: ' + (($script:wThr.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 8 | ForEach-Object { "$($_.Key) $([math]::Round(100 * $_.Value / $script:wN)) %" }) -join ', '))
    $md.Add(''); $md.Add('| worker engine call site (innermost exe frames, inner < outer) | share of busy samples |'); $md.Add('|---|---:|')
    $script:wSite.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $Top | ForEach-Object { $md.Add("| $($_.Key) | $([math]::Round(100 * $_.Value / $script:wN, 1)) % |") }
    $md.Add(''); $md.Add('| worker top of stack | share |'); $md.Add('|---|---:|')
    $script:wTop.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $Top | ForEach-Object { $md.Add("| $($_.Key) | $([math]::Round(100 * $_.Value / $script:wN, 1)) % |") }
    $md.Add('')
  }
  $md.Add('| inclusive (share of samples whose stack contains it) | share |'); $md.Add('|---|---:|')
  $aggIncl.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $Top | ForEach-Object { $md.Add("| $($_.Key) | $([math]::Round(100 * $_.Value / $aggMainN, 1)) % |") }
  $md.Add(''); $md.Add('| top of stack (where the time is spent) | share |'); $md.Add('|---|---:|')
  $aggTop.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $Top | ForEach-Object { $md.Add("| $($_.Key) | $([math]::Round(100 * $_.Value / $aggMainN, 1)) % |") }
  $md.Add(''); $md.Add('- top-of-stack module share: ' + (($aggMod.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { "$($_.Key) $([math]::Round(100 * $_.Value / $aggMainN)) %" }) -join ', '))
  if ($aggThr.Count) { $md.Add('- CPU cycles by thread kind, all stalls: ' + (($aggThr.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 12 | ForEach-Object { "$($_.Key) $([math]::Round($_.Value / 1e6)) Mcyc" }) -join ', ')) }
}
if ($script:hookAgg.Count) {
  $md.Add(''); $md.Add('## Game-system save hooks on busy stacks (all dumps)'); $md.Add('')
  $md.Add("Busy samples: main $([int]$script:hookTotal['main']), workers $([int]$script:hookTotal['workers']) (worker samples in a wait/sleep/yield excluded). A sample counts for a hook when the hook is anywhere on its stack."); $md.Add('')
  $md.Add('| hook (vtable slot per SDK, class from the live vtable map) | thread | samples | share of busy samples |'); $md.Add('|---|---|---:|---:|')
  $script:hookAgg.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { $p = $_.Key.Split('|'); $md.Add("| $($p[0]) | $($p[1]) | $($_.Value) | $([math]::Round(100 * $_.Value / [math]::Max(1, [int]$script:hookTotal[$p[1]]), 1)) % |") }
}
if ($OutFile) { $md | Set-Content $OutFile -Encoding utf8; "written: $OutFile" }
$md -join "`n"
