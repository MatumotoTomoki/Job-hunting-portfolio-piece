# The double jump's hint (the user, 2026-12-14: players took the item and never learned what it does): an angel's ring
# of light under the feet while the second jump is still there to be used.
# SourceArt/Effects/JumpHint/JumpHintRing.efk, played by the character's JumpHintRing component (BPC_JumpHint starts and
# stops it); the middle of the ring = the component, ring 100 cm across (the component's scale fits it to the player):
#   Pop    one quick ring opening, to catch the eye
#   Halo   a gold ring that stays (overlapping fades), plain blend, so it also shows against a bright sky
#   Glow   the same, additive and wider
#   Glint  a few sparks left behind, falling slowly
# It ends by itself after ~4 s. Units: 1 Effekseer unit = 20 cm, Y up.
#   powershell -File build_jump_hint_effect.ps1 [-Effekseer <path to Effekseer.exe>]
param([string]$Effekseer = (Join-Path $env:USERPROFILE 'Desktop\Effekseer160Win\Effekseer160Win\Tool\Effekseer.exe'))
$ErrorActionPreference = 'Stop'
$root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\SourceArt\Effects'))
$out = Join-Path $root 'JumpHint'
New-Item -ItemType Directory -Force (Join-Path $out 'Texture') | Out-Null
foreach ($name in 'ShockRing.png', 'Glint.png') { Copy-Item (Join-Path $root "SunImpact\Texture\$name") (Join-Path $out "Texture\$name") -Force }

function Range($tag, $center, $min, $max) { "<$tag><Center>$center</Center><Max>$max</Max><Min>$min</Min></$tag>" }
function Colour($from, $to) {
  $parts = foreach ($pair in @(@('Start', $from), @('End', $to))) {
    $c = $pair[1]
    "<$($pair[0])>$(Range R $c[0] $c[0] $c[0])$(Range G $c[1] $c[1] $c[1])$(Range B $c[2] $c[2] $c[2])$(Range A $c[3] $c[3] $c[3])</$($pair[0])>"
  }
  "<ColorAll>2</ColorAll><ColorAll_Easing>$($parts -join '')</ColorAll_Easing>"
}
# A ring lying flat that follows the player. $count rings, one every $every frames, each $life frames long.
function Ring($name, $count, $every, $life, $fadeIn, $fadeOut, $sizeFrom, $sizeTo, $blend, $colour) {
  "<Node><CommonValues><MaxGeneration><Value>$count</Value></MaxGeneration><LocationEffectType>2</LocationEffectType>$(Range Life $life $life $life)$(Range GenerationTime $every $every $every)</CommonValues>" +
  "<RotationValues><Type>0</Type><Fixed><Rotation><X>90</X></Rotation></Fixed></RotationValues>" +
  "<ScalingValues><Type>4</Type><SingleEasing>$(Range Start $sizeFrom $sizeFrom $sizeFrom)$(Range End $sizeTo $sizeTo $sizeTo)<StartSpeed>30</StartSpeed><EndSpeed>-30</EndSpeed></SingleEasing></ScalingValues>" +
  "<RendererCommonValues><ColorTexture>Texture/ShockRing.png</ColorTexture><AlphaBlend>$blend</AlphaBlend><ZWrite>False</ZWrite><FadeInType>1</FadeInType><FadeIn><Frame>$fadeIn</Frame></FadeIn><FadeOutType>1</FadeOutType><FadeOut><Frame>$fadeOut</Frame></FadeOut></RendererCommonValues>" +
  "<DrawingValues><Sprite><Billboard>2</Billboard>$(Colour $colour $colour)</Sprite></DrawingValues><Name>$name</Name><Children /></Node>"
}
$gold = @(255, 206, 92)
$spark = "<Node><CommonValues><LocationEffectType>1</LocationEffectType>$(Range Life 30 24 38)</CommonValues>" +
  "<LocationValues><Type>1</Type><PVA><Location>$(Range X 2.4 2.1 2.7)$(Range Y 0 -0.1 0.1)</Location><Velocity>$(Range X 0.01 0 0.02)$(Range Y -0.03 -0.05 -0.01)</Velocity></PVA></LocationValues>" +
  "<ScalingValues><Type>4</Type><SingleEasing>$(Range Start 0.7 0.5 0.9)$(Range End 0.2 0.1 0.3)<StartSpeed>0</StartSpeed><EndSpeed>0</EndSpeed></SingleEasing></ScalingValues>" +
  "<RendererCommonValues><ColorTexture>Texture/Glint.png</ColorTexture><AlphaBlend>2</AlphaBlend><ZWrite>False</ZWrite><FadeInType>1</FadeInType><FadeIn><Frame>3</Frame></FadeIn><FadeOutType>1</FadeOutType><FadeOut><Frame>16</Frame></FadeOut></RendererCommonValues>" +
  "<DrawingValues><Sprite>$(Colour @(255, 240, 190, 255) @(255, 206, 92, 0))</Sprite></DrawingValues><Name>Spark</Name><Children /></Node>"
# Each Glint is an unseen arm turned a random way, its spark out at the ring's edge.
$glints = "<Node><CommonValues><MaxGeneration><Value>30</Value></MaxGeneration><LocationEffectType>2</LocationEffectType>$(Range Life 40 40 40)$(Range GenerationTime 7 7 7)</CommonValues>" +
  "<RotationValues><Type>1</Type><PVA><Rotation><Y><Max>180</Max><Min>-180</Min></Y></Rotation></PVA></RotationValues>" +
  "<DrawingValues><Type>0</Type></DrawingValues><Name>Glint</Name><Children>$spark</Children></Node>"
$children = (Ring 'Pop' 1 1 16 1 12 2 7.5 2 @(255, 236, 170, 255)) +
  (Ring 'Halo' 11 20 40 6 20 4.6 5 1 ($gold + 235)) +
  (Ring 'Glow' 11 20 40 6 20 5.2 6 2 ($gold + 150)) + $glints
$project = "<?xml version=`"1.0`" encoding=`"utf-8`"?><EffekseerProject><Root><Name>Root</Name><Children>$children</Children></Root><ToolVersion>1.30</ToolVersion><Version>3</Version><StartFrame>0</StartFrame><EndFrame>240</EndFrame><IsLoop>True</IsLoop></EffekseerProject>"
$xml = [xml]$project
$projectPath = Join-Path $out 'JumpHintRing.efkproj'
$xml.Save($projectPath)
$efk = Join-Path $out 'JumpHintRing.efk'
Remove-Item $efk -ErrorAction SilentlyContinue
$p = Start-Process $Effekseer -ArgumentList '-cui', '-in', "`"$projectPath`"", '-e', "`"$efk`"" -PassThru -Wait -WindowStyle Hidden
if ($p.ExitCode -ne 0 -or -not (Test-Path $efk)) { throw "Effekseer export failed ($($p.ExitCode))" }
Get-ChildItem $out -Recurse -File | Select-Object @{ n = 'File'; e = { $_.FullName.Substring($out.Length + 1) } }, Length
