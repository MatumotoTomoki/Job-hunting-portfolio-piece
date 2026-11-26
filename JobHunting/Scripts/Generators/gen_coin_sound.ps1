param([string]$OutDir)
# Paste text for BP_StarCoin's pick-up sound (2026-11-26; GetSound from setup_coin_sound.py):
#   Scripts/AchievementHooks/StarCoin_GetSound.txt  Cast To BP_MyGameInstance -> PlaySoundAtLocation(GetSound, the
#   coin's location, SE Volume x Master Volume). Wire it right after "Set Collected" (true) in the touch chain:
#   Set Collected.then -> this Cast; PlaySoundAtLocation.then -> what Set Collected led to before.
if (-not $OutDir) { throw 'OutDir is required' }
$lightGen = Get-Content -LiteralPath (Join-Path $(if ($PSScriptRoot) { ($GenDir = $PSScriptRoot) } else { $GenDir }) 'gen_heaven_light.ps1') -Encoding UTF8
$cut = ($lightGen | Select-String -Pattern '^# ===== BP_LightBeam' | Select-Object -First 1).LineNumber - 1
. ([ScriptBlock]::Create(($lightGen[1..($cut - 1)] -join "`n")))
$SOUND_BASE = "/Script/CoreUObject.Class'/Script/Engine.SoundBase'"

Reset-Graph 900
$cast = GameInstance 250 0
$ring = New-Call $STATICS 'PlaySoundAtLocation' $false 600 0
Add-Pin $ring 'Sound' 'in' 'object' '' $SOUND_BASE
Add-Pin $ring 'Location' 'in' 'struct' '' $VECTOR
Add-Pin $ring 'Rotation' 'in' 'struct' '' $ROTATOR '0, 0, 0'
Add-Pin $ring 'VolumeMultiplier' 'in' 'real' 'float'
Add-Pin $ring 'PitchMultiplier' 'in' 'real' 'float' $null '1.0'
Add-Pin $ring 'StartTime' 'in' 'real' 'float' $null '0.0'
Connect (New-VarGet 'GetSound' $null 'object' '' $SOUND_BASE 400 250) 'GetSound' $ring 'Sound'
$here = New-Call $ACTOR 'K2_GetActorLocation' $true 400 350
Add-Pin $here 'self' 'in' 'object' '' $ACTOR
Add-Pin $here 'ReturnValue' 'out' 'struct' '' $VECTOR
Connect $here 'ReturnValue' $ring 'Location'
$vol = Op 'Multiply' 'Multiply_DoubleDouble' (GiGet $cast 'SE Volume' 'real' 'double' 200 450) 'SE Volume' (GiGet $cast 'Master Volume' 'real' 'double' 200 550) 'Master Volume' 400 500
Connect $vol 'ReturnValue' $ring 'VolumeMultiplier'
Connect $cast 'then' $ring 'execute'

# Written without Write-Graph's checks: the Cast's exec input is left for the user to wire.
$folder = Join-Path (Resolve-Path -LiteralPath $OutDir).Path 'AchievementHooks'
New-Item -ItemType Directory -Force $folder | Out-Null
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
[IO.File]::WriteAllText((Join-Path $folder 'StarCoin_GetSound.txt'), $sb.ToString(), [Text.UTF8Encoding]::new($false))
"StarCoin_GetSound.txt : $($script:nodes.Count) nodes"
