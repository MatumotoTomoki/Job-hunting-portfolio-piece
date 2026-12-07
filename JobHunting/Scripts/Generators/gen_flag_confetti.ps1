param([string]$OutDir)
# Paste text for BP_CheckpointFlag (the user, 2026-12-07): confetti when a flag is raised. BP_CheckpointFlag_Confetti.txt
# spawns a BP_EffekseerEmitter at the knob on top of the pole (Upper's space, 58.5 cm up) with FlagConfetti (build_flag_confetti_effect.ps1), activates it and
# lets it go after 4 s. The user wires it after the stand-up MoveComponentTo's Completed (the last node of the touch
# chain in gen_checkpoint_post.ps1), so it pops as the flag's top lands upright. A flag restored at Begin Play (kept
# for the run) stands up without it.
if (-not $OutDir) { throw 'OutDir is required' }
$helpers = Get-Content -LiteralPath (Join-Path $(if ($PSScriptRoot) { ($GenDir = $PSScriptRoot) } else { $GenDir }) 'gen_height_bgm.ps1') -Encoding UTF8 |
  Select-Object -Skip 3 -First 124
. ([ScriptBlock]::Create(($helpers -join "`n")))
$script:counter = 7000

$COMPONENT_CLASS = "/Script/CoreUObject.Class'/Script/Engine.ActorComponent'"
$TRANSFORM_STRUCT = "/Script/CoreUObject.ScriptStruct'/Script/CoreUObject.Transform'"
$ROTATOR_STRUCT = "/Script/CoreUObject.ScriptStruct'/Script/CoreUObject.Rotator'"
$SPAWN_COLLISION = "/Script/CoreUObject.Enum'/Script/Engine.ESpawnActorCollisionHandlingMethod'"
$EMITTER_COMP = "/Script/CoreUObject.Class'/Script/Effekseer.EffekseerEmitterComponent'"
$EFFECT_CLASS = "/Script/CoreUObject.Class'/Script/Effekseer.EffekseerEffect'"
$EMITTER_BP = "/Script/Engine.BlueprintGeneratedClass'/Effekseer/BluePrints/BP_EffekseerEmitter.BP_EffekseerEmitter_C'"
$EFFECT = '/Game/FX/Effekseer/FlagConfetti.FlagConfetti'
$LIFETIME = '4.000000'   # the effect is 100 frames (1.7 s)

$script:objectDefaults = @{}
function Set-ObjectDefault($node, $pinName, $path) { $script:objectDefaults[(Get-Pin $node $pinName).Id] = $path }

# Const-ref inputs (TransformLocation's T) need bIsReference/bIsConst, or the pasted link is refused.
function Format-Pin($p) {
  $obj = if ($p.Obj) { "`"$($p.Obj)`"" } else { 'None' }
  $ref = if ($p.PSObject.Properties['ConstRef'] -and $p.ConstRef) { 'True' } else { 'False' }
  $s = "PinId=$($p.Id),PinName=`"$($p.Name)`","
  if ($p.Dir -eq 'out') { $s += 'Direction="EGPD_Output",' }
  $s += "PinType.PinCategory=`"$($p.Cat)`",PinType.PinSubCategory=`"$($p.Sub)`",PinType.PinSubCategoryObject=$obj,PinType.PinSubCategoryMemberReference=(),PinType.PinValueType=(),PinType.ContainerType=$($p.Container),PinType.bIsReference=$ref,PinType.bIsConst=$ref,PinType.bIsWeakPointer=False,PinType.bIsUObjectWrapper=False,PinType.bSerializeAsSinglePrecisionFloat=False,"
  if ($null -ne $p.Default) { $s += "DefaultValue=`"$($p.Default)`"," }
  if ($p.Links.Count) { $s += 'LinkedTo=(' + (($p.Links | ForEach-Object { "$_," }) -join '') + '),' }
  $s += 'PersistentGuid=00000000000000000000000000000000,bHidden=False,bNotConnectable=False,bDefaultValueIsReadOnly=False,bDefaultValueIsIgnored=False,bAdvancedView=False,bOrphanedPin=False,'
  return "   CustomProperties Pin ($s)"
}
$SCENE = "/Script/CoreUObject.Class'/Script/Engine.SceneComponent'"
# The knob's centre in Upper's space: the upper pole runs 55 cm up from the joint (Upper), the knob sits 3.5 cm above
# its end (build_flag_blender.py). Upper's world transform carries the actor's scale and turn.
$KNOB = '0.000000,0.000000,58.500000'

$x = 0; $y = 0
$upper = New-VarGet 'Upper' $null 'object' '' $SCENE ($x - 950) ($y + 250)
$upperWorld = New-Call $SCENE 'K2_GetComponentToWorld' $true ($x - 750) ($y + 250)
Add-Pin $upperWorld 'self' 'in' 'object' '' $SCENE
Add-Pin $upperWorld 'ReturnValue' 'out' 'struct' '' $TRANSFORM_STRUCT
Connect $upper 'Upper' $upperWorld 'self'
$where = New-Call $MATH 'TransformLocation' $true ($x - 450) ($y + 250)
Add-Pin $where 'T' 'in' 'struct' '' $TRANSFORM_STRUCT
(Get-Pin $where 'T') | Add-Member -NotePropertyName ConstRef -NotePropertyValue $true
Add-Pin $where 'Location' 'in' 'struct' '' $VECTOR $KNOB
Add-Pin $where 'ReturnValue' 'out' 'struct' '' $VECTOR
Connect $upperWorld 'ReturnValue' $where 'T'
$transform = New-Call $MATH 'MakeTransform' $true ($x - 200) ($y + 250)
Add-Pin $transform 'Location' 'in' 'struct' '' $VECTOR
Add-Pin $transform 'Rotation' 'in' 'struct' '' $ROTATOR_STRUCT '0,0,0'
Add-Pin $transform 'Scale' 'in' 'struct' '' $VECTOR '1.000000,1.000000,1.000000'
Add-Pin $transform 'ReturnValue' 'out' 'struct' '' $TRANSFORM_STRUCT
$spawn = New-Node '/Script/BlueprintGraph.K2Node_SpawnActorFromClass' @() $x $y
Add-Exec $spawn
Add-Pin $spawn 'Class' 'in' 'class' '' $ACTOR
Add-Pin $spawn 'SpawnTransform' 'in' 'struct' '' $TRANSFORM_STRUCT
Add-Pin $spawn 'CollisionHandlingOverride' 'in' 'byte' '' $SPAWN_COLLISION 'AlwaysSpawn'
Add-Pin $spawn 'ReturnValue' 'out' 'object' '' $EMITTER_BP
Set-ObjectDefault $spawn 'Class' '/Effekseer/BluePrints/BP_EffekseerEmitter.BP_EffekseerEmitter_C'
$emitter = New-Call $ACTOR 'GetComponentByClass' $true ($x + 350) ($y + 250)
Add-Pin $emitter 'self' 'in' 'object' '' $ACTOR
Add-Pin $emitter 'ComponentClass' 'in' 'class' '' $COMPONENT_CLASS
Add-Pin $emitter 'ReturnValue' 'out' 'object' '' $EMITTER_COMP
Set-ObjectDefault $emitter 'ComponentClass' '/Script/Effekseer.EffekseerEmitterComponent'
$setEffect = New-VarSet 'Effect' $EMITTER_COMP 'object' $EFFECT_CLASS ($x + 400) $y
Set-ObjectDefault $setEffect 'Effect' $EFFECT
$activate = New-Call $COMPONENT_CLASS 'Activate' $false ($x + 750) $y
Add-Pin $activate 'self' 'in' 'object' '' $COMPONENT_CLASS
Add-Pin $activate 'bReset' 'in' 'bool' '' $null 'false'
$life = New-Call $ACTOR 'SetLifeSpan' $false ($x + 1050) $y
Add-Pin $life 'self' 'in' 'object' '' $ACTOR
Add-Pin $life 'InLifespan' 'in' 'real' 'float' $null $LIFETIME

Connect $where 'ReturnValue' $transform 'Location'
Connect $transform 'ReturnValue' $spawn 'SpawnTransform'
Connect $spawn 'ReturnValue' $emitter 'self'
Connect $emitter 'ReturnValue' $setEffect 'self'
Connect $spawn 'then' $setEffect 'execute'
Connect $setEffect 'then' $activate 'execute'
Connect $emitter 'ReturnValue' $activate 'self'
Connect $activate 'then' $life 'execute'
Connect $spawn 'ReturnValue' $life 'self'

$sb = [System.Text.StringBuilder]::new()
foreach ($n in $script:nodes) {
  [void]$sb.AppendLine("Begin Object Class=$($n.Class) Name=`"$($n.Name)`"")
  foreach ($prop in $n.Props) { [void]$sb.AppendLine("   $prop") }
  [void]$sb.AppendLine("   NodePosX=$($n.X)")
  [void]$sb.AppendLine("   NodePosY=$($n.Y)")
  [void]$sb.AppendLine("   NodeGuid=$([guid]::NewGuid().ToString('N').ToUpper())")
  foreach ($p in $n.Pins) {
    $line = Format-Pin $p
    if ($script:objectDefaults.ContainsKey($p.Id)) { $line = $line -replace 'PersistentGuid=', "DefaultObject=`"$($script:objectDefaults[$p.Id])`",PersistentGuid=" }
    [void]$sb.AppendLine($line)
  }
  [void]$sb.AppendLine('End Object')
}
$text = $sb.ToString()
if ($text.Contains('@{')) { throw 'A node object leaked into a pin' }
$names = [regex]::Matches($text, '(?m)^Begin Object Class=\S+ Name="(\w+)"') | ForEach-Object { $_.Groups[1].Value }
foreach ($m in [regex]::Matches($text, 'LinkedTo=\(([^)]*)\)')) {
  foreach ($link in ($m.Groups[1].Value -split ',' | Where-Object { $_ })) { if ($names -notcontains ($link -split ' ')[0]) { throw "Dangling link: $link" } }
}
[IO.File]::WriteAllText((Join-Path (Resolve-Path -LiteralPath $OutDir).Path 'BP_CheckpointFlag_Confetti.txt'), $text, [Text.UTF8Encoding]::new($false))
"BP_CheckpointFlag_Confetti.txt : $($script:nodes.Count) nodes"
