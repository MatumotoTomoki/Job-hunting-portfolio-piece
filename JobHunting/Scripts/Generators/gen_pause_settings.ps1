param([string]$OutDir, [string]$CharacterExport)
# The new pause menu, step 3 (the user, 2026-12-04): the character follows the shared settings. Input: the whole
# BP_ThirdPersonCharacter1 event graph as copied by the user (default bp_export/character_1204.txt). Output:
# Scripts/Character_Settings.txt, that graph with
#   - footsteps: their volume = clamp(SE Volume x Master Volume, 0.001, 1) in place of the old pause row's
#     SeVolumeLevel / 10
#   - the jump sound: SE Volume x Master Volume (its third factor, the old SeVolumeLevel clamp, is gone)
#   - the camera: IA_Look and IA_MouseLook scale both axes by the game instance's CameraLevel before Aim:
#     1 -> 0.51, 5 -> 0.85 (the playtest found the old speed a little fast), 10 -> 1.275 (straight in between)
# Variables from setup_pause_settings.py. The user replaces the whole event graph (Ctrl+A, Delete, Ctrl+V).
if (-not $OutDir) { throw 'OutDir is required' }
$GenDir = if ($PSScriptRoot) { $PSScriptRoot } else { $GenDir }
if (-not $CharacterExport) { $CharacterExport = Join-Path $OutDir 'bp_export\character_1204.txt' }
$defs = Get-Content -LiteralPath (Join-Path $GenDir 'gen_hell_cage.ps1') -Encoding UTF8 | Select-Object -Skip 10 -First 172
. ([ScriptBlock]::Create(($defs -join "`n")))

$CAM_MIN = '0.51'; $CAM_MAX = '1.275'

$text = [IO.File]::ReadAllText($CharacterExport, [Text.Encoding]::UTF8)
$blocks = [ordered]@{}
foreach ($m in [regex]::Matches($text, '(?ms)^Begin Object Class=\S+ Name="(\w+)".*?^End Object\r?$')) { $blocks[$m.Groups[1].Value] = $m.Value.TrimEnd("`r") }
function Head($name) { ($blocks[$name] -split "`n")[0] }
function PinLine($name, $pin) {
  $l = $blocks[$name] -split "`n" | Where-Object { $_ -match "CustomProperties Pin \(PinId=\w+,PinName=`"$([regex]::Escape($pin))`"" } | Select-Object -First 1
  if (-not $l) { throw "Pin $pin not found on $name" }
  return $l
}
function PinIdOf($name, $pin) { [regex]::Match((PinLine $name $pin), 'PinId=(\w+)').Groups[1].Value }
function LinksOf($name, $pin) {
  $lk = [regex]::Match((PinLine $name $pin), 'LinkedTo=\(([^)]*)\)')
  if (-not $lk.Success) { return @() }
  @($lk.Groups[1].Value -split ',' | Where-Object { $_ } | ForEach-Object { ($_ -split ' ')[0] })
}
function Edit-PinLine($name, $pin, [scriptblock]$change) {
  $id = PinIdOf $name $pin
  $blocks[$name] = ($blocks[$name] -split "`n" | ForEach-Object { if ($_ -match "PinId=$id,") { & $change $_ } else { $_ } }) -join "`n"
}
function Unlink($a, $aPin, $b, $bPin) {
  $aid = PinIdOf $a $aPin; $bid = PinIdOf $b $bPin
  Edit-PinLine $a $aPin { param($l) ($l -replace "$b $bid,", '') -replace 'LinkedTo=\(\),', '' }
  Edit-PinLine $b $bPin { param($l) ($l -replace "$a $aid,", '') -replace 'LinkedTo=\(\),', '' }
}
function AddLinkText($name, $pin, $link) {
  Edit-PinLine $name $pin { param($l)
    if ($l -match 'LinkedTo=\(([^)]*)\),') { $l -replace 'LinkedTo=\(([^)]*)\),', "LinkedTo=(`$1$link,)," }
    else { $l -replace 'PersistentGuid=', "LinkedTo=($link,),PersistentGuid=" }
  }
}
function Is($name, $pattern) { $blocks[$name] -match $pattern }
Reset-Graph 7000
# A wire from a new node's pin to a kept node's pin (both ends).
function Wire($new, $newPin, $old, $oldPin) {
  $p = Get-Pin $new $newPin
  $p.Links.Add("$old $(PinIdOf $old $oldPin)")
  AddLinkText $old $oldPin "$($new.Name) $($p.Id)"
}
function PosOf($name) { [int][regex]::Match($blocks[$name], 'NodePosX=(-?\d+)').Groups[1].Value, [int][regex]::Match($blocks[$name], 'NodePosY=(-?\d+)').Groups[1].Value }

# ----- footsteps and the jump -----
$clamp = @($blocks.Keys | Where-Object { (Is $_ 'MemberName="FClamp"') -and (LinksOf $_ 'Value' | Where-Object { Is $_ 'MemberName="SafeDivide"' }) })
if ($clamp.Count -ne 1) { throw "footstep clamp: found $($clamp.Count)" }
$clamp = $clamp[0]
$divide = @(LinksOf $clamp 'Value')[0]
$conv = @(LinksOf $divide 'A')[0]
$levelGet = @(LinksOf $conv 'InInt')[0]
if (-not (Is $levelGet 'MemberName="SeVolumeLevel"')) { throw 'SeVolumeLevel getter not where expected' }
$giCast = @(LinksOf $levelGet 'self')[0]
$jumpMul = @(LinksOf $clamp 'ReturnValue' | Where-Object { Is $_ 'K2Node_PromotableOperator' -and $blocks[$_] -match 'PinName="C"' })
if ($jumpMul.Count -ne 1) { throw "jump multiply: found $($jumpMul.Count)" }
$jumpMul = $jumpMul[0]
# The jump: drop its third input (the old clamp).
Unlink $clamp 'ReturnValue' $jumpMul 'C'
$blocks[$jumpMul] = ($blocks[$jumpMul] -split "`n" | Where-Object { $_ -notmatch 'PinName="C"' -and $_ -notmatch '^\s*NumAdditionalInputs=' }) -join "`n"
# Footsteps: SE Volume x Master Volume into the clamp; the old division goes.
Unlink $divide 'ReturnValue' $clamp 'Value'
foreach ($n in @($divide, $conv, $levelGet)) {
  foreach ($other in @($blocks.Keys)) { if ($other -ne $n -and $blocks[$other] -match "LinkedTo=\([^)]*$n ") {
    $blocks[$other] = [regex]::Replace($blocks[$other], "$n \w+,", '') -replace 'LinkedTo=\(\),', '' } }
  $blocks.Remove($n)
}
$p = PosOf $clamp
$mul = New-Operator 'Multiply' 'Multiply_DoubleDouble' 'real' 'double' 'real' ($p[0] - 250) ($p[1] + 40)
(Get-Pin $mul 'ReturnValue').Sub = 'double'
$se = New-VarGet 'SE Volume' $GI_CLASS 'real' 'double' $null ($p[0] - 500) $p[1]
$master = New-VarGet 'Master Volume' $GI_CLASS 'real' 'double' $null ($p[0] - 500) ($p[1] + 100)
Connect $se 'SE Volume' $mul 'A'; Connect $master 'Master Volume' $mul 'B'
Wire $se 'self' $giCast $GI_OUT
Wire $master 'self' $giCast $GI_OUT
Wire $mul 'ReturnValue' $clamp 'Value'

# ----- the camera -----
foreach ($action in 'IA_Look', 'IA_MouseLook') {
  $ev = @($blocks.Keys | Where-Object { $blocks[$_] -match "InputAction=`"[^`"]*\.$action'" })
  if ($ev.Count -ne 1) { throw "$action event: found $($ev.Count)" }
  $ev = $ev[0]
  $aim = @(LinksOf $ev 'Triggered')[0]
  if (-not (Is $aim 'MemberName="Aim"')) { throw "$action does not go to Aim" }
  Unlink $ev 'Triggered' $aim 'execute'
  Unlink $ev 'ActionValue_X' $aim 'X Axis'
  Unlink $ev 'ActionValue_Y' $aim 'Y Axis'
  $p = PosOf $aim
  # In a row to the right of where Aim was (Aim moves on past them), inside the band between the two look events -
  # below them is the jump section.
  $x = $p[0]; $y = $p[1]
  $gi = New-Call $STATICS 'GetGameInstance' $true ($x - 200) ($y + 140)
  Add-Pin $gi 'ReturnValue' 'out' 'object' '' $GAMEINST
  $cast = New-Node '/Script/BlueprintGraph.K2Node_DynamicCast' @("TargetType=`"$GI_CLASS`"") $x $y
  Add-Exec $cast
  Add-Pin $cast 'CastFailed' 'out' 'exec'
  Add-Pin $cast 'Object' 'in' 'object' '' $OBJECT
  Add-Pin $cast $GI_OUT 'out' 'object' '' $GI_CLASS
  Add-Pin $cast 'bSuccess' 'out' 'bool'
  Connect $gi 'ReturnValue' $cast 'Object'
  $level = GiGet $cast 'CameraLevel' 'int' '' ($x + 280) ($y + 140)
  $d = New-Call $MATH 'Conv_IntToDouble' $true ($x + 480) ($y + 140)
  Add-Pin $d 'InInt' 'in' 'int'; Add-Pin $d 'ReturnValue' 'out' 'real' 'double'
  Connect $level 'CameraLevel' $d 'InInt'
  $scale = New-Call $MATH 'MapRangeClamped' $true ($x + 680) ($y + 60)
  Add-Pin $scale 'Value' 'in' 'real' 'double'
  Add-Pin $scale 'InRangeA' 'in' 'real' 'double' $null '1.0'
  Add-Pin $scale 'InRangeB' 'in' 'real' 'double' $null '10.0'
  Add-Pin $scale 'OutRangeA' 'in' 'real' 'double' $null $CAM_MIN
  Add-Pin $scale 'OutRangeB' 'in' 'real' 'double' $null $CAM_MAX
  Add-Pin $scale 'ReturnValue' 'out' 'real' 'double'
  Connect $d 'ReturnValue' $scale 'Value'
  foreach ($axis in @(@('ActionValue_X', 'X Axis', 0), @('ActionValue_Y', 'Y Axis', 110))) {
    $m = New-Operator 'Multiply' 'Multiply_DoubleDouble' 'real' 'double' 'real' ($x + 980) ($y + 40 + $axis[2])
    (Get-Pin $m 'ReturnValue').Sub = 'double'
    Wire $m 'A' $ev $axis[0]
    Connect $scale 'ReturnValue' $m 'B'
    Wire $m 'ReturnValue' $aim $axis[1]
  }
  Wire $cast 'execute' $ev 'Triggered'
  Wire $cast 'then' $aim 'execute'
  # Move Aim right, out of the new nodes' way.
  $blocks[$aim] = $blocks[$aim] -replace 'NodePosX=-?\d+', "NodePosX=$($p[0] + 1250)"
}

# ----- write -----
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
if (($names | Sort-Object -Unique).Count -ne $names.Count) { throw 'duplicate node names' }
foreach ($t in [regex]::Matches($out, 'LinkedTo=\(([^)]*)\)')) {
  # (links into collapsed graphs were in the copy already)
  foreach ($x in ($t.Groups[1].Value -split ',' | Where-Object { $_ })) { if ($names -notcontains ($x -split ' ')[0] -and -not $text.Contains($x)) { throw "dangling link $x" } }
}
[IO.File]::WriteAllText((Join-Path (Resolve-Path -LiteralPath $OutDir).Path 'Character_Settings.txt'), $out, [Text.UTF8Encoding]::new($false))
"Character_Settings.txt : $($names.Count) nodes (new $($script:nodes.Count)); footstep clamp $clamp, jump $jumpMul"
