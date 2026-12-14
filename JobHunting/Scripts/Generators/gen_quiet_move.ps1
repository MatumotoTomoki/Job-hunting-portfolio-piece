param([string]$OutDir)
# Paste text for BPC_QuietMove (setup_area_move_bgm.py, 2026-12-14): the BGM turned down during the area moves that have
# no mix of their own. On BP_SteamCatapult, BP_SkyLanding, BP_LightGate and BP_LightArrival, whose graphs stay as they are:
#   Tick: InShow = the owner's own "the show is on" flag (Started / Falling / Ascending / Arriving);
#     InShow and not Quiet: QuietMix pushed, Quiet; not InShow but Quiet: QuietMix popped (it fades back), not Quiet
#   End Play (the next level opens in the middle of an exit's show): popped if Quiet; the arrival pushes it again
if (-not $OutDir) { throw 'OutDir is required' }
$lightGen = Get-Content -LiteralPath (Join-Path $(if ($PSScriptRoot) { ($GenDir = $PSScriptRoot) } else { $GenDir }) 'gen_heaven_light.ps1') -Encoding UTF8
$cut = ($lightGen | Select-String -Pattern '^# ===== BP_LightBeam' | Select-Object -First 1).LineNumber - 1
. ([ScriptBlock]::Create(($lightGen[1..($cut - 1)] -join "`n")))
$ACTOR_COMPONENT_C = "/Script/CoreUObject.Class'/Script/Engine.ActorComponent'"
$SOUND_MIX = "/Script/CoreUObject.Class'/Script/Engine.SoundMix'"
$END_REASON = "/Script/CoreUObject.Enum'/Script/Engine.EEndPlayReason'"

function ComponentEvent($name, [double]$x, [double]$y) {
  $n = New-Node '/Script/BlueprintGraph.K2Node_Event' @("EventReference=(MemberParent=`"$ACTOR_COMPONENT_C`",MemberName=`"$name`")", 'bOverrideFunction=True') $x $y
  Add-Pin $n 'then' 'out' 'exec'
  return $n
}
function MixCall($func, [double]$x, [double]$y) {
  $n = New-Call $STATICS $func $false $x $y
  Add-Pin $n 'InSoundMixModifier' 'in' 'object' '' $SOUND_MIX
  Connect (New-VarGet 'QuietMix' $null 'object' '' $SOUND_MIX ($x - 200) ($y + 200)) 'QuietMix' $n 'InSoundMixModifier'
  return $n
}

Reset-Graph 100
$tick = ComponentEvent 'ReceiveTick' 0 0
Add-Pin $tick 'DeltaSeconds' 'out' 'real' 'float'
$owner = New-Call $ACTOR_COMPONENT_C 'GetOwner' $true 0 250
Add-Pin $owner 'ReturnValue' 'out' 'object' '' $ACTOR

$switch = New-Branch 2000 0
Connect (Bool 'InShow' 1850 200) 'InShow' $switch 'Condition'
$x = 300
$from = $tick; $fromPin = 'then'
foreach ($kind in @(@('BP_SteamCatapult', 'AsBP Steam Catapult', 'Started'), @('BP_SkyLanding', 'AsBP Sky Landing', 'Falling'),
                    @('BP_LightGate', 'AsBP Light Gate', 'Ascending'), @('BP_LightArrival', 'AsBP Light Arrival', 'Arriving'))) {
  $name, $out, $flag = $kind
  $class = "/Script/Engine.BlueprintGeneratedClass'/Game/ThirdPerson/Blueprints/Gimmicks/Area/$name.${name}_C'"
  $cast = New-Node '/Script/BlueprintGraph.K2Node_DynamicCast' @("TargetType=`"$class`"") $x 300
  Add-Exec $cast
  Add-Pin $cast 'CastFailed' 'out' 'exec'
  Add-Pin $cast 'Object' 'in' 'object' '' $OBJECT
  Add-Pin $cast $out 'out' 'object' '' $class
  Add-Pin $cast 'bSuccess' 'out' 'bool'
  Connect $owner 'ReturnValue' $cast 'Object'
  Connect $from $fromPin $cast 'execute'
  $on = New-VarGet $flag $class 'bool' '' $null ($x + 50) 550
  Connect $cast $out $on 'self'
  $set = New-VarSet 'InShow' $null 'bool' $null ($x + 250) 0
  Connect $on $flag $set 'InShow'
  Connect $cast 'then' $set 'execute'
  Connect $set 'then' $switch 'execute'
  $from = $cast; $fromPin = 'CastFailed'
  $x += 400
}

# the show is on: the BGM down, once
$already = New-Branch 2300 -200
Connect (Bool 'Quiet' 2150 0) 'Quiet' $already 'Condition'
Connect $switch 'then' $already 'execute'
$push = MixCall 'PushSoundMixModifier' 2600 -200
$quiet = SetSelf 'Quiet' 'bool' 'true' 2900 -200
Connect $already 'else' $push 'execute'
Connect $push 'then' $quiet 'execute'
# it is over: the BGM back, once
$still = New-Branch 2300 300
Connect (Bool 'Quiet' 2150 500) 'Quiet' $still 'Condition'
Connect $switch 'else' $still 'execute'
$pop = MixCall 'PopSoundMixModifier' 2600 300
$loud = SetSelf 'Quiet' 'bool' 'false' 2900 300
Connect $still 'then' $pop 'execute'
Connect $pop 'then' $loud 'execute'

# the level closes in the middle of it
$end = ComponentEvent 'ReceiveEndPlay' 0 900
Add-Pin $end 'EndPlayReason' 'out' 'byte' '' $END_REASON
$left = New-Branch 300 900
Connect (Bool 'Quiet' 150 1100) 'Quiet' $left 'Condition'
Connect $end 'then' $left 'execute'
$popEnd = MixCall 'PopSoundMixModifier' 600 900
$loudEnd = SetSelf 'Quiet' 'bool' 'false' 900 900
Connect $left 'then' $popEnd 'execute'
Connect $popEnd 'then' $loudEnd 'execute'
Write-Graph 'BPC_QuietMove_EventGraph.txt'