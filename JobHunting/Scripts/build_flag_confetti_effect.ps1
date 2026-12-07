# Builds the checkpoint flag's raise effect (BP_CheckpointFlag; the user, 2026-12-07: "旗が立った時に紙吹雪が少し"):
# SourceArt/Effects/FlagConfetti/FlagConfetti.efk, one shot, born at the knob on top of the raised flag's pole.
#   Confetti_<colour>  six colours of small paper pieces, popped up from around the flag's top, spreading a little and
#                      fluttering down (each piece spins on all three axes: Billboard 2 = fixed, so it really turns
#                      over like paper), fading out near the end.
# Units: 1 Effekseer unit = 20 cm, Y up. Texture: Confetti.png, a white rectangle (the colour comes from the node).
#   powershell -File build_flag_confetti_effect.ps1 [-Effekseer <path to Effekseer.exe>]
param([string]$Effekseer = (Join-Path $env:USERPROFILE 'Desktop\Effekseer160Win\Effekseer160Win\Tool\Effekseer.exe'))
$ErrorActionPreference = 'Stop'
$root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\SourceArt\Effects'))
$out = Join-Path $root 'FlagConfetti'
New-Item -ItemType Directory -Force (Join-Path $out 'Texture') | Out-Null

# where the pieces start: the effect's origin. The flag's graph (gen_flag_confetti.ps1) spawns it at the knob on top
# of the pole (the user, 2026-12-07: "旗の丸い部分から"), so it is 0 here.
$TOP = 0.0
$SPREAD = 0.15    # +- around the knob (3 cm)
$PER_COLOUR = 5   # pieces per colour (6 colours: 30 in all)
$COLOURS = [ordered]@{
  Pink = @(255, 120, 150); Yellow = @(255, 215, 70); Sky = @(110, 190, 255)
  Mint = @(120, 225, 170); Lavender = @(185, 150, 255); Gold = @(255, 240, 200)
}

# ----- the texture: a white paper rectangle with a soft 1 px edge, 32 x 32 -----
Add-Type -AssemblyName System.Drawing
$bmp = New-Object System.Drawing.Bitmap 32, 32
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.Clear([System.Drawing.Color]::Transparent)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.FillRectangle((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 255, 255, 255))), 2, 8, 28, 16)
# a faint fold line, so a piece reads as paper when it turns
$g.DrawLine((New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255, 225, 225, 225)), 1), 16, 8, 16, 23)
$g.Dispose()
$bmp.Save((Join-Path $out 'Texture\Confetti.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()

function Range($tag, $center, $min, $max) { "<$tag><Center>$center</Center><Max>$max</Max><Min>$min</Min></$tag>" }
function Axis($x, $y, $z) {
  $s = ''
  foreach ($pair in @(@('X', $x), @('Y', $y), @('Z', $z))) { if ($pair[1]) { $s += Range $pair[0] $pair[1][0] $pair[1][1] $pair[1][2] } }
  return $s
}
function Piece($name, $rgb, [int]$offset) {
  $c = "<R>$($rgb[0])</R><G>$($rgb[1])</G><B>$($rgb[2])</B><A>255</A>"
  "<Node><CommonValues><MaxGeneration><Value>$PER_COLOUR</Value></MaxGeneration>$(Range Life 75 60 90)$(Range GenerationTime 0.4 0.4 0.4)$(Range GenerationTimeOffset $offset $offset $offset)</CommonValues>" +
  "<LocationValues><Type>1</Type><PVA>" +
    "<Location>$(Axis @(0, -$SPREAD, $SPREAD) @($TOP, ($TOP - $SPREAD), ($TOP + $SPREAD)) @(0, -$SPREAD, $SPREAD))</Location>" +
    "<Velocity>$(Axis @(0, -0.09, 0.09) @(0.24, 0.18, 0.3) @(0, -0.09, 0.09))</Velocity>" +
    "<Acceleration>$(Axis $null @(-0.0075, -0.0085, -0.0065) $null)</Acceleration>" +
  "</PVA></LocationValues>" +
  "<RotationValues><Type>1</Type><PVA>" +
    "<Rotation>$(Axis @(0, -180, 180) @(0, -180, 180) @(0, -180, 180))</Rotation>" +
    "<Velocity>$(Axis @(0, -9, 9) @(0, -7, 7) @(0, -5, 5))</Velocity>" +
  "</PVA></RotationValues>" +
  "<ScalingValues><Type>1</Type><PVA><Scale>$(Axis @(0.22, 0.17, 0.27) @(0.22, 0.17, 0.27) @(1, 1, 1))</Scale></PVA></ScalingValues>" +
  "<RendererCommonValues><ColorTexture>Texture/Confetti.png</ColorTexture><AlphaBlend>1</AlphaBlend><ZWrite>False</ZWrite>" +
    "<FadeInType>1</FadeInType><FadeIn><Frame>1</Frame></FadeIn><FadeOutType>1</FadeOutType><FadeOut><Frame>18</Frame></FadeOut></RendererCommonValues>" +
  "<DrawingValues><Sprite><Billboard>2</Billboard><ColorAll_Fixed>$c</ColorAll_Fixed></Sprite></DrawingValues>" +
  "<Name>Confetti_$name</Name><Children /></Node>"
}

$children = ''
$i = 0
foreach ($k in $COLOURS.Keys) { $children += Piece $k $COLOURS[$k] ($i % 2); $i++ }
$project = "<?xml version=`"1.0`" encoding=`"utf-8`"?><EffekseerProject><Root><Name>Root</Name><Children>$children</Children></Root><ToolVersion>1.30</ToolVersion><Version>3</Version><StartFrame>0</StartFrame><EndFrame>100</EndFrame><IsLoop>False</IsLoop></EffekseerProject>"
$xml = [xml]$project
$projectPath = Join-Path $out 'FlagConfetti.efkproj'
$xml.Save($projectPath)
$efk = Join-Path $out 'FlagConfetti.efk'
Remove-Item $efk -ErrorAction SilentlyContinue
$p = Start-Process $Effekseer -ArgumentList '-cui', '-in', "`"$projectPath`"", '-e', "`"$efk`"" -PassThru -Wait -WindowStyle Hidden
if ($p.ExitCode -ne 0 -or -not (Test-Path $efk)) { throw "Effekseer export failed ($($p.ExitCode))" }
Get-ChildItem $out -Recurse -File | Select-Object @{ n = 'File'; e = { $_.FullName.Substring($out.Length + 1) } }, Length
