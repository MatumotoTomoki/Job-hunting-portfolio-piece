param([string]$OutDir, [string]$CharacterExport)
# Ledge grab fixes (the user, 2026-12-07), on the character's whole event graph (variables and tags from
# setup_ledge_grab_fix.py):
#   1. Things that must not be grabbed (lever, checkpoint flag, wind / gravity zones...): both grab traces now trace by
#      the profile "Pawn" (LineTraceSingleByProfile) instead of the Visibility channel, so trigger boxes the player
#      walks through are never a wall or a ledge; and a hit on an actor tagged NoGrab (wall or ledge) is refused.
#   2. Moving platforms / gears: at the hang the ledge's component (GrabComponent) and the hang point and climb targets in
#      its space are kept; every tick while HangFollow the character is put back on that point (it rides a moving
#      platform, goes round with a gear - staying upright) and ClimbLift / ClimbTarget follow, so the climb lands on
#      the ledge where it is now. HangFollow ends when the climb starts.
#   3. Vanishing footing (cloud, falling floor, timed platform): if the component is gone or its collision is off, the
#      hold is lost - IsHanging / HangFollow false, the hang montage stops, the character falls. The hang loop (the
#      0.2 s jump-key poll) now stops when IsHanging is false, so a lost hold never climbs.
# Input: the character event graph as now in the editor (default Scripts/Character_AutoGrab.txt). Output:
# Scripts/Character_LedgeFix.txt. The user replaces the whole event graph (Ctrl+A, Delete, Ctrl+V).
if (-not $OutDir) { throw 'OutDir is required' }
$GenDir = if ($PSScriptRoot) { $PSScriptRoot } else { $GenDir }
if (-not $CharacterExport) { $CharacterExport = Join-Path $OutDir 'Character_AutoGrab.txt' }
$defs = Get-Content -LiteralPath (Join-Path $GenDir 'gen_hell_cage.ps1') -Encoding UTF8 | Select-Object -Skip 10 -First 172
. ([ScriptBlock]::Create(($defs -join "`n")))

$TRANSFORM = "/Script/CoreUObject.ScriptStruct'/Script/CoreUObject.Transform'"
$SCENE = "/Script/CoreUObject.Class'/Script/Engine.SceneComponent'"
$MOVE_MODE = "/Script/CoreUObject.Enum'/Script/Engine.EMovementMode'"
$MONTAGE = "/Script/CoreUObject.Class'/Script/Engine.AnimMontage'"
$NO_GRAB = 'NoGrab'

$text = [IO.File]::ReadAllText($CharacterExport, [Text.Encoding]::UTF8)
$blocks = [ordered]@{}
foreach ($m in [regex]::Matches($text, '(?ms)^Begin Object Class=\S+ Name="(\w+)".*?^End Object\r?$')) { $blocks[$m.Groups[1].Value] = $m.Value.TrimEnd("`r") }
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
function EditPinLine($name, $pin, [scriptblock]$edit) {
  $id = PinIdOf $name $pin
  $blocks[$name] = ($blocks[$name] -split "`n" | ForEach-Object { if ($_ -match "PinId=$id,") { & $edit $_ } else { $_ } }) -join "`n"
}
function AddLinkText($name, $pin, $link) {
  EditPinLine $name $pin {
    param($l)
    if ($l -match 'LinkedTo=\(([^)]*)\),') { $l -replace 'LinkedTo=\(([^)]*)\),', "LinkedTo=(`$1$link,)," }
    else { $l -replace 'PersistentGuid=', "LinkedTo=($link,),PersistentGuid=" }
  }
}
function RemoveLinkText($name, $pin, $other) {
  EditPinLine $name $pin {
    param($l)
    $l = [regex]::Replace($l, "$other \w+,", '')
    $l -replace 'LinkedTo=\(\),', ''
  }
}
# old exec link a.aPin -> b.bPin cut on both sides
function Cut($a, $aPin, $b, $bPin) { RemoveLinkText $a $aPin $b; RemoveLinkText $b $bPin $a }
function PosOf($name) { [int][regex]::Match($blocks[$name], 'NodePosX=(-?\d+)').Groups[1].Value, [int][regex]::Match($blocks[$name], 'NodePosY=(-?\d+)').Groups[1].Value }
function MemberOf($name) { [regex]::Match($blocks[$name], 'MemberName="([^"]+)"').Groups[1].Value }
# the lowest node in a column of the old graph (new nodes go under it, clear of the old ones)
function BottomOf([int]$fromX, [int]$toX, [int]$belowY = 1000000) {
  $max = -1000000
  foreach ($key in $blocks.Keys) { $q = PosOf $key; if ($q[0] -gt $fromX -and $q[0] -lt $toX -and $q[1] -lt $belowY -and $q[1] -gt $max) { $max = $q[1] } }
  return $max
}
Reset-Graph 7700
# new node pin <-> old node pin
function Wire($new, $newPin, $old, $oldPin) {
  $p = Get-Pin $new $newPin
  $p.Links.Add("$old $(PinIdOf $old $oldPin)")
  AddLinkText $old $oldPin "$($new.Name) $($p.Id)"
}
function ConstRef($node, [string[]]$names) { foreach ($n in $names) { (Get-Pin $node $n) | Add-Member -NotePropertyName ConstRef -NotePropertyValue $true -Force } }
function SelfGet($name, $cat, $obj, [double]$x, [double]$y) { New-VarGet $name $null $cat '' $obj $x $y }
function SelfSet($name, $cat, $obj, [double]$x, [double]$y, $value = $null) {
  $n = New-VarSet $name $null $cat $obj $x $y
  if ($null -ne $value) { (Get-Pin $n $name).Default = $value }
  return $n
}
function BoolNot($x, $y) {
  $n = New-Call $MATH 'Not_PreBool' $true $x $y
  Add-Pin $n 'A' 'in' 'bool'; Add-Pin $n 'ReturnValue' 'out' 'bool'
  return $n
}
function BoolAnd($x, $y) {
  $n = New-Call $MATH 'BooleanAND' $true $x $y
  Add-Pin $n 'A' 'in' 'bool'; Add-Pin $n 'B' 'in' 'bool'; Add-Pin $n 'ReturnValue' 'out' 'bool'
  return $n
}
function WorldOf($compNode, $compPin, [double]$x, [double]$y) {
  $n = New-Call $SCENE 'K2_GetComponentToWorld' $true $x $y
  Add-Pin $n 'self' 'in' 'object' '' $SCENE
  Add-Pin $n 'ReturnValue' 'out' 'struct' '' $TRANSFORM
  Connect $compNode $compPin $n 'self'
  return $n
}
# TransformLocation / InverseTransformLocation(T, Location)
function Xform($func, $t, $tPin, [double]$x, [double]$y) {
  $n = New-Call $MATH $func $true $x $y
  Add-Pin $n 'T' 'in' 'struct' '' $TRANSFORM
  Add-Pin $n 'Location' 'in' 'struct' '' $VECTOR
  Add-Pin $n 'ReturnValue' 'out' 'struct' '' $VECTOR
  ConstRef $n 'T'
  Connect $t $tPin $n 'T'
  return $n
}

# ----- find the grab -----
$grabEv = @($blocks.Keys | Where-Object { $blocks[$_] -match "InputAction=`"[^`"]*\.IA_Grab'" })
if ($grabEv.Count -ne 1) { throw "IA_Grab: found $($grabEv.Count)" }
$hangingBranch = @(LinksOf $grabEv[0] 'Triggered')[0]
$trace1 = @(LinksOf $hangingBranch 'else')[0]
$hit1 = @(LinksOf $trace1 'then')[0]
$trace2 = @(LinksOf $hit1 'then')[0]
$hit2 = @(LinksOf $trace2 'then')[0]
$roomBranch = @(LinksOf $hit2 'then')[0]
foreach ($t in $trace1, $trace2) { if ((MemberOf $t) -notmatch '^LineTraceSingle') { throw "$t is not a line trace" } }
$break1 = @(LinksOf $trace1 'OutHit' | Where-Object { (MemberOf $_) -eq 'BreakHitResult' })[0]
$break2 = @(LinksOf $trace2 'OutHit' | Where-Object { (MemberOf $_) -eq 'BreakHitResult' })[0]
if (-not $break1 -or -not $break2) { throw 'BreakHitResult of a trace not found' }
# the hang chain: ClimbLift -> ClimbTarget -> Stop -> Disable -> SetActorLocationAndRotation -> IsHanging true -> montage ...
$setLift = @(LinksOf $roomBranch 'then')[0]
if ((MemberOf $setLift) -ne 'ClimbLift') { throw "expected Set ClimbLift after the room branch, got $(MemberOf $setLift)" }
$place = $setLift
while ((MemberOf $place) -ne 'K2_SetActorLocationAndRotation') { $place = @(LinksOf $place 'then')[0]; if (-not $place) { throw 'hang placement not found' } }
$setHanging = @(LinksOf $place 'then')[0]
if ((MemberOf $setHanging) -ne 'IsHanging') { throw 'Set IsHanging not after the placement' }
# the jump-key poll: Delay -> Branch (held) ; Delay -> Branch (pressed) -> StopAnimMontage -> climb
$n = $setHanging
while ((MemberOf $n) -ne 'Delay') { $n = @(LinksOf $n 'then')[0]; if (-not $n) { throw 'poll delay not found' } }
$delay1 = $n
$held = @(LinksOf $delay1 'then')[0]
$delay2 = @(LinksOf $held 'else')[0]
$pressed = @(LinksOf $delay2 'then')[0]
$climbStart = @(LinksOf $pressed 'then')[0]
if ((MemberOf $delay2) -ne 'Delay' -or (MemberOf $climbStart) -ne 'StopAnimMontage') { throw 'poll loop not as expected' }

# ----- 0. the auto grab's "input ahead" threshold (gen_auto_grab.ps1 wrote a broken default there: its $AHEAD constant
# was overwritten by the $ahead node - PowerShell names ignore case) -> 0.3 again -----
$aheadFixed = 0
foreach ($key in @($blocks.Keys)) {
  if ((MemberOf $key) -ne 'Greater_DoubleDouble') { continue }
  $a = @(LinksOf $key 'A')
  if ($a.Count -ne 1 -or (MemberOf $a[0]) -ne 'Dot_VectorVector') { continue }
  EditPinLine $key 'B' { param($l) if ($l -match 'DefaultValue="[^"]*"') { $l -replace 'DefaultValue="[^"]*"', 'DefaultValue="0.3"' } else { $l -replace 'PersistentGuid=', 'DefaultValue="0.3",PersistentGuid=' } }
  $aheadFixed++
}
if ($aheadFixed -ne 1) { throw "auto grab threshold: found $aheadFixed" }

# ----- 1. trace by profile Pawn -----
foreach ($t in $trace1, $trace2) {
  $blocks[$t] = $blocks[$t] -replace 'MemberName="LineTraceSingle"', 'MemberName="LineTraceSingleByProfile"'
  EditPinLine $t 'TraceChannel' {
    param($l)
    $id = [regex]::Match($l, 'PinId=(\w+)').Groups[1].Value
    "   CustomProperties Pin (PinId=$id,PinName=`"ProfileName`",PinType.PinCategory=`"name`",PinType.PinSubCategory=`"`",PinType.PinSubCategoryObject=None,PinType.PinSubCategoryMemberReference=(),PinType.PinValueType=(),PinType.ContainerType=None,PinType.bIsReference=False,PinType.bIsConst=False,PinType.bIsWeakPointer=False,PinType.bIsUObjectWrapper=False,PinType.bSerializeAsSinglePrecisionFloat=False,DefaultValue=`"Pawn`",PersistentGuid=00000000000000000000000000000000,bHidden=False,bNotConnectable=False,bDefaultValueIsReadOnly=False,bDefaultValueIsIgnored=False,bAdvancedView=False,bOrphanedPin=False,)"
  }
}

# ----- 1. NoGrab: the room branch's condition AND neither hit actor tagged -----
$p = PosOf $roomBranch
$oldCond = @(LinksOf $roomBranch 'Condition')[0]
RemoveLinkText $roomBranch 'Condition' $oldCond
RemoveLinkText $oldCond 'ReturnValue' $roomBranch
$tagChecks = @()
$i = 0
foreach ($br in $break1, $break2) {
  $has = New-Call $ACTOR 'ActorHasTag' $true ($p[0] - 700) ($p[1] + 350 + 150 * $i)
  Add-Pin $has 'self' 'in' 'object' '' $ACTOR
  Add-Pin $has 'Tag' 'in' 'name' '' $null $NO_GRAB
  Add-Pin $has 'ReturnValue' 'out' 'bool'
  Wire $has 'self' $br 'HitActor'
  $no = BoolNot ($p[0] - 450) ($p[1] + 350 + 150 * $i)
  Connect $has 'ReturnValue' $no 'A'
  $tagChecks += $no; $i++
}
$neither = BoolAnd ($p[0] - 250) ($p[1] + 400)
Connect $tagChecks[0] 'ReturnValue' $neither 'A'; Connect $tagChecks[1] 'ReturnValue' $neither 'B'
$ok = BoolAnd ($p[0] - 100) ($p[1] + 250)
Wire $ok 'A' $oldCond 'ReturnValue'
Connect $neither 'ReturnValue' $ok 'B'
Wire $ok 'ReturnValue' $roomBranch 'Condition'

# ----- 2. at the hang: what it hangs from, and the points in its space -----
$p = PosOf $place
$x = $p[0]; $y = (BottomOf -7000 -2000) + 450
Cut $place 'then' $setHanging 'execute'
$setComp = SelfSet 'GrabComponent' 'object' $PRIMITIVE $x $y
Wire $setComp 'GrabComponent' $break2 'HitComponent'
Wire $setComp 'execute' $place 'then'
$compGet = SelfGet 'GrabComponent' 'object' $PRIMITIVE ($x + 150) ($y + 300)
$world = WorldOf $compGet 'GrabComponent' ($x + 350) ($y + 300)
$chain = @($setComp)
$here = New-Call $ACTOR 'K2_GetActorLocation' $true ($x + 400) ($y + 450)
Add-Pin $here 'self' 'in' 'object' '' $ACTOR
Add-Pin $here 'ReturnValue' 'out' 'struct' '' $VECTOR
$k = 0
foreach ($pair in @(@('GrabOffset', $here, 'ReturnValue'), @('ClimbLiftLocal', (SelfGet 'ClimbLift' 'struct' $VECTOR ($x + 700) ($y + 600)), 'ClimbLift'), @('ClimbTargetLocal', (SelfGet 'ClimbTarget' 'struct' $VECTOR ($x + 1000) ($y + 600)), 'ClimbTarget'))) {
  $local = Xform 'InverseTransformLocation' $world 'ReturnValue' ($x + 650 + 300 * $k) ($y + 450)
  Connect $pair[1] $pair[2] $local 'Location'
  $set = SelfSet $pair[0] 'struct' $VECTOR ($x + 300 + 300 * $k) $y
  Connect $local 'ReturnValue' $set $pair[0]
  $chain += $set; $k++
}
$follow = SelfSet 'HangFollow' 'bool' $null ($x + 1250) $y 'true'
$chain += $follow
Chain $chain
Wire $follow 'then' $setHanging 'execute'

# ----- 3. the poll stops once the hold is gone -----
$k = 0
foreach ($pair in @(@($delay1, $held), @($delay2, $pressed))) {
  $p = PosOf $pair[1]
  Cut $pair[0] 'then' $pair[1] 'execute'
  $still = New-Branch ($p[0] - 50) ($p[1] - 250)
  Connect (SelfGet 'IsHanging' 'bool' $null ($p[0] - 250) ($p[1] - 100)) 'IsHanging' $still 'Condition'
  Wire $still 'execute' $pair[0] 'then'
  Wire $still 'then' $pair[1] 'execute'
}
# the climb starts: stop following
$p = PosOf $climbStart
Cut $pressed 'then' $climbStart 'execute'
$stopFollow = SelfSet 'HangFollow' 'bool' $null ($p[0]) ($p[1] - 250) 'false'
Wire $stopFollow 'execute' $pressed 'then'
Wire $stopFollow 'then' $climbStart 'execute'

# ----- 2 + 3. every tick while following -----
$tickEv = @($blocks.Keys | Where-Object { $blocks[$_] -match 'MemberName="ReceiveTick"' -and $blocks[$_] -match '^Begin Object Class=/Script/BlueprintGraph\.K2Node_Event ' })
$seq = @(LinksOf $tickEv[0] 'then')[0]
if ($blocks[$seq] -notmatch 'K2Node_ExecutionSequence') { throw 'the tick does not start with a sequence' }
$outs = @([regex]::Matches($blocks[$seq], 'PinName="then_(\d+)"') | ForEach-Object { [int]$_.Groups[1].Value })
$max = ($outs | Measure-Object -Maximum).Maximum
$newPin = "then_$($max + 1)"
$last = PinLine $seq "then_$max"
$addedPin = ($last -replace 'PinId=\w+', "PinId=$([guid]::NewGuid().ToString('N').ToUpper())" -replace 'PinName="then_\d+"', "PinName=`"$newPin`"" -replace 'LinkedTo=\([^)]*\),', '')
$blocks[$seq] = $blocks[$seq].Replace($last, "$last`n$addedPin")
$p = PosOf $seq
$x = $p[0] + 300; $y = (BottomOf ($p[0] - 400) ($p[0] + 4500) 7000) + 500
$following = New-Branch $x $y
Connect (SelfGet 'HangFollow' 'bool' $null ($x - 200) ($y + 150)) 'HangFollow' $following 'Condition'
Wire $following 'execute' $seq $newPin
$valid = New-Branch ($x + 300) $y
$isValid = New-IsValid ($x + 150) ($y + 200)
Connect (SelfGet 'GrabComponent' 'object' $PRIMITIVE ($x - 50) ($y + 300)) 'GrabComponent' $isValid 'Object'
Connect $isValid 'ReturnValue' $valid 'Condition'
Connect $following 'then' $valid 'execute'
$solid = New-Branch ($x + 600) $y
$colliding = New-Call $SCENE 'IsCollisionEnabled' $true ($x + 450) ($y + 200)
Add-Pin $colliding 'self' 'in' 'object' '' $SCENE
Add-Pin $colliding 'ReturnValue' 'out' 'bool'
Connect (SelfGet 'GrabComponent' 'object' $PRIMITIVE ($x + 250) ($y + 400)) 'GrabComponent' $colliding 'self'
Connect $colliding 'ReturnValue' $solid 'Condition'
Connect $valid 'then' $solid 'execute'
# held: back onto the point, climb targets follow
$cx = $x + 900
$tw = WorldOf (SelfGet 'GrabComponent' 'object' $PRIMITIVE ($cx - 100) ($y + 450)) 'GrabComponent' ($cx + 100) ($y + 450)
$put = New-Call $ACTOR 'K2_SetActorLocation' $false $cx $y
Add-Pin $put 'self' 'in' 'object' '' $ACTOR
Add-Pin $put 'NewLocation' 'in' 'struct' '' $VECTOR
Add-Pin $put 'bSweep' 'in' 'bool' '' $null 'false'
Add-Pin $put 'SweepHitResult' 'out' 'struct' '' $HIT
Add-Pin $put 'bTeleport' 'in' 'bool' '' $null 'true'
Add-Pin $put 'ReturnValue' 'out' 'bool'
$pt = Xform 'TransformLocation' $tw 'ReturnValue' ($cx + 300) ($y + 300)
Connect (SelfGet 'GrabOffset' 'struct' $VECTOR ($cx + 100) ($y + 300)) 'GrabOffset' $pt 'Location'
Connect $pt 'ReturnValue' $put 'NewLocation'
Connect $solid 'then' $put 'execute'
$chain = @($put)
$k = 0
foreach ($pair in @(@('ClimbLift', 'ClimbLiftLocal'), @('ClimbTarget', 'ClimbTargetLocal'))) {
  $w = Xform 'TransformLocation' $tw 'ReturnValue' ($cx + 600 + 300 * $k) ($y + 300)
  Connect (SelfGet $pair[1] 'struct' $VECTOR ($cx + 400 + 300 * $k) ($y + 450)) $pair[1] $w 'Location'
  $set = SelfSet $pair[0] 'struct' $VECTOR ($cx + 400 + 300 * $k) $y
  Connect $w 'ReturnValue' $set $pair[0]
  $chain += $set; $k++
}
Chain $chain
# lost: let go and fall
$ry = $y + 700
$lose = SelfSet 'HangFollow' 'bool' $null ($x + 900) $ry 'false'
Connect $valid 'else' $lose 'execute'
Connect $solid 'else' $lose 'execute'
$unhang = SelfSet 'IsHanging' 'bool' $null ($x + 1200) $ry 'false'
$stopAnim = New-Call $CHARACTER 'StopAnimMontage' $false ($x + 1500) $ry
Add-Pin $stopAnim 'self' 'in' 'object' '' $CHARACTER
Add-Pin $stopAnim 'AnimMontage' 'in' 'object' '' $MONTAGE
$fall = New-Call $CHAR_MOVE 'SetMovementMode' $false ($x + 1850) $ry
Add-Pin $fall 'self' 'in' 'object' '' $CHAR_MOVE
Add-Pin $fall 'NewMovementMode' 'in' 'byte' '' $MOVE_MODE 'MOVE_Falling'
Add-Pin $fall 'NewCustomMode' 'in' 'byte' '' $null '0'
Connect (New-VarGet 'CharacterMovement' $null 'object' '' $CHAR_MOVE ($x + 1650) ($ry + 200)) 'CharacterMovement' $fall 'self'
Chain @($lose, $unhang, $stopAnim, $fall)

# ----- write -----
$sb = [System.Text.StringBuilder]::new()
foreach ($b in $blocks.Values) { [void]$sb.AppendLine($b) }
foreach ($nd in $script:nodes) {
  [void]$sb.AppendLine("Begin Object Class=$($nd.Class) Name=`"$($nd.Name)`"")
  foreach ($prop in $nd.Props) { [void]$sb.AppendLine("   $prop") }
  [void]$sb.AppendLine("   NodePosX=$([int]$nd.X)")
  [void]$sb.AppendLine("   NodePosY=$([int]$nd.Y)")
  [void]$sb.AppendLine("   NodeGuid=$([guid]::NewGuid().ToString('N').ToUpper())")
  foreach ($pp in $nd.Pins) { [void]$sb.AppendLine((Format-Pin $pp)) }
  [void]$sb.AppendLine('End Object')
}
$out = $sb.ToString()
if ($out.Contains('@{')) { throw 'a node object leaked into a pin' }
$names = [regex]::Matches($out, '(?m)^Begin Object Class=\S+ Name="(\w+)"') | ForEach-Object { $_.Groups[1].Value }
if (($names | Sort-Object -Unique).Count -ne $names.Count) { throw 'duplicate node names' }
foreach ($t in [regex]::Matches($out, 'LinkedTo=\(([^)]*)\)')) {
  foreach ($l in ($t.Groups[1].Value -split ',' | Where-Object { $_ })) { if ($names -notcontains ($l -split ' ')[0] -and -not $text.Contains($l)) { throw "dangling link $l" } }
}
# every link must be mirrored
$pinOwner = @{}
foreach ($m in [regex]::Matches($out, '(?ms)^Begin Object Class=\S+ Name="(\w+)".*?^End Object')) {
  foreach ($pm in [regex]::Matches($m.Value, 'PinId=(\w+),[^\n]*')) { $pinOwner["$($m.Groups[1].Value) $($pm.Groups[1].Value)"] = [regex]::Match($pm.Value, 'LinkedTo=\(([^)]*)\)').Groups[1].Value }
}
foreach ($k2 in $pinOwner.Keys) {
  foreach ($l in ($pinOwner[$k2] -split ',' | Where-Object { $_ })) {
    if ($pinOwner.ContainsKey($l) -and -not ($pinOwner[$l] -split ',' -contains $k2)) { throw "one-way link $k2 -> $l" }
  }
}
[IO.File]::WriteAllText((Join-Path (Resolve-Path -LiteralPath $OutDir).Path 'Character_LedgeFix.txt'), $out, [Text.UTF8Encoding]::new($false))
"Character_LedgeFix.txt : $($names.Count) nodes (new $($script:nodes.Count)); traces $trace1 $trace2, hang $place, poll $delay1/$delay2, tick $seq.$newPin"
