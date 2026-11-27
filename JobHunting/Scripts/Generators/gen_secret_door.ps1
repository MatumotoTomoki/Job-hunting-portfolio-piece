# Achievements step 6 (2026-11-21): BP_SecretDoor's whole event graph -> Scripts/BP_SecretDoor_EventGraph.txt.
#   BeginPlay -> Refresh.  ActorBeginOverlap (the player) -> Refresh -> if IsOpen and the player is in EnterBox:
#   Open Level LV_Secret.
#   Refresh: GI LoadAchievements; lamp i glows when FreeAchievementCount > i (12 lamps); emblem i glows when
#   ACH_COIN_A(i+1) is unlocked; IsOpen = all 4 coins and FreeAchievementCount >= NeedFree; open = Door hidden and
#   without collision, closed = shown and blocking.
# Components come from setup_secret_door.py: Door, Light00..Light11, Emblem0..Emblem3, ApproachBox, EnterBox.
$OutDir = Split-Path -Parent $PSScriptRoot
$helpers = (Get-Content (Join-Path $PSScriptRoot 'gen_pause_menu.ps1') -Encoding UTF8)[3..225] -join "`n"
Invoke-Expression $helpers

$CHAR = "/Script/Engine.BlueprintGeneratedClass'/Game/ThirdPerson/Blueprints/BP_ThirdPersonCharacter1.BP_ThirdPersonCharacter1_C'"
$ACTOR = "/Script/CoreUObject.Class'/Script/Engine.Actor'"
$SMC = "/Script/CoreUObject.Class'/Script/Engine.StaticMeshComponent'"
$BOXC = "/Script/CoreUObject.Class'/Script/Engine.BoxComponent'"
$PRIM = "/Script/CoreUObject.Class'/Script/Engine.PrimitiveComponent'"
$MESH = "/Script/CoreUObject.Class'/Script/Engine.MeshComponent'"   # SetScalarParameterValueOnMaterials lives on UMeshComponent
$SCENE = "/Script/CoreUObject.Class'/Script/Engine.SceneComponent'"
$ARRAYLIB = "/Script/CoreUObject.Class'/Script/Engine.KismetArrayLibrary'"
$COLLISION = "/Script/CoreUObject.Enum'/Script/Engine.ECollisionEnabled'"

Reset-Graph

function New-Event($member, $x, $y) {
  $n = New-Node '/Script/BlueprintGraph.K2Node_Event' @("EventReference=(MemberParent=`"$ACTOR`",MemberName=`"$member`")", 'bOverrideFunction=True') $x $y
  Add-Pin $n 'then' 'out' 'exec'
  return $n
}
function New-CallRefresh($x, $y) {
  $n = New-Node '/Script/BlueprintGraph.K2Node_CallFunction' @('FunctionReference=(MemberName="Refresh",bSelfContext=True)') $x $y
  Add-Exec $n
  return $n
}
function New-And($x, $y) {
  $n = New-Call $MATH 'BooleanAND' $true $x $y
  Add-Pin $n 'A' 'in' 'bool' '' $null 'false'
  Add-Pin $n 'B' 'in' 'bool' '' $null 'false'
  Add-Pin $n 'ReturnValue' 'out' 'bool'
  return $n
}
function New-SelectFloat($x, $y) {
  $n = New-Call $MATH 'SelectFloat' $true $x $y
  Add-Pin $n 'A' 'in' 'real' 'double' $null '8.0'
  Add-Pin $n 'B' 'in' 'real' 'double' $null '0.0'
  Add-Pin $n 'bPickA' 'in' 'bool' '' $null 'false'
  Add-Pin $n 'ReturnValue' 'out' 'real' 'double'
  return $n
}
function New-SetGlow($x, $y) {
  $n = New-Call $MESH 'SetScalarParameterValueOnMaterials' $false $x $y
  Add-Pin $n 'self' 'in' 'object' '' $MESH
  Add-Pin $n 'ParameterName' 'in' 'name' '' $null 'Glow'
  Add-Pin $n 'ParameterValue' 'in' 'real' 'float' $null '0.0'
  return $n
}

# ----- BeginPlay -----
$begin = New-Event 'ReceiveBeginPlay' 0 (-600)
$refresh0 = New-CallRefresh 300 (-600)
Connect $begin 'then' $refresh0 'execute'

# ----- the player walks in -----
$overlap = New-Event 'ReceiveActorBeginOverlap' 0 (-300)
Add-Pin $overlap 'OtherActor' 'out' 'object' '' $ACTOR
$castPlayer = New-Node '/Script/BlueprintGraph.K2Node_DynamicCast' @("TargetType=`"$CHAR`"") 300 (-300)
Add-Exec $castPlayer
Add-Pin $castPlayer 'CastFailed' 'out' 'exec'
Add-Pin $castPlayer 'Object' 'in' 'object' '' $OBJECT
Add-Pin $castPlayer 'AsBP Third Person Character 1' 'out' 'object' '' $CHAR
Add-Pin $castPlayer 'bSuccess' 'out' 'bool'
$refresh1 = New-CallRefresh 650 (-300)
$enterBox = New-VarGet 'EnterBox' $null 'object' '' $BOXC 650 (-100)
$inside = New-Call $PRIM 'IsOverlappingActor' $true 900 (-100)
Add-Pin $inside 'self' 'in' 'object' '' $PRIM
Add-Pin $inside 'Other' 'in' 'object' '' $ACTOR
Add-Pin $inside 'ReturnValue' 'out' 'bool'
$isOpen0 = New-VarGet 'IsOpen' $null 'bool' '' $null 900 0
$both = New-And 1150 (-100)
$go = New-Branch 1350 (-300)
# (2026-11-28) not straight to LV_Secret any more: the rift show (PlayRift, below) ends by opening it.
$open = New-Node '/Script/BlueprintGraph.K2Node_CallFunction' @('FunctionReference=(MemberName="PlayRift",bSelfContext=True)') 1650 (-300)
Add-Exec $open
Connect $overlap 'then' $castPlayer 'execute'
Connect $overlap 'OtherActor' $castPlayer 'Object'
Connect $castPlayer 'then' $refresh1 'execute'
Connect $refresh1 'then' $go 'execute'
Connect $enterBox 'EnterBox' $inside 'self'
Connect $overlap 'OtherActor' $inside 'Other'
Connect $isOpen0 'IsOpen' $both 'A'
Connect $inside 'ReturnValue' $both 'B'
Connect $both 'ReturnValue' $go 'Condition'
Connect $go 'then' $open 'execute'

# ----- Refresh -----
$event = New-Node '/Script/BlueprintGraph.K2Node_CustomEvent' @('CustomFunctionName="Refresh"') 0 400
Add-Pin $event 'then' 'out' 'exec'
$gi = New-GetGameInstance 0 600
$cast = New-CastToGameInstance $false 250 400
$load = New-Call $GI_CLASS 'LoadAchievements' $false 550 400
Add-Pin $load 'self' 'in' 'object' '' $GI_CLASS
$free = New-VarGet 'FreeAchievementCount' $GI_CLASS 'int' '' $null 550 700
$unlocked = New-VarGet 'UnlockedAchievements' $GI_CLASS 'name' '' $null 550 900
Connect $event 'then' $cast 'execute'
Connect $gi 'ReturnValue' $cast 'Object'
Connect $cast 'then' $load 'execute'
Connect $cast 'AsBP My Game Instance' $load 'self'
Connect $cast 'AsBP My Game Instance' $free 'self'
Connect $cast 'AsBP My Game Instance' $unlocked 'self'

$prev = $load
$x = 850
for ($i = 0; $i -lt 12; $i++) {
  $lamp = New-VarGet ('Light{0:D2}' -f $i) $null 'object' '' $SMC ($x - 100) 650
  $lit = New-IntOperator 'Greater' 'Greater_IntInt' 'bool' ($x - 150) 800
  (Get-Pin $lit 'B').Default = "$i"
  $pick = New-SelectFloat $x 800
  $set = New-SetGlow $x 400
  Connect $free 'FreeAchievementCount' $lit 'A'
  Connect $lit 'ReturnValue' $pick 'bPickA'
  Connect $pick 'ReturnValue' $set 'ParameterValue'
  Connect $lamp ('Light{0:D2}' -f $i) $set 'self'
  Connect $prev 'then' $set 'execute'
  $prev = $set
  $x += 350
}
$coins = @()
for ($i = 0; $i -lt 4; $i++) {
  $emblem = New-VarGet "Emblem$i" $null 'object' '' $SMC ($x - 100) 650
  $has = New-Node '/Script/BlueprintGraph.K2Node_CallArrayFunction' @('bDefaultsToPureFunc=True', "FunctionReference=(MemberParent=`"$ARRAYLIB`",MemberName=`"Array_Contains`")") ($x - 150) 950
  Add-Pin $has 'TargetArray' 'in' 'name'
  Add-Pin $has 'ItemToFind' 'in' 'name' '' $null "ACH_COIN_A$($i + 1)"
  Add-Pin $has 'ReturnValue' 'out' 'bool'
  $pick = New-SelectFloat $x 800
  $set = New-SetGlow $x 400
  Connect $unlocked 'UnlockedAchievements' $has 'TargetArray'
  Connect $has 'ReturnValue' $pick 'bPickA'
  Connect $pick 'ReturnValue' $set 'ParameterValue'
  Connect $emblem "Emblem$i" $set 'self'
  Connect $prev 'then' $set 'execute'
  $prev = $set
  $coins += $has
  $x += 350
}
$and1 = New-And $x 900
$and2 = New-And $x 1050
$and3 = New-And ($x + 200) 950
$need = New-VarGet 'NeedFree' $null 'int' '' $null $x 1200
$enough = New-IntOperator 'GreaterEqual' 'GreaterEqual_IntInt' 'bool' ($x + 200) 1150
$all = New-And ($x + 400) 1000
$setOpen = New-VarSet 'IsOpen' $null 'bool' '' $null ($x + 600) 400
Connect $coins[0] 'ReturnValue' $and1 'A'
Connect $coins[1] 'ReturnValue' $and1 'B'
Connect $coins[2] 'ReturnValue' $and2 'A'
Connect $coins[3] 'ReturnValue' $and2 'B'
Connect $and1 'ReturnValue' $and3 'A'
Connect $and2 'ReturnValue' $and3 'B'
Connect $free 'FreeAchievementCount' $enough 'A'
Connect $need 'NeedFree' $enough 'B'
Connect $and3 'ReturnValue' $all 'A'
Connect $enough 'ReturnValue' $all 'B'
Connect $all 'ReturnValue' $setOpen 'IsOpen'
Connect $prev 'then' $setOpen 'execute'
$branch = New-Branch ($x + 900) 400
Connect $setOpen 'then' $branch 'execute'
Connect $setOpen 'Output_Get' $branch 'Condition'
$doorGet = New-VarGet 'Door' $null 'object' '' $SMC ($x + 900) 750
foreach ($state in @(@{ Pin = 'then'; Show = 'false'; Collide = 'NoCollision'; Y = 300 }, @{ Pin = 'else'; Show = 'true'; Collide = 'QueryAndPhysics'; Y = 550 })) {
  $vis = New-Call $SCENE 'SetVisibility' $false ($x + 1150) $state.Y
  Add-Pin $vis 'self' 'in' 'object' '' $SCENE
  Add-Pin $vis 'bNewVisibility' 'in' 'bool' '' $null $state.Show
  Add-Pin $vis 'bPropagateToChildren' 'in' 'bool' '' $null 'false'
  $col = New-Call $PRIM 'SetCollisionEnabled' $false ($x + 1450) $state.Y
  Add-Pin $col 'self' 'in' 'object' '' $PRIM
  Add-Pin $col 'NewType' 'in' 'byte' '' $COLLISION $state.Collide
  Connect $branch $state.Pin $vis 'execute'
  Connect $vis 'then' $col 'execute'
  Connect $doorGet 'Door' $vis 'self'
  Connect $doorGet 'Door' $col 'self'
  # (2026-11-28) the rift shows where the door was, and only then
  $riftVis = New-Call $SCENE 'SetVisibility' $false ($x + 1750) $state.Y
  Add-Pin $riftVis 'self' 'in' 'object' '' $SCENE
  Add-Pin $riftVis 'bNewVisibility' 'in' 'bool' '' $null $(if ($state.Show -eq 'true') { 'false' } else { 'true' })
  Add-Pin $riftVis 'bPropagateToChildren' 'in' 'bool' '' $null 'false'
  Connect (New-VarGet 'Rift' $null 'object' '' $SMC ($x + 1550) ($state.Y + 150)) 'Rift' $riftVis 'self'
  Connect $col 'then' $riftVis 'execute'
}

# ===== The rift show (2026-11-28; parts from setup_secret_rift.py) =====
# PlayRift: not twice (Busy). Input off, the player stopped; everything but the noise muted (NoiseMix), the noise
# (NoiseSound) and the glitch (Glitch's blend weight 1) for 1.5 s. Then both off at once: silence, the player at the
# level's PlayerStart, "?" over their head (MarkOn); 1.4 s on the screen shakes (ShakeOn), 0.6 s later "!"; 0.7 s on
# the screen goes white; 0.6 s on the mute ends and LV_Secret opens.
# Tick: MarkOn -> Mark 130 cm over the player, turned to the camera; ShakeOn -> the view jolts (random yaw/pitch input).
$PC = "/Script/CoreUObject.Class'/Script/Engine.PlayerController'"
$CHARACTER_C = "/Script/CoreUObject.Class'/Script/Engine.Character'"
$MOVE = "/Script/CoreUObject.Class'/Script/Engine.CharacterMovementComponent'"
$AUDIO = "/Script/CoreUObject.Class'/Script/Engine.AudioComponent'"
$SOUNDBASE = "/Script/CoreUObject.Class'/Script/Engine.SoundBase'"
$SOUNDMIX = "/Script/CoreUObject.Class'/Script/Engine.SoundMix'"
$PPCOMP = "/Script/CoreUObject.Class'/Script/Engine.PostProcessComponent'"
$TEXTR = "/Script/CoreUObject.Class'/Script/Engine.TextRenderComponent'"
$CAMMGR = "/Script/CoreUObject.Class'/Script/Engine.PlayerCameraManager'"
$KSYS = "/Script/CoreUObject.Class'/Script/Engine.KismetSystemLibrary'"
$KTEXT = "/Script/CoreUObject.Class'/Script/Engine.KismetTextLibrary'"
$VEC = "/Script/CoreUObject.ScriptStruct'/Script/CoreUObject.Vector'"
$ROT = "/Script/CoreUObject.ScriptStruct'/Script/CoreUObject.Rotator'"
$HITR = "/Script/CoreUObject.ScriptStruct'/Script/Engine.HitResult'"
$LINEAR = "/Script/CoreUObject.ScriptStruct'/Script/CoreUObject.LinearColor'"
$PLAYERSTART = '/Script/Engine.PlayerStart'

function Get-Player($x, $y) {
  $n = New-Call $STATICS 'GetPlayerCharacter' $true $x $y
  Add-Pin $n 'PlayerIndex' 'in' 'int' '' $null '0'
  Add-Pin $n 'ReturnValue' 'out' 'object' '' $CHARACTER_C
  return $n
}
function Get-Controller($x, $y) {
  $n = New-Call $STATICS 'GetPlayerController' $true $x $y
  Add-Pin $n 'PlayerIndex' 'in' 'int' '' $null '0'
  Add-Pin $n 'ReturnValue' 'out' 'object' '' $PC
  return $n
}
function New-Delay($seconds, $x, $y) {
  $n = New-Call $KSYS 'Delay' $false $x $y
  Add-Pin $n 'Duration' 'in' 'real' 'float' $null $seconds
  return $n
}
function Set-Flag($name, $value, $x, $y) {
  $n = New-VarSet $name $null 'bool' '' $null $x $y
  (Get-Pin $n $name).Default = $value
  return $n
}
function Set-Glitch($weight, $x, $y) {
  $n = New-VarSet 'BlendWeight' $PPCOMP 'real' 'float' $null $x $y
  (Get-Pin $n 'BlendWeight').Default = $weight
  Connect (New-VarGet 'Glitch' $null 'object' '' $PPCOMP $x ($y + 200)) 'Glitch' $n 'self'
  return $n
}
function Set-MarkText($text, $x, $y) {
  $toText = New-Call $KTEXT 'Conv_StringToText' $true $x ($y + 300)
  Add-Pin $toText 'InString' 'in' 'string' '' $null $text
  Add-Pin $toText 'ReturnValue' 'out' 'text'
  $n = New-Call $TEXTR 'K2_SetText' $false $x $y
  Add-Pin $n 'self' 'in' 'object' '' $TEXTR
  Add-Pin $n 'Value' 'in' 'text'
  Connect (New-VarGet 'Mark' $null 'object' '' $TEXTR $x ($y + 200)) 'Mark' $n 'self'
  Connect $toText 'ReturnValue' $n 'Value'
  return $n
}
# + and * as promotable operators (plain calls drop their links when pasted; see New-IntOperator).
function New-PromOp($operation, $func, $cat, $sub, $obj, $x, $y) {
  $props = "OperationName=`"$operation`"", 'bDefaultsToPureFunc=True', "FunctionReference=(MemberParent=`"$MATH`",MemberName=`"$func`")"
  $n = New-Node '/Script/BlueprintGraph.K2Node_PromotableOperator' $props $x $y
  Add-Pin $n 'A' 'in' $cat $sub $obj
  Add-Pin $n 'B' 'in' $cat $sub $obj
  Add-Pin $n 'ReturnValue' 'out' $cat $sub $obj
  return $n
}
function Join-Chain([object[]]$list) { for ($i = 0; $i -lt $list.Count - 1; $i++) { Connect $list[$i] 'then' $list[$i + 1] 'execute' } }

$Y0 = 1800
$playRift = New-Node '/Script/BlueprintGraph.K2Node_CustomEvent' @('CustomFunctionName="PlayRift"') 0 $Y0
Add-Pin $playRift 'then' 'out' 'exec'
$notYet = New-Branch 250 $Y0
Connect (New-VarGet 'Busy' $null 'bool' '' $null 100 ($Y0 + 200)) 'Busy' $notYet 'Condition'
Connect $playRift 'then' $notYet 'execute'
$busy = Set-Flag 'Busy' 'true' 500 $Y0
Connect $notYet 'else' $busy 'execute'
$noInput = New-Call $ACTOR 'DisableInput' $false 800 $Y0
Add-Pin $noInput 'self' 'in' 'object' '' $ACTOR
Add-Pin $noInput 'PlayerController' 'in' 'object' '' $PC
Connect (Get-Player 650 ($Y0 + 200)) 'ReturnValue' $noInput 'self'
Connect (Get-Controller 650 ($Y0 + 300)) 'ReturnValue' $noInput 'PlayerController'
$stop = New-Call $MOVE 'StopMovementImmediately' $false 1100 $Y0
Add-Pin $stop 'self' 'in' 'object' '' $MOVE
$move = New-VarGet 'CharacterMovement' $CHARACTER_C 'object' '' $MOVE 950 ($Y0 + 200)
Connect (Get-Player 800 ($Y0 + 350)) 'ReturnValue' $move 'self'
Connect $move 'CharacterMovement' $stop 'self'
$mute = New-Call $STATICS 'PushSoundMixModifier' $false 1400 $Y0
Add-Pin $mute 'InSoundMixModifier' 'in' 'object' '' $SOUNDMIX
Connect (New-VarGet 'NoiseMix' $null 'object' '' $SOUNDMIX 1250 ($Y0 + 200)) 'NoiseMix' $mute 'InSoundMixModifier'
$giCast = New-CastToGameInstance $false 1700 $Y0
Connect (New-GetGameInstance 1500 ($Y0 + 250)) 'ReturnValue' $giCast 'Object'
$se = New-VarGet 'SE Volume' $GI_CLASS 'real' 'double' $null 1900 ($Y0 + 250)
$master = New-VarGet 'Master Volume' $GI_CLASS 'real' 'double' $null 1900 ($Y0 + 350)
Connect $giCast 'AsBP My Game Instance' $se 'self'
Connect $giCast 'AsBP My Game Instance' $master 'self'
$vol = New-PromOp 'Multiply' 'Multiply_DoubleDouble' 'real' 'double' $null 2150 ($Y0 + 300)
Connect $se 'SE Volume' $vol 'A'
Connect $master 'Master Volume' $vol 'B'
$noise = New-Call $STATICS 'SpawnSound2D' $false 2100 $Y0
Add-Pin $noise 'Sound' 'in' 'object' '' $SOUNDBASE
Add-Pin $noise 'VolumeMultiplier' 'in' 'real' 'float'
Add-Pin $noise 'PitchMultiplier' 'in' 'real' 'float' $null '1.0'
Add-Pin $noise 'StartTime' 'in' 'real' 'float' $null '0.0'
Add-Pin $noise 'ReturnValue' 'out' 'object' '' $AUDIO
Connect (New-VarGet 'NoiseSound' $null 'object' '' $SOUNDBASE 1950 ($Y0 + 450)) 'NoiseSound' $noise 'Sound'
Connect $vol 'ReturnValue' $noise 'VolumeMultiplier'
$keepNoise = New-VarSet 'NoiseAudio' $null 'object' '' $AUDIO 2450 $Y0
Connect $noise 'ReturnValue' $keepNoise 'NoiseAudio'
$glitchOn = Set-Glitch '1.0' 2750 $Y0
$wait1 = New-Delay '1.5' 3050 $Y0
$glitchOff = Set-Glitch '0.0' 3300 $Y0
$noiseStop = New-Call $AUDIO 'Stop' $false 3600 $Y0
Add-Pin $noiseStop 'self' 'in' 'object' '' $AUDIO
Connect (New-VarGet 'NoiseAudio' $null 'object' '' $AUDIO 3450 ($Y0 + 200)) 'NoiseAudio' $noiseStop 'self'
# back at the start
# (GetActorOfClass has exec pins in UE 5.6: it goes in the chain, else it is pruned and the start is None)
$start = New-Call $STATICS 'GetActorOfClass' $false 3700 ($Y0 + 400)
Add-Pin $start 'ActorClass' 'in' 'class' '' $ACTOR
(Get-Pin $start 'ActorClass') | Add-Member -NotePropertyName DefaultObject -NotePropertyValue $PLAYERSTART
Add-Pin $start 'ReturnValue' 'out' 'object' '' $ACTOR
$startAt = New-Call $ACTOR 'K2_GetActorLocation' $true 3950 ($Y0 + 400)
Add-Pin $startAt 'self' 'in' 'object' '' $ACTOR
Add-Pin $startAt 'ReturnValue' 'out' 'struct' '' $VEC
Connect $start 'ReturnValue' $startAt 'self'
$startRot = New-Call $ACTOR 'K2_GetActorRotation' $true 3950 ($Y0 + 550)
Add-Pin $startRot 'self' 'in' 'object' '' $ACTOR
Add-Pin $startRot 'ReturnValue' 'out' 'struct' '' $ROT
Connect $start 'ReturnValue' $startRot 'self'
$put = New-Call $ACTOR 'K2_SetActorLocation' $false 3900 $Y0
Add-Pin $put 'self' 'in' 'object' '' $ACTOR
Add-Pin $put 'NewLocation' 'in' 'struct' '' $VEC
Add-Pin $put 'bSweep' 'in' 'bool' '' $null 'false'
Add-Pin $put 'SweepHitResult' 'out' 'struct' '' $HITR
Add-Pin $put 'bTeleport' 'in' 'bool' '' $null 'true'
Add-Pin $put 'ReturnValue' 'out' 'bool'
Connect (Get-Player 3750 ($Y0 + 250)) 'ReturnValue' $put 'self'
Connect $startAt 'ReturnValue' $put 'NewLocation'
# (11-28) the player turned as the start faces; the view goes to the door's ShowCam, behind and above them (the
# player's own camera could not be raised: the boom / control pitch did not take), so the "?" over the head shows.
$face = New-Call $ACTOR 'K2_SetActorRotation' $false 4250 $Y0
Add-Pin $face 'self' 'in' 'object' '' $ACTOR
Add-Pin $face 'NewRotation' 'in' 'struct' '' $ROT
Add-Pin $face 'bTeleportPhysics' 'in' 'bool' '' $null 'true'
Add-Pin $face 'ReturnValue' 'out' 'bool'
Connect (Get-Player 4100 ($Y0 + 250)) 'ReturnValue' $face 'self'
Connect $startRot 'ReturnValue' $face 'NewRotation'
$CAMC = "/Script/CoreUObject.Class'/Script/Engine.CameraComponent'"
# Where ShowCam wants to be: dist in front of the player and dist * 0.45 up; returns the vector node.
function Get-CamGoal($distNode, $distPin, $x, $y) {
  $at = New-Call $ACTOR 'K2_GetActorLocation' $true $x $y
  Add-Pin $at 'self' 'in' 'object' '' $ACTOR
  Add-Pin $at 'ReturnValue' 'out' 'struct' '' $VEC
  Connect (Get-Player ($x - 200) $y) 'ReturnValue' $at 'self'
  $fwd = New-Call $ACTOR 'GetActorForwardVector' $true $x ($y + 150)
  Add-Pin $fwd 'self' 'in' 'object' '' $ACTOR
  Add-Pin $fwd 'ReturnValue' 'out' 'struct' '' $VEC
  Connect (Get-Player ($x - 200) ($y + 150)) 'ReturnValue' $fwd 'self'
  $back = New-Call $MATH 'Multiply_VectorFloat' $true ($x + 250) ($y + 150)
  Add-Pin $back 'A' 'in' 'struct' '' $VEC
  Add-Pin $back 'B' 'in' 'real' 'double'
  Add-Pin $back 'ReturnValue' 'out' 'struct' '' $VEC
  Connect $fwd 'ReturnValue' $back 'A'
  $negDist = New-PromOp 'Multiply' 'Multiply_DoubleDouble' 'real' 'double' $null ($x + 50) ($y + 300)
  Connect $distNode $distPin $negDist 'A'
  (Get-Pin $negDist 'B').Default = '1.0'   # in front of the player (11-28: behind them at area 1's start is a wall)
  Connect $negDist 'ReturnValue' $back 'B'
  $upBy = New-PromOp 'Multiply' 'Multiply_DoubleDouble' 'real' 'double' $null ($x + 50) ($y + 450)
  Connect $distNode $distPin $upBy 'A'
  (Get-Pin $upBy 'B').Default = '0.45'
  $up = New-Call $MATH 'MakeVector' $true ($x + 250) ($y + 400)
  Add-Pin $up 'X' 'in' 'real' 'double' $null '0.0'
  Add-Pin $up 'Y' 'in' 'real' 'double' $null '0.0'
  Add-Pin $up 'Z' 'in' 'real' 'double'
  Add-Pin $up 'ReturnValue' 'out' 'struct' '' $VEC
  Connect $upBy 'ReturnValue' $up 'Z'
  $sum1 = New-PromOp 'Add' 'Add_VectorVector' 'struct' '' $VEC ($x + 450) $y
  Connect $at 'ReturnValue' $sum1 'A'
  Connect $back 'ReturnValue' $sum1 'B'
  $sum2 = New-PromOp 'Add' 'Add_VectorVector' 'struct' '' $VEC ($x + 650) $y
  Connect $sum1 'ReturnValue' $sum2 'A'
  Connect $up 'ReturnValue' $sum2 'B'
  return $sum2
}
# What ShowCam looks at: the player's head.
function Get-HeadAt($x, $y) {
  $at = New-Call $ACTOR 'K2_GetActorLocation' $true $x $y
  Add-Pin $at 'self' 'in' 'object' '' $ACTOR
  Add-Pin $at 'ReturnValue' 'out' 'struct' '' $VEC
  Connect (Get-Player ($x - 200) $y) 'ReturnValue' $at 'self'
  $head = New-PromOp 'Add' 'Add_VectorVector' 'struct' '' $VEC ($x + 250) $y
  Connect $at 'ReturnValue' $head 'A'
  (Get-Pin $head 'B').Default = '0, 0, 100'
  return $head
}
function Set-CamPlace($whereNode, $wherePin, $x, $y) {
  $n = New-Call $SCENE 'K2_SetWorldLocationAndRotation' $false $x $y
  Add-Pin $n 'self' 'in' 'object' '' $SCENE
  Add-Pin $n 'NewLocation' 'in' 'struct' '' $VEC
  Add-Pin $n 'NewRotation' 'in' 'struct' '' $ROT
  Add-Pin $n 'bSweep' 'in' 'bool' '' $null 'false'
  Add-Pin $n 'SweepHitResult' 'out' 'struct' '' $HITR
  Add-Pin $n 'bTeleport' 'in' 'bool' '' $null 'true'
  Connect (New-VarGet 'ShowCam' $null 'object' '' $CAMC ($x - 150) ($y + 200)) 'ShowCam' $n 'self'
  Connect $whereNode $wherePin $n 'NewLocation'
  $look = New-Call $MATH 'FindLookAtRotation' $true ($x - 150) ($y + 350)
  Add-Pin $look 'Start' 'in' 'struct' '' $VEC
  Add-Pin $look 'Target' 'in' 'struct' '' $VEC
  Add-Pin $look 'ReturnValue' 'out' 'struct' '' $ROT
  Connect $whereNode $wherePin $look 'Start'
  Connect (Get-HeadAt ($x - 450) ($y + 450)) 'ReturnValue' $look 'Target'
  Connect $look 'ReturnValue' $n 'NewRotation'
  return $n
}
$firstDist = New-Call $MATH 'Conv_IntToDouble' $true 4250 ($Y0 + 900)
Add-Pin $firstDist 'InInt' 'in' 'int' '' $null '550'
Add-Pin $firstDist 'ReturnValue' 'out' 'real' 'double'
$snap = Set-CamPlace (Get-CamGoal $firstDist 'ReturnValue' 4300 ($Y0 + 1100)) 'ReturnValue' 4400 $Y0
$view = New-Call $PC 'SetViewTargetWithBlend' $false 4450 ($Y0 - 300)
Add-Pin $view 'self' 'in' 'object' '' $PC
Add-Pin $view 'NewViewTarget' 'in' 'object' '' $ACTOR
Add-Pin $view 'BlendTime' 'in' 'real' 'float' $null '0.0'
Connect (Get-Controller 4300 ($Y0 - 100)) 'ReturnValue' $view 'self'
$selfRef = New-Node '/Script/BlueprintGraph.K2Node_Self' @() 4300 ($Y0 - 200)
Add-Pin $selfRef 'self' 'out' 'object' 'self'
Connect $selfRef 'self' $view 'NewViewTarget'
$askText = Set-MarkText '?' 4550 $Y0
$markShow = New-Call $SCENE 'SetVisibility' $false 4850 $Y0
Add-Pin $markShow 'self' 'in' 'object' '' $SCENE
Add-Pin $markShow 'bNewVisibility' 'in' 'bool' '' $null 'true'
Add-Pin $markShow 'bPropagateToChildren' 'in' 'bool' '' $null 'false'
Connect (New-VarGet 'Mark' $null 'object' '' $TEXTR 4700 ($Y0 + 200)) 'Mark' $markShow 'self'
$markOn = Set-Flag 'MarkOn' 'true' 5150 $Y0
$wait2 = New-Delay '1.4' 5400 $Y0
$shakeOn = Set-Flag 'ShakeOn' 'true' 5650 $Y0
$wait3 = New-Delay '0.6' 5900 $Y0
$bangText = Set-MarkText '!' 6150 $Y0
$wait4 = New-Delay '0.7' 6450 $Y0
$camera = New-Call $STATICS 'GetPlayerCameraManager' $true 6600 ($Y0 + 250)
Add-Pin $camera 'PlayerIndex' 'in' 'int' '' $null '0'
Add-Pin $camera 'ReturnValue' 'out' 'object' '' $CAMMGR
$white = New-Call $CAMMGR 'StartCameraFade' $false 6750 $Y0
Add-Pin $white 'self' 'in' 'object' '' $CAMMGR
Add-Pin $white 'FromAlpha' 'in' 'real' 'float' $null '0.0'
Add-Pin $white 'ToAlpha' 'in' 'real' 'float' $null '1.0'
Add-Pin $white 'Duration' 'in' 'real' 'float' $null '0.5'
Add-Pin $white 'Color' 'in' 'struct' '' $LINEAR '(R=1.000000,G=1.000000,B=1.000000,A=1.000000)'
Add-Pin $white 'bShouldFadeAudio' 'in' 'bool' '' $null 'false'
Add-Pin $white 'bHoldWhenFinished' 'in' 'bool' '' $null 'true'
Connect $camera 'ReturnValue' $white 'self'
$wait5 = New-Delay '0.6' 7100 $Y0
$shakeOff = Set-Flag 'ShakeOn' 'false' 7350 $Y0
$unmute = New-Call $STATICS 'PopSoundMixModifier' $false 7650 $Y0
Add-Pin $unmute 'InSoundMixModifier' 'in' 'object' '' $SOUNDMIX
Connect (New-VarGet 'NoiseMix' $null 'object' '' $SOUNDMIX 7500 ($Y0 + 200)) 'NoiseMix' $unmute 'InSoundMixModifier'
$toSecret = New-Call $STATICS 'OpenLevel' $false 7950 $Y0
Add-Pin $toSecret 'LevelName' 'in' 'name' '' $null 'LV_Secret'
Add-Pin $toSecret 'bAbsolute' 'in' 'bool' '' $null 'true'
Add-Pin $toSecret 'Options' 'in' 'string' '' $null ''
Join-Chain @($busy, $noInput, $stop, $mute, $giCast)
Connect $giCast 'then' $noise 'execute'
Join-Chain @($noise, $keepNoise, $glitchOn, $wait1, $glitchOff, $noiseStop, $start, $put, $face, $snap, $view, $askText, $markShow, $markOn,
             $wait2, $shakeOn, $wait3, $bangText, $wait4, $white, $wait5, $shakeOff, $unmute, $toSecret)

# ----- Tick: the mark over the head; ShowCam follows, eases back once shaking and jolts -----
$Y1 = 3600
$tick = New-Node '/Script/BlueprintGraph.K2Node_Event' @("EventReference=(MemberParent=`"$ACTOR`",MemberName=`"ReceiveTick`")", 'bOverrideFunction=True') 0 $Y1
Add-Pin $tick 'then' 'out' 'exec'
Add-Pin $tick 'DeltaSeconds' 'out' 'real' 'float'
$marking = New-Branch 250 $Y1
Connect (New-VarGet 'MarkOn' $null 'bool' '' $null 100 ($Y1 + 200)) 'MarkOn' $marking 'Condition'
Connect $tick 'then' $marking 'execute'
$markAt = New-PromOp 'Add' 'Add_VectorVector' 'struct' '' $VEC 700 ($Y1 + 250)
Connect (Get-HeadAt 300 ($Y1 + 250)) 'ReturnValue' $markAt 'A'
(Get-Pin $markAt 'B').Default = '0, 0, 60'
$markGet = New-VarGet 'Mark' $null 'object' '' $TEXTR 600 ($Y1 + 450)
$place = New-Call $SCENE 'K2_SetWorldLocation' $false 550 $Y1
Add-Pin $place 'self' 'in' 'object' '' $SCENE
Add-Pin $place 'NewLocation' 'in' 'struct' '' $VEC
Add-Pin $place 'bSweep' 'in' 'bool' '' $null 'false'
Add-Pin $place 'SweepHitResult' 'out' 'struct' '' $HITR
Add-Pin $place 'bTeleport' 'in' 'bool' '' $null 'true'
Connect $markGet 'Mark' $place 'self'
Connect $markAt 'ReturnValue' $place 'NewLocation'
$cam2 = New-Call $STATICS 'GetPlayerCameraManager' $true 700 ($Y1 + 600)
Add-Pin $cam2 'PlayerIndex' 'in' 'int' '' $null '0'
Add-Pin $cam2 'ReturnValue' 'out' 'object' '' $CAMMGR
$camAt = New-Call $CAMMGR 'GetCameraLocation' $true 950 ($Y1 + 600)
Add-Pin $camAt 'self' 'in' 'object' '' $CAMMGR
Add-Pin $camAt 'ReturnValue' 'out' 'struct' '' $VEC
Connect $cam2 'ReturnValue' $camAt 'self'
$lookAt = New-Call $MATH 'FindLookAtRotation' $true 1150 ($Y1 + 400)
Add-Pin $lookAt 'Start' 'in' 'struct' '' $VEC
Add-Pin $lookAt 'Target' 'in' 'struct' '' $VEC
Add-Pin $lookAt 'ReturnValue' 'out' 'struct' '' $ROT
Connect $markAt 'ReturnValue' $lookAt 'Start'
Connect $camAt 'ReturnValue' $lookAt 'Target'
$turn = New-Call $SCENE 'K2_SetWorldRotation' $false 900 $Y1
Add-Pin $turn 'self' 'in' 'object' '' $SCENE
Add-Pin $turn 'NewRotation' 'in' 'struct' '' $ROT
Add-Pin $turn 'bSweep' 'in' 'bool' '' $null 'false'
Add-Pin $turn 'SweepHitResult' 'out' 'struct' '' $HITR
Add-Pin $turn 'bTeleport' 'in' 'bool' '' $null 'true'
Connect $markGet 'Mark' $turn 'self'
Connect $lookAt 'ReturnValue' $turn 'NewRotation'
# the camera: 700 behind, 1000 once shaking, eased; a jolt while shaking
$dist = New-Call $MATH 'SelectFloat' $true 1300 ($Y1 + 900)
Add-Pin $dist 'A' 'in' 'real' 'double' $null '850.0'
Add-Pin $dist 'B' 'in' 'real' 'double' $null '550.0'
Add-Pin $dist 'bPickA' 'in' 'bool'
Add-Pin $dist 'ReturnValue' 'out' 'real' 'double'
Connect (New-VarGet 'ShakeOn' $null 'bool' '' $null 1100 ($Y1 + 1000)) 'ShakeOn' $dist 'bPickA'
$goal = Get-CamGoal $dist 'ReturnValue' 1500 ($Y1 + 900)
$camNow = New-Call $SCENE 'K2_GetComponentLocation' $true 2200 ($Y1 + 700)
Add-Pin $camNow 'self' 'in' 'object' '' $SCENE
Add-Pin $camNow 'ReturnValue' 'out' 'struct' '' $VEC
Connect (New-VarGet 'ShowCam' $null 'object' '' $CAMC 2050 ($Y1 + 700)) 'ShowCam' $camNow 'self'
$eased = New-Call $MATH 'VInterpTo' $true 2450 ($Y1 + 800)
Add-Pin $eased 'Current' 'in' 'struct' '' $VEC
Add-Pin $eased 'Target' 'in' 'struct' '' $VEC
Add-Pin $eased 'DeltaTime' 'in' 'real' 'float'
Add-Pin $eased 'InterpSpeed' 'in' 'real' 'float' $null '2.5'
Add-Pin $eased 'ReturnValue' 'out' 'struct' '' $VEC
Connect $camNow 'ReturnValue' $eased 'Current'
Connect $goal 'ReturnValue' $eased 'Target'
Connect $tick 'DeltaSeconds' $eased 'DeltaTime'
$joltSize = New-Call $MATH 'SelectFloat' $true 2450 ($Y1 + 1100)
Add-Pin $joltSize 'A' 'in' 'real' 'double' $null '14.0'
Add-Pin $joltSize 'B' 'in' 'real' 'double' $null '0.0'
Add-Pin $joltSize 'bPickA' 'in' 'bool'
Add-Pin $joltSize 'ReturnValue' 'out' 'real' 'double'
Connect (New-VarGet 'ShakeOn' $null 'bool' '' $null 2250 ($Y1 + 1200)) 'ShakeOn' $joltSize 'bPickA'
$randomDir = New-Call $MATH 'RandomUnitVector' $true 2450 ($Y1 + 1300)
Add-Pin $randomDir 'ReturnValue' 'out' 'struct' '' $VEC
$jolt = New-Call $MATH 'Multiply_VectorFloat' $true 2700 ($Y1 + 1150)
Add-Pin $jolt 'A' 'in' 'struct' '' $VEC
Add-Pin $jolt 'B' 'in' 'real' 'double'
Add-Pin $jolt 'ReturnValue' 'out' 'struct' '' $VEC
Connect $randomDir 'ReturnValue' $jolt 'A'
Connect $joltSize 'ReturnValue' $jolt 'B'
$shaken = New-PromOp 'Add' 'Add_VectorVector' 'struct' '' $VEC 2900 ($Y1 + 900)
Connect $eased 'ReturnValue' $shaken 'A'
Connect $jolt 'ReturnValue' $shaken 'B'
$camMove = Set-CamPlace $shaken 'ReturnValue' 3200 $Y1
Connect $marking 'then' $place 'execute'
Join-Chain @($place, $turn, $camMove)

$text = Format-Graph
$text = [regex]::Replace($text, "(PinName=`"ComponentClass`",[^\r\n]*?PinType\.bSerializeAsSinglePrecisionFloat=False,)", "`$1DefaultObject=`"/Script/Engine.SpringArmComponent`",")
$text = [regex]::Replace($text, "(PinName=`"ActorClass`",[^\r\n]*?PinType\.bSerializeAsSinglePrecisionFloat=False,)", "`$1DefaultObject=`"$PLAYERSTART`",")
# The Refresh event goes first, so the Refresh calls pasted with it find it (else their pins come in orphaned).
$blocks = [regex]::Matches($text, '(?ms)^Begin Object .*?^End Object\r?\n') | ForEach-Object Value
$text = ((@($blocks | Where-Object { $_ -match 'K2Node_CustomEvent' }) + @($blocks | Where-Object { $_ -notmatch 'K2Node_CustomEvent' })) -join '')
# Array pins: the helpers write ContainerType=None; mark UnlockedAchievements and Array_Contains' TargetArray.
$text = [regex]::Replace($text, '(PinName="(?:UnlockedAchievements|TargetArray)",[^\r\n]*?PinType\.ContainerType=)None', '${1}Array')
Assert-LinksResolve $text
Save-Text 'BP_SecretDoor_EventGraph.txt' $text
"BP_SecretDoor: $($script:nodes.Count) nodes"