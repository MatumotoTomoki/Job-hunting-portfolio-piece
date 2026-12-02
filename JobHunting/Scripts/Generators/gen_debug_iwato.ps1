param([string]$OutDir)
# Debug key for the Iwato (the user, 2026-12-02): K in play opens it. Paste text for BP_ThirdPersonCharacter's
# EventGraph: K pressed (not in a shipping build: Is Packaged For Distribution) -> the level's BP_Iwato (Get Actor Of
# Class; none in areas without one) -> its Shard1..3 that are still there are destroyed. BP_Iwato's own Tick then sees
# all three gone and opens it as usual (the chains go, the light, the camera show, the door sinks). The shards are
# not counted as taken (no TakenCoinIds, no achievement). Writes Character_DebugIwatoK.txt.
if (-not $OutDir) { throw 'OutDir is required' }
$lightGen = Get-Content -LiteralPath (Join-Path $(if ($PSScriptRoot) { ($GenDir = $PSScriptRoot) } else { $GenDir }) 'gen_heaven_light.ps1') -Encoding UTF8
$cut = ($lightGen | Select-String -Pattern '^# ===== BP_LightBeam' | Select-Object -First 1).LineNumber - 1
. ([ScriptBlock]::Create(($lightGen[1..($cut - 1)] -join "`n")))
$IWATO = "/Script/Engine.BlueprintGeneratedClass'/Game/ThirdPerson/Blueprints/Gimmicks/Heaven/BP_Iwato.BP_Iwato_C'"
$SHARD = "/Script/Engine.BlueprintGeneratedClass'/Game/ThirdPerson/Blueprints/Gimmicks/Heaven/BP_LightShard.BP_LightShard_C'"

Reset-Graph 100
$key = New-Node '/Script/BlueprintGraph.K2Node_InputKey' @('InputKey=K') 0 0
Add-Pin $key 'Pressed' 'out' 'exec'
Add-Pin $key 'Released' 'out' 'exec'
Add-Pin $key 'Key' 'out' 'struct' '' "/Script/CoreUObject.ScriptStruct'/Script/InputCore.Key'"
$shipping = New-Call $SYSTEM 'IsPackagedForDistribution' $true 100 250
Add-Pin $shipping 'ReturnValue' 'out' 'bool'
$devOnly = New-Branch 300 0
Connect $shipping 'ReturnValue' $devOnly 'Condition'
Connect $key 'Pressed' $devOnly 'execute'

$find = New-Call $STATICS 'GetActorOfClass' $false 550 0
Add-Pin $find 'ActorClass' 'in' 'class' '' $ACTOR
(Get-Pin $find 'ActorClass') | Add-Member -NotePropertyName DefaultObject -NotePropertyValue ($IWATO -replace "^/Script/Engine.BlueprintGeneratedClass'(.*)'$", '$1')
Add-Pin $find 'ReturnValue' 'out' 'object' '' $IWATO
Connect $devOnly 'else' $find 'execute'
$hasIwato = New-Branch 850 0
Connect (Valid $find 'ReturnValue' 700 200) 'ReturnValue' $hasIwato 'Condition'
Connect $find 'then' $hasIwato 'execute'

$prev = $hasIwato; $prevPin = 'then'
$x = 1100
foreach ($n in 1, 2, 3) {
  $get = New-VarGet "Shard$n" $IWATO 'object' '' $SHARD ($x - 50) 250
  Connect $find 'ReturnValue' $get 'self'
  $there = New-Branch $x 0
  Connect (Valid $get "Shard$n" ($x + 100) 250) 'ReturnValue' $there 'Condition'
  Connect $prev $prevPin $there 'execute'
  $gone = New-Call $ACTOR 'K2_DestroyActor' $false ($x + 250) 0
  Add-Pin $gone 'self' 'in' 'object' '' $ACTOR
  Connect $get "Shard$n" $gone 'self'
  Connect $there 'then' $gone 'execute'
  if ($n -lt 3) {
    # the next shard's check, from both ways out (taken already or just destroyed)
    $knot = New-Node '/Script/BlueprintGraph.K2Node_Knot' @() ($x + 500) 120
    Add-Pin $knot 'InputPin' 'in' 'exec'
    Add-Pin $knot 'OutputPin' 'out' 'exec'
    Connect $there 'else' $knot 'InputPin'
    Connect $gone 'then' $knot 'InputPin'
    $prev = $knot; $prevPin = 'OutputPin'
  }
  $x += 600
}
Write-Graph 'Character_DebugIwatoK.txt'
