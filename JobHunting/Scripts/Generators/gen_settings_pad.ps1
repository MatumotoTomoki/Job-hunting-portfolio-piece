param([string]$OutDir)
# Paste text for WBP_Settings (the title's 設定, the teammate's widget): the gamepad (the user, 2026-12-15). Moving
# between the sliders and 終了 is UMG's own focus navigation, set by the user in the Designer (explicit Up / Down;
# the sliders' Requires Controller Lock off, so left / right move the value at once). This adds only:
#   Tick   each of Master, BGM, SE (Slider) and returns (Button, 終了): focused -> a little bigger, else normal size;
#          nothing focused -> Master (so the screen opens with Master chosen)
# No OnHovered hand-over here (on the title it confused the search for a navigation fault). The teammate's right
# stick (Gamepad_RightX while IsSelected_Master) is left as it is: nothing sets IsSelected_Master.
# The graph had no Construct / Tick (only a greyed PreConstruct). Base: bp_export/settings_1215.txt.
# Output: Scripts/WBP_Settings_Pad.txt
if (-not $OutDir) { $OutDir = Split-Path $PSScriptRoot }
$src = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'gen_title_pad.ps1'), [Text.Encoding]::UTF8)
$helpers = $src.Substring(0, $src.IndexOf('# ----- Construct'))
$helpers = $helpers.Substring($helpers.IndexOf('$BUTTONS ='))
. ([ScriptBlock]::Create($helpers))
$script:n = 900
$SLIDER = "/Script/CoreUObject.Class'/Script/UMG.Slider'"
$PARTS = @(@('Master', $SLIDER, '(X=1.060000,Y=1.060000)'), @('BGM', $SLIDER, '(X=1.060000,Y=1.060000)'),
           @('SE', $SLIDER, '(X=1.060000,Y=1.060000)'), @('returns', $BUTTON, '(X=1.100000,Y=1.100000)'))
function GetPart($name, $class, $x, $y) {
  $o = Node '/Script/BlueprintGraph.K2Node_VariableGet' $x $y @("VariableReference=(MemberName=`"$name`",bSelfContext=True)")
  Pin $o $name 'out' 'object' $class
  return $o
}

$tick = Ev 'Tick' 0 0
$any = Node '/Script/BlueprintGraph.K2Node_CommutativeAssociativeBinaryOperator' (300 + 1600 * $PARTS.Count) 400 @(
  "NumAdditionalInputs=$($PARTS.Count - 2)", 'bIsPureFunc=True', "FunctionReference=(MemberParent=`"$MATH`",MemberName=`"BooleanOR`")")
$letters = [char[]](65..(65 + $PARTS.Count - 1))
foreach ($l in $letters) { Pin $any "$l" 'in' 'bool' '' 'false' }
Pin $any 'ReturnValue' 'out' 'bool' '' 'false'
$ends = @($tick); $endPin = 'then'; $x = 300
for ($i = 0; $i -lt $PARTS.Count; $i++) {
  $name, $class, $grow = $PARTS[$i]
  $get = GetPart $name $class $x 250
  $has = OnWidget $get 'HasKeyboardFocus' ($x + 150) 250 -Pure
  Pin $has 'ReturnValue' 'out' 'bool' '' 'false'
  Connect $has 'ReturnValue' $any "$($letters[$i])"
  $br = Branch ($x + 400) 0
  Connect $has 'ReturnValue' $br 'Condition'
  foreach ($e in $ends) { Chain $e $endPin $br }
  $big = OnWidget $get 'SetRenderScale' ($x + 700) -150
  Pin $big 'Scale' 'in' 'struct' $VEC2 $grow
  $small = OnWidget $get 'SetRenderScale' ($x + 700) 100
  Pin $small 'Scale' 'in' 'struct' $VEC2 '(X=1.000000,Y=1.000000)'
  Connect $br 'then' $big 'execute'; Connect $br 'else' $small 'execute'
  $ends = @($big, $small)
  $x += 1600
}
$noFocus = Branch $x 0
Connect $any 'ReturnValue' $noFocus 'Condition'
foreach ($e in $ends) { Chain $e 'then' $noFocus }
$focus = OnWidget (GetPart 'Master' $SLIDER ($x + 200) 200) 'SetKeyboardFocus' ($x + 400) 0
Chain $noFocus 'else' $focus

$text = ($script:nodes.Values | ForEach-Object { Format-Node $_ }) -join "`r`n"
$out = Join-Path $OutDir 'WBP_Settings_Pad.txt'
[IO.File]::WriteAllText($out, $text + "`r`n", (New-Object Text.UTF8Encoding $false))
"{0}: {1} nodes" -f $out, $script:nodes.Count
