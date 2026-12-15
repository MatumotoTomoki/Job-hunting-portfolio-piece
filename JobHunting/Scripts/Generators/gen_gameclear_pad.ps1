param([string]$OutDir)
# Paste text for WBP_GameClear (the clear screen, the teammate's widget): the gamepad (the user, 2026-12-15).
# Buttons: onceagain = play again from LV_Area1_Ruins, return = back to LV_Title (both OpenLevel; the controller adds
# the screen and pauses the game; widgets still tick while paused). Moving between them is UMG's focus navigation,
# set by the user in the Designer (explicit directions). This adds only:
#   Tick   each button: focused -> a little bigger, else normal size; nothing focused -> return (タイトルへ)
# The graph's Tick was free (Construct is the teammate's). Base: bp_export/gameclear_1215.txt.
# Output: Scripts/WBP_GameClear_Pad.txt
if (-not $OutDir) { $OutDir = Split-Path $PSScriptRoot }
$src = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'gen_title_pad.ps1'), [Text.Encoding]::UTF8)
$helpers = $src.Substring(0, $src.IndexOf('# ----- Construct'))
$helpers = $helpers.Substring($helpers.IndexOf('$BUTTONS ='))
. ([ScriptBlock]::Create($helpers))
$script:n = 900
$PARTS = @(@('onceagain', $BUTTON, '(X=1.100000,Y=1.100000)'), @('return', $BUTTON, '(X=1.100000,Y=1.100000)'))
function GetPart($name, $class, $x, $y) {
  $o = Node '/Script/BlueprintGraph.K2Node_VariableGet' $x $y @("VariableReference=(MemberName=`"$name`",bSelfContext=True)")
  Pin $o $name 'out' 'object' $class
  return $o
}

$tick = Ev 'Tick' 0 0
$any = Node '/Script/BlueprintGraph.K2Node_CommutativeAssociativeBinaryOperator' (300 + 1600 * $PARTS.Count) 400 @(
  'NumAdditionalInputs=0', 'bIsPureFunc=True', "FunctionReference=(MemberParent=`"$MATH`",MemberName=`"BooleanOR`")")
Pin $any 'A' 'in' 'bool' '' 'false'
Pin $any 'B' 'in' 'bool' '' 'false'
Pin $any 'ReturnValue' 'out' 'bool' '' 'false'
$letters = @('A', 'B')
$ends = @($tick); $endPin = 'then'; $x = 300
for ($i = 0; $i -lt $PARTS.Count; $i++) {
  $name, $class, $grow = $PARTS[$i]
  $get = GetPart $name $class $x 250
  $has = OnWidget $get 'HasKeyboardFocus' ($x + 150) 250 -Pure
  Pin $has 'ReturnValue' 'out' 'bool' '' 'false'
  Connect $has 'ReturnValue' $any $letters[$i]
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
$focus = OnWidget (GetPart 'return' $BUTTON ($x + 200) 200) 'SetKeyboardFocus' ($x + 400) 0
Chain $noFocus 'else' $focus

$text = ($script:nodes.Values | ForEach-Object { Format-Node $_ }) -join "`r`n"
$out = Join-Path $OutDir 'WBP_GameClear_Pad.txt'
[IO.File]::WriteAllText($out, $text + "`r`n", (New-Object Text.UTF8Encoding $false))
"{0}: {1} nodes" -f $out, $script:nodes.Count
