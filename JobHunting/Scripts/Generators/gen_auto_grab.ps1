param([string]$OutDir, [string]$CharacterExport)
# The new pause menu, step 4 (the user, 2026-12-04, from a playtest: "崖つかまりを自動で"): with 崖つかまり = 自動 (the game
# instance's AutoGrab, set in the pause menu), the character grabs a ledge without Q / F. Every tick, when
#   AutoGrab is on, the character is falling (velocity Z < -50) and the move input points ahead (input . forward > 0.3)
# it runs the same grab as IA_Grab (from its "not hanging yet" branch on: the two line traces decide whether there
# is a wall with a ledge on top in reach, exactly as for the key). Q / F still work either way; climbing up is still
# the jump key while hanging.
# Input: the character event graph now in the editor (default Scripts/Character_Settings.txt, gen_pause_settings.ps1's
# output). Output: Scripts/Character_AutoGrab.txt. The user replaces the whole event graph (Ctrl+A, Delete, Ctrl+V).
if (-not $OutDir) { throw 'OutDir is required' }
$GenDir = if ($PSScriptRoot) { $PSScriptRoot } else { $GenDir }
if (-not $CharacterExport) { $CharacterExport = Join-Path $OutDir 'Character_Settings.txt' }
$defs = Get-Content -LiteralPath (Join-Path $GenDir 'gen_hell_cage.ps1') -Encoding UTF8 | Select-Object -Skip 10 -First 172
. ([ScriptBlock]::Create(($defs -join "`n")))

$FALL_SPEED = '-50.0'   # cm/s down: falling, not the top of a jump
$AHEAD_MIN = '0.3'      # move input . actor forward (not $AHEAD: PowerShell names ignore case, $ahead is a node below)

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
function AddLinkText($name, $pin, $link) {
  $id = PinIdOf $name $pin
  $blocks[$name] = ($blocks[$name] -split "`n" | ForEach-Object {
    if ($_ -match "PinId=$id,") {
      if ($_ -match 'LinkedTo=\(([^)]*)\),') { $_ -replace 'LinkedTo=\(([^)]*)\),', "LinkedTo=(`$1$link,)," }
      else { $_ -replace 'PersistentGuid=', "LinkedTo=($link,),PersistentGuid=" }
    } else { $_ }
  }) -join "`n"
}
function PosOf($name) { [int][regex]::Match($blocks[$name], 'NodePosX=(-?\d+)').Groups[1].Value, [int][regex]::Match($blocks[$name], 'NodePosY=(-?\d+)').Groups[1].Value }
Reset-Graph 7500
function Wire($new, $newPin, $old, $oldPin) {
  $p = Get-Pin $new $newPin
  $p.Links.Add("$old $(PinIdOf $old $oldPin)")
  AddLinkText $old $oldPin "$($new.Name) $($p.Id)"
}

# The grab's start: IA_Grab -> the IsHanging branch.
$grabEv = @($blocks.Keys | Where-Object { $blocks[$_] -match "InputAction=`"[^`"]*\.IA_Grab'" })
if ($grabEv.Count -ne 1) { throw "IA_Grab: found $($grabEv.Count)" }
$grabStart = @(LinksOf $grabEv[0] 'Triggered')[0]
if ($blocks[$grabStart] -notmatch '^Begin Object Class=/Script/BlueprintGraph\.K2Node_IfThenElse ') { throw 'IA_Grab does not start with a branch' }
# The tick's sequence: a new output for the check.
$tickEv = @($blocks.Keys | Where-Object { $blocks[$_] -match 'MemberName="ReceiveTick"' -and $blocks[$_] -match '^Begin Object Class=/Script/BlueprintGraph\.K2Node_Event ' })
$seq = @(LinksOf $tickEv[0] 'then')[0]
if ($blocks[$seq] -notmatch 'K2Node_ExecutionSequence') { throw 'the tick does not start with a sequence' }
$outs = @([regex]::Matches($blocks[$seq], 'PinName="then_(\d+)"') | ForEach-Object { [int]$_.Groups[1].Value })
$newPin = "then_$(($outs | Measure-Object -Maximum).Maximum + 1)"
$last = PinLine $seq "then_$(($outs | Measure-Object -Maximum).Maximum)"
$added = ($last -replace 'PinId=\w+', "PinId=$([guid]::NewGuid().ToString('N').ToUpper())" -replace 'PinName="then_\d+"', "PinName=`"$newPin`"" -replace 'LinkedTo=\([^)]*\),', '')
$blocks[$seq] = $blocks[$seq].Replace($last, "$last`n$added")

# The check, under the tick.
$p = PosOf $seq
$x = $p[0] + 300; $y = $p[1] + 900
$gi = New-Call $STATICS 'GetGameInstance' $true ($x - 250) ($y + 200)
Add-Pin $gi 'ReturnValue' 'out' 'object' '' $GAMEINST
$cast = New-Node '/Script/BlueprintGraph.K2Node_DynamicCast' @("TargetType=`"$GI_CLASS`"") $x $y
Add-Exec $cast
Add-Pin $cast 'CastFailed' 'out' 'exec'
Add-Pin $cast 'Object' 'in' 'object' '' $OBJECT
Add-Pin $cast $GI_OUT 'out' 'object' '' $GI_CLASS
Add-Pin $cast 'bSuccess' 'out' 'bool'
Connect $gi 'ReturnValue' $cast 'Object'
Wire $cast 'execute' $seq $newPin
$auto = New-Branch ($x + 350) $y
Connect (GiGet $cast 'AutoGrab' 'bool' '' ($x + 150) ($y + 200)) 'AutoGrab' $auto 'Condition'
Connect $cast 'then' $auto 'execute'
# Falling: velocity Z below FALL_SPEED.
$vel = New-Call $ACTOR 'GetVelocity' $true ($x + 300) ($y + 400)
Add-Pin $vel 'self' 'in' 'object' '' $ACTOR
Add-Pin $vel 'ReturnValue' 'out' 'struct' '' $VECTOR
$parts = New-Call $MATH 'BreakVector' $true ($x + 500) ($y + 400)
Add-Pin $parts 'InVec' 'in' 'struct' '' $VECTOR
Add-Pin $parts 'X' 'out' 'real' 'double'; Add-Pin $parts 'Y' 'out' 'real' 'double'; Add-Pin $parts 'Z' 'out' 'real' 'double'
Connect $vel 'ReturnValue' $parts 'InVec'
$falling = New-Operator 'Less' 'Less_DoubleDouble' 'real' 'double' 'bool' ($x + 700) ($y + 400)
Connect $parts 'Z' $falling 'A'; (Get-Pin $falling 'B').Default = $FALL_SPEED
# Heading for the wall: the last move input along the actor's forward.
$move = New-VarGet 'CharacterMovement' $null 'object' '' $CHAR_MOVE ($x + 300) ($y + 600)
$input = New-Call "/Script/CoreUObject.Class'/Script/Engine.PawnMovementComponent'" 'GetLastInputVector' $true ($x + 500) ($y + 600)
Add-Pin $input 'self' 'in' 'object' '' "/Script/CoreUObject.Class'/Script/Engine.PawnMovementComponent'"
Add-Pin $input 'ReturnValue' 'out' 'struct' '' $VECTOR
Connect $move 'CharacterMovement' $input 'self'
$fwd = New-Call $ACTOR 'GetActorForwardVector' $true ($x + 500) ($y + 750)
Add-Pin $fwd 'self' 'in' 'object' '' $ACTOR
Add-Pin $fwd 'ReturnValue' 'out' 'struct' '' $VECTOR
$dot = New-Call $MATH 'Dot_VectorVector' $true ($x + 750) ($y + 650)
Add-Pin $dot 'A' 'in' 'struct' '' $VECTOR; Add-Pin $dot 'B' 'in' 'struct' '' $VECTOR; Add-Pin $dot 'ReturnValue' 'out' 'real' 'double'
Connect $input 'ReturnValue' $dot 'A'; Connect $fwd 'ReturnValue' $dot 'B'
$ahead = New-Operator 'Greater' 'Greater_DoubleDouble' 'real' 'double' 'bool' ($x + 950) ($y + 650)
Connect $dot 'ReturnValue' $ahead 'A'; (Get-Pin $ahead 'B').Default = $AHEAD_MIN
$both = New-Call $MATH 'BooleanAND' $true ($x + 1100) ($y + 450)
Add-Pin $both 'A' 'in' 'bool'; Add-Pin $both 'B' 'in' 'bool'; Add-Pin $both 'ReturnValue' 'out' 'bool'
Connect $falling 'ReturnValue' $both 'A'; Connect $ahead 'ReturnValue' $both 'B'
$go = New-Branch ($x + 1300) $y
Connect $both 'ReturnValue' $go 'Condition'
Connect $auto 'then' $go 'execute'
Wire $go 'then' $grabStart 'execute'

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
  foreach ($l in ($t.Groups[1].Value -split ',' | Where-Object { $_ })) { if ($names -notcontains ($l -split ' ')[0] -and -not $text.Contains($l)) { throw "dangling link $l" } }
}
[IO.File]::WriteAllText((Join-Path (Resolve-Path -LiteralPath $OutDir).Path 'Character_AutoGrab.txt'), $out, [Text.UTF8Encoding]::new($false))
"Character_AutoGrab.txt : $($names.Count) nodes (new $($script:nodes.Count)); tick $seq.$newPin -> grab $grabStart"
