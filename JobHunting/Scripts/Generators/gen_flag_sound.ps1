param([string]$OutDir)
# Paste text for BP_CheckpointFlag (the user, 2026-12-07): the raise sound "ぷぴー" (S_FlagRaise, setup_flag_sound.py)
# with the confetti. BP_CheckpointFlag_RaiseSound.txt: GetGameInstance -> cast -> PlaySound2D(S_FlagRaise, SE Volume x
# Master Volume). The user wires it after the confetti's SetLifeSpan (BP_CheckpointFlag_Confetti.txt), so it plays as
# the flag's top lands upright. Only a raise by touch plays it (a flag restored at Begin Play is silent).
if (-not $OutDir) { throw 'OutDir is required' }
$GenDir = if ($PSScriptRoot) { $PSScriptRoot } else { $GenDir }
$defs = Get-Content -LiteralPath (Join-Path $GenDir 'gen_hell_cage.ps1') -Encoding UTF8 | Select-Object -Skip 10 -First 172
. ([ScriptBlock]::Create(($defs -join "`n")))

$SOUND_BASE = "/Script/CoreUObject.Class'/Script/Engine.SoundBase'"
$SOUND = '/Game/ThirdPerson/Item/Checkpoint/S_FlagRaise.S_FlagRaise'

Reset-Graph 7100
$cast = GameInstance 300 0
$volume = New-Operator 'Multiply' 'Multiply_DoubleDouble' 'real' 'double' 'real' 550 250
(Get-Pin $volume 'ReturnValue').Sub = 'double'
Connect (GiGet $cast 'SE Volume' 'real' 'double' 350 250) 'SE Volume' $volume 'A'
Connect (GiGet $cast 'Master Volume' 'real' 'double' 350 350) 'Master Volume' $volume 'B'
$play = New-Call $STATICS 'PlaySound2D' $false 750 0
Add-Pin $play 'Sound' 'in' 'object' '' $SOUND_BASE
Add-Pin $play 'VolumeMultiplier' 'in' 'real' 'float'
Add-Pin $play 'PitchMultiplier' 'in' 'real' 'float' $null '1.0'
Add-Pin $play 'StartTime' 'in' 'real' 'float' $null '0.0'
Connect $volume 'ReturnValue' $play 'VolumeMultiplier'
Connect $cast 'then' $play 'execute'
$soundPin = (Get-Pin $play 'Sound').Id

# (Write-Graph refuses an unfed exec input; the cast's is wired by hand)
$sb = [System.Text.StringBuilder]::new()
foreach ($n in $script:nodes) {
  [void]$sb.AppendLine("Begin Object Class=$($n.Class) Name=`"$($n.Name)`"")
  foreach ($prop in $n.Props) { [void]$sb.AppendLine("   $prop") }
  [void]$sb.AppendLine("   NodePosX=$($n.X)")
  [void]$sb.AppendLine("   NodePosY=$($n.Y)")
  [void]$sb.AppendLine("   NodeGuid=$([guid]::NewGuid().ToString('N').ToUpper())")
  foreach ($p in $n.Pins) {
    $line = Format-Pin $p
    if ($p.Id -eq $soundPin) { $line = $line -replace 'PersistentGuid=', "DefaultObject=`"$SOUND`",PersistentGuid=" }
    [void]$sb.AppendLine($line)
  }
  [void]$sb.AppendLine('End Object')
}
$raw = $sb.ToString()
if ($raw.Contains('@{')) { throw 'a node object leaked into a pin' }
if (-not $raw.Contains($SOUND)) { throw 'sound not set' }
$names = [regex]::Matches($raw, '(?m)^Begin Object Class=\S+ Name="(\w+)"') | ForEach-Object { $_.Groups[1].Value }
foreach ($m in [regex]::Matches($raw, 'LinkedTo=\(([^)]*)\)')) {
  foreach ($link in ($m.Groups[1].Value -split ',' | Where-Object { $_ })) { if ($names -notcontains ($link -split ' ')[0]) { throw "dangling link $link" } }
}
[IO.File]::WriteAllText((Join-Path (Resolve-Path -LiteralPath $OutDir).Path 'BP_CheckpointFlag_RaiseSound.txt'), $raw, [Text.UTF8Encoding]::new($false))
"BP_CheckpointFlag_RaiseSound.txt : $($names.Count) nodes"
