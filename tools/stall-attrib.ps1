<#
  Which callee of a given engine function holds the time? Uses sdv_stall dumps (stack samples, all threads).
  For every sample whose stack contains a frame inside -Parent (function start RVA, matched through the CDPR address
  DB function boundaries), counts the frame directly below it (the parent's callee) and the leaf (top of stack), as
  function-start RVAs. Map RVAs to decompiled names with your Ghidra output (FUN_14<rva>).
  Also prints the callers of -Parent (the frame above it), which finds who calls a function without Ghidra xrefs.
  Usage: .\stall-attrib.ps1 -Dir data\sweeps\<run>\stall -Parent 0x2bd3c30 [-MinMs 100] [-Top 20]
#>
param([Parameter(Mandatory)][string]$Dir, [Parameter(Mandatory)][string]$Parent, [double]$MinMs = 100, [int]$Top = 20)
$caller = @{}   # the frame ABOVE the parent (who calls it), from the same samples
$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture
$game = 'C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077'
if (-not ('StallFn' -as [type])) {
  Add-Type -TypeDefinition @'
using System; using System.IO; using System.Collections.Generic; using System.Text.RegularExpressions;
public static class StallFn {
  static uint[] starts;
  public static int Load(string path) {
    var text = File.ReadAllText(path);
    var cco = Regex.Match(text, "\"Code constant offset\":\\s*\"([0-9a-fA-F]+)\"");
    uint codeOff = cco.Success ? Convert.ToUInt32(cco.Groups[1].Value, 16) : 0x1000;
    var l = new List<uint>();
    foreach (Match m in Regex.Matches(text, "\"offset\":\\s*\"0001:([0-9a-fA-F]+)\"")) l.Add(codeOff + Convert.ToUInt32(m.Groups[1].Value, 16));
    l.Sort(); starts = l.ToArray(); return starts.Length;
  }
  public static uint Start(uint rva) { int lo = 0, hi = starts.Length - 1, b = -1; while (lo <= hi) { int mid = (lo + hi) / 2; if (starts[mid] <= rva) { b = mid; lo = mid + 1; } else hi = mid - 1; } return b < 0 ? 0 : starts[b]; }
}
'@
}
[void][StallFn]::Load((Join-Path $game 'bin\x64\cyberpunk2077_addresses.json'))
$parentRva = [Convert]::ToUInt32(($Parent -replace '^0x', ''), 16)
$callee = @{}; $leaf = @{}; $hits = 0; $total = 0; $dumps = 0
foreach ($d in Get-ChildItem $Dir -Filter 'stall_*.txt') {
  $exeIdx = $null; $ms = 0
  foreach ($l in [IO.File]::ReadLines($d.FullName)) {
    if ($l.StartsWith('frame_ms=')) { $ms = [double]::Parse($l.Substring(9), $inv); if ($ms -lt $MinMs) { break } else { $dumps++ } }
    elseif ($l.StartsWith('M|') -and $l.EndsWith('|Cyberpunk2077.exe')) { $exeIdx = $l.Split('|')[1] }
    elseif ($l.StartsWith('S|') -and $exeIdx) {
      $total++
      $frames = $l.Split('|')[3].Split(';')
      $fn = @(foreach ($f in $frames) { $p = $f.Split(':'); if ($p[0] -eq $exeIdx) { [StallFn]::Start([Convert]::ToUInt32($p[1], 16)) } else { [uint32]0 } })
      $i = [array]::IndexOf($fn, [uint32]$parentRva)
      if ($i -lt 0) { continue }
      $hits++
      $c = if ($i -gt 0) { $fn[$i - 1] } else { 'self' }; $k = if ($c -is [uint32] -and $c -ne 0) { '0x{0:x}' -f $c } elseif ($c -eq 'self') { 'self (leaf is the parent)' } else { 'non-exe' }
      $callee[$k] = 1 + [int]$callee[$k]
      $cl = if ($i + 1 -lt $fn.Count -and $fn[$i + 1] -ne 0) { '0x{0:x}' -f $fn[$i + 1] } else { 'non-exe/none' }; $caller[$cl] = 1 + [int]$caller[$cl]
      $lf = if ($fn[0] -ne 0) { '0x{0:x}' -f $fn[0] } else { 'non-exe leaf' }; $leaf[$lf] = 1 + [int]$leaf[$lf]
    }
  }
}
"dumps >= $MinMs ms: $dumps; samples: $total; samples with 0x{0:x} on the stack: $hits" -f $parentRva
'--- direct callee of the parent (share of those samples)'
$callee.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $Top | ForEach-Object { '{0,-28} {1,5}  {2,5:0.0} %' -f $_.Key, $_.Value, (100.0 * $_.Value / [math]::Max(1, $hits)) }
'--- leaf function (top of stack)'
$leaf.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $Top | ForEach-Object { '{0,-28} {1,5}  {2,5:0.0} %' -f $_.Key, $_.Value, (100.0 * $_.Value / [math]::Max(1, $hits)) }
'--- caller of the parent (frame above it)'
$caller.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $Top | ForEach-Object { '{0,-28} {1,5}  {2,5:0.0} %' -f $_.Key, $_.Value, (100.0 * $_.Value / [math]::Max(1, $hits)) }
