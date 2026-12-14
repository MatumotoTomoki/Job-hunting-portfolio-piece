param([string]$OutDir)
# Paste text for BPC_JumpHint (setup_jump_hint.py, 2026-12-14), the double jump's hint on the character. Tick:
#   no double jump (JumpMaxCount < 2) and none saved (SavedJumpCount < 2): DoubleJumpUses = 0 (a new run learns it again)
#   the jump count went from below 2 to 2 or more: DoubleJumpUses + 1; then LastCount = the count
#   ready = falling, JumpMaxCount >= 2 and the count below it
#     ready, not Shown and nearly at the top of the jump (|vertical speed| <= 250): start the ring, Shown. Bright until
#       DoubleJumpUses reaches UsesToLearn (3), then faint and small: a ring that stopped coming read as a lost power
#     not ready but Shown (jumped again, landed, grabbed, ...): stop the ring, not Shown
if (-not $OutDir) { throw 'OutDir is required' }
$lightGen = Get-Content -LiteralPath (Join-Path $(if ($PSScriptRoot) { ($GenDir = $PSScriptRoot) } else { $GenDir }) 'gen_heaven_light.ps1') -Encoding UTF8
$cut = ($lightGen | Select-String -Pattern '^# ===== BP_LightBeam' | Select-Object -First 1).LineNumber - 1
. ([ScriptBlock]::Create(($lightGen[1..($cut - 1)] -join "`n")))
$ACTOR_COMPONENT_C = "/Script/CoreUObject.Class'/Script/Engine.ActorComponent'"
$CHAR1 = "/Script/Engine.BlueprintGeneratedClass'/Game/ThirdPerson/Blueprints/BP_ThirdPersonCharacter1.BP_ThirdPersonCharacter1_C'"
$CHAR1_OUT = 'AsBP Third Person Character 1'
$EMITTER = "/Script/CoreUObject.Class'/Script/Effekseer.EffekseerEmitterComponent'"
$NAV_MOVE = "/Script/CoreUObject.Class'/Script/Engine.NavMovementInterface'"
$NEAR_TOP = '250.0'
$LINEAR = "/Script/CoreUObject.ScriptStruct'/Script/CoreUObject.LinearColor'"
$FCOLOR = "/Script/CoreUObject.ScriptStruct'/Script/CoreUObject.Color'"
# The ring while it teaches, and once learned: its tint (A = how strong) and its size (1 = 100 cm across).
$TEACH_TINT = '(R=1.000000,G=1.000000,B=1.000000,A=1.000000)'
$KNOWN_TINT = '(R=1.000000,G=1.000000,B=1.000000,A=0.450000)'
$TEACH_SIZE = '0.91'
$KNOWN_SIZE = '0.7'

Reset-Graph 100
# The character's own things, read off the cast.
function Mine($name, $class, $cat, $obj, [double]$x, [double]$y) {
  $n = New-VarGet $name $class $cat '' $obj $x $y
  Connect $castMe $CHAR1_OUT $n 'self'
  return $n
}
function IntOp($operation, $func, $a, $aPin, $b, $bPin, [double]$x, [double]$y, $outCat = 'bool') {
  $n = New-Operator $operation $func 'int' '' $outCat $x $y
  Connect $a $aPin $n 'A'
  if ($b) { Connect $b $bPin $n 'B' } else { (Get-Pin $n 'B').Default = $bPin }
  return $n
}
function CountNow([double]$x, [double]$y) { Mine 'JumpCurrentCount' $CHARACTER 'int' $null $x $y }
function CountMax([double]$x, [double]$y) { Mine 'JumpMaxCount' $CHARACTER 'int' $null $x $y }
function Uses([double]$x, [double]$y) { GiGet $castGi 'DoubleJumpUses' 'int' '' $x $y }
function RingCall($class, $func, [double]$x, [double]$y) {
  $n = New-Call $class $func $false $x $y
  Add-Pin $n 'self' 'in' 'object' '' $class
  Connect (Mine 'JumpHintRing' $CHAR1 'object' $EMITTER ($x - 250) ($y + 200)) 'JumpHintRing' $n 'self'
  return $n
}

$tick = New-Node '/Script/BlueprintGraph.K2Node_Event' @("EventReference=(MemberParent=`"$ACTOR_COMPONENT_C`",MemberName=`"ReceiveTick`")", 'bOverrideFunction=True') 0 0
Add-Pin $tick 'then' 'out' 'exec'
Add-Pin $tick 'DeltaSeconds' 'out' 'real' 'float'
$owner = New-Call $ACTOR_COMPONENT_C 'GetOwner' $true 50 250
Add-Pin $owner 'ReturnValue' 'out' 'object' '' $ACTOR
$castMe = New-Node '/Script/BlueprintGraph.K2Node_DynamicCast' @("TargetType=`"$CHAR1`"") 300 0
Add-Exec $castMe
Add-Pin $castMe 'CastFailed' 'out' 'exec'
Add-Pin $castMe 'Object' 'in' 'object' '' $OBJECT
Add-Pin $castMe $CHAR1_OUT 'out' 'object' '' $CHAR1
Add-Pin $castMe 'bSuccess' 'out' 'bool'
Connect $owner 'ReturnValue' $castMe 'Object'
Connect $tick 'then' $castMe 'execute'
$castGi = GameInstance 750 0
Connect $castMe 'then' $castGi 'execute'

# ----- no double jump: nothing learned yet -----
$has = New-Branch 1150 0
Connect (IntOp 'GreaterEqual' 'GreaterEqual_IntInt' (CountMax 900 450) 'JumpMaxCount' $null '2' 1050 300) 'ReturnValue' $has 'Condition'
Connect $castGi 'then' $has 'execute'
# (not when the saved effects still hold it: after a level change BP_AreaStart gives it back only 0.1 s later)
$lost = New-Branch 1450 350
Connect (IntOp 'Less' 'Less_IntInt' (GiGet $castGi 'SavedJumpCount' 'int' '' 1050 650) 'SavedJumpCount' $null '2' 1250 500) 'ReturnValue' $lost 'Condition'
Connect $has 'else' $lost 'execute'
$forget = GiSet $castGi 'DoubleJumpUses' 'int' '' 1700 400 '0'
Connect $lost 'then' $forget 'execute'

# ----- the double jump was used: count it (LastCount is set only after the Branch has read it) -----
$used = New-Branch 1750 0
$nowTwo = IntOp 'GreaterEqual' 'GreaterEqual_IntInt' (CountNow 1350 600) 'JumpCurrentCount' $null '2' 1550 600
$wasLess = IntOp 'Less' 'Less_IntInt' (New-VarGet 'LastCount' $null 'int' '' $null 1350 750) 'LastCount' $null '2' 1550 750
Connect (Both $nowTwo 'ReturnValue' $wasLess 'ReturnValue' 'BooleanAND' 1750 600) 'ReturnValue' $used 'Condition'
Connect $has 'then' $used 'execute'
$more = New-Operator 'Add' 'Add_IntInt' 'int' '' 'int' 1950 350
Connect (Uses 1800 350) 'DoubleJumpUses' $more 'A'
(Get-Pin $more 'B').Default = '1'
$count = GiSet $castGi 'DoubleJumpUses' 'int' '' 2100 -150
Connect $more 'ReturnValue' $count 'DoubleJumpUses'
Connect $used 'then' $count 'execute'
$remember = New-VarSet 'LastCount' $null 'int' $null 2500 0
Connect (CountNow 2300 250) 'JumpCurrentCount' $remember 'LastCount'
Connect $count 'then' $remember 'execute'
Connect $used 'else' $remember 'execute'

# ----- is the second jump there to be used? -----
$move = Mine 'CharacterMovement' $CHARACTER 'object' $CHAR_MOVE 2300 500
$falling = New-Call $NAV_MOVE 'IsFalling' $true 2550 500
Add-Pin $falling 'self' 'in' 'object' '' $CHAR_MOVE
Add-Pin $falling 'ReturnValue' 'out' 'bool'
Connect $move 'CharacterMovement' $falling 'self'
$left = IntOp 'Less' 'Less_IntInt' (CountNow 2300 650) 'JumpCurrentCount' (CountMax 2300 750) 'JumpMaxCount' 2550 650
$can = Both $falling 'ReturnValue' $left 'ReturnValue' 'BooleanAND' 2750 550
$ready = New-Branch 3100 0
Connect $can 'ReturnValue' $ready 'Condition'
Connect $remember 'then' $ready 'execute'

# ready: near the top of the jump, the ring (once)
$speed = New-Call $ACTOR 'GetVelocity' $true 3000 -450
Add-Pin $speed 'self' 'in' 'object' '' $ACTOR
Add-Pin $speed 'ReturnValue' 'out' 'struct' '' $VECTOR
Connect $castMe $CHAR1_OUT $speed 'self'
$parts = New-Call $MATH 'BreakVector' $true 3200 -450
Add-Pin $parts 'InVec' 'in' 'struct' '' $VECTOR
foreach ($axis in 'X', 'Y', 'Z') { Add-Pin $parts $axis 'out' 'real' 'double' }
Connect $speed 'ReturnValue' $parts 'InVec'
$size = MathCall 'Abs' @('A') 'real' 'double' 'real' 'double' 3400 -450
Connect $parts 'Z' $size 'A'
$slow = Op 'LessEqual' 'LessEqual_DoubleDouble' $size 'ReturnValue' $null $NEAR_TOP 3550 -450 'bool'
$unseen = MathCall 'Not_PreBool' @('A') 'bool' '' 'bool' '' 3550 -300
Connect (Bool 'Shown' 3400 -300) 'Shown' $unseen 'A'
$start = New-Branch 3800 -150
Connect (Both $slow 'ReturnValue' $unseen 'ReturnValue' 'BooleanAND' 3700 -380) 'ReturnValue' $start 'Condition'
Connect $ready 'then' $start 'execute'
$new = IntOp 'Less' 'Less_IntInt' (Uses 3600 -900) 'DoubleJumpUses' (New-VarGet 'UsesToLearn' $null 'int' '' $null 3600 -800) 'UsesToLearn' 3850 -900
$tint = New-Call $MATH 'SelectColor' $true 4100 -750
Add-Pin $tint 'A' 'in' 'struct' '' $LINEAR $TEACH_TINT
Add-Pin $tint 'B' 'in' 'struct' '' $LINEAR $KNOWN_TINT
Add-Pin $tint 'bPickA' 'in' 'bool'
Add-Pin $tint 'ReturnValue' 'out' 'struct' '' $LINEAR
Connect $new 'ReturnValue' $tint 'bPickA'
$asColor = New-Call $MATH 'Conv_LinearColorToColor' $true 4350 -600
Add-Pin $asColor 'InLinearColor' 'in' 'struct' '' $LINEAR
Add-Pin $asColor 'InUseSRGB' 'in' 'bool' '' $null 'false'
Add-Pin $asColor 'ReturnValue' 'out' 'struct' '' $FCOLOR
Connect $tint 'ReturnValue' $asColor 'InLinearColor'
$setTint = New-VarSet 'AllColor' $EMITTER 'struct' $FCOLOR 4400 -150
Connect $asColor 'ReturnValue' $setTint 'AllColor'
Connect (Mine 'JumpHintRing' $CHAR1 'object' $EMITTER 4150 50) 'JumpHintRing' $setTint 'self'
Connect $start 'then' $setTint 'execute'
$size2 = New-Call $MATH 'SelectFloat' $true 4350 -900
Add-Pin $size2 'A' 'in' 'real' 'double' $null $TEACH_SIZE
Add-Pin $size2 'B' 'in' 'real' 'double' $null $KNOWN_SIZE
Add-Pin $size2 'bPickA' 'in' 'bool'
Add-Pin $size2 'ReturnValue' 'out' 'real' 'double'
Connect $new 'ReturnValue' $size2 'bPickA'
$asVector = MathCall 'Conv_DoubleToVector' @('InDouble') 'real' 'double' 'struct' '' 4600 -700
(Get-Pin $asVector 'ReturnValue').Obj = $VECTOR
Connect $size2 'ReturnValue' $asVector 'InDouble'
$resize = New-Call $SCENE 'SetRelativeScale3D' $false 4750 -150
Add-Pin $resize 'self' 'in' 'object' '' $SCENE
Add-Pin $resize 'NewScale3D' 'in' 'struct' '' $VECTOR
Connect $asVector 'ReturnValue' $resize 'NewScale3D'
Connect (Mine 'JumpHintRing' $CHAR1 'object' $EMITTER 4500 50) 'JumpHintRing' $resize 'self'
Connect $setTint 'then' $resize 'execute'
$play = RingCall $ACTOR_COMPONENT_C 'Activate' 5100 -150
Add-Pin $play 'bReset' 'in' 'bool' '' $null 'false'
Connect $resize 'then' $play 'execute'
$seen = SetSelf 'Shown' 'bool' 'true' 5400 -150
Connect $play 'then' $seen 'execute'

# not ready: the ring away
$end = New-Branch 3800 350
Connect (Bool 'Shown' 3600 500) 'Shown' $end 'Condition'
Connect $ready 'else' $end 'execute'
$stop = RingCall $EMITTER 'Stop' 4150 350
Connect $end 'then' $stop 'execute'
$gone = SetSelf 'Shown' 'bool' 'false' 4450 350
Connect $stop 'then' $gone 'execute'
Write-Graph 'BPC_JumpHint_EventGraph.txt'
