<#
  Gate for unattended runs: is it OK to launch the game right now?
  Prints one line "CLEAR ..." or "BLOCKED <reason>" and exits 0 (clear) or 1 (blocked).

  Blocked when:
    - queue\HALT exists (manual stop switch)
    - the user touched keyboard/mouse within -IdleMinutes (default 10)
    - a blocked process is running (games / anti-cheat clients the user plays, or Cyberpunk the user started)
#>
param(
  [int]$IdleMinutes = 10,
  [string[]]$BlockedProcesses = @('VALORANT-Win64-Shipping', 'VALORANT', 'Cyberpunk2077', 'LeagueClient', 'League of Legends', 'cs2', 'FortniteClient-Win64-Shipping', 'r5apex', 'GTA5', 'eldenring', 'Overwatch', 'destiny2', 'RainbowSix')
)
if (-not ('PresenceIdle' -as [type])) { Add-Type @"
using System; using System.Runtime.InteropServices;
public static class PresenceIdle {
  [StructLayout(LayoutKind.Sequential)] struct LASTINPUTINFO { public uint cbSize; public uint dwTime; }
  [DllImport("user32.dll")] static extern bool GetLastInputInfo(ref LASTINPUTINFO p);
  public static uint LastInputTick() { var l = new LASTINPUTINFO(); l.cbSize = (uint)Marshal.SizeOf(l); GetLastInputInfo(ref l); return l.dwTime; }
  public static double IdleSeconds() { return ((uint)Environment.TickCount - LastInputTick()) / 1000.0; }
}
"@ }

$root = Split-Path $PSScriptRoot -Parent
if (Test-Path (Join-Path $root 'queue\HALT')) { 'BLOCKED HALT file present (queue\HALT)'; exit 1 }

$running = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -in $BlockedProcesses } | Select-Object -ExpandProperty ProcessName -Unique
if ($running) { "BLOCKED process running: $($running -join ', ')"; exit 1 }

$idle = [PresenceIdle]::IdleSeconds()
if ($idle -lt $IdleMinutes * 60) { "BLOCKED user active {0:N0} s ago (need {1} min idle)" -f $idle, $IdleMinutes; exit 1 }

"CLEAR idle {0:N0} min, no blocked processes" -f ($idle / 60)
exit 0
