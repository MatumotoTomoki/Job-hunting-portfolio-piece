param([string]$OutDir)
# Paste text for BPC_SunSounds (setup_sun_sounds.py, 2026-11-29), the suns' sound component:
#   Tick: the owner as BP_TowerSun (else as BP_Sun): CurPhase = its Phase, CurAt = its SunMesh's world location.
#   CurPhase differs from LastPhase -> by the new phase, at CurAt (SE Volume x Master Volume, SA_Sun):
#     1 AimSound, 2 ChargeSound, 3 LandSound, 4 SighSound, 5 GrabSound, 8 ChargeSound; then LastPhase = CurPhase.
if (-not $OutDir) { throw 'OutDir is required' }
$lightGen = Get-Content -LiteralPath (Join-Path $(if ($PSScriptRoot) { ($GenDir = $PSScriptRoot) } else { $GenDir }) 'gen_heaven_light.ps1') -Encoding UTF8
$cut = ($lightGen | Select-String -Pattern '^# ===== BP_LightBeam' | Select-Object -First 1).LineNumber - 1
. ([ScriptBlock]::Create(($lightGen[1..($cut - 1)] -join "`n")))
$ACTOR_COMPONENT_C = "/Script/CoreUObject.Class'/Script/Engine.ActorComponent'"
$SOUND_BASE = "/Script/CoreUObject.Class'/Script/Engine.SoundBase'"
$ATTEN = "/Script/CoreUObject.Class'/Script/Engine.SoundAttenuation'"
$TOWER = "/Script/Engine.BlueprintGeneratedClass'/Game/ThirdPerson/Blueprints/Gimmicks/Heaven/BP_TowerSun.BP_TowerSun_C'"
$SUN = "/Script/Engine.BlueprintGeneratedClass'/Game/ThirdPerson/Blueprints/Gimmicks/Sun/BP_Sun.BP_Sun_C'"
$MESHC = "/Script/CoreUObject.Class'/Script/Engine.StaticMeshComponent'"

function CastTo($class, $outName, [double]$x, [double]$y) {
  $n = New-Node '/Script/BlueprintGraph.K2Node_DynamicCast' @("TargetType=`"$class`"") $x $y
  Add-Exec $n
  Add-Pin $n 'CastFailed' 'out' 'exec'
  Add-Pin $n 'Object' 'in' 'object' '' $OBJECT
  Add-Pin $n $outName 'out' 'object' '' $class
  Add-Pin $n 'bSuccess' 'out' 'bool'
  return $n
}
function Owner([double]$x, [double]$y) {
  $n = New-Call $ACTOR_COMPONENT_C 'GetOwner' $true $x $y
  Add-Pin $n 'ReturnValue' 'out' 'object' '' $ACTOR
  return $n
}
# From a cast's output: CurPhase = Phase, CurAt = SunMesh's world location; returns (first, last).
function ReadSun($cast, $outName, $class, [double]$x, [double]$y) {
  $phase = New-VarGet 'Phase' $class 'int' '' $null $x ($y + 200)
  Connect $cast $outName $phase 'self'
  $setPhase = New-VarSet 'CurPhase' $null 'int' $null ($x + 200) $y
  Connect $phase 'Phase' $setPhase 'CurPhase'
  $mesh = New-VarGet 'SunMesh' $class 'object' '' $MESHC ($x + 300) ($y + 250)
  Connect $cast $outName $mesh 'self'
  $where = New-Call $SCENE 'K2_GetComponentLocation' $true ($x + 500) ($y + 250)
  Add-Pin $where 'self' 'in' 'object' '' $SCENE
  Add-Pin $where 'ReturnValue' 'out' 'struct' '' $VECTOR
  Connect $mesh 'SunMesh' $where 'self'
  $setAt = New-VarSet 'CurAt' $null 'struct' $VECTOR ($x + 500) $y
  Connect $where 'ReturnValue' $setAt 'CurAt'
  Connect $setPhase 'then' $setAt 'execute'
  return @($setPhase, $setAt)
}
function PhaseIs($value, [double]$x, [double]$y) {
  $n = New-Operator 'EqualEqual' 'EqualEqual_IntInt' 'int' '' 'bool' $x $y
  Connect (New-VarGet 'CurPhase' $null 'int' '' $null ($x - 200) $y) 'CurPhase' $n 'A'
  (Get-Pin $n 'B').Default = "$value"
  return $n
}

Reset-Graph 100
$tick = New-Node '/Script/BlueprintGraph.K2Node_Event' @("EventReference=(MemberParent=`"$ACTOR_COMPONENT_C`",MemberName=`"ReceiveTick`")", 'bOverrideFunction=True') 0 0
Add-Pin $tick 'then' 'out' 'exec'
Add-Pin $tick 'DeltaSeconds' 'out' 'real' 'float'
$asTower = CastTo $TOWER 'AsBP Tower Sun' 300 0
Connect (Owner 100 200) 'ReturnValue' $asTower 'Object'
Connect $tick 'then' $asTower 'execute'
$asSun = CastTo $SUN 'AsBP Sun' 300 500
Connect (Owner 100 700) 'ReturnValue' $asSun 'Object'
Connect $asTower 'CastFailed' $asSun 'execute'
$fromTower = ReadSun $asTower 'AsBP Tower Sun' $TOWER 650 0
$fromSun = ReadSun $asSun 'AsBP Sun' $SUN 650 500
Connect $asTower 'then' $fromTower[0] 'execute'
Connect $asSun 'then' $fromSun[0] 'execute'

$changed = New-Branch 1450 0
$differs = New-Operator 'NotEqual' 'NotEqual_IntInt' 'int' '' 'bool' 1300 200
Connect (New-VarGet 'CurPhase' $null 'int' '' $null 1100 200) 'CurPhase' $differs 'A'
Connect (New-VarGet 'LastPhase' $null 'int' '' $null 1100 300) 'LastPhase' $differs 'B'
Connect $differs 'ReturnValue' $changed 'Condition'
Connect $fromTower[1] 'then' $changed 'execute'
Connect $fromSun[1] 'then' $changed 'execute'
$cast = GameInstance 1750 0
Connect $changed 'then' $cast 'execute'
$vol = Op 'Multiply' 'Multiply_DoubleDouble' (GiGet $cast 'SE Volume' 'real' 'double' 1700 250) 'SE Volume' (GiGet $cast 'Master Volume' 'real' 'double' 1700 350) 'Master Volume' 1950 300

$prev = $cast; $prevPin = 'then'; $x = 2150
foreach ($case in @(@(1, 'AimSound'), @(2, 'ChargeSound'), @(3, 'LandSound'), @(4, 'SighSound'), @(5, 'GrabSound'), @(8, 'ChargeSound'))) {
  $is = New-Branch $x 0
  Connect (PhaseIs $case[0] ($x - 100) 200) 'ReturnValue' $is 'Condition'
  Connect $prev $prevPin $is 'execute'
  $ring = New-Call $STATICS 'PlaySoundAtLocation' $false ($x + 250) -300
  Add-Pin $ring 'Sound' 'in' 'object' '' $SOUND_BASE
  Add-Pin $ring 'Location' 'in' 'struct' '' $VECTOR
  Add-Pin $ring 'Rotation' 'in' 'struct' '' $ROTATOR '0, 0, 0'
  Add-Pin $ring 'VolumeMultiplier' 'in' 'real' 'float'
  Add-Pin $ring 'PitchMultiplier' 'in' 'real' 'float' $null '1.0'
  Add-Pin $ring 'StartTime' 'in' 'real' 'float' $null '0.0'
  Add-Pin $ring 'AttenuationSettings' 'in' 'object' '' $ATTEN
  Connect (New-VarGet $case[1] $null 'object' '' $SOUND_BASE ($x + 50) -100) $case[1] $ring 'Sound'
  Connect (New-VarGet 'CurAt' $null 'struct' '' $VECTOR ($x + 50) 0) 'CurAt' $ring 'Location'
  Connect $vol 'ReturnValue' $ring 'VolumeMultiplier'
  Connect (New-VarGet 'Atten' $null 'object' '' $ATTEN ($x + 50) 100) 'Atten' $ring 'AttenuationSettings'
  Connect $is 'then' $ring 'execute'
  # after the sound, on to the next check; after "no", too (an exec input takes both)
  $next = New-Node '/Script/BlueprintGraph.K2Node_Knot' @() ($x + 600) 0
  Add-Pin $next 'InputPin' 'in' 'exec'
  Add-Pin $next 'OutputPin' 'out' 'exec'
  Connect $ring 'then' $next 'InputPin'
  Connect $is 'else' $next 'InputPin'
  $prev = $next; $prevPin = 'OutputPin'; $x += 750
}
$remember = New-VarSet 'LastPhase' $null 'int' $null $x 0
Connect (New-VarGet 'CurPhase' $null 'int' '' $null ($x - 200) 200) 'CurPhase' $remember 'LastPhase'
Connect $prev $prevPin $remember 'execute'
Write-Graph 'BPC_SunSounds_EventGraph.txt'
