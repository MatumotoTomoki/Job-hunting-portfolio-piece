param([string]$OutDir)
# A temporary look into WBP_Title's focus (the user, 2026-12-15: the pad / arrow keys skip 設定 and stop at ベスト記録).
# Every Tick while a button is focused, top-left of the screen: "focus: <focused buttons> | hover: <hovered buttons>".
# Paste into WBP_Title's graph and wire the free "true" of the last branch in the Tick chain (the one before
# Get All Widgets Of Class) into the Print String here. Remove after use.
# Helpers from gen_title_pad.ps1 (everything before its Construct section).
if (-not $OutDir) { $OutDir = Split-Path $PSScriptRoot }
$src = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'gen_title_pad.ps1'), [Text.Encoding]::UTF8)
$helpers = $src.Substring(0, $src.IndexOf('# ----- Construct'))
$helpers = $helpers.Substring($helpers.IndexOf('$BUTTONS ='))
. ([ScriptBlock]::Create($helpers))
$script:n = 980
$STRLIB = "/Script/CoreUObject.Class'/Script/Engine.KismetStringLibrary'"
$SYSLIB = "/Script/CoreUObject.Class'/Script/Engine.KismetSystemLibrary'"
$CONSTREF = 'PinType.bIsReference=False,PinType.bIsConst=False,'
function RefPin($node, $name, $default = $null) {
  Pin $node $name 'in' 'string' '' $default
  $node.Pins[$name].Extra = ''
  $node.Pins[$name] | Add-Member -NotePropertyName ConstRef -NotePropertyValue $true
}
function Format-Ref($text) {
  # string inputs of these functions are const FString&: the pasted link is refused without the flags
  $out = foreach ($line in $text -split "`r`n") {
    if ($line -match 'PinName="(A|B|C|D|E|F|G|H|I|J|K|L|InString)",PinType.PinCategory="string"') {
      $line.Replace($CONSTREF, 'PinType.bIsReference=True,PinType.bIsConst=True,')
    } else { $line }
  }
  $out -join "`r`n"
}

$parts = [System.Collections.Generic.List[object]]::new()
$parts.Add(@('focus: ', $null))
foreach ($b in $BUTTONS) { $parts.Add(@("$b ", 'HasKeyboardFocus', $b)) }
$parts.Add(@('| hover: ', $null))
foreach ($b in $BUTTONS) { $parts.Add(@("$b ", 'IsHovered', $b)) }

$letters = [char[]](65..(65 + $parts.Count - 1))
$append = Node '/Script/BlueprintGraph.K2Node_CommutativeAssociativeBinaryOperator' 1200 2600 @(
  "NumAdditionalInputs=$($parts.Count - 2)", 'bIsPureFunc=True', "FunctionReference=(MemberParent=`"$STRLIB`",MemberName=`"Concat_StrStr`")")
foreach ($l in $letters) { RefPin $append "$l" '' }
Pin $append 'ReturnValue' 'out' 'string'
$y = 2400
for ($i = 0; $i -lt $parts.Count; $i++) {
  $word, $func, $b = $parts[$i]
  if (-not $func) { $append.Pins["$($letters[$i])"].Default = $word; continue }
  $get = Get $b 0 $y
  $test = OnWidget $get $func 200 $y -Pure
  Pin $test 'ReturnValue' 'out' 'bool' '' 'false'
  $pick = Call $MATH 'SelectString' 500 $y -Pure
  RefPin $pick 'A' $word; RefPin $pick 'B' ''
  Pin $pick 'bPickA' 'in' 'bool' '' 'false'
  Pin $pick 'ReturnValue' 'out' 'string'
  Connect $test 'ReturnValue' $pick 'bPickA'
  Connect $pick 'ReturnValue' $append "$($letters[$i])"
  $y += 120
}
$print = Call $SYSLIB 'PrintString' 1600 2600
RefPin $print 'InString' ''
Pin $print 'bPrintToScreen' 'in' 'bool' '' 'true'
Pin $print 'bPrintToLog' 'in' 'bool' '' 'false'
Pin $print 'Duration' 'in' 'float' '' '0.0'
Connect $append 'ReturnValue' $print 'InString'

$text = ($script:nodes.Values | ForEach-Object { Format-Node $_ }) -join "`r`n"
$out = Join-Path $OutDir 'WBP_Title_FocusDebug.txt'
[IO.File]::WriteAllText($out, (Format-Ref $text) + "`r`n", (New-Object Text.UTF8Encoding $false))
"{0}: {1} nodes" -f $out, $script:nodes.Count
