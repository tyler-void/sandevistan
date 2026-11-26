<#
  Visual cost per sweep variant: NVIDIA FLIP (perceptual error, BSD-3, v1.7 built locally) between the pass-1
  baseline and variant screenshots of each variant.

  - Crops the 3D scene, excluding the HUD regions (perf_lab overlay, minimap/quest, hotkeys, ammo), which change between shots.
  - Viewing conditions: 34" 3440x1440 ultrawide (~0.80 m wide) seen from ~0.7 m.
  - Placebo pairs (value == current) give the noise floor (NPC motion, weapon sway, JPEG).
  Writes flip.csv into the run folder. sweep-report.ps1 picks it up when present.
#>
param(
  [Parameter(Mandatory)][string]$RunDir,
  [string]$ShotDir,
  [string]$Flip = "$env:USERPROFILE\Tools\flip-d3ab02a\flip.exe",
  [double]$MonitorDistance = 0.7, [double]$MonitorWidth = 0.80
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$root = Split-Path $PSScriptRoot -Parent
$runId = Split-Path $RunDir -Leaf
if (-not $ShotDir) { $ShotDir = Join-Path $root "logs\sweeps\$runId" }
if (-not (Test-Path $Flip)) { throw "flip.exe not found at $Flip" }
$tmp = Join-Path $env:TEMP "flip-$runId"; New-Item -ItemType Directory -Force $tmp | Out-Null

# scene crop as fractions of the frame (excludes top-left overlay, top-right minimap/quest, bottom HUD rows)
$cx0 = 0.12; $cx1 = 0.80; $cy0 = 0.10; $cy1 = 0.82
function Convert-Crop([string]$src, [string]$dst) {
  $img = [System.Drawing.Image]::FromFile($src)
  try {
    $r = New-Object System.Drawing.Rectangle ([int]($img.Width * $cx0)), ([int]($img.Height * $cy0)), ([int]($img.Width * ($cx1 - $cx0))), ([int]($img.Height * ($cy1 - $cy0)))
    $bmp = New-Object System.Drawing.Bitmap $r.Width, $r.Height
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.DrawImage($img, (New-Object System.Drawing.Rectangle 0, 0, $r.Width, $r.Height), $r, [System.Drawing.GraphicsUnit]::Pixel)
    $g.Dispose(); $bmp.Save($dst, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
    return $img.Width
  } finally { $img.Dispose() }
}

$rows = @()
$variants = Get-ChildItem $ShotDir -Filter '*p1_*_variant_*.*' | Sort-Object Name
foreach ($v in $variants) {
  $b = Join-Path $ShotDir ($v.Name -replace '_variant_', '_baseline_')
  if (-not (Test-Path $b)) { continue }
  $tag = [IO.Path]::GetFileNameWithoutExtension($v.Name)
  $bp = Join-Path $tmp "$tag.ref.png"; $vp = Join-Path $tmp "$tag.test.png"
  $w = Convert-Crop $b $bp; [void](Convert-Crop $v.FullName $vp)
  $out = & $Flip -r $bp -t $vp -vc $MonitorDistance $MonitorWidth $w -v 2 -nexm -nerm 2>&1 | Out-String
  $mean = $null; if ($out -match 'Mean:\s*([0-9.eE+-]+)') { $mean = [double]$Matches[1] }
  $p95 = $null; if ($out -match 'Weighted median:\s*([0-9.eE+-]+)') { $p95 = [double]$Matches[1] }
  if ($mean -eq $null) { Write-Warning "no FLIP mean for $tag :`n$out"; continue }
  $idx = if ($tag -match '^p1_(\d{3})_') { [int]$Matches[1] } else { -1 }
  $rows += [pscustomobject]@{ Idx = $idx; Tag = $tag; FlipMean = $mean; FlipWMedian = $p95 }
}
$rows | Export-Csv (Join-Path $RunDir 'flip.csv') -NoTypeInformation
$rows | Format-Table -AutoSize | Out-String
