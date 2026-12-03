# Draws the new pause menu's art (style A "天の石板", the user picked it 2026-12-02; mockup
# https://claude.ai/artifact/DjLERqYH5d3XCrG2eMh4BH) into Scripts/Art as PNGs. Sizes are in widget units at the
# 1920x1080 reference (the mockup's 1280x720 x 1.5); $S scales the small pieces up for crispness.
#   T_PauseTablet    the marble tablet: soft shadow, gold double frame, faint veins, the gold lines either side of the
#                    title and the gold rule between the category list and the panel (1580x950, the tablet 1470x840
#                    inside a 55 px shadow margin)
#   T_PauseSelect    the selected category: a gold pill with a glow and a small star on its left
#   T_PauseSlit      the light slit the tablet opens from
#   T_PausePipsOn / T_PausePipsOff   ten gauge pips in a strip (a ProgressBar's fill and background: Percent shows
#                    whole pips at value / 10)
#   T_PauseRow       a rounded row plate (9-slice, tinted in the widget)
#   T_PauseChip      a rounded chip (9-slice, tinted: gold = chosen, white = not, dark = はい)
#   T_PauseCircle    a small circle for the - and + marks
# setup_pause_menu.py imports them. Run: powershell -File make_pause_art.ps1
Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = 'Stop'
$ArtDir = Join-Path $PSScriptRoot 'Art'
New-Item -ItemType Directory -Force $ArtDir | Out-Null
$S = 2

$Gold = [System.Drawing.Color]::FromArgb(255, 201, 164, 76)
$GoldLight = [System.Drawing.Color]::FromArgb(255, 232, 205, 130)
$Marble = [System.Drawing.Color]::FromArgb(255, 247, 244, 236)
$Rule = [System.Drawing.Color]::FromArgb(255, 221, 210, 180)

function New-Canvas([int]$w, [int]$h) {
  $bmp = New-Object System.Drawing.Bitmap $w, $h, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
  $g.TextRenderingHint = 'AntiAliasGridFit'
  $g.Clear([System.Drawing.Color]::Transparent)
  return @($bmp, $g)
}
function Save-Png($pair, $name) {
  $pair[1].Dispose()
  $path = Join-Path $ArtDir "$name.png"
  $pair[0].Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
  $pair[0].Dispose()
  "{0} {1}" -f $name, (Get-Item $path).Length
}
function Round-Path([double]$x, [double]$y, [double]$w, [double]$h, [double]$r) {
  $p = New-Object System.Drawing.Drawing2D.GraphicsPath
  $d = [Math]::Min(2 * $r, [Math]::Min($w, $h))
  if ($d -le 0) { $p.AddRectangle((New-Object System.Drawing.RectangleF $x, $y, $w, $h)); return $p }
  $p.AddArc($x, $y, $d, $d, 180, 90); $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
  $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90); $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
  $p.CloseFigure()
  return $p
}
function Fill-Round($g, $color, $x, $y, $w, $h, $r) {
  $b = New-Object System.Drawing.SolidBrush $color
  $g.FillPath($b, (Round-Path $x $y $w $h $r)); $b.Dispose()
}
function Stroke-Round($g, $color, [double]$width, $x, $y, $w, $h, $r) {
  $pen = New-Object System.Drawing.Pen $color, $width
  $g.DrawPath($pen, (Round-Path $x $y $w $h $r)); $pen.Dispose()
}
# A soft glow: the shape filled again and again, wider and fainter.
function Glow-Round($g, $color, $x, $y, $w, $h, $r, [int]$spread, [int]$alpha) {
  for ($i = $spread; $i -ge 1; $i--) {
    $a = [int]($alpha * [Math]::Pow(1.0 - $i / ($spread + 1.0), 2) / 3.0)
    $c = [System.Drawing.Color]::FromArgb($a, $color.R, $color.G, $color.B)
    Fill-Round $g $c ($x - $i) ($y - $i) ($w + 2 * $i) ($h + 2 * $i) ($r + $i)
  }
}

# ----- the tablet -----
$pad = 55; $tw = 1470; $th = 840
$c = New-Canvas ($tw + 2 * $pad) ($th + 2 * $pad); $g = $c[1]
for ($i = 40; $i -ge 1; $i--) {   # the shadow, a little lower than the tablet (the layers stack up towards it)
  Fill-Round $g ([System.Drawing.Color]::FromArgb(4, 0, 0, 0)) ($pad - $i) ($pad - $i + 22) ($tw + 2 * $i) ($th + 2 * $i) (24 + $i)
}
# The outer gold ring, the marble band, the inner gold line, the marble face.
Fill-Round $g $Gold $pad $pad $tw $th 22
Fill-Round $g $Marble ($pad + 3) ($pad + 3) ($tw - 6) ($th - 6) 20
Stroke-Round $g $Gold 4.5 ($pad + 15) ($pad + 15) ($tw - 30) ($th - 30) 10
$face = Round-Path ($pad + 17.5) ($pad + 17.5) ($tw - 35) ($th - 35) 8
$g.SetClip($face)
$rnd = New-Object System.Random 1202
for ($v = 0; $v -lt 9; $v++) {      # faint grey veins across the marble
  $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(14 + $rnd.Next(10), 150, 145, 160)), (1.2 + 2.5 * $rnd.NextDouble())
  $x0 = $pad + $rnd.Next($tw); $y0 = $pad + $rnd.Next($th)
  $pts = @()
  for ($k = 0; $k -lt 6; $k++) { $pts += New-Object System.Drawing.PointF ($x0 + $k * (60 + $rnd.Next(80))), ($y0 + ($rnd.NextDouble() - 0.5) * 140 + $k * 30) }
  $g.DrawCurve($pen, [System.Drawing.PointF[]]$pts, 0.6); $pen.Dispose()
}
$g.ResetClip()
# Gold lines either side of the title (the title "ポーズ" is about 200 px wide, centred, 70 px from the top).
$gb = New-Object System.Drawing.SolidBrush $Gold
$cx = $pad + $tw / 2.0; $ty = $pad + 70
$g.FillRectangle($gb, [float]($cx - 140 - 180), [float]$ty, 180, 3)
$g.FillRectangle($gb, [float]($cx + 140), [float]$ty, 180, 3)
foreach ($dx in @(-328, 328)) {   # a small diamond at each outer end
  $d = New-Object System.Drawing.Drawing2D.GraphicsPath
  $d.AddPolygon([System.Drawing.PointF[]]@((New-Object System.Drawing.PointF ($cx + $dx - 7), ($ty + 1.5)), (New-Object System.Drawing.PointF ($cx + $dx), ($ty - 5.5)), (New-Object System.Drawing.PointF ($cx + $dx + 7), ($ty + 1.5)), (New-Object System.Drawing.PointF ($cx + $dx), ($ty + 8.5))))
  $g.FillPath($gb, $d)
}
# The rule between the category list (tablet x 95..480) and the panel (from 530); 2026-12-03 moved right to fit
# ステージをやり直す.
$rb = New-Object System.Drawing.SolidBrush $Rule
$g.FillRectangle($rb, [float]505, [float]($pad + 130), 1.5, [float]($th - 130 - 90))
Save-Png $c 'T_PauseTablet'

# ----- the selected category: 385x72 pill, 24 px glow round it -----
$gp = 24; $pw = 385; $ph = 72
$c = New-Canvas (($pw + 2 * $gp) * $S) (($ph + 2 * $gp) * $S); $g = $c[1]
$g.ScaleTransform($S, $S)
Glow-Round $g $GoldLight $gp $gp $pw $ph 36 $gp 230
Fill-Round $g $Gold $gp $gp $pw $ph 36
# A four-pointed star 24 px in from the pill's left.
$sx = $gp + 30; $sy = $gp + $ph / 2.0; $r1 = 10; $r2 = 3
$star = New-Object System.Drawing.Drawing2D.GraphicsPath
$pts = @()
for ($k = 0; $k -lt 8; $k++) {
  $ang = [Math]::PI / 4 * $k - [Math]::PI / 2; $rr = if ($k % 2 -eq 0) { $r1 } else { $r2 }
  $pts += New-Object System.Drawing.PointF ($sx + $rr * [Math]::Cos($ang)), ($sy + $rr * [Math]::Sin($ang))
}
$star.AddPolygon([System.Drawing.PointF[]]$pts)
$g.FillPath((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 31, 29, 36))), $star)
Save-Png $c 'T_PauseSelect'

# ----- the slit: 1470x9 line, 45 px glow -----
$sp = 45; $sw = 1470; $sh = 9
$c = New-Canvas ($sw + 2 * $sp) ($sh + 2 * $sp); $g = $c[1]
Glow-Round $g ([System.Drawing.Color]::FromArgb(255, 255, 236, 170)) $sp $sp $sw $sh 4 $sp 255
Fill-Round $g ([System.Drawing.Color]::FromArgb(255, 255, 246, 216)) $sp $sp $sw $sh 4
Save-Png $c 'T_PauseSlit'

# ----- the gauge pips: ten 33x21, 9 apart -----
foreach ($pair in @(@('T_PausePipsOn', $Gold), @('T_PausePipsOff', [System.Drawing.Color]::FromArgb(255, 216, 208, 189)))) {
  $c = New-Canvas ((10 * 33 + 9 * 9) * $S) (21 * $S); $g = $c[1]
  $g.ScaleTransform($S, $S)
  for ($k = 0; $k -lt 10; $k++) { Fill-Round $g $pair[1] ($k * 42) 0 33 21 4.5 }
  Save-Png $c $pair[0]
}

# ----- 9-slice plates, white (tinted in the widget) -----
$White = [System.Drawing.Color]::White
$c = New-Canvas (96 * $S) (78 * $S); $g = $c[1]; $g.ScaleTransform($S, $S)
Fill-Round $g $White 0 0 96 78 12
Save-Png $c 'T_PauseRow'
$c = New-Canvas (108 * $S) (54 * $S); $g = $c[1]; $g.ScaleTransform($S, $S)
Fill-Round $g $White 0 0 108 54 27
Save-Png $c 'T_PauseChip'
$c = New-Canvas (48 * $S) (48 * $S); $g = $c[1]; $g.ScaleTransform($S, $S)
Fill-Round $g $White 0 0 48 48 24
Save-Png $c 'T_PauseCircle'
