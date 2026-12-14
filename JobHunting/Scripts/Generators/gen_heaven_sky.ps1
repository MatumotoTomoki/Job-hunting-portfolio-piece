param([string]$OutDir)
# Paste text for BP_HeavenSky (setup_area4_eclipse.py, 2026-12-14): area 4's sky follows the Iwato.
#   Begin Play: Look = the Dome's own material instance
#   Tick, with Iwato, Sun and Fog: Look's Open = the Iwato's LightAlpha, its SunDir = towards the Sun; the Fog's colour
#     DarkFog -> BrightFog and the Sun's colour DarkLight -> BrightLight by the same LightAlpha
if (-not $OutDir) { throw 'OutDir is required' }
$lightGen = Get-Content -LiteralPath (Join-Path $(if ($PSScriptRoot) { ($GenDir = $PSScriptRoot) } else { $GenDir }) 'gen_heaven_light.ps1') -Encoding UTF8
$cut = ($lightGen | Select-String -Pattern '^# ===== BP_LightBeam' | Select-Object -First 1).LineNumber - 1
. ([ScriptBlock]::Create(($lightGen[1..($cut - 1)] -join "`n")))
$IWATO = "/Script/Engine.BlueprintGeneratedClass'$HEAVEN/BP_Iwato.BP_Iwato_C'"
$FOG = "/Script/CoreUObject.Class'/Script/Engine.ExponentialHeightFog'"
$FOG_COMP = "/Script/CoreUObject.Class'/Script/Engine.ExponentialHeightFogComponent'"
$LIGHT_COMP = "/Script/CoreUObject.Class'/Script/Engine.LightComponent'"
$MID = "/Script/CoreUObject.Class'/Script/Engine.MaterialInstanceDynamic'"
$MATERIAL = "/Script/CoreUObject.Class'/Script/Engine.MaterialInterface'"
function Var($name, $class, [double]$x, [double]$y) { New-VarGet $name $null 'object' '' $class $x $y }
function Alpha([double]$x, [double]$y) {
  $n = New-VarGet 'LightAlpha' $IWATO 'real' 'double' $null $x $y
  Connect (Var 'Iwato' $IWATO ($x - 200) $y) 'Iwato' $n 'self'
  return $n
}
function Between($dark, $light, [double]$x, [double]$y) {
  $n = New-Call $MATH 'LinearColorLerp' $true $x $y
  Add-Pin $n 'A' 'in' 'struct' '' $LINEAR
  Add-Pin $n 'B' 'in' 'struct' '' $LINEAR
  Add-Pin $n 'Alpha' 'in' 'real' 'float'
  Add-Pin $n 'ReturnValue' 'out' 'struct' '' $LINEAR
  Connect (New-VarGet $dark $null 'struct' '' $LINEAR ($x - 250) $y) $dark $n 'A'
  Connect (New-VarGet $light $null 'struct' '' $LINEAR ($x - 250) ($y + 100)) $light $n 'B'
  Connect (Alpha ($x - 200) ($y + 200)) 'LightAlpha' $n 'Alpha'
  return $n
}

Reset-Graph 100
$begin = Event 'ReceiveBeginPlay' 0 0
$make = New-Call $PRIMITIVE 'CreateDynamicMaterialInstance' $false 300 0
Add-Pin $make 'self' 'in' 'object' '' $PRIMITIVE
Add-Pin $make 'ElementIndex' 'in' 'int' '' $null '0'
Add-Pin $make 'SourceMaterial' 'in' 'object' '' $MATERIAL
Add-Pin $make 'OptionalName' 'in' 'name' '' $null 'None'
Add-Pin $make 'ReturnValue' 'out' 'object' '' $MID
Connect (Comp 'Dome' $STATIC_MESH 100 200) 'Dome' $make 'self'
$keep = New-VarSet 'Look' $null 'object' $MID 700 0
Connect $make 'ReturnValue' $keep 'Look'
Connect $begin 'then' $make 'execute'
Connect $make 'then' $keep 'execute'

$tick = Event 'ReceiveTick' 0 600
Add-Pin $tick 'DeltaSeconds' 'out' 'real' 'float'
$ready = New-Branch 900 600
$two = Both (Valid (Var 'Iwato' $IWATO 100 800) 'Iwato' 300 800) 'ReturnValue' (Valid (Var 'Sun' $DIR_LIGHT 100 900) 'Sun' 300 900) 'ReturnValue' 'BooleanAND' 500 850
Connect (Both $two 'ReturnValue' (Valid (Var 'Fog' $FOG 100 1000) 'Fog' 300 1000) 'ReturnValue' 'BooleanAND' 700 900) 'ReturnValue' $ready 'Condition'
Connect $tick 'then' $ready 'execute'

$open = New-Call $MID 'SetScalarParameterValue' $false 1200 600
Add-Pin $open 'self' 'in' 'object' '' $MID
Add-Pin $open 'ParameterName' 'in' 'name' '' $null 'Open'
Add-Pin $open 'Value' 'in' 'real' 'float'
Connect (Var 'Look' $MID 1000 850) 'Look' $open 'self'
Connect (Alpha 1050 950) 'LightAlpha' $open 'Value'

$facing = New-Call $ACTOR 'GetActorForwardVector' $true 1250 1150
Add-Pin $facing 'self' 'in' 'object' '' $ACTOR
Add-Pin $facing 'ReturnValue' 'out' 'struct' '' $VECTOR
Connect (Var 'Sun' $DIR_LIGHT 1050 1150) 'Sun' $facing 'self'
$towards = New-Call $MATH 'NegateVector' $true 1450 1150
Add-Pin $towards 'A' 'in' 'struct' '' $VECTOR
Add-Pin $towards 'ReturnValue' 'out' 'struct' '' $VECTOR
Connect $facing 'ReturnValue' $towards 'A'
$asColor = New-Call $MATH 'Conv_VectorToLinearColor' $true 1450 1000
Add-Pin $asColor 'InVec' 'in' 'struct' '' $VECTOR
Add-Pin $asColor 'ReturnValue' 'out' 'struct' '' $LINEAR
Connect $towards 'ReturnValue' $asColor 'InVec'
$aim = New-Call $MID 'SetVectorParameterValue' $false 1600 600
Add-Pin $aim 'self' 'in' 'object' '' $MID
Add-Pin $aim 'ParameterName' 'in' 'name' '' $null 'SunDir'
Add-Pin $aim 'Value' 'in' 'struct' '' $LINEAR
Connect (Var 'Look' $MID 1450 850) 'Look' $aim 'self'
Connect $asColor 'ReturnValue' $aim 'Value'

$mist = New-Call $FOG_COMP 'SetFogInscatteringColor' $false 2100 600
Add-Pin $mist 'self' 'in' 'object' '' $FOG_COMP
Add-Pin $mist 'Value' 'in' 'struct' '' $LINEAR
$fogComp = New-VarGet 'Component' $FOG 'object' '' $FOG_COMP 1950 850
Connect (Var 'Fog' $FOG 1800 850) 'Fog' $fogComp 'self'
Connect $fogComp 'Component' $mist 'self'
Connect (Between 'DarkFog' 'BrightFog' 2000 1000) 'ReturnValue' $mist 'Value'

$shine = New-Call $LIGHT_COMP 'SetLightColor' $false 2700 600
Add-Pin $shine 'self' 'in' 'object' '' $LIGHT_COMP
Add-Pin $shine 'NewLightColor' 'in' 'struct' '' $LINEAR
Add-Pin $shine 'bSRGB' 'in' 'bool' '' $null 'true'
$sunComp = New-VarGet 'LightComponent' $LIGHT 'object' '' $LIGHT_COMP 2550 850
Connect (Var 'Sun' $DIR_LIGHT 2400 850) 'Sun' $sunComp 'self'
Connect $sunComp 'LightComponent' $shine 'self'
Connect (Between 'DarkLight' 'BrightLight' 2650 1000) 'ReturnValue' $shine 'NewLightColor'
Connect $ready 'then' $open 'execute'
Chain @($open, $aim, $mist, $shine)
Write-Graph 'BP_HeavenSky_EventGraph.txt'