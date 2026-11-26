<#
  One step of the unattended loop:
    1. presence gate (tools\presence.ps1) - if blocked, print "GATE BLOCKED ..." and exit 2
    2. take the first queue\batches.json entry with status "pending"; none -> print "QUEUE EMPTY", exit 3
    3. run it through autobench-batch.ps1 with the watchdog on
    4. mark it done / failed; if the user came back mid-run (ABORTED), put it back to pending
  Prints a final "RESULT <status> <batchId>" line followed by the batch summary.
#>
param([string]$Queue = (Join-Path $PSScriptRoot '..\queue\batches.json'))
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent

$gate = & (Join-Path $PSScriptRoot 'presence.ps1')
if ($LASTEXITCODE -ne 0) { "GATE $gate"; exit 2 }

# parameter form (not pipeline): PS 5.1 wraps a piped JSON array into one object
$parsed = ConvertFrom-Json (Get-Content $Queue -Raw)   # assign first: @(ConvertFrom-Json ...) nests the array
$items = @($parsed | ForEach-Object { $_ })
$next = $items | Where-Object { $_.status -eq 'pending' } | Select-Object -First 1
if (-not $next) { 'QUEUE EMPTY'; exit 3 }

function ConvertTo-Hash($o) { if ($null -eq $o) { return $null }; $h = @{}; foreach ($p in $o.PSObject.Properties) { $h[$p.Name] = $p.Value }; return $h }
function Save-Queue { (ConvertTo-Json -InputObject @($items) -Depth 8) | Set-Content $Queue -Encoding UTF8 }

$batchId = "$($next.id)-" + (Get-Date -Format 'yyyyMMdd-HHmm')
$next.status = 'running'
$next | Add-Member -NotePropertyName batchId -NotePropertyValue $batchId -Force
$next | Add-Member -NotePropertyName started -NotePropertyValue (Get-Date -Format 's') -Force
Save-Queue
"START $batchId : $($next.goal)"

$variants = @(foreach ($v in @($next.variants)) {
  $h = @{ Label = $v.label }
  if ($v.settings)      { $h.Settings      = ConvertTo-Hash $v.settings }
  if ($v.engineOptions) { $h.EngineOptions = ConvertTo-Hash $v.engineOptions }
  if ($v.inject)        { $h.Inject        = (Join-Path $root $v.inject) }
  $h
})
$batchArgs = @{ Name = $next.id; Repeats = [int]$next.repeats; Variants = $variants; BatchId = $batchId; Watchdog = $true }
if ($next.shots) { $batchArgs.Shots = $true }

$out = & (Join-Path $PSScriptRoot 'autobench-batch.ps1') @batchArgs 2>&1 | ForEach-Object { "$_" }
$out | Select-Object -Last 40

$stopped = $out | Where-Object { $_ -match 'STOPPED at run' } | Select-Object -First 1
$status = if (-not $stopped) { 'done' } elseif ($stopped -match 'ABORTED') { 'pending' } else { 'failed' }
$next.status = $status
$next | Add-Member -NotePropertyName finished -NotePropertyValue (Get-Date -Format 's') -Force
$next | Add-Member -NotePropertyName note -NotePropertyValue ([string]$stopped) -Force
Save-Queue
"RESULT $status $batchId"
