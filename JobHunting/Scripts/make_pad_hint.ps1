# The pause menu's key hint for a gamepad (the user, 2026-12-15: Xbox style), shown instead of KeyHint when the menu
# was opened with Start (setup_pad_hint.py, WBP_PauseMenu_PadHint*.txt). Same font, size and colour as KeyHint
# (Zen Kaku Gothic New Medium, 21 = 28 px, #55515e), drawn at 2x:
#   [D-pad, up/down lit] 選ぶ   [D-pad, left/right lit] 調整   (A) 決定   (B) 戻る
# Buttons as on an Xbox pad: a dark round button with a coloured letter (A green, B red).
# Output: Scripts/Art/T_PausePadHint.png. Run: powershell -File make_pad_hint.ps1
Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = 'Stop'
$ArtDir = Join-Path $PSScriptRoot 'Art'
$FontFile = Join-Path (Split-Path $PSScriptRoot) 'SourceArt\Fonts\ZenKakuGothicNew-Medium.ttf'
$BoldFile = Join-Path (Split-Path $PSScriptRoot) 'SourceArt\Fonts\ZenKakuGothicNew-Bold.ttf'
$S = 2
$H = 40 * $S

$fonts = New-Object System.Drawing.Text.PrivateFontCollection
$fonts.AddFontFile($FontFile); $fonts.AddFontFile($BoldFile)
$family = $fonts.Families[0]
$text = New-Object System.Drawing.Font $family, (28.0 * $S), ([System.Drawing.FontStyle]::Regular), ([System.Drawing.GraphicsUnit]::Pixel)
$letter = New-Object System.Drawing.Font $family, (19.0 * $S), ([System.Drawing.FontStyle]::Bold), ([System.Drawing.GraphicsUnit]::Pixel)

$Sub = [System.Drawing.Color]::FromArgb(255, 0x55, 0x51, 0x5e)
$Ink = [System.Drawing.Color]::FromArgb(255, 0x3d, 0x3a, 0x45)
$Faint = [System.Drawing.Color]::FromArgb(255, 0xb9, 0xb4, 0xbf)
$Green = [System.Drawing.Color]::FromArgb(255, 0x7c, 0xd0, 0x4f)
$Red = [System.Drawing.Color]::FromArgb(255, 0xf0, 0x5e, 0x4b)

$ICON = 30 * $S          # icon size
$GAP_IN = 8 * $S         # icon -> its word
$GAP = 46 * $S           # between the four items (about KeyHint's two full-width spaces)
$items = @(@('dpad', 'v', '選ぶ'), @('dpad', 'h', '調整'), @('button', 'A', '決定'), @('button', 'B', '戻る'))

$measure = New-Object System.Drawing.Bitmap 1, 1
$mg = [System.Drawing.Graphics]::FromImage($measure)
$format = [System.Drawing.StringFormat]::GenericTypographic
$widths = $items | ForEach-Object { [Math]::Ceiling($mg.MeasureString($_[2], $text, 1000, $format).Width) }
$mg.Dispose(); $measure.Dispose()
$W = 0
for ($i = 0; $i -lt $items.Count; $i++) { $W += $ICON + $GAP_IN + $widths[$i] }
$W += $GAP * ($items.Count - 1) + 2 * $S

$bmp = New-Object System.Drawing.Bitmap $W, $H, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.PixelOffsetMode = 'HighQuality'; $g.TextRenderingHint = 'AntiAliasGridFit'
$g.Clear([System.Drawing.Color]::Transparent)

function Draw-Dpad([double]$x, [double]$y, [string]$lit) {
  $arm = $ICON * 0.36; $c = $ICON / 2.0
  $parts = @(
    @('v', ($x + $c - $arm / 2), $y, $arm, ($c - $arm / 2 + 1)),                        # up
    @('v', ($x + $c - $arm / 2), ($y + $c + $arm / 2 - 1), $arm, ($c - $arm / 2 + 1)),  # down
    @('h', $x, ($y + $c - $arm / 2), ($c - $arm / 2 + 1), $arm),                        # left
    @('h', ($x + $c + $arm / 2 - 1), ($y + $c - $arm / 2), ($c - $arm / 2 + 1), $arm))  # right
  foreach ($p in $parts) {
    $brush = New-Object System.Drawing.SolidBrush ($(if ($p[0] -eq $lit) { $Ink } else { $Faint }))
    $g.FillRectangle($brush, [single]$p[1], [single]$p[2], [single]$p[3], [single]$p[4]); $brush.Dispose()
  }
  $mid = New-Object System.Drawing.SolidBrush $Faint
  $g.FillRectangle($mid, [single]($x + $c - $arm / 2), [single]($y + $c - $arm / 2), [single]$arm, [single]$arm); $mid.Dispose()
}
function Draw-Button([double]$x, [double]$y, [string]$name) {
  $body = New-Object System.Drawing.SolidBrush $Ink
  $g.FillEllipse($body, [single]$x, [single]$y, [single]$ICON, [single]$ICON); $body.Dispose()
  $colour = if ($name -eq 'A') { $Green } else { $Red }
  $brush = New-Object System.Drawing.SolidBrush $colour
  $centre = New-Object System.Drawing.StringFormat
  $centre.Alignment = 'Center'; $centre.LineAlignment = 'Center'
  $g.DrawString($name, $letter, $brush, (New-Object System.Drawing.RectangleF ([single]$x), ([single]($y + 1 * $S)), ([single]$ICON), ([single]$ICON)), $centre)
  $brush.Dispose()
}

$wordBrush = New-Object System.Drawing.SolidBrush $Sub
$x = 1.0 * $S
$iy = ($H - $ICON) / 2.0
for ($i = 0; $i -lt $items.Count; $i++) {
  $kind, $what, $word = $items[$i]
  if ($kind -eq 'dpad') { Draw-Dpad $x $iy $what } else { Draw-Button $x $iy $what }
  $x += $ICON + $GAP_IN
  $size = $g.MeasureString($word, $text, 1000, $format)
  $g.DrawString($word, $text, $wordBrush, [single]$x, [single](($H - $size.Height) / 2.0), $format)
  $x += $widths[$i] + $GAP
}
$wordBrush.Dispose(); $g.Dispose()
$path = Join-Path $ArtDir 'T_PausePadHint.png'
$bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
"T_PausePadHint {0}x{1} (widget {2}x{3})" -f $W, $H, ($W / $S), ($H / $S)
$bmp.Dispose()
