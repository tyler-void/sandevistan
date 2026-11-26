<#
  Safely edits Cyberpunk 2077's UserSettings.json (menu settings) while the game is closed.

  - Refuses to run while Cyberpunk2077.exe is running (the game overwrites the file on exit).
  - Backs up the file to ..\backups\ first.
  - string_list options: sets "value" AND "index", and checks the value is in the option's list.
  - bool options: sets "value" (true/false).
  - Edits text in place (keeps the game's formatting), validates JSON, re-reads and verifies.

  Usage:
    .\set-settings.ps1 -Set @{ CascadedShadowsResolution = 'High'; FilmGrain = $false }
    .\set-settings.ps1 -Set @{ ... } -WhatIf      # show what would change, write nothing
#>
param(
  [Parameter(Mandatory)][hashtable]$Set,
  [string]$BackupDir = (Join-Path $PSScriptRoot '..\backups'),
  [switch]$WhatIf,
  # runtime-populated lists (e.g. DLSS mode): the value list as the game itself reported it at runtime, read by the CET
  # mod into dlss-values.txt ("KEY|index=N|values=a,b,c"); used instead of refusing when options.json has no list
  [string]$RuntimeValues
)
$ErrorActionPreference = 'Stop'
$us = "$env:LOCALAPPDATA\CD Projekt Red\Cyberpunk 2077\UserSettings.json"

if (Get-Process -Name Cyberpunk2077 -ErrorAction SilentlyContinue) { throw "Cyberpunk2077 is running - close it first (it overwrites UserSettings.json on exit)." }

$bytes = [IO.File]::ReadAllBytes($us)
$hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
$raw = [IO.File]::ReadAllText($us)

foreach ($name in $Set.Keys) {
  $want = $Set[$name]
  $nameRx = '"name"\s*:\s*"' + [regex]::Escape($name) + '"'
  $n = [regex]::Matches($raw, $nameRx).Count
  # mirrored options (CrowdDensity is stored under /gameplay/performance AND /graphics/performance, same list, the game
  # keeps them equal): allowed only if every copy is a string_list with the identical value list; all copies are set
  if ($n -lt 1) { throw "$name not found in UserSettings.json" }
  if ($n -gt 1) {
    $copies = @([regex]::Matches($raw, '(?s)' + $nameRx + '[^{}]*\}') | ForEach-Object { $_.Value })
    $lists = @($copies | ForEach-Object { if ($_ -match '"type"\s*:\s*"(string_list|name_list)"' -and $_ -match '"values"\s*:\s*\[([^\]]*)\]') { $Matches[1] -replace '\s', '' } else { '<not a stored string_list>' } } | Select-Object -Unique)
    if ($copies.Count -ne $n -or $lists.Count -ne 1 -or $lists[0] -eq '<not a stored string_list>') { throw "$name appears $n times in UserSettings.json and the copies differ - refusing to guess which one." }
  }

  $type = [regex]::Match($raw, '(?s)' + $nameRx + '\s*,\s*"type"\s*:\s*"([^"]+)"').Groups[1].Value
  switch ($type) {
    'bool' {
      if ($want -isnot [bool]) { throw "$name is a bool option; pass `$true or `$false." }
      $rx = [regex]('(?s)(' + $nameRx + '\s*,\s*"type"\s*:\s*"bool"\s*,\s*"value"\s*:\s*)(true|false)')
      $m = $rx.Match($raw)
      if (-not $m.Success) { throw "could not locate value for $name" }
      $old = $m.Groups[2].Value
      $newVal = $want.ToString().ToLower()
      $raw = $raw.Substring(0, $m.Index) + $m.Groups[1].Value + $newVal + $raw.Substring($m.Index + $m.Length)
      "{0,-30} {1,-8} -> {2}" -f $name, $old, $newVal
    }
    { $_ -in 'string_list', 'name_list' } {   # name_list (e.g. CrowdDensity) is stored like string_list: value + index + values
      # the option object runs from its name to the closing brace; dynamic options (e.g. DLSS mode) have no "values" array
      $all = @([regex]::Matches($raw, '(?s)' + $nameRx + '[^{}]*\}'))
      if ($all.Count -lt 1) { throw "option block not found: $name" }
      $m = $all[0]
      $vm = [regex]::Match($m.Value, '"values"\s*:\s*\[(?<vals>[^\]]*)\]')
      $vals = if ($vm.Success) { [regex]::Matches($vm.Groups['vals'].Value, '"([^"]*)"') | ForEach-Object { $_.Groups[1].Value } } else { $null }
      if (-not $vals -and $RuntimeValues -and (Test-Path $RuntimeValues)) {
        $rl = Get-Content $RuntimeValues | Where-Object { $_ -like "$name|*" } | Select-Object -First 1
        if ($rl) { $vals = ($rl -split '\|values=', 2)[1].Split(',') }
      }
      if (-not $vals) { throw "$name has no stored value list (runtime-populated): pass -RuntimeValues with the list the game reported (sweep.ps1 collects dlss-values.txt)." }
      $idx = [array]::IndexOf([string[]]$vals, [string]$want)
      if ($idx -lt 0) { throw "$name does not allow '$want' (allowed: $($vals -join ', '))" }
      for ($ci = $all.Count - 1; $ci -ge 0; $ci--) {   # from the end, so earlier offsets stay valid
        $mm = $all[$ci]; $block = $mm.Value
        $old = [regex]::Match($block, '"value"\s*:\s*"([^"]*)"').Groups[1].Value
        $new = [regex]::Replace($block, '("value"\s*:\s*)"[^"]*"', ('${1}"' + $want + '"'), 1)
        $new = [regex]::Replace($new, '("index"\s*:\s*)\d+', ('${1}' + $idx), 1)
        $raw = $raw.Substring(0, $mm.Index) + $new + $raw.Substring($mm.Index + $mm.Length)
        "{0,-30} {1,-8} -> {2} (index {3}){4}" -f $name, $old, $want, $idx, $(if ($all.Count -gt 1) { " [copy $($ci + 1)/$($all.Count)]" } else { '' })
      }
    }
    default { throw "$name has type '$type' - not supported by this script." }
  }
}

$null = $raw | ConvertFrom-Json   # validate before writing
if ($WhatIf) { "WhatIf: nothing written."; return }

New-Item -ItemType Directory -Force $BackupDir | Out-Null
$bk = Join-Path $BackupDir ("UserSettings.{0}.json" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
Copy-Item $us $bk
[IO.File]::WriteAllText($us, $raw, (New-Object System.Text.UTF8Encoding($hasBom)))
"backup: $bk"

# verify
$j = Get-Content $us -Raw | ConvertFrom-Json
foreach ($name in $Set.Keys) {
  foreach ($o in @($j.data.options | Where-Object name -eq $name)) {
  $ok = if ($o.type -eq 'bool') { [bool]$o.value -eq [bool]$Set[$name] }
        elseif ($o.values) { ($o.value -eq $Set[$name]) -and ($o.values[$o.index] -eq $Set[$name]) }
        else {   # dynamic option (no stored list): value must match and the index must be its position in the runtime list
          $rl = if ($RuntimeValues -and (Test-Path $RuntimeValues)) { Get-Content $RuntimeValues | Where-Object { $_ -like "$name|*" } | Select-Object -First 1 } else { $null }
          $rv = if ($rl) { ($rl -split '\|values=', 2)[1].Split(',') } else { @() }
          ($o.value -eq $Set[$name]) -and ($rv.Count -gt $o.index) -and ($rv[$o.index] -eq $Set[$name]) }
  "verify {0,-30} {1}" -f $name, $(if ($ok) { 'OK' } else { 'MISMATCH' })
  }
}
