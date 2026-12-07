param([string]$OutDir, [string]$ControllerExport)
# The new pause menu, step 2 (style A "天の石板", the user, 2026-12-03): its keys and opening, and the controller handing
# the keys over. Variables from setup_pause_menu_vars.py; widgets from gen_pause_widget.ps1.
#
# WBP_PauseMenu_EventGraph.txt (paste into WBP_PauseMenu's Graph):
#   Construct     back to the top: OpenTime 0, Cat 0, Row 0, InPanel off, Refresh
#   Tick          for the first 0.5 s: the slit flashes out (0.16 s) and fades (to 0.26 s), the tablet unfolds from a line
#                 (scale Y 0.015 -> 1, 0.18 s), the dim fades in (0.12 s). Keys work all along.
#   MenuMove(Dir)    up/down: the category in the list, or the row inside the page (サウンド 3 rows, 操作 2)
#   MenuAdjust(Dir)  left/right: in the list, right enters like Enter; in a page: a gauge -/+ (0..10, camera 1..10),
#                    崖つかまり left = 自動 / right = ボタン, はい (left) / いいえ (right)
#   MenuConfirm      the list: ゲームに戻る closes, サウンド/操作 enter the page, 実績 opens the list, やり直す/タイトル/
#                    やめる enter their confirm page on いいえ. In a page: 崖つかまり toggles; はい does it, いいえ goes back
#   MenuBack         out of the page (the controller calls it on Esc while InPanel)
#   Refresh          the gold pill on Cat (dimmer while InPanel), the other categories dimmed, the page, the gauges,
#                    the chosen row lit, the chips, the confirm page's words
#   PlayMove         the menu's move sound at SE Volume x Master Volume
# Closing and the four actions go back to the controller's custom events.
#
# PauseMenu_New_Controller.txt (the whole BP_ThirdPersonPlayerController event graph, from -ControllerExport, default
# bp_export/controller_1203.txt):
#   - pa-zu -> WBP_PauseMenu, PauseMenuWidget -> PauseMenu (the create node, the variable, its type)
#   - Esc while paused: if the menu is inside a page, MenuBack instead of closing
#   - the old menu-key sections (SelectedIndex, the arrows, the volume rows) are gone: IA_MenuVertical ->
#     MenuMove(Round(value)), IA_MenuHorizontal -> MenuAdjust(Round(value)), IA_MenuConfirm -> MenuConfirm, while paused
#   - the old confirm actions stay, each now behind a custom event the menu calls: ClosePauseMenu (the unpause path),
#     PauseAchievements, PauseReset, PauseTitle, PauseQuit
# The user replaces the whole event graph (Ctrl+A, Delete, Ctrl+V).
if (-not $OutDir) { throw 'OutDir is required' }
$GenDir = if ($PSScriptRoot) { $PSScriptRoot } else { $GenDir }
if (-not $ControllerExport) { $ControllerExport = Join-Path $OutDir 'bp_export\controller_1203.txt' }
$cageGen = Join-Path $GenDir 'gen_hell_cage.ps1'
$defs = Get-Content -LiteralPath $cageGen -Encoding UTF8 | Select-Object -Skip 10 -First 172
. ([ScriptBlock]::Create(($defs -join "`n")))

# Text defaults (DefaultTextValue) on top of the cage generator's Format-Pin.
function Format-Pin($p) {
  $obj = if ($p.Obj) { "`"$($p.Obj)`"" } else { 'None' }
  $ref = if ($p.PSObject.Properties['ConstRef'] -and $p.ConstRef) { 'True' } else { 'False' }
  $s = "PinId=$($p.Id),PinName=`"$($p.Name)`","
  if ($p.Dir -eq 'out') { $s += 'Direction="EGPD_Output",' }
  $s += "PinType.PinCategory=`"$($p.Cat)`",PinType.PinSubCategory=`"$($p.Sub)`",PinType.PinSubCategoryObject=$obj,PinType.PinSubCategoryMemberReference=(),PinType.PinValueType=(),PinType.ContainerType=$($p.Container),PinType.bIsReference=$ref,PinType.bIsConst=$ref,PinType.bIsWeakPointer=False,PinType.bIsUObjectWrapper=False,PinType.bSerializeAsSinglePrecisionFloat=False,"
  if ($p.PSObject.Properties['Text'] -and $p.Text) { $s += "DefaultTextValue=NSLOCTEXT(`"PauseMenu`", `"$([guid]::NewGuid().ToString('N').ToUpper())`", `"$($p.Text)`")," }
  elseif ($null -ne $p.Default) { $s += "DefaultValue=`"$($p.Default)`"," }
  if ($p.Links.Count) { $s += 'LinkedTo=(' + (($p.Links | ForEach-Object { "$_," }) -join '') + '),' }
  $s += 'PersistentGuid=00000000000000000000000000000000,bHidden=False,bNotConnectable=False,bDefaultValueIsReadOnly=False,bDefaultValueIsIgnored=False,bAdvancedView=False,bOrphanedPin=False,'
  return "   CustomProperties Pin ($s)"
}

$WBP_CLASS = "/Script/UMG.WidgetBlueprintGeneratedClass'/Game/UI/PauseMenu/WBP_PauseMenu.WBP_PauseMenu_C'"
$PC_CLASS = "/Script/Engine.BlueprintGeneratedClass'/Game/ThirdPerson/Blueprints/BP_ThirdPersonPlayerController.BP_ThirdPersonPlayerController_C'"
$USERWIDGET = "/Script/CoreUObject.Class'/Script/UMG.UserWidget'"
$WIDGET = "/Script/CoreUObject.Class'/Script/UMG.Widget'"
$IMAGE = "/Script/CoreUObject.Class'/Script/UMG.Image'"
$TEXTBLOCK = "/Script/CoreUObject.Class'/Script/UMG.TextBlock'"
$PROGRESS = "/Script/CoreUObject.Class'/Script/UMG.ProgressBar'"
$SWITCHER = "/Script/CoreUObject.Class'/Script/UMG.WidgetSwitcher'"
$CANVAS = "/Script/CoreUObject.Class'/Script/UMG.CanvasPanel'"
$CANVAS_SLOT = "/Script/CoreUObject.Class'/Script/UMG.CanvasPanelSlot'"
$LAYOUT = "/Script/CoreUObject.Class'/Script/UMG.WidgetLayoutLibrary'"
$TEXTLIB = "/Script/CoreUObject.Class'/Script/Engine.KismetTextLibrary'"
$VECTOR2D = "/Script/CoreUObject.ScriptStruct'/Script/CoreUObject.Vector2D'"
$LINEAR = "/Script/CoreUObject.ScriptStruct'/Script/CoreUObject.LinearColor'"
$GEOMETRY = "/Script/CoreUObject.ScriptStruct'/Script/SlateCore.Geometry'"
$EASING = "/Script/CoreUObject.Enum'/Script/Engine.EEasingFunc'"
$SOUNDBASE = "/Script/CoreUObject.Class'/Script/Engine.SoundBase'"
$CONTROLLER_BASE = "/Script/CoreUObject.Class'/Script/Engine.PlayerController'"

# sRGB hex -> a LinearColor default.
function LinColor([string]$hex) {
  $c = @(0, 2, 4) | ForEach-Object {
    $s = [Convert]::ToInt32($hex.Substring($_, 2), 16) / 255.0
    if ($s -le 0.04045) { $s / 12.92 } else { [Math]::Pow(($s + 0.055) / 1.055, 2.4) }
  }
  '(R={0:0.000000},G={1:0.000000},B={2:0.000000},A=1.000000)' -f $c[0], $c[1], $c[2]
}
$C_PLATE = LinColor 'efe9da'; $C_LIT = LinColor 'f1dea6'; $C_GOLD = LinColor 'c9a44c'; $C_WHITE = LinColor 'ffffff'

# ----- small builders -----
function Ev($name, [double]$x, [double]$y, [string]$parent = $USERWIDGET) {
  $n = New-Node '/Script/BlueprintGraph.K2Node_Event' @("EventReference=(MemberParent=`"$parent`",MemberName=`"$name`")", 'bOverrideFunction=True') $x $y
  Add-Pin $n 'then' 'out' 'exec'
  return $n
}
function Custom($name, [double]$x, [double]$y, [string]$intParam = '') {
  $n = New-Node '/Script/BlueprintGraph.K2Node_CustomEvent' @("CustomFunctionName=`"$name`"") $x $y
  Add-Pin $n 'then' 'out' 'exec'
  if ($intParam) {
    Add-Pin $n $intParam 'out' 'int'
    $n.Props += "CustomProperties UserDefinedPin (PinName=`"$intParam`",PinType=(PinCategory=`"int`"),DesiredPinDirection=EGPD_Output,PinDefaultValue=`"0`")"
  }
  return $n
}
# Calls one of this widget's own events.
function Self([string]$func, [double]$x, [double]$y) {
  $n = New-Call $null $func $false $x $y
  return $n
}
function IGet($name, [double]$x, [double]$y) { New-VarGet $name $null 'int' '' $null $x $y }
function BGet($name, [double]$x, [double]$y) { New-VarGet $name $null 'bool' '' $null $x $y }
function ISet($name, [double]$x, [double]$y, $value = $null) {
  $n = New-VarSet $name $null 'int' $null $x $y
  if ($null -ne $value) { (Get-Pin $n $name).Default = "$value" }
  return $n
}
function BSet($name, [double]$x, [double]$y, $value = $null) {
  $n = New-VarSet $name $null 'bool' $null $x $y
  if ($null -ne $value) { (Get-Pin $n $name).Default = $value }
  return $n
}
function GetWidget($name, $class, [double]$x, [double]$y) { New-VarGet $name $null 'object' '' $class $x $y }
function IntOp($op, $func, $outCat, [double]$x, [double]$y) { New-Operator $op $func 'int' '' $outCat $x $y }
# (int node.pin) == value
function IsInt($node, $pin, $value, [double]$x, [double]$y) {
  $n = IntOp 'EqualEqual' 'EqualEqual_IntInt' 'bool' $x $y
  Connect $node $pin $n 'A'; (Get-Pin $n 'B').Default = "$value"
  return $n
}
function IntCompare($op, $func, $node, $pin, $value, [double]$x, [double]$y) {
  $n = IntOp $op $func 'bool' $x $y
  Connect $node $pin $n 'A'; (Get-Pin $n 'B').Default = "$value"
  return $n
}
function MathPure($func, [string[]]$spec, [double]$x, [double]$y, [string]$parent = $MATH) {
  # spec: "name|in/out|cat|sub|obj|default"
  $n = New-Call $parent $func $true $x $y
  foreach ($s in $spec) {
    $f = $s -split '\|'
    $obj = if ($f.Count -gt 4 -and $f[4]) { (Get-Variable -Name $f[4] -ValueOnly) } else { $null }
    $def = if ($f.Count -gt 5 -and $f[5] -ne '') { $f[5] } else { $null }
    Add-Pin $n $f[0] $f[1] $f[2] $f[3] $obj $def
  }
  return $n
}
function AndB($a, $aPin, $b, $bPin, [double]$x, [double]$y) {
  $n = MathPure 'BooleanAND' @('A|in|bool', 'B|in|bool', 'ReturnValue|out|bool') $x $y
  Connect $a $aPin $n 'A'; Connect $b $bPin $n 'B'
  return $n
}
function ClampInt($valueNode, $valuePin, $min, $max, [double]$x, [double]$y) {
  $n = MathPure 'Clamp' @('Value|in|int', "Min|in|int|||$min", "Max|in|int|||$max", 'ReturnValue|out|int') $x $y
  Connect $valueNode $valuePin $n 'Value'
  return $n
}
function AddInts($a, $aPin, $b, $bPin, [double]$x, [double]$y) {
  $n = IntOp 'Add' 'Add_IntInt' 'int' $x $y
  Connect $a $aPin $n 'A'; Connect $b $bPin $n 'B'
  return $n
}
function Map($valueNode, $valuePin, $a, $b, $oa, $ob, [double]$x, [double]$y) {
  $n = MathPure 'MapRangeClamped' @('Value|in|real|double', "InRangeA|in|real|double||$a", "InRangeB|in|real|double||$b", "OutRangeA|in|real|double||$oa", "OutRangeB|in|real|double||$ob", 'ReturnValue|out|real|double') $x $y
  Connect $valueNode $valuePin $n 'Value'
  return $n
}
function WidgetCall($class, $func, $widgetName, [string[]]$spec, [double]$x, [double]$y) {
  $n = New-Call $class $func $false $x $y
  Add-Pin $n 'self' 'in' 'object' '' $class
  foreach ($s in $spec) {
    $f = $s -split '\|'
    $obj = if ($f.Count -gt 4 -and $f[4]) { (Get-Variable -Name $f[4] -ValueOnly) } else { $null }
    $def = if ($f.Count -gt 5 -and $f[5] -ne '') { $f[5] } else { $null }
    Add-Pin $n $f[0] $f[1] $f[2] $f[3] $obj $def
  }
  $getterClass = switch ($widgetName) { { $_ -like 'Bar*' } { $PROGRESS } { $_ -like 'Value*' -or $_ -like 'Heading*' -or $_ -like 'Body*' -or $_ -like 'Cat*' } { $TEXTBLOCK } 'Pages' { $SWITCHER } 'Tablet' { $CANVAS } default { $IMAGE } }
  Connect (GetWidget $widgetName $getterClass ($x - 220) ($y + 160)) $widgetName $n 'self'
  return $n
}
# The controller, through the owning player.
function ToController($func, [double]$x, [double]$y) {
  $owner = New-Call $USERWIDGET 'GetOwningPlayer' $true ($x - 480) ($y + 180)
  Add-Pin $owner 'self' 'in' 'object' '' $USERWIDGET
  Add-Pin $owner 'ReturnValue' 'out' 'object' '' $CONTROLLER_BASE
  # An exec cast (a pasted "pure" cast comes in with exec pins, unwired, and is pruned): wire into the cast.
  $cast = New-Node '/Script/BlueprintGraph.K2Node_DynamicCast' @("TargetType=`"$PC_CLASS`"") ($x - 250) $y
  Add-Exec $cast
  Add-Pin $cast 'CastFailed' 'out' 'exec'
  Add-Pin $cast 'Object' 'in' 'object' '' $OBJECT
  Add-Pin $cast 'AsBP Third Person Player Controller' 'out' 'object' '' $PC_CLASS
  Add-Pin $cast 'bSuccess' 'out' 'bool'
  Connect $owner 'ReturnValue' $cast 'Object'
  $n = New-Call $PC_CLASS $func $false ($x + 100) $y
  Add-Pin $n 'self' 'in' 'object' '' $PC_CLASS
  Connect $cast 'AsBP Third Person Player Controller' $n 'self'
  Connect $cast 'then' $n 'execute'
  return $cast
}

# ==================================== WBP_PauseMenu ====================================
Reset-Graph 100

# ----- Construct -----
$construct = Ev 'Construct' 0 0
$c1 = New-VarSet 'OpenTime' $null 'real' $null 300 0; (Get-Pin $c1 'OpenTime').Sub = 'double'; (Get-Pin $c1 'Output_Get').Sub = 'double'; (Get-Pin $c1 'OpenTime').Default = '0.0'
$c1b = New-VarSet 'OpenStart' $null 'real' $null 420 -250; (Get-Pin $c1b 'OpenStart').Sub = 'double'; (Get-Pin $c1b 'Output_Get').Sub = 'double'
$startNow = New-Call $STATICS 'GetRealTimeSeconds' $true 250 -150
Add-Pin $startNow 'ReturnValue' 'out' 'real' 'double'
Connect $startNow 'ReturnValue' $c1b 'OpenStart'
$c2 = ISet 'Cat' 550 0 0
$c3 = ISet 'Row' 800 0 0
$c4 = BSet 'InPanel' 1050 0 'false'
# Step 3 (2026-12-04): the settings from the game instance - the title screen's Master / BGM / SE Volume (0..1, shown
# 0..10), CameraLevel (1..10) and AutoGrab - so both menus show and change the same values.
function GiCastExec([double]$x, [double]$y) {
  $gi = New-Call $STATICS 'GetGameInstance' $true ($x - 250) ($y + 200)
  Add-Pin $gi 'ReturnValue' 'out' 'object' '' $GAMEINST
  $cast = New-Node '/Script/BlueprintGraph.K2Node_DynamicCast' @("TargetType=`"$GI_CLASS`"") $x $y
  Add-Exec $cast
  Add-Pin $cast 'CastFailed' 'out' 'exec'
  Add-Pin $cast 'Object' 'in' 'object' '' $OBJECT
  Add-Pin $cast $GI_OUT 'out' 'object' '' $GI_CLASS
  Add-Pin $cast 'bSuccess' 'out' 'bool'
  Connect $gi 'ReturnValue' $cast 'Object'
  return $cast
}
$loadCast = GiCastExec 1300 0
$loads = @()
$lx = 1600
foreach ($v in @(@('VolMaster', 'Master Volume'), @('VolBgm', 'BGM Volume'), @('VolSe', 'SE Volume'))) {
  $ten = New-Operator 'Multiply' 'Multiply_DoubleDouble' 'real' 'double' 'real' ($lx - 150) -250
  (Get-Pin $ten 'ReturnValue').Sub = 'double'
  Connect (GiGet $loadCast $v[1] 'real' 'double' ($lx - 350) -250) $v[1] $ten 'A'; (Get-Pin $ten 'B').Default = '10.0'
  $round = MathPure 'Round' @('A|in|real|double', 'ReturnValue|out|int') ($lx - 50) -150
  Connect $ten 'ReturnValue' $round 'A'
  $set = ISet $v[0] $lx 0
  Connect $round 'ReturnValue' $set $v[0]
  $loads += $set; $lx += 300
}
$camSet = ISet 'Camera' $lx 0
Connect (GiGet $loadCast 'CameraLevel' 'int' '' ($lx - 200) -200) 'CameraLevel' $camSet 'Camera'
$loads += $camSet; $lx += 300
$grabLoad = BSet 'GrabAuto' $lx 0
Connect (GiGet $loadCast 'AutoGrab' 'bool' '' ($lx - 200) -200) 'AutoGrab' $grabLoad 'GrabAuto'
$loads += $grabLoad; $lx += 300
$c5 = Self 'Refresh' $lx 0
Connect $construct 'then' $c1 'execute'
Chain @($c1, $c1b, $c2, $c3, $c4, $loadCast)
Connect $loadCast 'then' $loads[0] 'execute'
Chain (@($loads) + @($c5))
Connect $loadCast 'CastFailed' $c5 'execute'

# ----- Tick: the opening -----
$tick = Ev 'Tick' 0 400
Add-Pin $tick 'MyGeometry' 'out' 'struct' '' $GEOMETRY
Add-Pin $tick 'InDeltaTime' 'out' 'real' 'float'
$tGet = New-VarGet 'OpenTime' $null 'real' 'double' $null 100 600
$opening = New-Branch 300 400
$still = New-Operator 'Less' 'Less_DoubleDouble' 'real' 'double' 'bool' 200 520
Connect $tGet 'OpenTime' $still 'A'; (Get-Pin $still 'B').Default = '0.5'
Connect $still 'ReturnValue' $opening 'Condition'
# The clock: real seconds since Construct (the frame's delta stayed 0 here while the game is paused, 2026-12-03).
$now = New-Call $STATICS 'GetRealTimeSeconds' $true 250 650
Add-Pin $now 'ReturnValue' 'out' 'real' 'double'
$sum = New-Operator 'Subtract' 'Subtract_DoubleDouble' 'real' 'double' 'real' 450 600
(Get-Pin $sum 'ReturnValue').Sub = 'double'
Connect $now 'ReturnValue' $sum 'A'
Connect (New-VarGet 'OpenStart' $null 'real' 'double' $null 250 750) 'OpenStart' $sum 'B'
$tSet = New-VarSet 'OpenTime' $null 'real' $null 600 400; (Get-Pin $tSet 'OpenTime').Sub = 'double'; (Get-Pin $tSet 'Output_Get').Sub = 'double'
Connect $sum 'ReturnValue' $tSet 'OpenTime'
$t = $tSet   # Output_Get = the new time
# The tablet: unfolds from a line.
# (Straight map ranges: an Ease node with its enum pin went missing in the editor, 2026-12-03.)
$easeScale = Map $t 'Output_Get' '0.0' '0.18' '0.015' '1.0' 1100 700
$scaleVec = MathPure 'MakeVector2D' @('X|in|real|double||1.0', 'Y|in|real|double', 'ReturnValue|out|struct||VECTOR2D') 1350 700
Connect $easeScale 'ReturnValue' $scaleVec 'Y'
$s1 = WidgetCall $WIDGET 'SetRenderScale' 'Tablet' @('Scale|in|struct||VECTOR2D') 1600 400
Connect $scaleVec 'ReturnValue' $s1 'Scale'
$easeFade = Map $t 'Output_Get' '0.0' '0.18' '0.6' '1.0' 1350 900
$s2 = WidgetCall $WIDGET 'SetRenderOpacity' 'Tablet' @('InOpacity|in|real|float') 1900 400
Connect $easeFade 'ReturnValue' $s2 'InOpacity'
# The slit: out to full width by 0.16 s, gone by 0.26 s.
$slitW = Map $t 'Output_Get' '0.0' '0.16' '0.2' '1.0' 1900 1100
$slitVec = MathPure 'MakeVector2D' @('X|in|real|double', 'Y|in|real|double||1.0', 'ReturnValue|out|struct||VECTOR2D') 2150 1100
Connect $slitW 'ReturnValue' $slitVec 'X'
$s3 = WidgetCall $WIDGET 'SetRenderScale' 'Slit' @('Scale|in|struct||VECTOR2D') 2200 400
Connect $slitVec 'ReturnValue' $s3 'Scale'
$slitA = Map $t 'Output_Get' '0.16' '0.26' '1.0' '0.0' 2250 1300
$s4 = WidgetCall $WIDGET 'SetRenderOpacity' 'Slit' @('InOpacity|in|real|float') 2500 400
Connect $slitA 'ReturnValue' $s4 'InOpacity'
$dimA = Map $t 'Output_Get' '0.0' '0.12' '0.0' '1.0' 2550 1300
$s5 = WidgetCall $WIDGET 'SetRenderOpacity' 'Dim' @('InOpacity|in|real|float') 2800 400
Connect $dimA 'ReturnValue' $s5 'InOpacity'
Connect $tick 'then' $opening 'execute'
Connect $opening 'then' $tSet 'execute'
Chain @($tSet, $s1, $s2, $s3, $s4, $s5)

# ----- PlayMove -----
$pm = Custom 'PlayMove' 0 1700
$snd = New-Call $STATICS 'PlaySound2D' $false 700 1700
Add-Pin $snd 'Sound' 'in' 'object' '' $SOUNDBASE
Add-Pin $snd 'VolumeMultiplier' 'in' 'real' 'float' $null '1.0'
Add-Pin $snd 'bIsUISound' 'in' 'bool' '' $null 'true'
Connect (New-VarGet 'MoveSound' $null 'object' '' $SOUNDBASE 450 1850) 'MoveSound' $snd 'Sound'
$gi = New-Call $STATICS 'GetGameInstance' $true 0 1950
Add-Pin $gi 'ReturnValue' 'out' 'object' '' $GAMEINST
$giCast = New-Node '/Script/BlueprintGraph.K2Node_DynamicCast' @("TargetType=`"$GI_CLASS`"") 250 1700
Add-Exec $giCast
Add-Pin $giCast 'CastFailed' 'out' 'exec'
Add-Pin $giCast 'Object' 'in' 'object' '' $OBJECT
Add-Pin $giCast $GI_OUT 'out' 'object' '' $GI_CLASS
Add-Pin $giCast 'bSuccess' 'out' 'bool'
Connect $gi 'ReturnValue' $giCast 'Object'
$vol = New-Operator 'Multiply' 'Multiply_DoubleDouble' 'real' 'double' 'real' 500 2000
(Get-Pin $vol 'ReturnValue').Sub = 'double'
Connect (GiGet $giCast 'SE Volume' 'real' 'double' 300 2050) 'SE Volume' $vol 'A'
Connect (GiGet $giCast 'Master Volume' 'real' 'double' 300 2150) 'Master Volume' $vol 'B'
Connect $vol 'ReturnValue' $snd 'VolumeMultiplier'
Connect $pm 'then' $giCast 'execute'
Connect $giCast 'then' $snd 'execute'

# ----- MenuMove(Dir) -----
$mv = Custom 'MenuMove' 0 2500 'Dir'
$mvPanel = New-Branch 300 2500
Connect (BGet 'InPanel' 150 2650) 'InPanel' $mvPanel 'Condition'
Connect $mv 'then' $mvPanel 'execute'
# The list.
$catNow = IGet 'Cat' 300 2800
$catNew = ClampInt (AddInts $catNow 'Cat' $mv 'Dir' 500 2800) 'ReturnValue' 0 6 700 2800
$catMoved = New-Branch 950 2700
$catDiff = New-Operator 'NotEqual' 'NotEqual_IntInt' 'int' '' 'bool' 850 2850
Connect $catNew 'ReturnValue' $catDiff 'A'; Connect $catNow 'Cat' $catDiff 'B'
Connect $catDiff 'ReturnValue' $catMoved 'Condition'
$catSet = ISet 'Cat' 1200 2700
Connect $catNew 'ReturnValue' $catSet 'Cat'
$mvSound = Self 'PlayMove' 1700 2500
$mvRefresh = Self 'Refresh' 1950 2500
Connect $mvPanel 'else' $catMoved 'execute'
Connect $catMoved 'then' $catSet 'execute'
Connect $catSet 'then' $mvSound 'execute'
Connect $mvSound 'then' $mvRefresh 'execute'
# Inside a page: rows go up/down on サウンド (3) and 操作 (2); not on the confirm pages (はい/いいえ go left/right).
$catIn = IGet 'Cat' 300 3100
$vertical = New-Branch 550 3000
Connect (IntCompare 'Less' 'Less_IntInt' $catIn 'Cat' 4 450 3150) 'ReturnValue' $vertical 'Condition'
$rowNow = IGet 'Row' 600 3300
$rowMax = MathPure 'SelectInt' @('A|in|int|||2', 'B|in|int|||1', 'bPickA|in|bool', 'ReturnValue|out|int') 600 3450
Connect (IsInt $catIn 'Cat' 1 450 3450) 'ReturnValue' $rowMax 'bPickA'
$rowSum = AddInts $rowNow 'Row' $mv 'Dir' 800 3300
$rowNew = MathPure 'Clamp' @('Value|in|int', 'Min|in|int|||0', 'Max|in|int', 'ReturnValue|out|int') 1000 3300
Connect $rowSum 'ReturnValue' $rowNew 'Value'; Connect $rowMax 'ReturnValue' $rowNew 'Max'
$rowMoved = New-Branch 1200 3000
$rowDiff = New-Operator 'NotEqual' 'NotEqual_IntInt' 'int' '' 'bool' 1150 3400
Connect $rowNew 'ReturnValue' $rowDiff 'A'; Connect $rowNow 'Row' $rowDiff 'B'
Connect $rowDiff 'ReturnValue' $rowMoved 'Condition'
$rowSet = ISet 'Row' 1450 3000
Connect $rowNew 'ReturnValue' $rowSet 'Row'
Connect $mvPanel 'then' $vertical 'execute'
Connect $vertical 'then' $rowMoved 'execute'
Connect $rowMoved 'then' $rowSet 'execute'
Connect $rowSet 'then' $mvSound 'execute'

# ----- MenuAdjust(Dir) -----
$ad = Custom 'MenuAdjust' 0 3900 'Dir'
$adPanel = New-Branch 300 3900
Connect (BGet 'InPanel' 150 4050) 'InPanel' $adPanel 'Condition'
Connect $ad 'then' $adPanel 'execute'
# The list: right = Enter.
$right = New-Branch 550 4200
Connect (IntCompare 'Greater' 'Greater_IntInt' $ad 'Dir' 0 400 4350) 'ReturnValue' $right 'Condition'
$adEnter = Self 'MenuConfirm' 800 4200
Connect $adPanel 'else' $right 'execute'
Connect $right 'then' $adEnter 'execute'
# In a page.
$adSound = Self 'PlayMove' 3300 3900
$adRefresh = Self 'Refresh' 3550 3900
Connect $adSound 'then' $adRefresh 'execute'
$adCat = IGet 'Cat' 400 4600
$isSoundPage = New-Branch 600 3900
Connect (IsInt $adCat 'Cat' 1 500 4050) 'ReturnValue' $isSoundPage 'Condition'
Connect $adPanel 'then' $isSoundPage 'execute'
$adRow = IGet 'Row' 700 4700
# One gauge: Var = Clamp(Var + Dir, min, 10), when Row == row.
function GaugeStep($var, [int]$row, [int]$min, [double]$x, [double]$y) {
  $b = New-Branch $x $y
  Connect (IsInt $adRow 'Row' $row ($x - 100) ($y + 150)) 'ReturnValue' $b 'Condition'
  $v = IGet $var ($x + 50) ($y + 300)
  $n = ClampInt (AddInts $v $var $ad 'Dir' ($x + 220) ($y + 300)) 'ReturnValue' $min 10 ($x + 420) ($y + 300)
  $s = ISet $var ($x + 300) $y
  Connect $n 'ReturnValue' $s $var
  Connect $b 'then' $s 'execute'
  Connect $s 'then' $adSound 'execute'
  return $b
}
$gMaster = GaugeStep 'VolMaster' 0 0 900 3900
$gBgm = GaugeStep 'VolBgm' 1 0 1500 3900
$gSe = GaugeStep 'VolSe' 2 0 2100 3900
Connect $isSoundPage 'then' $gMaster 'execute'
Connect $gMaster 'else' $gBgm 'execute'
Connect $gBgm 'else' $gSe 'execute'
$isControlPage = New-Branch 900 4500
Connect (IsInt $adCat 'Cat' 2 750 4650) 'ReturnValue' $isControlPage 'Condition'
Connect $isSoundPage 'else' $isControlPage 'execute'
$gCam = GaugeStep 'Camera' 0 1 1200 4500
Connect $isControlPage 'then' $gCam 'execute'
# 崖つかまり: left = 自動, right = ボタン.
$grabSet = BSet 'GrabAuto' 1800 4500
Connect (IntCompare 'Less' 'Less_IntInt' $ad 'Dir' 0 1650 4700) 'ReturnValue' $grabSet 'GrabAuto'
Connect $gCam 'else' $grabSet 'execute'
Connect $grabSet 'then' $adSound 'execute'
# The confirm pages: left = はい (row 0), right = いいえ (row 1).
$isConfirmPage = New-Branch 1200 5100
Connect (IntCompare 'GreaterEqual' 'GreaterEqual_IntInt' $adCat 'Cat' 4 1050 5250) 'ReturnValue' $isConfirmPage 'Condition'
Connect $isControlPage 'else' $isConfirmPage 'execute'
$yesNo = ISet 'Row' 1500 5100
$pickYes = MathPure 'SelectInt' @('A|in|int|||0', 'B|in|int|||1', 'bPickA|in|bool', 'ReturnValue|out|int') 1350 5300
Connect (IntCompare 'Less' 'Less_IntInt' $ad 'Dir' 0 1150 5400) 'ReturnValue' $pickYes 'bPickA'
Connect $pickYes 'ReturnValue' $yesNo 'Row'
Connect $isConfirmPage 'then' $yesNo 'execute'
Connect $yesNo 'then' $adSound 'execute'

# ----- MenuConfirm -----
$cf = Custom 'MenuConfirm' 0 5900
$cfPanel = New-Branch 300 5900
Connect (BGet 'InPanel' 150 6050) 'InPanel' $cfPanel 'Condition'
Connect $cf 'then' $cfPanel 'execute'
$cfCat = IGet 'Cat' 300 6400
$cfSound = Self 'PlayMove' 3300 5900
$cfRefresh = Self 'Refresh' 3550 5900
Connect $cfSound 'then' $cfRefresh 'execute'
# The list.
$isResume = New-Branch 550 6200
Connect (IsInt $cfCat 'Cat' 0 450 6350) 'ReturnValue' $isResume 'Condition'
Connect $cfPanel 'else' $isResume 'execute'
Connect $isResume 'then' (ToController 'ClosePauseMenu' 1000 6100) 'execute'
$isAch = New-Branch 850 6400
Connect (IsInt $cfCat 'Cat' 3 700 6550) 'ReturnValue' $isAch 'Condition'
Connect $isResume 'else' $isAch 'execute'
Connect $isAch 'then' (ToController 'PauseAchievements' 1300 6300) 'execute'
$isConfirmCat = New-Branch 1150 6650
Connect (IntCompare 'GreaterEqual' 'GreaterEqual_IntInt' $cfCat 'Cat' 4 1000 6800) 'ReturnValue' $isConfirmCat 'Condition'
Connect $isAch 'else' $isConfirmCat 'execute'
# サウンド / 操作: in at row 0; the confirm pages: in on いいえ (row 1).
$enterRow = ISet 'Row' 1450 6650
$enterPick = MathPure 'SelectInt' @('A|in|int|||1', 'B|in|int|||0', 'bPickA|in|bool', 'ReturnValue|out|int') 1300 6850
Connect (IntCompare 'GreaterEqual' 'GreaterEqual_IntInt' $cfCat 'Cat' 4 1100 6950) 'ReturnValue' $enterPick 'bPickA'
Connect $enterPick 'ReturnValue' $enterRow 'Row'
$enterIn = BSet 'InPanel' 1700 6650 'true'
Connect $isConfirmCat 'then' $enterRow 'execute'
$isPage = New-Branch 1450 6950
Connect (IntCompare 'Greater' 'Greater_IntInt' $cfCat 'Cat' 0 1300 7100) 'ReturnValue' $isPage 'Condition'
Connect $isConfirmCat 'else' $isPage 'execute'
Connect $isPage 'then' $enterRow 'execute'
Connect $enterRow 'then' $enterIn 'execute'
Connect $enterIn 'then' $cfSound 'execute'
# Inside a page.
$cfRow = IGet 'Row' 600 7500
$inConfirm = New-Branch 550 7300
Connect (IntCompare 'GreaterEqual' 'GreaterEqual_IntInt' $cfCat 'Cat' 4 450 7450) 'ReturnValue' $inConfirm 'Condition'
Connect $cfPanel 'then' $inConfirm 'execute'
$saidYes = New-Branch 850 7300
Connect (IsInt $cfRow 'Row' 0 750 7450) 'ReturnValue' $saidYes 'Condition'
Connect $inConfirm 'then' $saidYes 'execute'
$isReset = New-Branch 1100 7300
Connect (IsInt $cfCat 'Cat' 4 1000 7450) 'ReturnValue' $isReset 'Condition'
Connect $saidYes 'then' $isReset 'execute'
Connect $isReset 'then' (ToController 'PauseReset' 1650 7200) 'execute'
$isTitle = New-Branch 1350 7600
Connect (IsInt $cfCat 'Cat' 5 1250 7750) 'ReturnValue' $isTitle 'Condition'
Connect $isReset 'else' $isTitle 'execute'
Connect $isTitle 'then' (ToController 'PauseTitle' 1900 7500) 'execute'
Connect $isTitle 'else' (ToController 'PauseQuit' 1900 7800) 'execute'
$saidNo = BSet 'InPanel' 1150 8000 'false'
Connect $saidYes 'else' $saidNo 'execute'
Connect $saidNo 'then' $cfSound 'execute'
# 操作's 崖つかまり row: Enter toggles.
$onGrab = New-Branch 850 8300
$grabRow = AndB (IsInt $cfCat 'Cat' 2 600 8450) 'ReturnValue' (IsInt $cfRow 'Row' 1 600 8550) 'ReturnValue' 750 8450
Connect $grabRow 'ReturnValue' $onGrab 'Condition'
Connect $inConfirm 'else' $onGrab 'execute'
$flip = BSet 'GrabAuto' 1100 8300
$not = MathPure 'Not_PreBool' @('A|in|bool', 'ReturnValue|out|bool') 1000 8500
Connect (BGet 'GrabAuto' 850 8550) 'GrabAuto' $not 'A'
Connect $not 'ReturnValue' $flip 'GrabAuto'
Connect $onGrab 'then' $flip 'execute'
Connect $flip 'then' $cfSound 'execute'

# ----- MenuBack -----
$bk = Custom 'MenuBack' 0 8900
$bkSet = BSet 'InPanel' 300 8900 'false'
$bkSound = Self 'PlayMove' 550 8900
$bkRefresh = Self 'Refresh' 800 8900
Connect $bk 'then' $bkSet 'execute'
Chain @($bkSet, $bkSound, $bkRefresh)

# ----- ApplySettings: the values back into the game instance (never quite 0: a silent BGM can lose its place), then
# the BGM's volume the title screen's way (UpdateBGMVolum: BGM Volume x Master Volume). Sounds read SE / Master as
# they play; the character reads CameraLevel every look and AutoGrab when it grabs.
$ap = Custom 'ApplySettings' 0 12000
$apCast = GiCastExec 300 12000
Connect $ap 'then' $apCast 'execute'
$applies = @()
$ax = 650
foreach ($v in @(@('VolMaster', 'Master Volume'), @('VolBgm', 'BGM Volume'), @('VolSe', 'SE Volume'))) {
  $d = MathPure 'Conv_IntToDouble' @('InInt|in|int', 'ReturnValue|out|real|double') ($ax - 300) 12300
  Connect (IGet $v[0] ($ax - 450) 12300) $v[0] $d 'InInt'
  $tenth = New-Operator 'Multiply' 'Multiply_DoubleDouble' 'real' 'double' 'real' ($ax - 150) 12300
  (Get-Pin $tenth 'ReturnValue').Sub = 'double'
  Connect $d 'ReturnValue' $tenth 'A'; (Get-Pin $tenth 'B').Default = '0.1'
  $floor = MathPure 'FMax' @('A|in|real|double', 'B|in|real|double||0.001', 'ReturnValue|out|real|double') ($ax - 50) 12450
  Connect $tenth 'ReturnValue' $floor 'A'
  $set = GiSet $apCast $v[1] 'real' 'double' $ax 12000
  Connect $floor 'ReturnValue' $set $v[1]
  $applies += $set; $ax += 350
}
$camApply = GiSet $apCast 'CameraLevel' 'int' '' $ax 12000
Connect (IGet 'Camera' ($ax - 200) 12300) 'Camera' $camApply 'CameraLevel'
$applies += $camApply; $ax += 350
$grabApply = GiSet $apCast 'AutoGrab' 'bool' '' $ax 12000
Connect (BGet 'GrabAuto' ($ax - 200) 12300) 'GrabAuto' $grabApply 'AutoGrab'
$applies += $grabApply; $ax += 350
$bgm = New-Call $GI_CLASS 'UpdateBGMVolum' $false $ax 12000
Add-Pin $bgm 'self' 'in' 'object' '' $GI_CLASS
Connect $apCast $GI_OUT $bgm 'self'
$applies += $bgm
Connect $apCast 'then' $applies[0] 'execute'
Chain $applies

# ----- Refresh -----
$rf = Custom 'Refresh' 0 9500
$rfApply = Self 'ApplySettings' 150 9350
$rCat = IGet 'Cat' 100 9800
$rRow = IGet 'Row' 100 10000
$rIn = BGet 'InPanel' 100 10200
$steps = [System.Collections.Generic.List[object]]::new()
$x = 400
# The pill on row Cat.
$slotOf = MathPure 'SlotAsCanvasSlot' @('Widget|in|object||WIDGET', 'ReturnValue|out|object||CANVAS_SLOT') ($x - 100) 9750 $LAYOUT
Connect (GetWidget 'Selection' $IMAGE ($x - 300) 9750) 'Selection' $slotOf 'Widget'
$times = IntOp 'Multiply' 'Multiply_IntInt' 'int' ($x - 100) 9900
Connect $rCat 'Cat' $times 'A'; (Get-Pin $times 'B').Default = '81'
$plus = IntOp 'Add' 'Add_IntInt' 'int' ($x + 50) 9900
Connect $times 'ReturnValue' $plus 'A'; (Get-Pin $plus 'B').Default = '181'
$toD = MathPure 'Conv_IntToDouble' @('InInt|in|int', 'ReturnValue|out|real|double') ($x + 200) 9900
Connect $plus 'ReturnValue' $toD 'InInt'
$pos = MathPure 'MakeVector2D' @('X|in|real|double||71.0', 'Y|in|real|double', 'ReturnValue|out|struct||VECTOR2D') ($x + 350) 9900
Connect $toD 'ReturnValue' $pos 'Y'
$setPos = New-Call $CANVAS_SLOT 'SetPosition' $false $x 9500
Add-Pin $setPos 'self' 'in' 'object' '' $CANVAS_SLOT
Add-Pin $setPos 'InPosition' 'in' 'struct' '' $VECTOR2D
Connect $slotOf 'ReturnValue' $setPos 'self'; Connect $pos 'ReturnValue' $setPos 'InPosition'
$steps.Add($setPos); $x += 300
# The pill dims while the keys are inside the page.
$pillA = MathPure 'SelectFloat' @('A|in|real|double||0.55', 'B|in|real|double||1.0', 'bPickA|in|bool', 'ReturnValue|out|real|double') ($x - 100) 10100
Connect $rIn 'InPanel' $pillA 'bPickA'
$n = WidgetCall $WIDGET 'SetRenderOpacity' 'Selection' @('InOpacity|in|real|float') $x 9500
Connect $pillA 'ReturnValue' $n 'InOpacity'; $steps.Add($n); $x += 300
# The page.
$page = MathPure 'Min' @('A|in|int', 'B|in|int|||4', 'ReturnValue|out|int') ($x - 100) 9900
Connect $rCat 'Cat' $page 'A'
$n = WidgetCall $SWITCHER 'SetActiveWidgetIndex' 'Pages' @('Index|in|int') $x 9500
Connect $page 'ReturnValue' $n 'Index'; $steps.Add($n); $x += 300
# The other categories dimmed.
for ($i = 0; $i -lt 7; $i++) {
  $o = MathPure 'SelectFloat' @('A|in|real|double||1.0', 'B|in|real|double||0.7', 'bPickA|in|bool', 'ReturnValue|out|real|double') ($x - 100) 10100
  Connect (IsInt $rCat 'Cat' $i ($x - 250) 10250) 'ReturnValue' $o 'bPickA'
  $n = WidgetCall $WIDGET 'SetRenderOpacity' "Cat$i" @('InOpacity|in|real|float') $x 9500
  Connect $o 'ReturnValue' $n 'InOpacity'; $steps.Add($n); $x += 300
}
# The gauges.
foreach ($g in @(@('Master', 'VolMaster'), @('Bgm', 'VolBgm'), @('Se', 'VolSe'), @('Camera', 'Camera'))) {
  $v = IGet $g[1] ($x - 300) 10000
  $d = MathPure 'Conv_IntToDouble' @('InInt|in|int', 'ReturnValue|out|real|double') ($x - 150) 10000
  Connect $v $g[1] $d 'InInt'
  $tenth = New-Operator 'Multiply' 'Multiply_DoubleDouble' 'real' 'double' 'real' ($x - 50) 10150
  (Get-Pin $tenth 'ReturnValue').Sub = 'double'
  Connect $d 'ReturnValue' $tenth 'A'; (Get-Pin $tenth 'B').Default = '0.1'
  $n = WidgetCall $PROGRESS 'SetPercent' "Bar$($g[0])" @('InPercent|in|real|float') $x 9500
  Connect $tenth 'ReturnValue' $n 'InPercent'; $steps.Add($n); $x += 300
  $txt = MathPure 'Conv_IntToText' @('Value|in|int', 'ReturnValue|out|text') ($x - 100) 10000 $TEXTLIB
  Connect $v $g[1] $txt 'Value'
  $n = WidgetCall $TEXTBLOCK 'SetText' "Value$($g[0])" @('InText|in|text') $x 9500
  Connect $txt 'ReturnValue' $n 'InText'; $steps.Add($n); $x += 300
}
# The chosen row lit: InPanel and Cat == page and Row == row.
foreach ($r in @(@('Master', 1, 0), @('Bgm', 1, 1), @('Se', 1, 2), @('Camera', 2, 0), @('Grab', 2, 1))) {
  $here = AndB $rIn 'InPanel' (IsInt $rCat 'Cat' $r[1] ($x - 400) 10300) 'ReturnValue' ($x - 250) 10200
  $lit = AndB $here 'ReturnValue' (IsInt $rRow 'Row' $r[2] ($x - 400) 10450) 'ReturnValue' ($x - 100) 10250
  $col = MathPure 'SelectColor' @("A|in|struct||LINEAR|$C_LIT", "B|in|struct||LINEAR|$C_PLATE", 'bPickA|in|bool', 'ReturnValue|out|struct||LINEAR') ($x + 50) 10100
  Connect $lit 'ReturnValue' $col 'bPickA'
  $n = WidgetCall $IMAGE 'SetColorAndOpacity' "Row$($r[0])" @('InColorAndOpacity|in|struct||LINEAR') $x 9500
  Connect $col 'ReturnValue' $n 'InColorAndOpacity'; $steps.Add($n); $x += 350
}
# 崖つかまり's chips: the chosen one gold.
$auto = BGet 'GrabAuto' ($x - 300) 10000
foreach ($c in @(@('GrabAuto', $C_GOLD, $C_WHITE), @('GrabButton', $C_WHITE, $C_GOLD))) {
  $col = MathPure 'SelectColor' @("A|in|struct||LINEAR|$($c[1])", "B|in|struct||LINEAR|$($c[2])", 'bPickA|in|bool', 'ReturnValue|out|struct||LINEAR') ($x - 100) 10100
  Connect $auto 'GrabAuto' $col 'bPickA'
  $n = WidgetCall $IMAGE 'SetColorAndOpacity' "Chip$($c[0])" @('InColorAndOpacity|in|struct||LINEAR') $x 9500
  Connect $col 'ReturnValue' $n 'InColorAndOpacity'; $steps.Add($n); $x += 300
}
# はい / いいえ: the one the keys are on gold, once inside.
foreach ($c in @(@('Yes', 0), @('No', 1))) {
  $lit = AndB $rIn 'InPanel' (IsInt $rRow 'Row' $c[1] ($x - 350) 10300) 'ReturnValue' ($x - 200) 10200
  $col = MathPure 'SelectColor' @("A|in|struct||LINEAR|$C_GOLD", "B|in|struct||LINEAR|$C_PLATE", 'bPickA|in|bool', 'ReturnValue|out|struct||LINEAR') ($x - 50) 10100
  Connect $lit 'ReturnValue' $col 'bPickA'
  $n = WidgetCall $IMAGE 'SetColorAndOpacity' "Chip$($c[0])" @('InColorAndOpacity|in|struct||LINEAR') $x 9500
  Connect $col 'ReturnValue' $n 'InColorAndOpacity'; $steps.Add($n); $x += 300
}
Connect $rf 'then' $rfApply 'execute'
Connect $rfApply 'then' $steps[0] 'execute'
Chain $steps.ToArray()
# The confirm page's words, by Cat.
function SetWords($widget, $text, [double]$x, [double]$y) {
  $n = WidgetCall $TEXTBLOCK 'SetText' $widget @('InText|in|text') $x $y
  (Get-Pin $n 'InText') | Add-Member -NotePropertyName Text -NotePropertyValue $text
  return $n
}
$wy = 10800
$w4 = New-Branch $x $wy
Connect (IsInt $rCat 'Cat' 4 ($x - 150) ($wy + 150)) 'ReturnValue' $w4 'Condition'
Connect $steps[$steps.Count - 1] 'then' $w4 'execute'
$h4 = SetWords 'HeadingConfirm' 'ステージをやり直す' ($x + 300) $wy
$b4 = SetWords 'BodyConfirm' 'このエリアを最初から始めます。よろしいですか？' ($x + 600) $wy
Connect $w4 'then' $h4 'execute'; Connect $h4 'then' $b4 'execute'
$w5 = New-Branch ($x + 300) ($wy + 400)
Connect (IsInt $rCat 'Cat' 5 ($x + 150) ($wy + 550)) 'ReturnValue' $w5 'Condition'
Connect $w4 'else' $w5 'execute'
$h5 = SetWords 'HeadingConfirm' 'タイトルへ戻る' ($x + 600) ($wy + 400)
$b5 = SetWords 'BodyConfirm' 'タイトル画面に戻ります。よろしいですか？' ($x + 900) ($wy + 400)
Connect $w5 'then' $h5 'execute'; Connect $h5 'then' $b5 'execute'
$h6 = SetWords 'HeadingConfirm' 'ゲームをやめる' ($x + 600) ($wy + 800)
$b6 = SetWords 'BodyConfirm' 'ゲームを終了します。よろしいですか？' ($x + 900) ($wy + 800)
Connect $w5 'else' $h6 'execute'; Connect $h6 'then' $b6 'execute'

Write-Graph 'WBP_PauseMenu_EventGraph.txt'

# ==================================== the controller ====================================
$text = [IO.File]::ReadAllText($ControllerExport, [Text.Encoding]::UTF8)
$blocks = [ordered]@{}
foreach ($m in [regex]::Matches($text, '(?ms)^Begin Object Class=\S+ Name="(\w+)".*?^End Object\r?$')) { $blocks[$m.Groups[1].Value] = $m.Value.TrimEnd("`r") }
function Links($block) {
  foreach ($m in [regex]::Matches($block, 'LinkedTo=\(([^)]*)\)')) { $m.Groups[1].Value -split ',' | Where-Object { $_ } | ForEach-Object { ($_ -split ' ')[0] } }
}
function Find($pattern) {
  $hit = @($blocks.Keys | Where-Object { $blocks[$_] -match $pattern })
  if ($hit.Count -ne 1) { throw "expected one node for $pattern, found $($hit.Count)" }
  return $hit[0]
}
function PinIdOf($name, $pin) {
  if ($blocks[$name] -match "PinId=(\w+),PinName=`"$([regex]::Escape($pin))`"") { return $Matches[1] }
  throw "Pin $pin not found on $name"
}
# Every node joined (by any wire) to a start node.
function Component($start) {
  $seen = [System.Collections.Generic.HashSet[string]]::new(); $queue = [System.Collections.Generic.Queue[string]]::new()
  $queue.Enqueue($start)
  while ($queue.Count) {
    $n = $queue.Dequeue()
    if (-not $seen.Add($n)) { continue }
    foreach ($next in Links $blocks[$n]) { if ($blocks.Contains($next)) { $queue.Enqueue($next) } }
    foreach ($k in $blocks.Keys) { if (-not $seen.Contains($k) -and (@(Links $blocks[$k]) -contains $n)) { $queue.Enqueue($k) } }
  }
  return $seen
}
$evPause = Find 'InputAction="[^"]*IA_Pause\.IA_Pause'''
$evVert = Find 'InputAction="[^"]*IA_MenuVertical\.'
$evHorz = Find 'InputAction="[^"]*IA_MenuHorizontal\.'
$evConf = Find 'InputAction="[^"]*IA_MenuConfirm\.'
# The actions to keep from the confirm section (found by what they call, not by name).
$confSet = Component $evConf
function InConf($pattern) {
  $hit = @($confSet | Where-Object { $blocks[$_] -match $pattern })
  if ($hit.Count -ne 1) { throw "confirm section: expected one node for $pattern, found $($hit.Count)" }
  return $hit[0]
}
$quitNode = InConf 'MemberName="QuitGame"'
$achNode = InConf '^Begin Object Class=/Script/UMGEditor\.K2Node_CreateWidget'
$resetCall = InConf 'MemberName="ResetStage"'
$snapshotSet = InConf '(?s)^Begin Object Class=/Script/BlueprintGraph\.K2Node_VariableSet .*MemberName="SnapshotLevel"'
# The nodes in front of ResetStage / SnapshotLevel: their game-instance casts.
function ExecFrom($name) {
  $id = PinIdOf $name 'execute'
  @($blocks.Keys | Where-Object { $blocks[$_] -match "LinkedTo=\([^)]*$name $id" })
}
$resetCast = (ExecFrom $resetCall) | Where-Object { $blocks[$_] -match 'K2Node_DynamicCast' }
$titleCast = (ExecFrom $snapshotSet) | Where-Object { $blocks[$_] -match 'K2Node_DynamicCast' }
if (-not $resetCast -or -not $titleCast) { throw 'reset / title casts not found' }
# Keep: everything downstream of the four action starts (exec and data), drop the rest of the three key sections.
function Downstream([string[]]$starts) {
  $keep = [System.Collections.Generic.HashSet[string]]::new(); $queue = [System.Collections.Generic.Queue[string]]::new()
  foreach ($s in $starts) { $queue.Enqueue($s) }
  while ($queue.Count) {
    $n = $queue.Dequeue()
    if (-not $keep.Add($n)) { continue }
    foreach ($line in ($blocks[$n] -split "`n")) {
      if ($line -notmatch 'CustomProperties Pin') { continue }
      $isExecOut = $line -match 'PinCategory="exec"' -and $line -match 'Direction="EGPD_Output"'
      $isDataIn = $line -notmatch 'PinCategory="exec"' -and $line -notmatch 'Direction="EGPD_Output"'
      if (-not ($isExecOut -or $isDataIn)) { continue }
      $lk = [regex]::Match($line, 'LinkedTo=\(([^)]*)\)')
      if ($lk.Success) { foreach ($x in ($lk.Groups[1].Value -split ',' | Where-Object { $_ })) { $queue.Enqueue(($x -split ' ')[0]) } }
    }
  }
  return $keep
}
$keepActions = Downstream @($quitNode, $achNode, $resetCast, $titleCast)
$drop = [System.Collections.Generic.HashSet[string]]::new()
foreach ($set in @($confSet, (Component $evVert), (Component $evHorz))) { foreach ($n in $set) { [void]$drop.Add($n) } }
foreach ($n in $keepActions) { [void]$drop.Remove($n) }
foreach ($e in @($evVert, $evHorz, $evConf)) { [void]$drop.Remove($e) }
# Out with the dropped nodes and every wire to them.
foreach ($n in @($drop)) { $blocks.Remove($n) }
foreach ($k in @($blocks.Keys)) {
  $b = $blocks[$k]
  $b = [regex]::Replace($b, 'LinkedTo=\(([^)]*)\),', {
    param($m)
    $kept = ($m.Groups[1].Value -split ',' | Where-Object { $_ -and -not $drop.Contains(($_ -split ' ')[0]) })
    if ($kept) { 'LinkedTo=(' + (($kept | ForEach-Object { "$_," }) -join '') + '),' } else { '' }
  })
  $blocks[$k] = $b
}
# pa-zu -> WBP_PauseMenu, PauseMenuWidget -> PauseMenu.
foreach ($k in @($blocks.Keys)) {
  $b = $blocks[$k]
  $b = $b -replace 'MemberName="PauseMenuWidget",MemberGuid=\w+', 'MemberName="PauseMenu"'
  $b = $b.Replace('PinName="PauseMenuWidget"', 'PinName="PauseMenu"')
  $b = $b.Replace('/Game/UI/pa-zu.pa-zu_C', '/Game/UI/PauseMenu/WBP_PauseMenu.WBP_PauseMenu_C')
  $blocks[$k] = $b
}
if (($blocks.Values -join "`n") -match 'pa-zu') { throw 'pa-zu still referenced' }

# New nodes, wired to the kept ones by pin id.
Reset-Graph 5000
$external = [System.Collections.Generic.List[object]]::new()
function LinkOut($newNode, $newPin, $oldName, $oldPin) {
  $p = Get-Pin $newNode $newPin
  $oid = PinIdOf $oldName $oldPin
  $p.Links.Add("$oldName $oid")
  $external.Add(@($oldName, $oldPin, "$($newNode.Name) $($p.Id)"))
}
function PauseMenuGet([double]$x, [double]$y) { New-VarGet 'PauseMenu' $null 'object' '' $WBP_CLASS $x $y }
function MenuCall($func, [double]$x, [double]$y, [bool]$dir = $false) {
  $n = New-Call $WBP_CLASS $func $false $x $y
  Add-Pin $n 'self' 'in' 'object' '' $WBP_CLASS
  if ($dir) { Add-Pin $n 'Dir' 'in' 'int' '' $null '0' }
  Connect (PauseMenuGet ($x - 220) ($y + 160)) 'PauseMenu' $n 'self'
  return $n
}
# Started -> paused and the menu there -> the call.
function KeySection($event, $func, [bool]$dir, [double]$x, [double]$y) {
  $paused = New-Branch $x $y
  Connect (New-VarGet 'IsPaused' $null 'bool' '' $null ($x - 150) ($y + 150)) 'IsPaused' $paused 'Condition'
  $valid = New-Branch ($x + 250) $y
  $isValid = New-Call $SYSTEM 'IsValid' $true ($x + 100) ($y + 200)
  Add-Pin $isValid 'Object' 'in' 'object' '' $OBJECT
  Add-Pin $isValid 'ReturnValue' 'out' 'bool'
  Connect (PauseMenuGet ($x - 50) ($y + 250)) 'PauseMenu' $isValid 'Object'
  Connect $isValid 'ReturnValue' $valid 'Condition'
  Connect $paused 'then' $valid 'execute'
  $call = MenuCall $func ($x + 550) $y $dir
  Connect $valid 'then' $call 'execute'
  if ($dir) {
    $round = New-Call $MATH 'Round' $true ($x + 300) ($y + 350)
    Add-Pin $round 'A' 'in' 'real' 'double'
    Add-Pin $round 'ReturnValue' 'out' 'int'
    Connect $round 'ReturnValue' $call 'Dir'
    LinkOut $round 'A' $event 'ActionValue'
  }
  LinkOut $paused 'execute' $event 'Started'
}
function PosOf($name) { [int][regex]::Match($blocks[$name], 'NodePosX=(-?\d+)').Groups[1].Value, [int][regex]::Match($blocks[$name], 'NodePosY=(-?\d+)').Groups[1].Value }
$p = PosOf $evVert; KeySection $evVert 'MenuMove' $true ($p[0] + 400) $p[1]
$p = PosOf $evHorz; KeySection $evHorz 'MenuAdjust' $true ($p[0] + 400) $p[1]
$p = PosOf $evConf; KeySection $evConf 'MenuConfirm' $false ($p[0] + 400) $p[1]
# The actions as custom events.
foreach ($a in @(@('PauseQuit', $quitNode), @('PauseAchievements', $achNode), @('PauseReset', $resetCast), @('PauseTitle', $titleCast))) {
  $p = PosOf $a[1]
  $ev = New-Node '/Script/BlueprintGraph.K2Node_CustomEvent' @("CustomFunctionName=`"$($a[0])`"") ($p[0] - 350) $p[1]
  Add-Pin $ev 'then' 'out' 'exec'
  LinkOut $ev 'then' $a[1] 'execute'
}
# Esc while paused: inside a page -> MenuBack, else the old unpause path; ClosePauseMenu takes that path too.
$isPausedBranch = $null
$pauseSet = Component $evPause
foreach ($k in $blocks.Keys) {
  if ($blocks[$k] -notmatch '^Begin Object Class=/Script/BlueprintGraph\.K2Node_IfThenElse ' -or -not $pauseSet.Contains($k)) { continue }
  $cond = PinIdOf $k 'Condition'
  $src = [regex]::Match(($blocks[$k] -split "`n" | Where-Object { $_ -match "PinId=$cond" }), 'LinkedTo=\((\w+) ').Groups[1].Value
  if ($src -and $blocks[$src] -match 'MemberName="IsPaused"' -and $blocks[$src] -match '^Begin Object Class=/Script/BlueprintGraph\.K2Node_VariableGet ') {
    # The first one along the path (the later one, after the toggle, picks the BGM).
    if (-not $isPausedBranch -or (PosOf $k)[0] -lt (PosOf $isPausedBranch)[0]) { $isPausedBranch = $k }
  }
}
if (-not $isPausedBranch) { throw 'IsPaused branch of IA_Pause not found' }
$thenLine = $blocks[$isPausedBranch] -split "`n" | Where-Object { $_ -match 'PinName="then"' }
$unpauseStart = [regex]::Match($thenLine, 'LinkedTo=\((\w+) ').Groups[1].Value
if (-not $unpauseStart) { throw 'unpause path not found' }
$p = PosOf $isPausedBranch
$inPage = New-Branch ($p[0] + 200) ($p[1] - 350)
$inPanelGet = New-VarGet 'InPanel' $WBP_CLASS 'bool' '' $null ($p[0] + 50) ($p[1] - 200)
Connect (PauseMenuGet ($p[0] - 150) ($p[1] - 200)) 'PauseMenu' $inPanelGet 'self'
$validMenu = New-Call $SYSTEM 'IsValid' $true ($p[0] - 100) ($p[1] - 300)
Add-Pin $validMenu 'Object' 'in' 'object' '' $OBJECT
Add-Pin $validMenu 'ReturnValue' 'out' 'bool'
Connect (PauseMenuGet ($p[0] - 300) ($p[1] - 300)) 'PauseMenu' $validMenu 'Object'
$both = New-Call $MATH 'BooleanAND' $true ($p[0] + 100) ($p[1] - 300)
Add-Pin $both 'A' 'in' 'bool'; Add-Pin $both 'B' 'in' 'bool'; Add-Pin $both 'ReturnValue' 'out' 'bool'
Connect $validMenu 'ReturnValue' $both 'A'; Connect $inPanelGet 'InPanel' $both 'B'
Connect $both 'ReturnValue' $inPage 'Condition'
$back = MenuCall 'MenuBack' ($p[0] + 500) ($p[1] - 450)
Connect $inPage 'then' $back 'execute'
LinkOut $inPage 'execute' $isPausedBranch 'then'
LinkOut $inPage 'else' $unpauseStart 'execute'
$close = New-Node '/Script/BlueprintGraph.K2Node_CustomEvent' @('CustomFunctionName="ClosePauseMenu"') ($p[0] + 200) ($p[1] - 650)
Add-Pin $close 'then' 'out' 'exec'
LinkOut $close 'then' $unpauseStart 'execute'
# The IsPaused branch's 'then' now goes to the new branch only.
$tid = PinIdOf $isPausedBranch 'then'
$blocks[$isPausedBranch] = ($blocks[$isPausedBranch] -split "`n" | ForEach-Object { if ($_ -match "PinId=$tid,") { $_ -replace 'LinkedTo=\([^)]*\),', '' } else { $_ } }) -join "`n"
$uid = PinIdOf $unpauseStart 'execute'
$blocks[$unpauseStart] = ($blocks[$unpauseStart] -split "`n" | ForEach-Object { if ($_ -match "PinId=$uid,") { $_ -replace "$isPausedBranch $tid,", '' } else { $_ } }) -join "`n"
$blocks[$unpauseStart] = $blocks[$unpauseStart] -replace 'LinkedTo=\(\),', ''
# The other ends of the new wires.
foreach ($e in $external) {
  $name, $pin, $link = $e
  $id = PinIdOf $name $pin
  $blocks[$name] = ($blocks[$name] -split "`n" | ForEach-Object {
    if ($_ -match "PinId=$id,") {
      if ($_ -match 'LinkedTo=\(([^)]*)\),') { $_ -replace 'LinkedTo=\(([^)]*)\),', "LinkedTo=(`$1$link,)," }
      else { $_ -replace 'PersistentGuid=', "LinkedTo=($link,),PersistentGuid=" }
    } else { $_ }
  }) -join "`n"
}
# Write: the kept blocks, then the new nodes.
$sb = [System.Text.StringBuilder]::new()
foreach ($b in $blocks.Values) { [void]$sb.AppendLine($b) }
foreach ($n in $script:nodes) {
  [void]$sb.AppendLine("Begin Object Class=$($n.Class) Name=`"$($n.Name)`"")
  foreach ($prop in $n.Props) { [void]$sb.AppendLine("   $prop") }
  [void]$sb.AppendLine("   NodePosX=$([int]$n.X)")
  [void]$sb.AppendLine("   NodePosY=$([int]$n.Y)")
  [void]$sb.AppendLine("   NodeGuid=$([guid]::NewGuid().ToString('N').ToUpper())")
  foreach ($pp in $n.Pins) { [void]$sb.AppendLine((Format-Pin $pp)) }
  [void]$sb.AppendLine('End Object')
}
$out = $sb.ToString()
$names = [regex]::Matches($out, '(?m)^Begin Object Class=\S+ Name="(\w+)"') | ForEach-Object { $_.Groups[1].Value }
if (($names | Sort-Object -Unique).Count -ne $names.Count) { throw 'controller: duplicate node names' }
foreach ($t in [regex]::Matches($out, 'LinkedTo=\(([^)]*)\)')) {
  foreach ($x in ($t.Groups[1].Value -split ',' | Where-Object { $_ })) { if ($names -notcontains ($x -split ' ')[0]) { throw "controller: dangling link $x" } }
}
[IO.File]::WriteAllText((Join-Path (Resolve-Path -LiteralPath $OutDir).Path 'PauseMenu_New_Controller.txt'), $out, [Text.UTF8Encoding]::new($false))
"PauseMenu_New_Controller.txt : $($names.Count) nodes (dropped $($drop.Count), kept actions $($keepActions.Count), new $($script:nodes.Count))"
