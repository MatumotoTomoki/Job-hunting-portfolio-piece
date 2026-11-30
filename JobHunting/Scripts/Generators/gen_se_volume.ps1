param([string]$OutDir)
# The pause menu's SE row for every gimmick sound (setup_se_volume.py, 2026-11-29). Writes:
#   GI_ApplySeVolume.txt     BP_MyGameInstance's EventGraph: custom event ApplySeVolume - v = clamp(SeVolumeLevel / 10,
#                            0.001, 1) (not 0: a sound at 0 can be stopped by the engine, a loop would lose its place);
#                            in SM_SeVolume, SC_GameSE, SC_GearShow, SC_MechShow and SC_DangerFinale at v; push SM_SeVolume.
#   Call_ApplySeVolume.txt   Cast To BP_MyGameInstance -> ApplySeVolume, pasted twice:
#                            - the controller, the pause menu's SE row: after Set SeVolumeLevel (before its SetText)
#                            - BP_ThirdPersonCharacter, Begin Play (every level starts with the chosen SE volume)
#                            Wire: <that node>.then -> Cast; ApplySeVolume.then -> what <that node> led to before.
if (-not $OutDir) { throw 'OutDir is required' }
$lightGen = Get-Content -LiteralPath (Join-Path $(if ($PSScriptRoot) { ($GenDir = $PSScriptRoot) } else { $GenDir }) 'gen_heaven_light.ps1') -Encoding UTF8
$cut = ($lightGen | Select-String -Pattern '^# ===== BP_LightBeam' | Select-Object -First 1).LineNumber - 1
. ([ScriptBlock]::Create(($lightGen[1..($cut - 1)] -join "`n")))
$SOUND_MIX = "/Script/CoreUObject.Class'/Script/Engine.SoundMix'"
$SOUND_CLASS = "/Script/CoreUObject.Class'/Script/Engine.SoundClass'"
$MIX = '/Game/Sound/SM_SeVolume.SM_SeVolume'
$CLASSES = @('/Game/Sound/SC_GameSE.SC_GameSE',
             '/Game/ThirdPerson/Blueprints/Gimmicks/Area/SC_GearShow.SC_GearShow',
             '/Game/ThirdPerson/Blueprints/Gimmicks/Area/SC_MechShow.SC_MechShow',
             '/Game/ThirdPerson/Blueprints/Gimmicks/DangerButton/SC_DangerFinale.SC_DangerFinale')

# ----- the GI's ApplySeVolume -----
Reset-Graph 100
$event = New-Node '/Script/BlueprintGraph.K2Node_CustomEvent' @('CustomFunctionName="ApplySeVolume"') 0 0
Add-Pin $event 'then' 'out' 'exec'
$level = New-VarGet 'SeVolumeLevel' $null 'int' '' $null 0 250
$asReal = MathCall 'Conv_IntToDouble' @('InInt') 'int' '' 'real' 'double' 200 250
Connect $level 'SeVolumeLevel' $asReal 'InInt'
$tenth = New-Call $MATH 'SafeDivide' $true 450 250
Add-Pin $tenth 'A' 'in' 'real' 'double'
Add-Pin $tenth 'B' 'in' 'real' 'double' $null '10.0'
Add-Pin $tenth 'ReturnValue' 'out' 'real' 'double'
Connect $asReal 'ReturnValue' $tenth 'A'
$volume = New-Call $MATH 'FClamp' $true 700 250
Add-Pin $volume 'Value' 'in' 'real' 'double'
Add-Pin $volume 'Min' 'in' 'real' 'double' $null '0.001'
Add-Pin $volume 'Max' 'in' 'real' 'double' $null '1.0'
Add-Pin $volume 'ReturnValue' 'out' 'real' 'double'
Connect $tenth 'ReturnValue' $volume 'Value'
$prev = $event; $x = 300
foreach ($class in $CLASSES) {
  $n = New-Call $STATICS 'SetSoundMixClassOverride' $false $x 0
  Add-Pin $n 'InSoundMixModifier' 'in' 'object' '' $SOUND_MIX
  (Get-Pin $n 'InSoundMixModifier') | Add-Member DefaultObject $MIX
  Add-Pin $n 'InSoundClass' 'in' 'object' '' $SOUND_CLASS
  (Get-Pin $n 'InSoundClass') | Add-Member DefaultObject $class
  Add-Pin $n 'Volume' 'in' 'real' 'float'
  Add-Pin $n 'Pitch' 'in' 'real' 'float' $null '1.0'
  Add-Pin $n 'FadeInTime' 'in' 'real' 'float' $null '0.0'
  Add-Pin $n 'bApplyToChildren' 'in' 'bool' '' $null 'true'
  Connect $volume 'ReturnValue' $n 'Volume'
  Connect $prev 'then' $n 'execute'
  $prev = $n; $x += 350
}
$push = New-Call $STATICS 'PushSoundMixModifier' $false $x 0
Add-Pin $push 'InSoundMixModifier' 'in' 'object' '' $SOUND_MIX
(Get-Pin $push 'InSoundMixModifier') | Add-Member DefaultObject $MIX
Connect $prev 'then' $push 'execute'
Write-Graph 'GI_ApplySeVolume.txt'

# ----- the call (its Cast's exec input is left for the user to wire) -----
Reset-Graph 100
$cast = GameInstance 250 0
$call = New-Call $GI_CLASS 'ApplySeVolume' $false 550 0
Add-Pin $call 'self' 'in' 'object' '' $GI_CLASS
Connect $cast $GI_OUT $call 'self'
Connect $cast 'then' $call 'execute'
$sb = [System.Text.StringBuilder]::new()
foreach ($n in $script:nodes) {
  [void]$sb.AppendLine("Begin Object Class=$($n.Class) Name=`"$($n.Name)`"")
  foreach ($prop in $n.Props) { [void]$sb.AppendLine("   $prop") }
  [void]$sb.AppendLine("   NodePosX=$($n.X)")
  [void]$sb.AppendLine("   NodePosY=$($n.Y)")
  [void]$sb.AppendLine("   NodeGuid=$([guid]::NewGuid().ToString('N').ToUpper())")
  foreach ($p in $n.Pins) { [void]$sb.AppendLine((Format-Pin $p)) }
  [void]$sb.AppendLine('End Object')
}
[IO.File]::WriteAllText((Join-Path (Resolve-Path -LiteralPath $OutDir).Path 'Call_ApplySeVolume.txt'), $sb.ToString(), [Text.UTF8Encoding]::new($false))
"Call_ApplySeVolume.txt : $($script:nodes.Count) nodes"
