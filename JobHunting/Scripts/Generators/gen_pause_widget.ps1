param([string]$OutDir)
# The new pause menu's widgets (style A "天の石板", the user, 2026-12-03), as text to paste into WBP_PauseMenu's
# Designer (Hierarchy panel, nothing selected, Ctrl+V). Assets from setup_pause_menu.py (/Game/UI/PauseMenu).
# Layout at the 1920x1080 reference, everything centred:
#   Dim           the game behind, darkened
#   Slit          the light line the tablet opens from (hidden until the opening animation)
#   Tablet        1580x950 canvas: TabletArt, TitleText, Selection (the gold pill, moved to the chosen row by the
#                 graph), CategoryList (Cat0..Cat6), Pages (a switcher: 0 PageResume, 1 PageSound, 2 PageControl,
#                 3 PageAch, 4 PageConfirm), KeyHint
#   Gauge rows    Row<Name> (a plate that lights up when the row is chosen), Bar<Name> (ProgressBar: ten pips, Percent
#                 = value / 10), Value<Name> - Master, Bgm, Se, Camera
#   Chips         GrabAuto / GrabButton, Yes / No, AchOpen: Chip<Name> (tinted plate) + ChipText<Name>
# Output: Scripts/WBP_PauseMenu_Designer.txt
if (-not $OutDir) { throw 'OutDir is required' }

$WBP = '/Game/UI/PauseMenu/WBP_PauseMenu.WBP_PauseMenu'
$DIR = '/Game/UI/PauseMenu'
$MINCHO = "/Script/Engine.Font'$DIR/F_PauseMincho.F_PauseMincho'"
$GOTHIC = "/Script/Engine.Font'$DIR/F_PauseGothic.F_PauseGothic'"
$SLOT_CLASS = @{ CanvasPanel = 'CanvasPanelSlot'; VerticalBox = 'VerticalBoxSlot'; HorizontalBox = 'HorizontalBoxSlot'
                 Overlay = 'OverlaySlot'; SizeBox = 'SizeBoxSlot'; WidgetSwitcher = 'WidgetSwitcherSlot' }

function F([double]$v) { $v.ToString('0.000000', [Globalization.CultureInfo]::InvariantCulture) }
# sRGB hex -> the linear colour UMG stores.
function Lin([string]$hex, [double]$alpha = 1.0) {
  $c = @(0, 2, 4) | ForEach-Object {
    $s = [Convert]::ToInt32($hex.Substring($_, 2), 16) / 255.0
    if ($s -le 0.04045) { $s / 12.92 } else { [Math]::Pow(($s + 0.055) / 1.055, 2.4) }
  }
  "R=$(F $c[0]),G=$(F $c[1]),B=$(F $c[2]),A=$(F $alpha)"
}
function Tex($name) { "/Script/Engine.Texture2D'$DIR/$name.$name'" }

$script:all = [System.Collections.Generic.List[object]]::new()
$script:slotCount = 0
function W($class, $name, [string[]]$props = @()) {
  $w = [pscustomobject]@{ Class = $class; Name = $name; Props = [System.Collections.Generic.List[string]]::new(); Children = [System.Collections.Generic.List[object]]::new() }
  foreach ($p in $props) { $w.Props.Add($p) }
  return $w
}
function Add($parent, $child, [string[]]$slotProps = @()) {
  $script:slotCount++
  $parent.Children.Add([pscustomobject]@{ Widget = $child; Slot = "$($SLOT_CLASS[$parent.Class])_$($script:slotCount)"; Props = $slotProps })
  return $child
}
function AsVar($w) { $w.Props.Add('bIsVariable=True'); return $w }

# ----- widget makers -----
function Text($name, $text, $font, [double]$size, $hex, [string]$typeface = 'Default', [string]$justify = '', [int]$spacing = 0) {
  $key = [guid]::NewGuid().ToString('N').ToUpper()
  $p = @("Text=NSLOCTEXT(`"PauseMenu`", `"$key`", `"$text`")",
         "Font=(FontObject=`"$font`",TypefaceFontName=`"$typeface`",Size=$(F $size),LetterSpacing=$spacing)",
         "ColorAndOpacity=(SpecifiedColor=($(Lin $hex)))")
  if ($justify) { $p += "Justification=$justify" }
  return W 'TextBlock' $name $p
}
function Img($name, $tex, [double]$w, [double]$h, $tint = $null, [double]$alpha = 1.0, [double]$box = -1) {
  $brush = "ImageSize=(X=$(F $w),Y=$(F $h))"
  if ($tex) { $brush += ",ResourceObject=`"$(Tex $tex)`"" }
  if ($box -ge 0) { $brush += ",DrawAs=Box,Margin=(Left=$(F $box),Top=$(F $box),Right=$(F $box),Bottom=$(F $box))" }
  $p = @("Brush=($brush)")
  if ($tint) { $p += "ColorAndOpacity=($(Lin $tint $alpha))" }
  return W 'Image' $name $p
}
function Size($name, [double]$w = -1, [double]$h = -1) {
  $p = @()
  if ($w -ge 0) { $p += 'bOverride_WidthOverride=True'; $p += "WidthOverride=$(F $w)" }
  if ($h -ge 0) { $p += 'bOverride_HeightOverride=True'; $p += "HeightOverride=$(F $h)" }
  return W 'SizeBox' $name $p
}
function Pad([double]$l, [double]$t, [double]$r, [double]$b) { "Padding=(Left=$(F $l),Top=$(F $t),Right=$(F $r),Bottom=$(F $b))" }
function Canvas([double]$x, [double]$y, [double]$w, [double]$h, [double]$ax = 0, [double]$ay = 0, [double]$alx = 0, [double]$aly = 0, [bool]$auto = $false) {
  $s = @("LayoutData=(Offsets=(Left=$(F $x),Top=$(F $y),Right=$(F $w),Bottom=$(F $h)),Anchors=(Minimum=(X=$(F $ax),Y=$(F $ay)),Maximum=(X=$(F $ax),Y=$(F $ay))),Alignment=(X=$(F $alx),Y=$(F $aly)))")
  if ($auto) { $s += 'bAutoSize=True' }
  return $s
}
# Offsets must be written out: a canvas slot's default is Right 100, Bottom 30 (left a gap until 2026-12-14).
function Fill { @('LayoutData=(Offsets=(Left=0.000000,Top=0.000000,Right=0.000000,Bottom=0.000000),Anchors=(Minimum=(X=0.000000,Y=0.000000),Maximum=(X=1.000000,Y=1.000000)))') }

$INK = '2b2a33'; $SUB = '55515e'; $PLATE = 'efe9da'; $GOLD = 'c9a44c'

function Heading($name, $text) { Text $name $text $MINCHO 36 $INK 'SemiBold' }
function Body($name, $text) { $b = Text $name $text $GOTHIC 22 $SUB; $b.Props.Add('AutoWrapText=True'); return $b }
# - or + in a white circle.
function Circle($name, $mark) {
  $o = W 'Overlay' "Circle$name"
  [void](Add $o (Img "CircleImg$name" 'T_PauseCircle' 48 48 'ffffff') @('HorizontalAlignment=HAlign_Fill', 'VerticalAlignment=VAlign_Fill'))
  [void](Add $o (Text "CircleText$name" $mark $GOTHIC 30 $INK 'Bold') @('HorizontalAlignment=HAlign_Center', 'VerticalAlignment=VAlign_Center', (Pad 0 0 0 4)))
  $s = Size "CircleBox$name" 48 48
  [void](Add $s $o)
  return $s
}
# A row plate 78 high with its content in a horizontal box; returns (sizebox, hbox).
function Row($name, [double]$width = 900) {
  $box = AsVar (Size "RowBox$name" $width 78)
  $o = W 'Overlay' "RowOverlay$name"
  [void](Add $box $o)
  [void](Add $o (AsVar (Img "Row$name" 'T_PauseRow' 96 78 $PLATE 1.0 0.3)) @('HorizontalAlignment=HAlign_Fill', 'VerticalAlignment=VAlign_Fill'))
  $h = W 'HorizontalBox' "RowContent$name"
  [void](Add $o $h @('HorizontalAlignment=HAlign_Fill', 'VerticalAlignment=VAlign_Center', (Pad 27 0 27 0)))
  return @($box, $h)
}
function Gauge($name, $label, [double]$value) {
  $r = Row $name
  $lab = Size "LabelBox$name" 170 -1
  [void](Add $lab (Text "Label$name" $label $GOTHIC 27 $INK 'Bold'))
  [void](Add $r[1] $lab @('VerticalAlignment=VAlign_Center'))
  [void](Add $r[1] (Circle "Minus$name" '−') @('VerticalAlignment=VAlign_Center', (Pad 0 0 18 0)))
  $bar = AsVar (W 'ProgressBar' "Bar$name" @(
    "WidgetStyle=(BackgroundImage=(ImageSize=(X=411.000000,Y=21.000000),ResourceObject=`"$(Tex 'T_PausePipsOff')`"),FillImage=(ImageSize=(X=411.000000,Y=21.000000),ResourceObject=`"$(Tex 'T_PausePipsOn')`"),MarqueeImage=(ImageSize=(X=411.000000,Y=21.000000),ResourceObject=`"$(Tex 'T_PausePipsOn')`"))",
    "Percent=$(F ($value / 10.0))",
    "FillColorAndOpacity=(R=1.000000,G=1.000000,B=1.000000,A=1.000000)"))
  $barBox = Size "BarBox$name" 411 21
  [void](Add $barBox $bar)
  [void](Add $r[1] $barBox @('VerticalAlignment=VAlign_Center'))
  [void](Add $r[1] (Circle "Plus$name" '＋') @('VerticalAlignment=VAlign_Center', (Pad 18 0 0 0)))
  $val = Size "ValueBox$name" 60 -1
  [void](Add $val (AsVar (Text "Value$name" ([string][int]$value) $GOTHIC 30 $INK 'Bold' 'Right')))
  [void](Add $r[1] $val @('VerticalAlignment=VAlign_Center', 'Size=(SizeRule=Fill)', 'HorizontalAlignment=HAlign_Right'))
  return $r[0]
}
# A chip: a rounded plate tinted $tint with a label.
function Chip($name, $label, $tint, $textHex, [double]$width) {
  $box = Size "ChipBox$name" $width 54
  $o = W 'Overlay' "ChipOverlay$name"
  [void](Add $box $o)
  [void](Add $o (AsVar (Img "Chip$name" 'T_PauseChip' 108 54 $tint 1.0 0.5)) @('HorizontalAlignment=HAlign_Fill', 'VerticalAlignment=VAlign_Fill'))
  [void](Add $o (AsVar (Text "ChipText$name" $label $GOTHIC 24 $textHex 'Bold')) @('HorizontalAlignment=HAlign_Center', 'VerticalAlignment=VAlign_Center', (Pad 0 0 0 2)))
  return $box
}
function Page($name, $headingName, $heading) {
  $v = AsVar (W 'VerticalBox' $name)
  [void](Add $v (Heading $headingName $heading) @((Pad 0 0 0 27)))
  return $v
}
$ROWGAP = @((Pad 0 0 0 18))

# ===== the tree =====
$root = W 'CanvasPanel' 'Root'
[void](Add $root (AsVar (Img 'Dim' $null 32 32 '080c18' 0.55)) (Fill))
$slit = AsVar (Img 'Slit' 'T_PauseSlit' 1560 99)
$slit.Props.Add('Visibility=HitTestInvisible'); $slit.Props.Add('RenderOpacity=0.000000')
[void](Add $root $slit (Canvas 0 0 1560 99 0.5 0.5 0.5 0.5))
$tablet = AsVar (W 'CanvasPanel' 'Tablet')
[void](Add $root $tablet (Canvas 0 0 1580 950 0.5 0.5 0.5 0.5))

[void](Add $tablet (Img 'TabletArt' 'T_PauseTablet' 1580 950) (Fill))
[void](Add $tablet (Text 'TitleText' 'ポーズ' $MINCHO 45 $INK 'Default' '' 300) (Canvas 0 125 0 0 0.5 0 0.5 0.5 $true))
# The selection pill: its glow reaches 24 out, so row r's pill sits at y 181 + 81 r (the graph moves it).
[void](Add $tablet (AsVar (Img 'Selection' 'T_PauseSelect' 433 120)) (Canvas 71 262 433 120))   # on row 1 (サウンド), as the preview shows that page
$cats = AsVar (W 'VerticalBox' 'CategoryList')
[void](Add $tablet $cats (Canvas 95 205 385 567))
$labels = 'ゲームに戻る', 'サウンド', '操作', '実績', 'ステージをやり直す', 'タイトルへ戻る', 'ゲームをやめる'
for ($i = 0; $i -lt $labels.Count; $i++) {
  $b = Size "CatBox$i" 385 72
  [void](Add $b (AsVar (Text "Cat$i" $labels[$i] $GOTHIC 24 '3d3a45' 'Default')) @('VerticalAlignment=VAlign_Center', (Pad 56 0 0 0)))
  [void](Add $cats $b @((Pad 0 0 0 9)))
}

$pages = AsVar (W 'WidgetSwitcher' 'Pages' @('ActiveWidgetIndex=1'))
[void](Add $tablet $pages (Canvas 530 205 900 600))
# 0 ゲームに戻る
$p = Page 'PageResume' 'HeadingResume' 'ゲームに戻る'
[void](Add $p (Body 'BodyResume' '決定でそのまま続きから。Esc キーでもすぐ戻れます。'))
[void](Add $pages $p)
# 1 サウンド
$p = Page 'PageSound' 'HeadingSound' 'サウンド'
[void](Add $p (Gauge 'Master' 'マスター' 10) $ROWGAP)
[void](Add $p (Gauge 'Bgm' 'BGM' 7) $ROWGAP)
[void](Add $p (Gauge 'Se' 'SE' 8) $ROWGAP)
[void](Add $pages $p)
# 2 操作
$p = Page 'PageControl' 'HeadingControl' '操作'
[void](Add $p (Gauge 'Camera' 'カメラ感度' 5) $ROWGAP)
$r = Row 'Grab'
$lab = Size 'LabelBoxGrab' 170 -1
[void](Add $lab (Text 'LabelGrab' '崖つかまり' $GOTHIC 27 $INK 'Bold'))
[void](Add $r[1] $lab @('VerticalAlignment=VAlign_Center'))
[void](Add $r[1] (Chip 'GrabAuto' '自動' $GOLD '1f1d24' 130) @('VerticalAlignment=VAlign_Center', (Pad 0 0 14 0)))
[void](Add $r[1] (Chip 'GrabButton' 'ボタン（Q / F）' 'ffffff' '3d3a45' 250) @('VerticalAlignment=VAlign_Center'))
[void](Add $p $r[0] $ROWGAP)
[void](Add $p (Body 'BodyGrab' '自動：崖に向かって落ちているときに、ボタンなしでつかまります。'))
[void](Add $pages $p)
# 3 実績
$p = Page 'PageAch' 'HeadingAch' '実績'
[void](Add $p (Body 'BodyAch' '達成した実績を一覧で見ます。') @((Pad 0 0 0 27)))
[void](Add $p (Chip 'AchOpen' '実績一覧を開く' $INK 'f7f4ec' 300) @('HorizontalAlignment=HAlign_Left'))
[void](Add $pages $p)
# 4 確認 (やり直す / タイトルへ / やめる: the graph sets the heading and the text)
$p = Page 'PageConfirm' 'HeadingConfirm' 'ステージをやり直す'
$p.Children[0].Widget.Props.Add('bIsVariable=True')
[void](Add $p (AsVar (Body 'BodyConfirm' 'このエリアを最初から始めます。よろしいですか？')) @((Pad 0 0 0 27)))
$yn = W 'HorizontalBox' 'YesNo'
[void](Add $yn (Chip 'Yes' 'はい' $INK 'f7f4ec' 170) @((Pad 0 0 20 0)))
[void](Add $yn (Chip 'No' 'いいえ' $PLATE $INK 170))
[void](Add $p $yn @('HorizontalAlignment=HAlign_Left'))
[void](Add $pages $p)

[void](Add $tablet (Text 'KeyHint' '↑↓ 選ぶ　　←→ 調整　　Enter 決定　　Esc 戻る' $GOTHIC 21 $SUB) (Canvas -120 -90 0 0 1 1 1 1 $true))

# ===== export =====
$sb = [System.Text.StringBuilder]::new()
function Emit($w) {
  $path = "/Script/UMG.$($w.Class)'$($WBP):WidgetTree.$($w.Name)'"
  [void]$sb.AppendLine("Begin Object Class=/Script/UMG.$($w.Class) Name=`"$($w.Name)`" ExportPath=`"$path`"")
  foreach ($c in $w.Children) {
    $sc = $c.Slot.Substring(0, $c.Slot.LastIndexOf('_'))
    [void]$sb.AppendLine("   Begin Object Class=/Script/UMG.$sc Name=`"$($c.Slot)`" ExportPath=`"/Script/UMG.$sc'$($WBP):WidgetTree.$($w.Name).$($c.Slot)'`"")
    [void]$sb.AppendLine('   End Object')
  }
  foreach ($c in $w.Children) {
    $sc = $c.Slot.Substring(0, $c.Slot.LastIndexOf('_'))
    [void]$sb.AppendLine("   Begin Object Name=`"$($c.Slot)`" ExportPath=`"/Script/UMG.$sc'$($WBP):WidgetTree.$($w.Name).$($c.Slot)'`"")
    foreach ($p in $c.Props) { [void]$sb.AppendLine("      $p") }
    [void]$sb.AppendLine("      Parent=`"/Script/UMG.$($w.Class)'$($w.Name)'`"")
    [void]$sb.AppendLine("      Content=`"/Script/UMG.$($c.Widget.Class)'$($c.Widget.Name)'`"")
    [void]$sb.AppendLine('   End Object')
  }
  for ($i = 0; $i -lt $w.Children.Count; $i++) {
    $sc = $w.Children[$i].Slot.Substring(0, $w.Children[$i].Slot.LastIndexOf('_'))
    [void]$sb.AppendLine("   Slots($i)=`"/Script/UMG.$sc'$($w.Children[$i].Slot)'`"")
  }
  foreach ($p in $w.Props) { [void]$sb.AppendLine("   $p") }
  if ($w.Children.Count) { [void]$sb.AppendLine('   bExpandedInDesigner=True') }
  [void]$sb.AppendLine("   DisplayLabel=`"$($w.Name)`"")
  [void]$sb.AppendLine('End Object')
  if ($w -eq $root) {
    [void]$sb.AppendLine("Begin Object Class=/Script/UMGEditor.WidgetSlotPair Name=`"WidgetSlotPair_0`" ExportPath=`"/Script/UMGEditor.WidgetSlotPair'/Engine/Transient.WidgetSlotPair_0'`"")
    [void]$sb.AppendLine("   WidgetName=`"$($root.Name)`"")
    [void]$sb.AppendLine('End Object')
  }
  foreach ($c in $w.Children) { Emit $c.Widget }
}
Emit $root
$text = $sb.ToString()
$names = [regex]::Matches($text, '(?m)^Begin Object Class=/Script/UMG\.\w+ Name="(\w+)"') | ForEach-Object { $_.Groups[1].Value }
if (($names | Sort-Object -Unique).Count -ne $names.Count) { throw 'duplicate widget names' }
[IO.File]::WriteAllText((Join-Path (Resolve-Path -LiteralPath $OutDir).Path 'WBP_PauseMenu_Designer.txt'), $text, [Text.UTF8Encoding]::new($false))
"WBP_PauseMenu_Designer.txt : $($names.Count) widgets"
