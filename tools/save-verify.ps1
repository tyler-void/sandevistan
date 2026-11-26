<#
  Verifies every save a run wrote (save-writes.txt): each sav.dat must parse (header, chunk table, contiguous chunks,
  node table, trailer) and every LZ4 chunk must decode to exactly its table size (tools/save-nodes.ps1 -DumpNode).
  Used after autosave-fix runs (stress, fix A/B) as the structural integrity gate.
  Usage: .\save-verify.ps1 -RunDir data\sweeps\<run>
#>
param([Parameter(Mandatory)][string]$RunDir)
$ErrorActionPreference = 'Stop'
$saves = @(Get-Content (Join-Path $RunDir 'save-writes.txt') | Where-Object { $_ -match '\|sav\.dat\|' } | ForEach-Object { $c = $_.Split('|'); [pscustomobject]@{ Folder = $c[0]; T = [int64]$c[3] } } | Sort-Object T)
$ok = 0; $bad = 0
foreach ($s in $saves) {
  try {
    $o = & (Join-Path $PSScriptRoot 'save-nodes.ps1') -Save $s.Folder -Top 1 -DumpNode PersistencySystem2 -OutFile (Join-Path $env:TEMP "verify-$($s.Folder).bin") | Select-Object -Last 1
    $ok++; "OK   {0,-14} {1}" -f $s.Folder, ($o -replace 'written: .*$', '')
  } catch { $bad++; "FAIL {0,-14} {1}" -f $s.Folder, $_.Exception.Message }
}
"saves: $($saves.Count), structurally valid and fully decodable: $ok, failed: $bad"
