# Shared helper: full-screen JPEG capture (used by autobench.ps1 / sweep.ps1)
function Save-Screen([string]$path) {
  Add-Type -AssemblyName System.Windows.Forms, System.Drawing
  $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
  $gfx = [System.Drawing.Graphics]::FromImage($bmp)
  try {
    $gfx.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
    $fmt = if ($path -match '.png$') { [System.Drawing.Imaging.ImageFormat]::Png } else { [System.Drawing.Imaging.ImageFormat]::Jpeg }
    $bmp.Save($path, $fmt)
  } finally { $gfx.Dispose(); $bmp.Dispose() }
}
