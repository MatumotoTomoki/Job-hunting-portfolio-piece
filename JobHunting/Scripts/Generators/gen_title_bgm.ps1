param([string]$OutDir)
# Paste text for BP_TitleBgm (setup_title_bgm.py, 2026-11-29): Begin Play -> Delay 0.25 -> Cast To BP_MyGameInstance ->
#   BgmAudioComponent valid?  yes: SetSound(TitleBgm) on it, Play (it swaps in place, whatever was playing)
#                             no:  SpawnSound2D(TitleBgm, persisting across levels) -> BgmAudioComponent = it
#   -> UpdateBGMVolum (the game instance's: BGM Volume x Master Volume onto BgmAudioComponent).
if (-not $OutDir) { throw 'OutDir is required' }
$lightGen = Get-Content -LiteralPath (Join-Path $(if ($PSScriptRoot) { ($GenDir = $PSScriptRoot) } else { $GenDir }) 'gen_heaven_light.ps1') -Encoding UTF8
$cut = ($lightGen | Select-String -Pattern '^# ===== BP_LightBeam' | Select-Object -First 1).LineNumber - 1
. ([ScriptBlock]::Create(($lightGen[1..($cut - 1)] -join "`n")))
$AUDIO = "/Script/CoreUObject.Class'/Script/Engine.AudioComponent'"
$SOUND_BASE = "/Script/CoreUObject.Class'/Script/Engine.SoundBase'"

Reset-Graph 100
$begin = Event 'ReceiveBeginPlay' 0 0
$wait = Delay '0.25' 250 0
$cast = GameInstance 550 0
Connect $begin 'then' $wait 'execute'
Connect $wait 'then' $cast 'execute'
$playing = New-Branch 850 0
$current = GiGet $cast 'BgmAudioComponent' 'object' '' 650 250
(Get-Pin $current 'BgmAudioComponent').Obj = $AUDIO
Connect (Valid $current 'BgmAudioComponent' 800 250) 'ReturnValue' $playing 'Condition'
Connect $cast 'then' $playing 'execute'
# swap the playing one
$setSound = New-Call $AUDIO 'SetSound' $false 1150 -200
Add-Pin $setSound 'self' 'in' 'object' '' $AUDIO
Add-Pin $setSound 'NewSound' 'in' 'object' '' $SOUND_BASE
Connect $current 'BgmAudioComponent' $setSound 'self'
Connect (New-VarGet 'TitleBgm' $null 'object' '' $SOUND_BASE 950 -50) 'TitleBgm' $setSound 'NewSound'
$play = New-Call $AUDIO 'Play' $false 1450 -200
Add-Pin $play 'self' 'in' 'object' '' $AUDIO
Add-Pin $play 'StartTime' 'in' 'real' 'float' $null '0.0'
Connect $current 'BgmAudioComponent' $play 'self'
Connect $playing 'then' $setSound 'execute'
Connect $setSound 'then' $play 'execute'
# or start one
$spawn = New-Call $STATICS 'SpawnSound2D' $false 1150 200
Add-Pin $spawn 'Sound' 'in' 'object' '' $SOUND_BASE
Add-Pin $spawn 'VolumeMultiplier' 'in' 'real' 'float' $null '1.0'
Add-Pin $spawn 'PitchMultiplier' 'in' 'real' 'float' $null '1.0'
Add-Pin $spawn 'StartTime' 'in' 'real' 'float' $null '0.0'
Add-Pin $spawn 'bPersistAcrossLevelTransition' 'in' 'bool' '' $null 'true'
Add-Pin $spawn 'bAutoDestroy' 'in' 'bool' '' $null 'true'
Add-Pin $spawn 'ReturnValue' 'out' 'object' '' $AUDIO
Connect (New-VarGet 'TitleBgm' $null 'object' '' $SOUND_BASE 950 400) 'TitleBgm' $spawn 'Sound'
$keep = GiSet $cast 'BgmAudioComponent' 'object' '' 1500 200
(Get-Pin $keep 'BgmAudioComponent').Obj = $AUDIO; (Get-Pin $keep 'Output_Get').Obj = $AUDIO
Connect $spawn 'ReturnValue' $keep 'BgmAudioComponent'
Connect $playing 'else' $spawn 'execute'
Connect $spawn 'then' $keep 'execute'
# its volume, the game instance's way
$volume = New-Call $GI_CLASS 'UpdateBGMVolum' $false 1900 0
Add-Pin $volume 'self' 'in' 'object' '' $GI_CLASS
Connect $cast $GI_OUT $volume 'self'
Connect $play 'then' $volume 'execute'
Connect $keep 'then' $volume 'execute'
Write-Graph 'BP_TitleBgm_EventGraph.txt'
