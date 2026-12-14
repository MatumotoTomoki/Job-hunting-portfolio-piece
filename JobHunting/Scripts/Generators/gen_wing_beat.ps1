param([string]$OutDir)
# Paste text for BPC_WingBeat (setup_wings_beat_sound.py, 2026-12-14): a small sound with each beat of the wings. On
# BP_Wings, whose own graph stays as it is. The beating itself is in M_WingFeather, driven by the game's time, so:
#   Tick: Beat = floor(game time x FlapRate - Offset): goes up by one as each downstroke starts
#     the wings worn and open (Owned, Open > 0.9) and Beat not LastBeat: BeatSound (pitch at random a little up or down,
#     volume BeatVolume x SE Volume x Master Volume)
#     LastBeat = Beat, always: so opening the wings (the basa) does not set one off at once
if (-not $OutDir) { throw 'OutDir is required' }
$lightGen = Get-Content -LiteralPath (Join-Path $(if ($PSScriptRoot) { ($GenDir = $PSScriptRoot) } else { $GenDir }) 'gen_heaven_light.ps1') -Encoding UTF8
$cut = ($lightGen | Select-String -Pattern '^# ===== BP_LightBeam' | Select-Object -First 1).LineNumber - 1
. ([ScriptBlock]::Create(($lightGen[1..($cut - 1)] -join "`n")))
$COMPONENT = "/Script/CoreUObject.Class'/Script/Engine.ActorComponent'"
$SOUND_BASE = "/Script/CoreUObject.Class'/Script/Engine.SoundBase'"
$WINGS = "/Script/Engine.BlueprintGeneratedClass'$HEAVEN/BP_Wings.BP_Wings_C'"

Reset-Graph 100
$tick = New-Node '/Script/BlueprintGraph.K2Node_Event' @("EventReference=(MemberParent=`"$COMPONENT`",MemberName=`"ReceiveTick`")", 'bOverrideFunction=True') 0 0
Add-Pin $tick 'then' 'out' 'exec'
Add-Pin $tick 'DeltaSeconds' 'out' 'real' 'float'
$owner = New-Call $COMPONENT 'GetOwner' $true 100 200
Add-Pin $owner 'ReturnValue' 'out' 'object' '' $ACTOR
$cast = New-Node '/Script/BlueprintGraph.K2Node_DynamicCast' @("TargetType=`"$WINGS`"") 350 0
Add-Exec $cast
Add-Pin $cast 'CastFailed' 'out' 'exec'
Add-Pin $cast 'Object' 'in' 'object' '' $OBJECT
Add-Pin $cast 'AsBP Wings' 'out' 'object' '' $WINGS
Add-Pin $cast 'bSuccess' 'out' 'bool'
Connect $owner 'ReturnValue' $cast 'Object'
Connect $tick 'then' $cast 'execute'

# which beat it is
$beats = Op 'Multiply' 'Multiply_DoubleDouble' (Now 100 500) 'ReturnValue' (Real 'FlapRate' 100 600) 'FlapRate' 350 500
$since = Op 'Subtract' 'Subtract_DoubleDouble' $beats 'ReturnValue' (Real 'Offset' 350 650) 'Offset' 550 500
$beat = New-Call $MATH 'FFloor' $true 750 500
Add-Pin $beat 'A' 'in' 'real' 'double'
Add-Pin $beat 'ReturnValue' 'out' 'int'
Connect $since 'ReturnValue' $beat 'A'
$isNew = New-Operator 'NotEqual' 'NotEqual_IntInt' 'int' '' 'bool' 950 450
Connect $beat 'ReturnValue' $isNew 'A'
Connect (New-VarGet 'LastBeat' $null 'int' '' $null 750 650) 'LastBeat' $isNew 'B'
# worn and open
$worn = New-VarGet 'Owned' $WINGS 'bool' '' $null 650 200
$open = New-VarGet 'Open' $WINGS 'real' 'double' $null 650 300
Connect $cast 'AsBP Wings' $worn 'self'
Connect $cast 'AsBP Wings' $open 'self'
$wide = Op 'Greater' 'Greater_DoubleDouble' $open 'Open' $null '0.9' 850 300 'bool'
$flying = Both $worn 'Owned' $wide 'ReturnValue' 'BooleanAND' 1050 200
$now = New-Branch 1400 0
Connect (Both $flying 'ReturnValue' $isNew 'ReturnValue' 'BooleanAND' 1200 300) 'ReturnValue' $now 'Condition'
Connect $cast 'then' $now 'execute'

$gi = GameInstance 1800 -300
$level = Op 'Multiply' 'Multiply_DoubleDouble' (GiGet $gi 'SE Volume' 'real' 'double' 1850 100) 'SE Volume' (GiGet $gi 'Master Volume' 'real' 'double' 1850 200) 'Master Volume' 2100 100
$soft = Op 'Multiply' 'Multiply_DoubleDouble' $level 'ReturnValue' (Real 'BeatVolume' 2100 250) 'BeatVolume' 2300 100
$pitch = New-Call $MATH 'RandomFloatInRange' $true 2300 300
Add-Pin $pitch 'Min' 'in' 'real' 'double' $null '0.9'
Add-Pin $pitch 'Max' 'in' 'real' 'double' $null '1.1'
Add-Pin $pitch 'ReturnValue' 'out' 'real' 'double'
$play = New-Call $STATICS 'PlaySound2D' $false 2600 -300
Add-Pin $play 'Sound' 'in' 'object' '' $SOUND_BASE
Add-Pin $play 'VolumeMultiplier' 'in' 'real' 'float'
Add-Pin $play 'PitchMultiplier' 'in' 'real' 'float'
Add-Pin $play 'StartTime' 'in' 'real' 'float' $null '0.0'
Connect (New-VarGet 'BeatSound' $null 'object' '' $SOUND_BASE 2400 -100) 'BeatSound' $play 'Sound'
Connect $soft 'ReturnValue' $play 'VolumeMultiplier'
Connect $pitch 'ReturnValue' $play 'PitchMultiplier'
Connect $now 'then' $gi 'execute'
Connect $gi 'then' $play 'execute'
$keep = New-VarSet 'LastBeat' $null 'int' $null 3000 0
Connect $beat 'ReturnValue' $keep 'LastBeat'
Connect $play 'then' $keep 'execute'
Connect $gi 'CastFailed' $keep 'execute'
Connect $now 'else' $keep 'execute'
Write-Graph 'BPC_WingBeat_EventGraph.txt'