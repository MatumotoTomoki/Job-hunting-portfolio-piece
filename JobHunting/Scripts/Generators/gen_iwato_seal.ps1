param([string]$OutDir)
# Paste text for BP_IwatoSeal (setup_iwato_door.py, 2026-12-01): the light shut in behind the Iwato's door, leaking
# from its seams more with each shard found. Tick, with an Iwato set:
#   taken = how many of the Iwato's Shard1..3 are gone (a taken shard destroys itself; one taken before a trip to hell
#           is destroyed at Begin Play)
#   target = OpenGlow once the Iwato is Opened, else BaseGlow + taken x StepGlow
#   Current eases to target (FInterpTo, speed 2.5); MPC_IwatoSeal's SealGlow = Current (M_IwatoSeal's emissive).
#   Fade moves to 0 once Opened, else 1, at FadeSpeed per second; ChainFade = Fade (M_IwatoChain flares and crumbles).
#   The first tick Opened (Broke not yet set): Broke; and more than 1.5 s into the level, BreakSound at the chains'
#   crossing with BreakAtten, SE Volume x Master Volume (setup_iwato_sounds.py).
if (-not $OutDir) { throw 'OutDir is required' }
$lightGen = Get-Content -LiteralPath (Join-Path $(if ($PSScriptRoot) { ($GenDir = $PSScriptRoot) } else { $GenDir }) 'gen_heaven_light.ps1') -Encoding UTF8
$cut = ($lightGen | Select-String -Pattern '^# ===== BP_LightBeam' | Select-Object -First 1).LineNumber - 1
. ([ScriptBlock]::Create(($lightGen[1..($cut - 1)] -join "`n")))
$IWATO = "/Script/Engine.BlueprintGeneratedClass'/Game/ThirdPerson/Blueprints/Gimmicks/Heaven/BP_Iwato.BP_Iwato_C'"
$SHARD = "/Script/Engine.BlueprintGeneratedClass'/Game/ThirdPerson/Blueprints/Gimmicks/Heaven/BP_LightShard.BP_LightShard_C'"
$MPC_CLASS = "/Script/CoreUObject.Class'/Script/Engine.MaterialParameterCollection'"
$MATLIB = "/Script/CoreUObject.Class'/Script/Engine.KismetMaterialLibrary'"
$MPC = '/Game/ThirdPerson/Blueprints/Gimmicks/Heaven/MPC_IwatoSeal.MPC_IwatoSeal'

function Keeper([double]$x, [double]$y) { New-VarGet 'Iwato' $null 'object' '' $IWATO $x $y }
# 1 when the keeper's ShardN is gone, else 0
function Gone($n, [double]$x, [double]$y) {
  $get = New-VarGet "Shard$n" $IWATO 'object' '' $SHARD ($x - 400) $y
  Connect (Keeper ($x - 600) $y) 'Iwato' $get 'self'
  $there = Valid $get "Shard$n" ($x - 200) $y
  $not = MathCall 'Not_PreBool' @('A') 'bool' '' 'bool' '' ($x - 50) $y
  Connect $there 'ReturnValue' $not 'A'
  $num = MathCall 'Conv_BoolToDouble' @('InBool') 'bool' '' 'real' 'double' $x $y
  Connect $not 'ReturnValue' $num 'InBool'
  return $num
}

Reset-Graph 100
$tick = Event 'ReceiveTick' 0 0
Add-Pin $tick 'DeltaSeconds' 'out' 'real' 'float'
$hasKeeper = New-Branch 300 0
Connect (Valid (Keeper 50 200) 'Iwato' 200 200) 'ReturnValue' $hasKeeper 'Condition'
Connect $tick 'then' $hasKeeper 'execute'

$taken = Op 'Add' 'Add_DoubleDouble' (Op 'Add' 'Add_DoubleDouble' (Gone 1 1000 400) 'ReturnValue' (Gone 2 1000 550) 'ReturnValue' 1200 450) 'ReturnValue' (Gone 3 1000 700) 'ReturnValue' 1400 550
$lit = Op 'Add' 'Add_DoubleDouble' (Real 'BaseGlow' 1400 350) 'BaseGlow' (Op 'Multiply' 'Multiply_DoubleDouble' $taken 'ReturnValue' (Real 'StepGlow' 1400 700) 'StepGlow' 1600 600) 'ReturnValue' 1800 450
$opened = New-VarGet 'Opened' $IWATO 'bool' '' $null 1600 250
Connect (Keeper 1400 250) 'Iwato' $opened 'self'
$target = New-Call $MATH 'SelectFloat' $true 2000 300
Add-Pin $target 'A' 'in' 'real' 'double'
Add-Pin $target 'B' 'in' 'real' 'double'
Add-Pin $target 'bPickA' 'in' 'bool'
Add-Pin $target 'ReturnValue' 'out' 'real' 'double'
Connect (Real 'OpenGlow' 1800 200) 'OpenGlow' $target 'A'
Connect $lit 'ReturnValue' $target 'B'
Connect $opened 'Opened' $target 'bPickA'
$ease = New-Call $MATH 'FInterpTo' $true 2250 200
Add-Pin $ease 'Current' 'in' 'real' 'double'
Add-Pin $ease 'Target' 'in' 'real' 'double'
Add-Pin $ease 'DeltaTime' 'in' 'real' 'double'
Add-Pin $ease 'InterpSpeed' 'in' 'real' 'double' $null '2.5'
Add-Pin $ease 'ReturnValue' 'out' 'real' 'double'
Connect (Real 'Current' 2050 100) 'Current' $ease 'Current'
Connect $target 'ReturnValue' $ease 'Target'
Connect $tick 'DeltaSeconds' $ease 'DeltaTime'
$keep = SetReal 'Current' 600 0
Connect $ease 'ReturnValue' $keep 'Current'
Connect $hasKeeper 'then' $keep 'execute'
$send = New-Call $MATLIB 'SetScalarParameterValue' $false 900 0
Add-Pin $send 'Collection' 'in' 'object' '' $MPC_CLASS
(Get-Pin $send 'Collection') | Add-Member DefaultObject $MPC
Add-Pin $send 'ParameterName' 'in' 'name' '' $null 'SealGlow'
Add-Pin $send 'ParameterValue' 'in' 'real' 'float'
Connect $keep 'Output_Get' $send 'ParameterValue'
Connect $keep 'then' $send 'execute'

# The chains (2026-12-01): Fade goes 1 -> 0 at FadeSpeed per second once the Iwato is Opened; ChainFade = Fade.
$fadeTo = New-Call $MATH 'SelectFloat' $true 1150 1000
Add-Pin $fadeTo 'A' 'in' 'real' 'double' $null '0.0'
Add-Pin $fadeTo 'B' 'in' 'real' 'double' $null '1.0'
Add-Pin $fadeTo 'bPickA' 'in' 'bool'
Add-Pin $fadeTo 'ReturnValue' 'out' 'real' 'double'
$openedAgain = New-VarGet 'Opened' $IWATO 'bool' '' $null 950 1100
Connect (Keeper 800 1100) 'Iwato' $openedAgain 'self'
Connect $openedAgain 'Opened' $fadeTo 'bPickA'
$fadeStep = New-Call $MATH 'FInterpTo_Constant' $true 1400 850
Add-Pin $fadeStep 'Current' 'in' 'real' 'double'
Add-Pin $fadeStep 'Target' 'in' 'real' 'double'
Add-Pin $fadeStep 'DeltaTime' 'in' 'real' 'double'
Add-Pin $fadeStep 'InterpSpeed' 'in' 'real' 'double'
Add-Pin $fadeStep 'ReturnValue' 'out' 'real' 'double'
Connect (Real 'Fade' 1200 800) 'Fade' $fadeStep 'Current'
Connect $fadeTo 'ReturnValue' $fadeStep 'Target'
Connect $tick 'DeltaSeconds' $fadeStep 'DeltaTime'
Connect (Real 'FadeSpeed' 1200 900) 'FadeSpeed' $fadeStep 'InterpSpeed'
$keepFade = SetReal 'Fade' 1650 0
Connect $fadeStep 'ReturnValue' $keepFade 'Fade'
Connect $send 'then' $keepFade 'execute'
$sendFade = New-Call $MATLIB 'SetScalarParameterValue' $false 1950 0
Add-Pin $sendFade 'Collection' 'in' 'object' '' $MPC_CLASS
(Get-Pin $sendFade 'Collection') | Add-Member DefaultObject $MPC
Add-Pin $sendFade 'ParameterName' 'in' 'name' '' $null 'ChainFade'
Add-Pin $sendFade 'ParameterValue' 'in' 'real' 'float'
Connect $keepFade 'Output_Get' $sendFade 'ParameterValue'
Connect $keepFade 'then' $sendFade 'execute'

# The chain-break sound (2026-12-02, setup_iwato_sounds.py): once, the tick the Iwato is first seen Opened (Broke
# set); played only more than 1.5 s into the level (as BP_Iwato's show), so a level entered with it already open is
# quiet. At the chains' crossing (6.55 m up); SE Volume x Master Volume, like the other gimmick sounds.
$SOUND_BASE = "/Script/CoreUObject.Class'/Script/Engine.SoundBase'"
if (-not $VECTOR) { $VECTOR = "/Script/CoreUObject.ScriptStruct'/Script/CoreUObject.Vector'" }
if (-not $STATICS) { throw 'STATICS missing from the helpers' }
$openedNow = New-VarGet 'Opened' $IWATO 'bool' '' $null 2050 400
Connect (Keeper 1900 400) 'Iwato' $openedNow 'self'
$notBroke = MathCall 'Not_PreBool' @('A') 'bool' '' 'bool' '' 2050 500
Connect (Bool 'Broke' 1900 500) 'Broke' $notBroke 'A'
$fresh = New-Branch 2250 0
Connect (Both $openedNow 'Opened' $notBroke 'ReturnValue' 'BooleanAND' 2200 450) 'ReturnValue' $fresh 'Condition'
Connect $sendFade 'then' $fresh 'execute'
$broke = SetSelf 'Broke' 'bool' 'true' 2500 0
Connect $fresh 'then' $broke 'execute'
$late = New-Branch 2750 0
Connect (Op 'Greater' 'Greater_DoubleDouble' (Now 2550 300) 'ReturnValue' $null '1.5' 2700 300 'bool') 'ReturnValue' $late 'Condition'
Connect $broke 'then' $late 'execute'
$cast = GameInstance 3050 0
Connect $late 'then' $cast 'execute'
$ring = New-Call $STATICS 'PlaySoundAtLocation' $false 3500 0
Add-Pin $ring 'Sound' 'in' 'object' '' $SOUND_BASE
Add-Pin $ring 'Location' 'in' 'struct' '' $VECTOR
Add-Pin $ring 'Rotation' 'in' 'struct' '' $ROTATOR '0, 0, 0'
Add-Pin $ring 'VolumeMultiplier' 'in' 'real' 'float'
Add-Pin $ring 'PitchMultiplier' 'in' 'real' 'float' $null '1.0'
Add-Pin $ring 'StartTime' 'in' 'real' 'float' $null '0.0'
Add-Pin $ring 'AttenuationSettings' 'in' 'object' '' "/Script/CoreUObject.Class'/Script/Engine.SoundAttenuation'"
Connect (New-VarGet 'BreakSound' $null 'object' '' $SOUND_BASE 3300 250) 'BreakSound' $ring 'Sound'
Connect (New-VarGet 'BreakAtten' $null 'object' '' "/Script/CoreUObject.Class'/Script/Engine.SoundAttenuation'" 3300 650) 'BreakAtten' $ring 'AttenuationSettings'
$here = New-Call $ACTOR 'K2_GetActorLocation' $true 3050 350
Add-Pin $here 'self' 'in' 'object' '' $ACTOR
Add-Pin $here 'ReturnValue' 'out' 'struct' '' $VECTOR
$up = New-Operator 'Add' 'Add_VectorVector' 'struct' '' 'struct' 3300 350
foreach ($pin in 'A', 'B', 'ReturnValue') { (Get-Pin $up $pin).Obj = $VECTOR }
(Get-Pin $up 'B').Default = '0, 0, 655'
Connect $here 'ReturnValue' $up 'A'
Connect $up 'ReturnValue' $ring 'Location'
$vol = Op 'Multiply' 'Multiply_DoubleDouble' (GiGet $cast 'SE Volume' 'real' 'double' 3100 500) 'SE Volume' (GiGet $cast 'Master Volume' 'real' 'double' 3100 600) 'Master Volume' 3300 550
Connect $vol 'ReturnValue' $ring 'VolumeMultiplier'
Connect $cast 'then' $ring 'execute'
Write-Graph 'BP_IwatoSeal_EventGraph.txt'
