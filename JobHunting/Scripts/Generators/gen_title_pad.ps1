param([string]$OutDir)
# Paste text for WBP_Title: the title screen with a gamepad (the user, 2026-12-15). The buttons (Start, Settings,
# Score, end, Achievements; their OnClicked stay the teammate's) are moved between by UMG's own navigation - D-pad /
# left stick (and the arrow keys) move the focus, A (and Enter) presses the focused button. This adds:
#   Construct     explicit ways to the 実績 button in the top-left corner: Start up / left -> Achievements,
#                 Achievements down / right -> Start (the others: UMG's own up / down between the column)
#   Tick          each button: focused -> a little bigger (1.1), else normal size (as the achievement list's cells);
#                 no button focused and no WBP_AchievementList open -> focus goes to Start (at the start, and after a
#                 click on the background)
#   OnHovered     the mouse over a button hands it the focus, so mouse and pad show the same thing
# The graph's Construct and Tick were empty placeholders (greyed): the user deletes them, then pastes.
# Base: bp_export/title_1215.txt. Output: Scripts/WBP_Title_Pad.txt
if (-not $OutDir) { $OutDir = Split-Path $PSScriptRoot }
$BUTTONS = 'Start', 'Settings', 'Score', 'end', 'Achievements'
$GROW = '(X=1.100000,Y=1.100000)'
$NORMAL = '(X=1.000000,Y=1.000000)'

$USERWIDGET = "/Script/CoreUObject.Class'/Script/UMG.UserWidget'"
$WIDGET = "/Script/CoreUObject.Class'/Script/UMG.Widget'"
$BUTTON = "/Script/CoreUObject.Class'/Script/UMG.Button'"
$MATH = "/Script/CoreUObject.Class'/Script/Engine.KismetMathLibrary'"
$ARRAYLIB = "/Script/CoreUObject.Class'/Script/Engine.KismetArrayLibrary'"
$WBPLIB = "/Script/CoreUObject.Class'/Script/UMG.WidgetBlueprintLibrary'"
$VEC2 = "/Script/CoreUObject.ScriptStruct'/Script/CoreUObject.Vector2D'"
$GEOMETRY = "/Script/CoreUObject.ScriptStruct'/Script/SlateCore.Geometry'"
$NAV = "/Script/CoreUObject.Enum'/Script/SlateCore.EUINavigation'"
$LIST = "/Script/UMG.WidgetBlueprintGeneratedClass'/Game/UI/WBP_AchievementList.WBP_AchievementList_C'"

$script:n = 900
$script:nodes = [ordered]@{}
function NewId { [guid]::NewGuid().ToString('N').ToUpper() }
function Node($class, [double]$x, [double]$y, [string[]]$head) {
  $script:n++
  $short = $class -replace '.*\.', ''
  $o = [pscustomobject]@{ Name = "${short}_$($script:n)"; Class = $class; X = $x; Y = $y; Head = $head; Pins = [ordered]@{} }
  $script:nodes[$o.Name] = $o
  return $o
}
# Pin: name, in/out, category, sub-object, default ("obj:" = DefaultObject), container, extra text
function Pin($node, $name, $dir, $cat, $sub = '', $default = $null, $container = 'None', $extra = '') {
  $node.Pins[$name] = [pscustomobject]@{ Id = (NewId); Name = $name; Dir = $dir; Cat = $cat; Sub = $sub; Default = $default
                                         Container = $container; Extra = $extra; Links = [System.Collections.Generic.List[string]]::new() }
}
function Connect($a, $aPin, $b, $bPin) {
  $a.Pins[$aPin].Links.Add("$($b.Name) $($b.Pins[$bPin].Id)")
  $b.Pins[$bPin].Links.Add("$($a.Name) $($a.Pins[$aPin].Id)")
}
function Format-Node($o) {
  $lines = @("Begin Object Class=$($o.Class) Name=`"$($o.Name)`"") + ($o.Head | ForEach-Object { "   $_" })
  $lines += "   NodePosX=$([int]$o.X)", "   NodePosY=$([int]$o.Y)", "   NodeGuid=$(NewId)"
  foreach ($p in $o.Pins.Values) {
    $obj = if ($p.Sub) { "`"$($p.Sub)`"" } else { 'None' }
    $s = "PinId=$($p.Id),PinName=`"$($p.Name)`",$($p.Extra)"
    if ($p.Dir -eq 'out') { $s += 'Direction="EGPD_Output",' }
    $s += "PinType.PinCategory=`"$($p.Cat)`",PinType.PinSubCategory=`"$(if ($p.Cat -eq 'real') { 'double' })`",PinType.PinSubCategoryObject=$obj,PinType.PinSubCategoryMemberReference=(),PinType.PinValueType=(),PinType.ContainerType=$($p.Container),PinType.bIsReference=False,PinType.bIsConst=False,PinType.bIsWeakPointer=False,PinType.bIsUObjectWrapper=False,PinType.bSerializeAsSinglePrecisionFloat=False,"
    if ($p.Default -is [string] -and $p.Default.StartsWith('obj:')) { $s += "DefaultObject=`"$($p.Default.Substring(4))`"," }
    elseif ($null -ne $p.Default) { $s += "DefaultValue=`"$($p.Default)`"," }
    if ($p.Links.Count) { $s += "LinkedTo=($(($p.Links | ForEach-Object { "$_," }) -join '')),"}
    $s += 'PersistentGuid=00000000000000000000000000000000,bHidden=False,bNotConnectable=False,bDefaultValueIsReadOnly=False,bDefaultValueIsIgnored=False,bAdvancedView=False,bOrphanedPin=False,'
    $lines += "   CustomProperties Pin ($s)"
  }
  $lines += 'End Object'
  return $lines -join "`r`n"
}

$TARGET = 'PinFriendlyName=NSLOCTEXT("K2Node", "Target", "Target"),'
function Ev($name, $x, $y) {
  $o = Node '/Script/BlueprintGraph.K2Node_Event' $x $y @("EventReference=(MemberParent=`"$USERWIDGET`",MemberName=`"$name`")", 'bOverrideFunction=True')
  Pin $o 'OutputDelegate' 'out' 'delegate'
  Pin $o 'then' 'out' 'exec'
  if ($name -eq 'Tick') { Pin $o 'MyGeometry' 'out' 'struct' $GEOMETRY; Pin $o 'InDeltaTime' 'out' 'float' }
  return $o
}
function Hovered($btn, $x, $y) {
  $o = Node '/Script/BlueprintGraph.K2Node_ComponentBoundEvent' $x $y @('DelegatePropertyName="OnHovered"',
    "DelegateOwnerClass=`"$BUTTON`"", "ComponentPropertyName=`"$btn`"",
    "EventReference=(MemberParent=`"/Script/CoreUObject.Package'/Script/UMG'`",MemberName=`"OnButtonHoverEvent__DelegateSignature`")",
    'bInternalEvent=True', "CustomFunctionName=`"BndEvt__WBP_Title_${btn}_K2Node_ComponentBoundEvent_$($script:n + 1)_OnButtonHoverEvent__DelegateSignature`"")
  Pin $o 'OutputDelegate' 'out' 'delegate'
  Pin $o 'then' 'out' 'exec'
  return $o
}
function Get($btn, $x, $y) {
  $o = Node '/Script/BlueprintGraph.K2Node_VariableGet' $x $y @("VariableReference=(MemberName=`"$btn`",bSelfContext=True)")
  Pin $o $btn 'out' 'object' $BUTTON
  return $o
}
function Call($parent, $func, $x, $y, [switch]$Pure) {
  $head = @("FunctionReference=(MemberParent=`"$parent`",MemberName=`"$func`")")
  if ($Pure) { $head = @('bIsPureFunc=True', 'bIsConstFunc=True') + $head }
  $o = Node '/Script/BlueprintGraph.K2Node_CallFunction' $x $y $head
  if (-not $Pure) { Pin $o 'execute' 'in' 'exec'; Pin $o 'then' 'out' 'exec' }
  return $o
}
function OnWidget($getNode, $func, $x, $y, [switch]$Pure) {
  $o = Call $WIDGET $func $x $y -Pure:$Pure
  Pin $o 'self' 'in' 'object' $WIDGET -extra $TARGET
  Connect $getNode ($getNode.Pins.Keys | Select-Object -First 1) $o 'self'
  return $o
}
function Branch($x, $y) {
  $o = Node '/Script/BlueprintGraph.K2Node_IfThenElse' $x $y @()
  Pin $o 'execute' 'in' 'exec'; Pin $o 'Condition' 'in' 'bool' '' 'true'
  Pin $o 'then' 'out' 'exec' -extra 'PinFriendlyName=NSLOCTEXT("K2Node", "true", "true"),'
  Pin $o 'else' 'out' 'exec' -extra 'PinFriendlyName=NSLOCTEXT("K2Node", "false", "false"),'
  return $o
}
function Chain($from, $fromPin, $to) { Connect $from $fromPin $to 'execute' }

# ----- Construct: the ways to and from 実績 -----
$construct = Ev 'Construct' 0 -2400
$getStart = Get 'Start' 0 -2200
$getAch = Get 'Achievements' 0 -2100
$last = $construct; $lastPin = 'then'; $x = 300
foreach ($rule in @(@($getStart, 'Up', $getAch), @($getStart, 'Left', $getAch), @($getAch, 'Down', $getStart), @($getAch, 'Right', $getStart))) {
  $set = OnWidget $rule[0] 'SetNavigationRuleExplicit' $x -2400
  Pin $set 'Direction' 'in' 'byte' $NAV $rule[1]
  Pin $set 'InWidget' 'in' 'object' $WIDGET
  Connect $rule[2] ($rule[2].Pins.Keys | Select-Object -First 1) $set 'InWidget'
  Chain $last $lastPin $set; $last = $set; $lastPin = 'then'; $x += 320
}

# ----- Tick: focused = bigger; nobody focused (and no achievement list) -> Start -----
$tick = Ev 'Tick' 0 -1600
$x = 300
$any = Node '/Script/BlueprintGraph.K2Node_CommutativeAssociativeBinaryOperator' ($x + 1600 * $BUTTONS.Count) -1200 @(
  "NumAdditionalInputs=$($BUTTONS.Count - 2)", 'bIsPureFunc=True', "FunctionReference=(MemberParent=`"$MATH`",MemberName=`"BooleanOR`")")
$letters = [char[]](65..(65 + $BUTTONS.Count - 1))
foreach ($l in $letters) { Pin $any "$l" 'in' 'bool' '' 'false' }
Pin $any 'ReturnValue' 'out' 'bool' '' 'false'
$ends = @($tick)        # what leads into the next button's branch (both scale calls after the first)
$endPin = 'then'
for ($i = 0; $i -lt $BUTTONS.Count; $i++) {
  $get = Get $BUTTONS[$i] $x -1350
  $has = OnWidget $get 'HasKeyboardFocus' ($x + 150) -1350 -Pure
  Pin $has 'ReturnValue' 'out' 'bool' '' 'false'
  Connect $has 'ReturnValue' $any "$($letters[$i])"
  $br = Branch ($x + 400) -1600
  Connect $has 'ReturnValue' $br 'Condition'
  foreach ($e in $ends) { Chain $e $endPin $br }
  $big = OnWidget $get 'SetRenderScale' ($x + 700) -1750
  Pin $big 'Scale' 'in' 'struct' $VEC2 $GROW
  $small = OnWidget $get 'SetRenderScale' ($x + 700) -1500
  Pin $small 'Scale' 'in' 'struct' $VEC2 $NORMAL
  Connect $br 'then' $big 'execute'; Connect $br 'else' $small 'execute'
  $ends = @($big, $small)
  $x += 1600
}
$end = [pscustomobject]@{ A = $ends[0]; B = $ends[1] }
$noFocus = Branch $x -1600
Connect $any 'ReturnValue' $noFocus 'Condition'
Connect $end.A 'then' $noFocus 'execute'; Connect $end.B 'then' $noFocus 'execute'
$find = Call $WBPLIB 'GetAllWidgetsOfClass' ($x + 350) -1450
Pin $find 'FoundWidgets' 'out' 'object' $USERWIDGET -container 'Array'
Pin $find 'WidgetClass' 'in' 'class' $USERWIDGET "obj:$LIST"
Pin $find 'TopLevelOnly' 'in' 'bool' '' 'true'
Chain $noFocus 'else' $find
$empty = Node '/Script/BlueprintGraph.K2Node_CallArrayFunction' ($x + 700) -1300 @('bIsPureFunc=True', 'bIsConstFunc=True',
  "FunctionReference=(MemberParent=`"$ARRAYLIB`",MemberName=`"Array_IsEmpty`")")
Pin $empty 'TargetArray' 'in' 'object' $USERWIDGET -container 'Array'
Pin $empty 'ReturnValue' 'out' 'bool' '' 'false'
Connect $find 'FoundWidgets' $empty 'TargetArray'
$free = Branch ($x + 950) -1450
Connect $empty 'ReturnValue' $free 'Condition'
Chain $find 'then' $free
$focusStart = OnWidget (Get 'Start' ($x + 1050) -1250) 'SetKeyboardFocus' ($x + 1250) -1450
Chain $free 'then' $focusStart

# ----- OnHovered: the mouse hands the focus over (also written alone to WBP_Title_Pad_Hover.txt) -----
$beforeHover = @($script:nodes.Keys)
$y = -900
foreach ($b in $BUTTONS) {
  $ev = Hovered $b 0 $y
  $take = OnWidget (Get $b 300 ($y + 100)) 'SetKeyboardFocus' 500 $y
  Chain $ev 'then' $take
  $y += 220
}

$hover = ($script:nodes.Values | Where-Object { $_.Name -notin $beforeHover } | ForEach-Object { Format-Node $_ }) -join "`r`n"
[IO.File]::WriteAllText((Join-Path $OutDir 'WBP_Title_Pad_Hover.txt'), $hover + "`r`n", (New-Object Text.UTF8Encoding $false))
$text = ($script:nodes.Values | ForEach-Object { Format-Node $_ }) -join "`r`n"
$out = Join-Path $OutDir 'WBP_Title_Pad.txt'
[IO.File]::WriteAllText($out, $text + "`r`n", (New-Object Text.UTF8Encoding $false))
"{0}: {1} nodes" -f $out, $script:nodes.Count
