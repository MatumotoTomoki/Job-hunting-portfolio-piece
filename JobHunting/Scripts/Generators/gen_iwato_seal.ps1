param([string]$OutDir)
# Paste text for BP_IwatoSeal (setup_iwato_door.py, 2026-12-01): the light shut in behind the Iwato's door, leaking
# from its seams more with each shard found. Tick, with an Iwato set:
#   taken = how many of the Iwato's Shard1..3 are gone (a taken shard destroys itself; one taken before a trip to hell
#           is destroyed at Begin Play)
#   target = OpenGlow once the Iwato is Opened, else BaseGlow + taken x StepGlow
#   Current eases to target (FInterpTo, speed 2.5); MPC_IwatoSeal's SealGlow = Current (M_IwatoSeal's emissive).
#   Fade moves to 0 once Opened, else 1, at FadeSpeed per second; ChainFade = Fade (M_IwatoChain flares and crumbles).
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
Write-Graph 'BP_IwatoSeal_EventGraph.txt'
