<#
  Fix A validation: compares the CommunitySystem node of consecutive forced saves from a savestall run made with
  -SaveFix ... -FixAB (fix A off/off/on/on/off/on, world slowed by time dilation).
  Saves are matched to cycles by write time (save-writes.txt, sav.dat lines in time order = cycles 1..N).
  For each consecutive pair: node sizes and the number of differing bytes.
  Natural drift = off/off pairs; fix A passes when on/on and off/on pairs are no more different than off/off.
  Usage: .\fixa-compare.ps1 -RunDir data\sweeps\<run> [-Node CommunitySystem]
#>
param([Parameter(Mandatory)][string]$RunDir, [string]$Node = 'CommunitySystem')
$ErrorActionPreference = 'Stop'
$sd = "$env:USERPROFILE\Saved Games\CD Projekt Red\Cyberpunk 2077"
$state = @('off', 'off', 'on', 'on', 'off', 'on')
$saves = @(Get-Content (Join-Path $RunDir 'save-writes.txt') | Where-Object { $_ -match '\|sav\.dat\|' } | ForEach-Object { $c = $_.Split('|'); [pscustomobject]@{ Folder = $c[0]; T = [int64]$c[3] } } | Sort-Object T)
if ($saves.Count -lt 2) { throw "need at least 2 saves, found $($saves.Count)" }
$tmp = Join-Path $env:TEMP 'fixa-compare'; New-Item -ItemType Directory -Force $tmp | Out-Null
$blobs = for ($i = 0; $i -lt $saves.Count; $i++) {
  $out = Join-Path $tmp ("{0}-{1}.bin" -f $i, $saves[$i].Folder)
  & (Join-Path $PSScriptRoot 'save-nodes.ps1') -Save $saves[$i].Folder -Top 1 -DumpNode $Node -OutFile $out | Out-Null
  [pscustomobject]@{ Cycle = $i + 1; Fix = $(if ($i -lt $state.Count) { $state[$i] } else { '?' }); Folder = $saves[$i].Folder; Bytes = [IO.File]::ReadAllBytes($out) }
}
"$Node per save:"
$blobs | ForEach-Object { "  cycle {0} fix A {1,-3} {2,-12} {3} bytes" -f $_.Cycle, $_.Fix, $_.Folder, $_.Bytes.Length }
''
'consecutive pairs:'
for ($i = 1; $i -lt $blobs.Count; $i++) {
  $a = $blobs[$i - 1].Bytes; $b = $blobs[$i].Bytes; $n = [math]::Min($a.Length, $b.Length); $diff = 0
  for ($k = 0; $k -lt $n; $k++) { if ($a[$k] -ne $b[$k]) { $diff++ } }
  $diff += [math]::Abs($a.Length - $b.Length)
  "  cycle {0}->{1} ({2}/{3}): sizes {4} / {5}, differing bytes {6}{7}" -f $blobs[$i - 1].Cycle, $blobs[$i].Cycle, $blobs[$i - 1].Fix, $blobs[$i].Fix, $a.Length, $b.Length, $diff, $(if ($diff -eq 0) { '  IDENTICAL' } else { '' })
}
