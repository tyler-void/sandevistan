<#
  Logs GPU load/clocks/power/temp/VRAM once per second while Cyberpunk2077.exe is running.
  Pair with bench-report.ps1 -GpuLog to see what the GPU did during each benchmark run.

  Usage: .\gpu-logger.ps1 [-Minutes 45] [-Out ..\logs\gpu_log.csv]
#>
param(
  [int]$Minutes = 45,
  [string]$Out = (Join-Path $PSScriptRoot '..\logs\gpu_log.csv')
)
New-Item -ItemType Directory -Force (Split-Path $Out) | Out-Null
if (-not (Test-Path $Out)) {
  "timestamp,util_pct,core_mhz,mem_mhz,power_w,temp_c,vram_mib,sw_power_cap,sw_thermal" | Set-Content -Path $Out -Encoding utf8
}
$end = (Get-Date).AddMinutes($Minutes)
while ((Get-Date) -lt $end) {
  if (-not (Get-Process -Name Cyberpunk2077 -ErrorAction SilentlyContinue)) { Start-Sleep -Seconds 2; continue }
  $line = nvidia-smi --query-gpu=timestamp,utilization.gpu,clocks.gr,clocks.mem,power.draw,temperature.gpu,memory.used,clocks_event_reasons.sw_power_cap,clocks_event_reasons.sw_thermal_slowdown --format=csv,noheader,nounits
  Add-Content -Path $Out -Value $line -Encoding utf8
  Start-Sleep -Milliseconds 1000
}
"logger finished: $Out"
