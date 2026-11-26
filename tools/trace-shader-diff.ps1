<#
  Compares two profiled Nsight GPU Traces (taken with sweep.ps1 -TraceProfiler) shader by shader, matched by shader hash,
  through the Nsight MCP server (tools/ngfx-mcp.ps1; start ngfx-mcp.exe first).
  Per shader: estimated ms per frame = samplePercent/100 x (GPU action time per frame of that trace), where action time
  = sum of all action durations on all queues / frames. This is an estimate (samples are SM-time shares), good for
  comparing the same shader across two traces, not an exact per-pass timing.
  Use: which shaders keep their cost when the render resolution drops (resolution-independent work), which scale.
  Usage: .\trace-shader-diff.ps1 -A <baseline.ngfx-gputrace> -B <variant.ngfx-gputrace> [-Top 25] [-OutFile x.md]
#>
param([Parameter(Mandatory)][string]$A, [Parameter(Mandatory)][string]$B, [int]$Top = 25, [string]$OutFile)
$ErrorActionPreference = 'Stop'
$mcp = Join-Path $PSScriptRoot 'ngfx-mcp.ps1'
function Invoke-Mcp([string]$tool, [hashtable]$a) { ((& $mcp -Tool $tool -Arguments $a) | Out-String) | ConvertFrom-Json }
& $mcp -Init | Out-Null

function Get-TraceData([string]$path) {
  $o = Invoke-Mcp 'ngfx_open_artifact' @{ path = $path }
  $id = $o.artifact.artifactId
  $act = Invoke-Mcp 'ngfx_query' @{ artifactId = $id; from = 'actions'; select = @('queue', 'action.kind', 'duration_us'); limit = 20000 }
  $fr = (Invoke-Mcp 'ngfx_describe_artifact' @{ artifactId = $id }).entityCounts.frames
  $gpuUs = ($act.rows | ForEach-Object { [double]$_[2] } | Measure-Object -Sum).Sum
  $byKind = $act.rows | Group-Object { "$($_[0])|$($_[1])" } | ForEach-Object { [pscustomobject]@{ K = $_.Name; Ms = (($_.Group | ForEach-Object { [double]$_[2] } | Measure-Object -Sum).Sum / 1000 / $fr); N = [math]::Round($_.Count / $fr) } }
  $sp = Invoke-Mcp 'ngfx_query' @{ artifactId = $id; from = 'shader_profiler'; select = @('shader', 'shaderStage', 'shaderHash', 'samplePercent', 'dominantStalls'); limit = 2000 }
  $perFrameMs = $gpuUs / 1000 / $fr
  $sh = @{}
  foreach ($r in $sp.rows) {
    $key = if ($r[2]) { $r[2] } else { "$($r[0])/$($r[1])" }   # the NVIDIA SDK (DLSS) row has no hash
    $ms = [double]$r[3] / 100 * $perFrameMs
    $st = (@($r[4]) | ForEach-Object { if ($_ -is [string]) { $_ } else { ($_.PSObject.Properties | Select-Object -First 1).Value } }) -join ', '
    if ($sh.ContainsKey($key)) { $sh[$key].Ms += $ms } else { $sh[$key] = [pscustomobject]@{ Key = $key; Stage = $r[1]; Ms = $ms; Stalls = $st } }
  }
  [pscustomobject]@{ Frames = $fr; FrameMs = $perFrameMs; Kinds = $byKind; Shaders = $sh }
}

$da = Get-TraceData $A; $db = Get-TraceData $B
$lines = @()
$lines += "# Shader diff: A = $(Split-Path $A -Leaf), B = $(Split-Path $B -Leaf)"
$lines += ''
$lines += ('GPU action time per frame: A {0:0.00} ms ({1} frames), B {2:0.00} ms ({3} frames)' -f $da.FrameMs, $da.Frames, $db.FrameMs, $db.Frames)
$lines += ''
$lines += '| queue / kind | A ms/frame | B ms/frame | A count | B count |'
$lines += '|---|---:|---:|---:|---:|'
foreach ($k in (@($da.Kinds.K) + @($db.Kinds.K) | Select-Object -Unique)) {
  $x = $da.Kinds | Where-Object K -eq $k; $y = $db.Kinds | Where-Object K -eq $k
  $lines += ('| {0} | {1:0.00} | {2:0.00} | {3} | {4} |' -f $k, $(if ($x) { $x.Ms } else { 0 }), $(if ($y) { $y.Ms } else { 0 }), $(if ($x) { $x.N } else { 0 }), $(if ($y) { $y.N } else { 0 }))
}
$lines += ''
$lines += "Top $Top shaders by estimated ms in A; ratio B/A near 1 = resolution-independent, near the pixel ratio = scales with pixels."
$lines += ''
$lines += '| shader (hash) | stage | A ms | B ms | B/A | A stalls |'
$lines += '|---|---|---:|---:|---:|---|'
$keys = $da.Shaders.Values | Sort-Object Ms -Descending | Select-Object -First $Top
foreach ($s in $keys) {
  $hit = $db.Shaders[$s.Key]; $bm = if ($hit) { [double]$hit.Ms } else { 0.0 }   # not $b: PowerShell names are case-insensitive and $B is the trace path
  $lines += ('| {0} | {1} | {2:0.000} | {3:0.000} | {4:0.00} | {5} |' -f $s.Key, $s.Stage, $s.Ms, $bm, $(if ($s.Ms -gt 0) { $bm / $s.Ms } else { 0 }), $s.Stalls)
}
$inBoth = @($da.Shaders.Keys | Where-Object { $db.Shaders.ContainsKey($_) })
$fixedA = ($inBoth | ForEach-Object { $x = $da.Shaders[$_].Ms; $y = $db.Shaders[$_].Ms; if ($x -gt 0 -and ($y / $x) -ge 0.85) { $x } } | Measure-Object -Sum).Sum
$lines += ''
$lines += ('Shaders in both traces: {0}. Estimated A time in shaders that keep >= 85 % of their cost in B: {1:0.00} ms/frame.' -f $inBoth.Count, $fixedA)
if ($OutFile) { $lines | Set-Content $OutFile -Encoding utf8 }
$lines
