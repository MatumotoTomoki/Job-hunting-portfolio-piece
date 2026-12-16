param([string]$OutDir)
# Paste text for WBP_PauseMenu: which key hint shows (the user, 2026-12-15). The menu is made once and reused, so this
# runs every Tick while it is open: a menu button on the pad held -> PadHint (T_PausePadHint) shown, KeyHint hidden; a
# menu key on the keyboard held -> the other way round; nothing held -> left as it is. So the hint follows whatever was
# used last, also when switching in the middle.
#   Sequence  the user wires Tick's exec into it, and its "Then 0" on to what Tick led to before (the opening animation)
#   Then 1 -> Branch (pad OR) -> KeyHint Collapsed, PadHint HitTestInvisible
#             else Branch (keyboard OR) -> PadHint Collapsed, KeyHint HitTestInvisible
# Also BodyResume (ゲームに戻る) says "B ボタン" or "Esc キー" with it (needs Is Variable ticked; WBP_PauseMenu_PadHint_Body.txt = the two SetText alone).
# Needs KeyHint ticked Is Variable and the Image PadHint (WBP_PauseMenu_PadHint_Designer.txt, setup_pad_hint.py).
# Output: Scripts/WBP_PauseMenu_PadHint_Graph.txt
if (-not $OutDir) { $OutDir = Split-Path $PSScriptRoot }
$PAD = 'Gamepad_DPad_Up', 'Gamepad_DPad_Down', 'Gamepad_DPad_Left', 'Gamepad_DPad_Right', 'Gamepad_LeftStick_Up',
       'Gamepad_LeftStick_Down', 'Gamepad_LeftStick_Left', 'Gamepad_LeftStick_Right', 'Gamepad_FaceButton_Bottom',
       'Gamepad_FaceButton_Right', 'Gamepad_Special_Right'
$KEYS = 'Up', 'Down', 'Left', 'Right', 'Enter', 'Escape'

$USERWIDGET = "/Script/CoreUObject.Class'/Script/UMG.UserWidget'"
$PC = "/Script/CoreUObject.Class'/Script/Engine.PlayerController'"
$WIDGET = "/Script/CoreUObject.Class'/Script/UMG.Widget'"
$MATH = "/Script/CoreUObject.Class'/Script/Engine.KismetMathLibrary'"
$KEY_STRUCT = "/Script/CoreUObject.ScriptStruct'/Script/InputCore.Key'"
$VIS = "/Script/CoreUObject.Enum'/Script/UMG.ESlateVisibility'"

$script:n = 950
$script:nodes = [ordered]@{}
function NewId { [guid]::NewGuid().ToString('N').ToUpper() }
function Node($class, $prefix, [double]$x, [double]$y, [string[]]$head) {
  $script:n++
  $o = [pscustomobject]@{ Name = "${prefix}_$($script:n)"; Class = $class; X = $x; Y = $y; Head = $head; Pins = [ordered]@{} }
  $script:nodes[$o.Name] = $o
  return $o
}
# kind: exec / bool / object:<class> / struct:<struct> / byte:<enum>
function Pin($node, $name, $dir, $kind, $default = $null, [string]$extra = '') {
  $cat, $sub = $kind -split ':', 2
  $node.Pins[$name] = [pscustomobject]@{ Id = (NewId); Name = $name; Dir = $dir; Cat = $cat; Sub = $sub; Default = $default; Extra = $extra; Links = [System.Collections.Generic.List[string]]::new() }
}
function Connect($a, $aPin, $b, $bPin) {
  $a.Pins[$aPin].Links.Add("$($b.Name) $($b.Pins[$bPin].Id)")
  $b.Pins[$bPin].Links.Add("$($a.Name) $($a.Pins[$aPin].Id)")
}
function Format-Node($o) {
  $lines = @("Begin Object Class=$($o.Class) Name=`"$($o.Name)`"") + ($o.Head | ForEach-Object { "   $_" })
  $lines += "   NodePosX=$([int]$o.X)", "   NodePosY=$([int]$o.Y)", "   NodeGuid=$(NewId)"
  foreach ($p in $o.Pins.Values) {
    $obj = if ($p.Cat -in 'object', 'struct', 'byte' -and $p.Sub) { "`"$($p.Sub)`"" } else { 'None' }
    $s = "PinId=$($p.Id),PinName=`"$($p.Name)`",$($p.Extra)"
    if ($p.Dir -eq 'out') { $s += 'Direction="EGPD_Output",' }
    $s += "PinType.PinCategory=`"$($p.Cat)`",PinType.PinSubCategory=`"`",PinType.PinSubCategoryObject=$obj,PinType.PinSubCategoryMemberReference=(),PinType.PinValueType=(),PinType.ContainerType=None,PinType.bIsReference=False,PinType.bIsConst=False,PinType.bIsWeakPointer=False,PinType.bIsUObjectWrapper=False,PinType.bSerializeAsSinglePrecisionFloat=False,"
    if ($p.Cat -eq 'text' -and $null -ne $p.Default) { $s += "DefaultTextValue=NSLOCTEXT(`"PauseMenu`", `"$(NewId)`", `"$($p.Default)`")," }
    elseif ($null -ne $p.Default) { $s += "DefaultValue=`"$($p.Default)`"," }
    if ($p.Links.Count) { $s += "LinkedTo=($(($p.Links | ForEach-Object { "$_," }) -join '')),"}
    $s += 'PersistentGuid=00000000000000000000000000000000,bHidden=False,bNotConnectable=False,bDefaultValueIsReadOnly=False,bDefaultValueIsIgnored=False,bAdvancedView=False,bOrphanedPin=False,'
    $lines += "   CustomProperties Pin ($s)"
  }
  $lines += 'End Object'
  return $lines -join "`r`n"
}

function New-Sequence($x, $y) {
  $o = Node '/Script/BlueprintGraph.K2Node_ExecutionSequence' 'K2Node_ExecutionSequence' $x $y @()
  Pin $o 'execute' 'in' 'exec'; Pin $o 'then_0' 'out' 'exec' -extra 'PinFriendlyName=NSLOCTEXT("K2Node", "Then 0", "Then 0"),'
  Pin $o 'then_1' 'out' 'exec' -extra 'PinFriendlyName=NSLOCTEXT("K2Node", "Then 1", "Then 1"),'
  return $o
}
function Owner($x, $y) {
  $o = Node '/Script/BlueprintGraph.K2Node_CallFunction' 'K2Node_CallFunction' $x $y @('bDefaultsToPureFunc=True', "FunctionReference=(MemberParent=`"$USERWIDGET`",MemberName=`"GetOwningPlayer`")")
  Pin $o 'self' 'in' "object:$USERWIDGET"; Pin $o 'ReturnValue' 'out' "object:$PC"
  return $o
}
function KeyDown($owner, $key, $x, $y) {
  $o = Node '/Script/BlueprintGraph.K2Node_CallFunction' 'K2Node_CallFunction' $x $y @('bIsPureFunc=True', 'bIsConstFunc=True', "FunctionReference=(MemberParent=`"$PC`",MemberName=`"IsInputKeyDown`")")
  Pin $o 'self' 'in' "object:$PC"; Pin $o 'Key' 'in' "struct:$KEY_STRUCT" $key; Pin $o 'ReturnValue' 'out' 'bool' 'false'
  Connect $owner 'ReturnValue' $o 'self'
  return $o
}
function AnyOf($owner, [string[]]$keys, $x, $y) {
  $letters = [char[]](65..(65 + $keys.Count - 1))
  $o = Node '/Script/BlueprintGraph.K2Node_CommutativeAssociativeBinaryOperator' 'K2Node_CommutativeAssociativeBinaryOperator' ($x + 420) $y @(
    "NumAdditionalInputs=$($keys.Count - 2)", 'bIsPureFunc=True', "FunctionReference=(MemberParent=`"$MATH`",MemberName=`"BooleanOR`")")
  foreach ($l in $letters) { Pin $o "$l" 'in' 'bool' 'false' }
  Pin $o 'ReturnValue' 'out' 'bool' 'false'
  for ($i = 0; $i -lt $keys.Count; $i++) { Connect (KeyDown $owner $keys[$i] $x ($y + 70 * $i)) 'ReturnValue' $o "$($letters[$i])" }
  return $o
}
function Branch($x, $y) {
  $o = Node '/Script/BlueprintGraph.K2Node_IfThenElse' 'K2Node_IfThenElse' $x $y @()
  Pin $o 'execute' 'in' 'exec'; Pin $o 'Condition' 'in' 'bool' 'true'
  Pin $o 'then' 'out' 'exec' -extra 'PinFriendlyName=NSLOCTEXT("K2Node", "true", "true"),'
  Pin $o 'else' 'out' 'exec' -extra 'PinFriendlyName=NSLOCTEXT("K2Node", "false", "false"),'
  return $o
}
function Show($widgetName, $widgetClass, $visibility, $x, $y) {
  $get = Node '/Script/BlueprintGraph.K2Node_VariableGet' 'K2Node_VariableGet' ($x - 40) ($y + 160) @("VariableReference=(MemberName=`"$widgetName`",bSelfContext=True)")
  Pin $get $widgetName 'out' "object:/Script/CoreUObject.Class'/Script/UMG.$widgetClass'"
  $o = Node '/Script/BlueprintGraph.K2Node_CallFunction' 'K2Node_CallFunction' $x $y @("FunctionReference=(MemberParent=`"$WIDGET`",MemberName=`"SetVisibility`")")
  Pin $o 'execute' 'in' 'exec'; Pin $o 'then' 'out' 'exec'
  Pin $o 'self' 'in' "object:$WIDGET" -extra 'PinFriendlyName=NSLOCTEXT("K2Node", "Target", "Target"),'
  Pin $o 'InVisibility' 'in' "byte:$VIS" $visibility
  Connect $get $widgetName $o 'self'
  return $o
}

# BodyResume (the ゲームに戻る page) names the way back of the device in use (the user, 2026-12-15).
function SetBody($words, $x, $y, $target = 'BodyResume') {
  $get = Node '/Script/BlueprintGraph.K2Node_VariableGet' 'K2Node_VariableGet' ($x - 40) ($y + 160) @("VariableReference=(MemberName=`"$target`",bSelfContext=True)")
  Pin $get $target 'out' "object:$TEXTBLOCK"
  $o = Node '/Script/BlueprintGraph.K2Node_CallFunction' 'K2Node_CallFunction' $x $y @("FunctionReference=(MemberParent=`"$TEXTBLOCK`",MemberName=`"SetText`")")
  Pin $o 'execute' 'in' 'exec'; Pin $o 'then' 'out' 'exec'
  Pin $o 'self' 'in' "object:$TEXTBLOCK" -extra 'PinFriendlyName=NSLOCTEXT("K2Node", "Target", "Target"),'
  Pin $o 'InText' 'in' 'text' $words
  Connect $get $target $o 'self'
  return $o
}
$TEXTBLOCK = "/Script/CoreUObject.Class'/Script/UMG.TextBlock'"
$PAD_WORDS = '決定でそのまま続きから。B ボタンでもすぐ戻れます。'
$KEY_WORDS = '決定でそのまま続きから。Esc キーでもすぐ戻れます。'
# 操作 > 崖つかまり: the ボタン chip names the grab key of the device in use (the user, 2026-12-16; IMC_Default: Q / F, RB).
$PAD_GRAB = 'ボタン（RB）'
$KEY_GRAB = 'ボタン（Q / F）'
function Write-Nodes($file) {
  $text = ($script:nodes.Values | ForEach-Object { Format-Node $_ }) -join "`r`n"
  $out = Join-Path $OutDir $file
  [IO.File]::WriteAllText($out, $text + "`r`n", (New-Object Text.UTF8Encoding $false))
  "{0}: {1} nodes" -f $out, $script:nodes.Count
}

# The add-on alone (pasted after the first version): the user wires PadHint's "show" Set Visibility (top row, right)
# into the first SetText and KeyHint's "show" one (bottom row, right) into the second.
[void](SetBody $PAD_WORDS 2300 900)
[void](SetBody $KEY_WORDS 3300 1400)
Write-Nodes 'WBP_PauseMenu_PadHint_Body.txt'
$script:nodes = [ordered]@{}
# The second add-on: wired after the two BodyResume SetText (pad one -> upper, keyboard one -> lower).
[void](SetBody $PAD_GRAB 0 0 'ChipTextGrabButton')
[void](SetBody $KEY_GRAB 0 300 'ChipTextGrabButton')
Write-Nodes 'WBP_PauseMenu_PadHint_Grab.txt'
$script:nodes = [ordered]@{}

$X = 0; $Y = 1200
$seq = New-Sequence $X $Y
$owner = Owner ($X + 200) ($Y + 260)
$padAny = AnyOf $owner $PAD ($X + 480) ($Y + 200)
$keyAny = AnyOf $owner $KEYS ($X + 1500) ($Y + 400)
$isPad = Branch ($X + 1100) $Y
$isKey = Branch ($X + 2100) ($Y + 200)
Connect $seq 'then_1' $isPad 'execute'
Connect $padAny 'ReturnValue' $isPad 'Condition'
Connect $isPad 'else' $isKey 'execute'
Connect $keyAny 'ReturnValue' $isKey 'Condition'
$a1 = Show 'KeyHint' 'TextBlock' 'Collapsed' ($X + 1500) ($Y - 300)
$a2 = Show 'PadHint' 'Image' 'HitTestInvisible' ($X + 1850) ($Y - 300)
Connect $isPad 'then' $a1 'execute'; Connect $a1 'then' $a2 'execute'
$b1 = Show 'PadHint' 'Image' 'Collapsed' ($X + 2500) ($Y + 200)
$b2 = Show 'KeyHint' 'TextBlock' 'HitTestInvisible' ($X + 2850) ($Y + 200)
Connect $isKey 'then' $b1 'execute'; Connect $b1 'then' $b2 'execute'
$a3 = SetBody $PAD_WORDS ($X + 2200) ($Y - 300); Connect $a2 'then' $a3 'execute'
Connect $a3 'then' (SetBody $PAD_GRAB ($X + 2550) ($Y - 300) 'ChipTextGrabButton') 'execute'
$b3 = SetBody $KEY_WORDS ($X + 3200) ($Y + 200); Connect $b2 'then' $b3 'execute'
Connect $b3 'then' (SetBody $KEY_GRAB ($X + 3550) ($Y + 200) 'ChipTextGrabButton') 'execute'
Write-Nodes 'WBP_PauseMenu_PadHint_Graph.txt'