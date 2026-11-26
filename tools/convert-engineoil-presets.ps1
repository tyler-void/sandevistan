<#
  Converts Engine Oil (Nexus 23394, CET mod) presets into plain engine-ini files so tools\audit-ini.ps1 can audit them.

  Engine Oil applies options at runtime through CET GameOptions:
    - presets.json        preset -> short option names + a timing profile name
    - expert_options.lua  short name -> ini_section / ini_key / ini_type
    - timings.json        timing profile -> Streaming/TimeLimit* values
    - enforce.ini         applied on every launch regardless of preset
  Output: one preset-<NAME>.ini per preset, plus always-enforce.ini and bootstrap.ini.

  Usage:
    .\convert-engineoil-presets.ps1 -Source <extracted Engine Oil folder> -Out <empty folder>
    .\audit-ini.ps1 -Path <Out> -Report ..\docs\audits\engine-oil-23394.md -Title "Engine Oil 4.06.00 ..."
#>
param(
  [Parameter(Mandatory)][string]$Source,
  [Parameter(Mandatory)][string]$Out
)
$ErrorActionPreference = 'Stop'
if (Test-Path $Out) { if (Get-ChildItem $Out) { throw "$Out is not empty" } } else { New-Item -ItemType Directory $Out | Out-Null }

$modDir = (Get-ChildItem $Source -Recurse -Filter expert_options.lua | Select-Object -First 1).DirectoryName
if (-not $modDir) { throw "expert_options.lua not found under $Source" }

$lua = Get-Content (Join-Path $modDir 'expert_options.lua') -Raw
$map = @{}
foreach ($chunk in ($lua -split '(?=\bkey\s*=\s*")')) {
  $k = [regex]::Match($chunk, '^key\s*=\s*"(\w+)"').Groups[1].Value
  $m = [regex]::Match($chunk, 'ini_section\s*=\s*"([^"]+)"\s*,\s*ini_key\s*=\s*"([^"]+)"\s*,\s*ini_type\s*=\s*"([^"]+)"')
  if ($k -and $m.Success) { $map[$k] = @{ Section = $m.Groups[1].Value; Key = $m.Groups[2].Value; Type = $m.Groups[3].Value } }
}

$presets = (Get-Content (Join-Path $modDir 'presets.json') -Raw | ConvertFrom-Json).presets
$timings = (Get-Content (Join-Path $modDir 'timings.json') -Raw | ConvertFrom-Json).profiles
$unmapped = @{}
foreach ($pn in $presets.PSObject.Properties.Name) {
  $vals = $presets.$pn.values
  $bySec = [ordered]@{}
  foreach ($p in $vals.PSObject.Properties) {
    if ($p.Name -in 'activeUIMode', 'activeConfigurationMode', 'selectedPreset') { continue }
    if ($p.Name -eq 'TimingPreset') {
      foreach ($t in $timings.($p.Value).values.PSObject.Properties) {
        if (-not $bySec.Contains('Streaming')) { $bySec['Streaming'] = @() }
        $bySec['Streaming'] += "$($t.Name) = $($t.Value)"
      }
      continue
    }
    $d = $map[$p.Name]
    if (-not $d) { $unmapped[$p.Name] = $true; continue }
    $v = $p.Value
    if ($d.Type -eq 'bool_to_int') { $v = if ($v) { 1 } else { 0 } }
    elseif ($v -is [bool]) { $v = $v.ToString().ToLower() }
    if (-not $bySec.Contains($d.Section)) { $bySec[$d.Section] = @() }
    $bySec[$d.Section] += "$($d.Key) = $v"
  }
  $lines = @("; Engine Oil preset '$pn' (timing profile $($vals.TimingPreset)) - converted from presets.json for auditing")
  foreach ($s in $bySec.Keys) { $lines += ''; $lines += "[$s]"; $lines += $bySec[$s] }
  [IO.File]::WriteAllLines((Join-Path $Out "preset-$pn.ini"), [string[]]$lines)
}
Copy-Item (Join-Path $modDir 'enforce.ini') (Join-Path $Out 'always-enforce.ini')
$boot = Get-ChildItem $Source -Recurse -Filter '*botstrap*.ini' | Select-Object -First 1
if ($boot) { Copy-Item $boot.FullName (Join-Path $Out 'bootstrap.ini') }
"presets: $($presets.PSObject.Properties.Name -join ', ')  (mapped option names: $($map.Count))"
if ($unmapped.Count) { "WARNING unmapped preset fields: $(($unmapped.Keys) -join ', ')" }
