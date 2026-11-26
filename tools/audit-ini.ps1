<#
  Audits an engine-ini "optimization" pack against the real 2.5 engine options.

  For every key the pack sets it reports:
    DEAD     the option does not exist in this game version -> the line does nothing
    NO-OP    the value equals the game's default -> the line does nothing
    CHANGED  a real change, with direction (on->off, higher, lower, x-fold) and a risk note when a known pattern applies
  plus any measured Liveness/Cost already recorded in data\atlas-2.5.csv.

  Input: an .ini file, a folder (all .ini inside), or an archive (.zip/.rar/.7z, extracted read-only to a temp folder).

  Usage:
    .\audit-ini.ps1 -Path "..\mods\Some Pack.zip"
    .\audit-ini.ps1 -Path "..\mods\Some Pack.zip" -Report ..\docs\audits\some-pack.md -Title "Some Pack v1.0 (Nexus 1234)"
#>
param(
  [Parameter(Mandatory)][string]$Path,
  [string]$Report,
  [string]$Title,
  [string]$Dump  = (Join-Path $PSScriptRoot '..\data\gameoptions-2.5.txt'),
  [string]$Atlas = (Join-Path $PSScriptRoot '..\data\atlas-2.5.csv')
)
$ErrorActionPreference = 'Stop'

# ---------- reference data ----------
$defaults = @{}; $lowerMap = @{}; $truncated = @()
Get-Content $Dump | Select-Object -Skip 1 | ForEach-Object {
  $kv = $_ -split ' = ', 2
  if ($kv.Count -eq 2) { $defaults[$kv[0].Trim()] = $kv[1].Trim(); $lowerMap[$kv[0].Trim().ToLower()] = $kv[0].Trim() }
  elseif ($_.Trim()) { $truncated += $_.Trim() }   # a dump line cut off in the CET log: name prefix only
}
$atlas = @{}
if (Test-Path $Atlas) { Import-Csv $Atlas | ForEach-Object { $atlas[$_.Key] = $_ } }

# ---------- collect ini files ----------
$tmp = $null
$item = Get-Item $Path
if ($item.PSIsContainer) {
  $scanRoot = $item.FullName
  $inis = Get-ChildItem $item.FullName -Recurse -Filter *.ini
} elseif ($item.Extension -in '.zip', '.rar', '.7z') {
  $tmp = Join-Path ([IO.Path]::GetTempPath()) ("sandevistan-audit-" + [guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory $tmp | Out-Null
  & "$env:SystemRoot\System32\tar.exe" -xf $item.FullName -C $tmp
  if ($LASTEXITCODE -ne 0) { throw "could not extract $($item.Name)" }
  $scanRoot = (Get-Item $tmp).FullName
  $inis = Get-ChildItem $tmp -Recurse -Filter *.ini
} else {
  $scanRoot = $item.DirectoryName
  $inis = @($item)
}
function Get-RelPath($f) { $p = $f.FullName; if ($p.StartsWith($scanRoot)) { $p.Substring($scanRoot.Length).TrimStart('\', '/') -replace '\\', '/' } else { $f.Name } }
if (-not $inis) { throw "no .ini files found in $Path" }

# ---------- helpers ----------
function ConvertTo-Num($s) { $d = 0.0; if ([double]::TryParse($s, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$d)) { return $d } return $null }
function Normalize($s) { $t = "$s".Trim().Trim('"').Trim("'"); if ($t -match '^(?i)(true|false)$') { return $t.ToLower() } return $t }

function Get-Risk([string]$key, $defNum, $newNum, [string]$def, [string]$new) {
  $name = $key.Substring($key.LastIndexOf('/') + 1)
  $haveNums = ($newNum -ne $null -and $defNum -ne $null)
  if ($key -like 'Editor/*') { return "Editor/ prefix: unverified whether the game reads it outside CDPR's editor (some Editor/* keys, e.g. RT denoiser settings, are live)" }
  if ($haveNums -and $newNum -lt 0 -and $defNum -ge 0) { return "set to $newNum (negative values often mean 'auto/unlimited' in this engine; meaning unverified)" }
  if ($name -like 'TimeLimit*' -and $haveNums -and $newNum -ge 100) { return 'removes the per-frame time budget: streaming work can take whole frames (stutter risk)' }
  if ($name -like 'TimeLimit*' -and $haveNums -and $newNum -gt $defNum) { return ('raises the per-frame streaming time budget {0:0.##}x: more streaming work per frame (possible hitches)' -f ($newNum / $defNum)) }
  if ($name -like '*MaxNodesPerFrame*' -and $name -notlike 'Editor*' -and $haveNums -and $newNum -gt $defNum) {
    if ($newNum -ge 10000) { return 'effectively removes the per-frame streaming node cap (stutter risk)' }
    return ('raises the per-frame streaming node cap {0:0.##}x: more streaming work per frame (possible hitches)' -f ($newNum / $defNum))
  }
  # check NonLoadingThreads before LoadingThreads: "NonLoading" also ends in "LoadingThreads"
  if ($name -match 'NonLoadingThreads$' -and $haveNums) {
    if ($newNum -gt $defNum) { return 'reserves more threads away from loading: slower streaming, less contention with frame jobs' }
    return 'reserves fewer threads away from loading: faster streaming, more contention with frame jobs'
  }
  if ($name -match 'LoadingThreads$' -and $haveNums) {
    if ($newNum -lt $defNum) { return 'fewer resource-loading threads: slower streaming / more pop-in on multi-core CPUs' }
    return 'more resource-loading threads: faster streaming, more CPU contention (weak CPUs may hitch)'
  }
  if ($key -eq 'Crowd/UseFrustum' -and $new -eq 'false') { return 'turns off view-based crowd culling: likely more CPU work' }
  if ($key -like 'Developer/FeatureToggles/*' -and $def -eq 'true' -and $new -eq 'false') { return 'disables a render feature: visible change, GPU saving' }
  if ($key -match '^(CrowdMovement|Crowd|Crowds|AI|Traffic)/' -and $haveNums) { return 'changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured)' }
  if ($key -match '^(Streaming|LevelOfDetail)/' -and $name -match '(Distance|Radius)' -and $haveNums) {
    if ($newNum -gt $defNum) { return 'keeps/draws more of the world loaded: more memory and VRAM' } else { return 'keeps/draws less of the world loaded: possible pop-in' }
  }
  if ($name -match 'SingleThread' -and $new -eq 'true') { return 'forces single-threaded work' }
  return ''
}

# ---------- parse + classify ----------
$results = foreach ($ini in $inis) {
  $section = ''
  $ln = 0
  foreach ($raw in [IO.File]::ReadAllLines($ini.FullName)) {
    $ln++
    $line = ($raw -replace '\s*[;#].*$', '').Trim()
    if (-not $line) { continue }
    if ($line -match '^\[(.+)\]$') { $section = $Matches[1].Trim(); continue }
    if ($line -notmatch '^([^=]+?)\s*=\s*(.*)$') { continue }
    $k = $Matches[1].Trim(); $v = Normalize $Matches[2]
    $full = if ($section) { "$section/$k" } else { $k }

    $status = ''; $change = ''; $risk = ''; $def = ''
    $real = $full
    if ($defaults.ContainsKey($full)) { $def = $defaults[$full] }
    elseif ($lowerMap.ContainsKey($full.ToLower())) { $real = $lowerMap[$full.ToLower()]; $def = $defaults[$real]; $change = "(case differs from engine name $real) " }
    elseif ($truncated | Where-Object { $full.StartsWith($_) }) { $status = 'UNVERIFIED'; $change = 'name matches an entry truncated in the option dump; existence unconfirmed' }
    else {
      $status = 'DEAD'
      $sec = $full.Substring(0, [math]::Max(0, $full.LastIndexOf('/')))
      if ($defaults.Keys | Where-Object { $_.StartsWith("$full/") } | Select-Object -First 1) { $change = "'$full' is a section, not an option (did the author mean e.g. $full/Enable?)" }
      elseif ($sec -and -not ($defaults.Keys | Where-Object { $_.StartsWith("$sec/") } | Select-Object -First 1)) { $change = "section [$sec] does not exist either" }
    }

    if (-not $status) {
      $dn = ConvertTo-Num $def; $vn = ConvertTo-Num $v
      $same = if ($dn -ne $null -and $vn -ne $null) { [math]::Abs($dn - $vn) -lt 1e-6 } else { (Normalize $def) -eq $v }
      if ($same) { $status = 'NO-OP'; $change += 'same as default' }
      else {
        $status = 'CHANGED'
        if ($dn -ne $null -and $vn -ne $null) {
          $dir = if ($vn -gt $dn) { 'higher' } else { 'lower' }
          $ratio = if ($dn -ne 0) { ' ({0:0.##}x)' -f ($vn / $dn) } else { '' }
          $change += "$def -> $v, $dir$ratio"
        } else { $change += "$def -> $v" }
        $risk = Get-Risk $real $dn $vn (Normalize $def) $v
      }
    }
    $a = $atlas[$real]
    [pscustomobject][ordered]@{
      File     = Get-RelPath $ini
      Line     = $ln
      Key      = $full
      Value    = $v
      Default  = $def
      Status   = $status
      Change   = $change
      Risk     = $risk
      Measured = if ($a -and $a.Liveness -and $a.Liveness -ne 'unknown') { "$($a.Liveness) $($a.CostAvgPct)".Trim() } else { '' }
    }
  }
}
if ($tmp) { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }

# ---------- output ----------
$n = @($results).Count
$dead = @($results | Where-Object Status -eq 'DEAD').Count
$noop = @($results | Where-Object Status -eq 'NO-OP').Count
$chg  = @($results | Where-Object Status -eq 'CHANGED').Count
$unv  = @($results | Where-Object Status -eq 'UNVERIFIED').Count
$risky = @($results | Where-Object { $_.Risk -match 'stutter|hitch|slower|single|more CPU|pop-in|more memory|contention' }).Count
$summary = "{0} keys: {1} DEAD (not in 2.5), {2} NO-OP (= default), {3} CHANGED ({4} with a performance-risk note)" -f $n, $dead, $noop, $chg, $risky
if ($unv) { $summary += ", $unv UNVERIFIED" }

$summary
$results | Format-Table Status, Key, Change -AutoSize
if (-not $Report) { "(add -Report <file.md> for the full table with risk notes)" }

if ($Report) {
  New-Item -ItemType Directory -Force (Split-Path $Report) | Out-Null
  $name = if ($Title) { $Title } else { Split-Path $Path -Leaf }
  $md = @()
  $md += "# Audit: $name"
  $md += ""
  $md += "Checked against the Cyberpunk 2077 **2.5** engine option dump (``data/gameoptions-2.5.txt``) by ``tools/audit-ini.ps1`` on $(Get-Date -Format 'yyyy-MM-dd')."
  $md += "This audit is static: it shows whether each line *can* do anything and what it changes. It does not measure fps."
  $md += ""
  $md += "**$summary**"
  $files = @($results | Select-Object -ExpandProperty File -Unique)
  if ($files.Count -gt 1) {
    $md += ""
    $md += "Per file:"
    $md += ""
    foreach ($fname in $files) {
      $fr = @($results | Where-Object File -eq $fname)
      $md += "- ``{0}``: {1} keys, {2} DEAD, {3} NO-OP, {4} CHANGED" -f $fname, $fr.Count, @($fr | Where-Object Status -eq 'DEAD').Count, @($fr | Where-Object Status -eq 'NO-OP').Count, @($fr | Where-Object Status -eq 'CHANGED').Count
    }
  }
  $md += ""
  if ($files.Count -gt 1) {
    $md += "| File | Status | Key | Change | Risk / note |"
    $md += "|---|---|---|---|---|"
    foreach ($r in $results) { $md += "| {0} | {1} | ``{2}`` | {3} | {4} |" -f ($r.File -replace '\|', '/'), $r.Status, $r.Key, ($r.Change -replace '\|', '/'), ($r.Risk -replace '\|', '/') }
  } else {
    $md += "| Status | Key | Change | Risk / note |"
    $md += "|---|---|---|---|"
    foreach ($r in $results) { $md += "| {0} | ``{1}`` | {2} | {3} |" -f $r.Status, $r.Key, ($r.Change -replace '\|', '/'), ($r.Risk -replace '\|', '/') }
  }
  $md += ""
  $md += "Status meanings:"
  $md += ""
  $md += "- **DEAD:** the option is not in this game version, so the line is ignored."
  $md += "- **NO-OP:** the value is the same as the game's default."
  $md += "- **CHANGED:** a real change. Risk notes are heuristics based on names and values, not measurements."
  $md += "- **UNVERIFIED:** the option dump could not confirm the name."
  $md += ""
  $md += "Duplicate keys within one file: the engine probably keeps the last value, which is unverified."
  [IO.File]::WriteAllLines($Report, [string[]]$md, (New-Object System.Text.UTF8Encoding($false)))
  "report: $Report"
}
