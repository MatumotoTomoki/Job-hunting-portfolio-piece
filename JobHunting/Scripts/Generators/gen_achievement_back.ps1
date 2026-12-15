param([string]$OutDir)
# Paste text for WBP_AchievementList (our own widget): B on the pad (and Esc) closes the list, as 戻る does
# (the user, 2026-12-15: "Bを押しても何も起きませんでした"). Goes inside the list's On Key Down override
# (My Blueprint > Functions > Override > On Key Down); the focused cell's button does not use B / Esc, so the key
# bubbles up to the list. Nodes:
#   Key = GetKey(InKeyEvent); B or Esc -> Remove from Parent; RestoreGameInput (opened from the pause menu) ->
#   Set Input Mode Game Only (as WBP_AchievementList_BackRestore.txt); return Handled (the key goes no further, so
#   the pause menu's own B / Esc does not fire too). Any other key -> return Unhandled (arrows / A work as before).
# The user wires two things by hand: the function entry's exec -> the Branch, InKeyEvent -> Get Key's Input.
# Output: Scripts/WBP_AchievementList_BackKey.txt
if (-not $OutDir) { $OutDir = Split-Path $PSScriptRoot }
$src = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'gen_title_pad.ps1'), [Text.Encoding]::UTF8)
$helpers = $src.Substring(0, $src.IndexOf('# ----- Construct'))
$helpers = $helpers.Substring($helpers.IndexOf('$BUTTONS ='))
. ([ScriptBlock]::Create($helpers))
$script:n = 900
$INPUTLIB = "/Script/CoreUObject.Class'/Script/Engine.KismetInputLibrary'"
$KEYEVENT = "/Script/CoreUObject.ScriptStruct'/Script/SlateCore.KeyEvent'"
$KEY = "/Script/CoreUObject.ScriptStruct'/Script/InputCore.Key'"
$REPLY = "/Script/CoreUObject.ScriptStruct'/Script/UMG.EventReply'"
$PC = "/Script/CoreUObject.Class'/Script/Engine.PlayerController'"

$getKey = Call $INPUTLIB 'GetKey' 0 260 -Pure
Pin $getKey 'Input' 'in' 'struct' $KEYEVENT
Pin $getKey 'ReturnValue' 'out' 'struct' $KEY
$isB = Call $INPUTLIB 'EqualEqual_KeyKey' 260 180 -Pure
Pin $isB 'A' 'in' 'struct' $KEY; Pin $isB 'B' 'in' 'struct' $KEY 'Gamepad_FaceButton_Right'
Pin $isB 'ReturnValue' 'out' 'bool' '' 'false'
$isEsc = Call $INPUTLIB 'EqualEqual_KeyKey' 260 340 -Pure
Pin $isEsc 'A' 'in' 'struct' $KEY; Pin $isEsc 'B' 'in' 'struct' $KEY 'Escape'
Pin $isEsc 'ReturnValue' 'out' 'bool' '' 'false'
Connect $getKey 'ReturnValue' $isB 'A'; Connect $getKey 'ReturnValue' $isEsc 'A'
$or = Node '/Script/BlueprintGraph.K2Node_CommutativeAssociativeBinaryOperator' 540 260 @(
  'NumAdditionalInputs=0', 'bIsPureFunc=True', "FunctionReference=(MemberParent=`"$MATH`",MemberName=`"BooleanOR`")")
Pin $or 'A' 'in' 'bool' '' 'false'; Pin $or 'B' 'in' 'bool' '' 'false'; Pin $or 'ReturnValue' 'out' 'bool' '' 'false'
Connect $isB 'ReturnValue' $or 'A'; Connect $isEsc 'ReturnValue' $or 'B'

$br = Branch 700 0
Connect $or 'ReturnValue' $br 'Condition'
$remove = Call $WIDGET 'RemoveFromParent' 950 0
Pin $remove 'self' 'in' 'object' $WIDGET -extra $TARGET
Chain $br 'then' $remove
$flag = Node '/Script/BlueprintGraph.K2Node_VariableGet' 1100 160 @('VariableReference=(MemberName="RestoreGameInput",bSelfContext=True)')
Pin $flag 'RestoreGameInput' 'out' 'bool' '' 'false'
$check = Branch 1250 0
Connect $flag 'RestoreGameInput' $check 'Condition'
Chain $remove 'then' $check
$owner = Call $USERWIDGET 'GetOwningPlayer' 1300 260 -Pure
Pin $owner 'self' 'in' 'object' $USERWIDGET -extra $TARGET
Pin $owner 'ReturnValue' 'out' 'object' $PC
$game = Call $WBPLIB 'SetInputMode_GameOnly' 1550 0
Pin $game 'PlayerController' 'in' 'object' $PC
Pin $game 'bFlushInput' 'in' 'bool' '' 'true'
Connect $owner 'ReturnValue' $game 'PlayerController'
Chain $check 'then' $game

function Result($x, $y, $replyFunc) {
  $r = Node '/Script/BlueprintGraph.K2Node_FunctionResult' $x $y @("FunctionReference=(MemberParent=`"$USERWIDGET`",MemberName=`"OnKeyDown`")")
  Pin $r 'execute' 'in' 'exec'
  Pin $r 'ReturnValue' 'in' 'struct' $REPLY
  $h = Call $WBPLIB $replyFunc ($x - 220) ($y + 140) -Pure
  Pin $h 'ReturnValue' 'out' 'struct' $REPLY
  Connect $h 'ReturnValue' $r 'ReturnValue'
  return $r
}
$handled = Result 1900 0 'Handled'
Chain $game 'then' $handled
Chain $check 'else' $handled
$unhandled = Result 1000 440 'Unhandled'
Chain $br 'else' $unhandled

$text = ($script:nodes.Values | ForEach-Object { Format-Node $_ }) -join "`r`n"
# Get Key's Input is a const reference (const FKeyEvent&)
$text = [regex]::Replace($text, '(PinName="Input",[^\r\n]*?)PinType\.bIsReference=False,PinType\.bIsConst=False', '${1}PinType.bIsReference=True,PinType.bIsConst=True')
$out = Join-Path $OutDir 'WBP_AchievementList_BackKey.txt'
[IO.File]::WriteAllText($out, $text + "`r`n", (New-Object Text.UTF8Encoding $false))
"{0}: {1} nodes" -f $out, $script:nodes.Count
