# The dimensional rift's shape for the hidden door (the user, 2026-11-28): SourceArt/Textures/T_RiftMask.png, 256 x 512.
#   R  the tear itself (a jagged vertical slit, wide in the middle, with a few side cracks), soft-edged
#   G  its glowing rim (the outline and the side cracks, thicker), blurred a little
# M_SecretRift (setup_secret_rift.py) colours it: R a dark void with drifting specks, G a flickering magenta-violet glow.
# Run: powershell -File make_rift_texture.ps1 [-Preview <png>]
param([string]$Preview = '')
Add-Type -AssemblyName System.Drawing
$out = Join-Path (Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)) 'SourceArt\Textures'
New-Item -ItemType Directory -Force $out | Out-Null
$W = 256; $H = 512
$rnd = New-Object System.Random 11

function Pts($list) { $a = New-Object 'System.Collections.Generic.List[System.Drawing.PointF]'; foreach ($p in $list) { $a.Add([System.Drawing.PointF]::new($p[0], $p[1])) }; return $a.ToArray() }

# The slit: down the middle, its half-width a lens (0 at the ends, ~70 px in the middle), each edge zigzagging.
$left = @(); $right = @()
$steps = 26
for ($i = 0; $i -le $steps; $i++) {
  $t = $i / $steps
  $y = 20 + $t * ($H - 40)
  $half = 72.0 * [Math]::Pow([Math]::Sin([Math]::PI * $t), 0.8)
  $wob = 6.0 * [Math]::Sin($t * 9.0)
  $jl = ($rnd.NextDouble() - 0.5) * 22.0 * [Math]::Sin([Math]::PI * $t)
  $jr = ($rnd.NextDouble() - 0.5) * 22.0 * [Math]::Sin([Math]::PI * $t)
  $left += , @(($W / 2 + $wob - $half + $jl), $y)
  $right += , @(($W / 2 + $wob + $half + $jr), $y)
}
[array]::Reverse($right)
$slit = Pts ($left + $right)
# Side cracks: a few jagged branches out from the rim.
$cracks = @()
foreach ($c in 0..6) {
  $i = 4 + $rnd.Next($steps - 8)
  $side = if ($c % 2) { 1 } else { -1 }
  $src = if ($side -lt 0) { $left[$i] } else { $right[$steps - $i] }
  $pts = @(, @($src[0], $src[1]))
  $x = $src[0]; $y = $src[1]
  foreach ($k in 1..4) { $x += $side * (8 + $rnd.NextDouble() * 14); $y += ($rnd.NextDouble() - 0.5) * 30; $pts += , @($x, $y) }
  $cracks += , (Pts $pts)
}

function Layer([scriptblock]$draw, [int]$blur) {
  $bmp = New-Object System.Drawing.Bitmap $W, $H
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'
  $g.Clear([System.Drawing.Color]::Black)
  & $draw $g
  $g.Dispose()
  if ($blur -gt 0) {   # a cheap blur: draw it shrunk and back up
    $small = New-Object System.Drawing.Bitmap ([int]($W / $blur)), ([int]($H / $blur))
    $gs = [System.Drawing.Graphics]::FromImage($small); $gs.InterpolationMode = 'HighQualityBilinear'; $gs.DrawImage($bmp, 0, 0, $small.Width, $small.Height); $gs.Dispose()
    $g2 = [System.Drawing.Graphics]::FromImage($bmp); $g2.InterpolationMode = 'HighQualityBicubic'; $g2.DrawImage($small, 0, 0, $W, $H); $g2.Dispose(); $small.Dispose()
  }
  return $bmp
}
$white = [System.Drawing.Brushes]::White
$voidLayer = Layer { param($g) $g.FillPolygon($white, $slit) } 2
$rimLayer = Layer {
  param($g)
  $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), 9; $pen.LineJoin = 'Round'
  $g.DrawPolygon($pen, $slit)
  $thin = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), 4; $thin.LineJoin = 'Round'; $thin.EndCap = 'Round'
  foreach ($c in $cracks) { $g.DrawLines($thin, $c) }
} 3

$final = New-Object System.Drawing.Bitmap $W, $H, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
for ($y = 0; $y -lt $H; $y++) { for ($x = 0; $x -lt $W; $x++) {
  $r = $voidLayer.GetPixel($x, $y).R; $gr = $rimLayer.GetPixel($x, $y).R
  $final.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(255, $r, $gr, 0))
} }
$path = Join-Path $out 'T_RiftMask.png'
$final.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
if ($Preview) {
  $pv = New-Object System.Drawing.Bitmap $W, $H
  for ($y = 0; $y -lt $H; $y++) { for ($x = 0; $x -lt $W; $x++) {
    $p = $final.GetPixel($x, $y); $v = $p.R / 255.0; $e = $p.G / 255.0
    $pv.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(255, [int][Math]::Min(255, 40 + 215 * $e), [int](30 + 40 * $e), [int][Math]::Min(255, 60 + 195 * $e * 0.9 - 50 * $v)))
  } }
  $pv.Save($Preview, [System.Drawing.Imaging.ImageFormat]::Png)
}
$voidLayer.Dispose(); $rimLayer.Dispose(); $final.Dispose()
Get-Item $path | Select-Object Name, Length
