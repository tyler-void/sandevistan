<#
  NVIDIA's on-screen DLSS indicator (NGX debug overlay: DLSS version, preset letter, render/output resolution), so a
  screenshot shows which DLSS preset the game really runs. Registry value from NVIDIA's NGX documentation:
    HKLM\SOFTWARE\NVIDIA Corporation\Global\NGXCore  ShowDlssIndicator (DWORD), 0x400 = on for all apps, 0 = off.
  Elevated write (needs administrator rights); the value is read back to verify. Never leave it on for measured
  runs: it draws into the frame.
  Usage: .\dlss-indicator.ps1 -On | -Off | (no switch: show the current value)
#>
param([switch]$On, [switch]$Off)
$key = 'HKLM\SOFTWARE\NVIDIA Corporation\Global\NGXCore'
function Get-Indicator { $v = Get-ItemProperty -Path ('Registry::' + $key) -Name ShowDlssIndicator -ErrorAction SilentlyContinue; if ($v) { [int]$v.ShowDlssIndicator } else { $null } }
if ($On -or $Off) {
  $val = if ($On) { '0x400' } else { '0' }
  $p = Start-Process reg.exe -ArgumentList @('add', "`"$key`"", '/v', 'ShowDlssIndicator', '/t', 'REG_DWORD', '/d', $val, '/f') -Verb RunAs -Wait -PassThru -WindowStyle Hidden
  if ($p.ExitCode -ne 0) { throw "reg add failed ($($p.ExitCode))" }
}
$now = Get-Indicator
"ShowDlssIndicator = $(if ($now -eq $null) { '(not set)' } else { '0x{0:X}' -f $now })"
if ($On -and $now -ne 0x400) { throw 'indicator not on after write' }
if ($Off -and $now -ne 0) { throw 'indicator not off after write' }
