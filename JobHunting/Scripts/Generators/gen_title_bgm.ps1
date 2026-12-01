param([string]$OutDir)
# Paste text for BP_TitleBgm (setup_title_bgm.py, 2026-11-29): Begin Play -> unpause the game -> Delay 0.25 ->
#   Cast To BP_MyGameInstance -> BgmAudioComponent valid? yes: Stop it -> (either way) SpawnSound2D(TitleBgm,
#   persisting across levels) -> BgmAudioComponent = it -> UpdateBGMVolum (the game instance's: BGM Volume x Master
#   Volume onto BgmAudioComponent).
# (2026-11-29) A fresh one every time: the one carried over from an area is the controller's crossfade player, faded
#   (AdjustVolume) and paused by its height BGM tick; swapping its sound in place stayed silent after a clear. The
#   clear screen leaves the game paused, so the title unpauses it first.
if (-not $OutDir) { throw 'OutDir is required' }
$lightGen = Get-Content -LiteralPath (Join-Path $(if ($PSScriptRoot) { ($GenDir = $PSScriptRoot) } else { $GenDir }) 'gen_heaven_light.ps1') -Encoding UTF8
$cut = ($lightGen | Select-String -Pattern '^# ===== BP_LightBeam' | Select-Object -First 1).LineNumber - 1
. ([ScriptBlock]::Create(($lightGen[1..($cut - 1)] -join "`n")))
$AUDIO = "/Script/CoreUObject.Class'/Script/Engine.AudioComponent'"
$SOUND_BASE = "/Script/CoreUObject.Class'/Script/Engine.SoundBase'"

Reset-Graph 100
$begin = Event 'ReceiveBeginPlay' 0 0
$unpauseGame = New-Call $STATICS 'SetGamePaused' $false 250 0
Add-Pin $unpauseGame 'bPaused' 'in' 'bool' '' $null 'false'
Add-Pin $unpauseGame 'ReturnValue' 'out' 'bool'
$wait = Delay '0.25' 550 0
$cast = GameInstance 850 0
Connect $begin 'then' $unpauseGame 'execute'
Connect $unpauseGame 'then' $wait 'execute'
Connect $wait 'then' $cast 'execute'
$playing = New-Branch 1150 0
$current = GiGet $cast 'BgmAudioComponent' 'object' '' 950 250
(Get-Pin $current 'BgmAudioComponent').Obj = $AUDIO
Connect (Valid $current 'BgmAudioComponent' 1100 250) 'ReturnValue' $playing 'Condition'
# (2026-12-01) the title is a new run: the checkpoint flags kept for the last one are forgotten.
$clearKept = @()
$kx = 850
foreach ($kept in 'KeptFlags', 'KeptBrokenFlags', 'KeptActiveFlag') {
  $clearKept += GiSet $cast $kept 'string' '' $kx 600 ''
  $kx += 300
}
Connect $cast 'then' $clearKept[0] 'execute'
Chain $clearKept
Connect $clearKept[-1] 'then' $playing 'execute'
# the old one stopped
$stop = New-Call $AUDIO 'Stop' $false 1450 -200
Add-Pin $stop 'self' 'in' 'object' '' $AUDIO
Connect $current 'BgmAudioComponent' $stop 'self'
Connect $playing 'then' $stop 'execute'
# a fresh one
$spawn = New-Call $STATICS 'SpawnSound2D' $false 1750 0
Add-Pin $spawn 'Sound' 'in' 'object' '' $SOUND_BASE
Add-Pin $spawn 'VolumeMultiplier' 'in' 'real' 'float' $null '1.0'
Add-Pin $spawn 'PitchMultiplier' 'in' 'real' 'float' $null '1.0'
Add-Pin $spawn 'StartTime' 'in' 'real' 'float' $null '0.0'
Add-Pin $spawn 'bPersistAcrossLevelTransition' 'in' 'bool' '' $null 'true'
Add-Pin $spawn 'bAutoDestroy' 'in' 'bool' '' $null 'true'
Add-Pin $spawn 'ReturnValue' 'out' 'object' '' $AUDIO
Connect (New-VarGet 'TitleBgm' $null 'object' '' $SOUND_BASE 1550 250) 'TitleBgm' $spawn 'Sound'
Connect $stop 'then' $spawn 'execute'
Connect $playing 'else' $spawn 'execute'
$keep = GiSet $cast 'BgmAudioComponent' 'object' '' 2100 0
(Get-Pin $keep 'BgmAudioComponent').Obj = $AUDIO; (Get-Pin $keep 'Output_Get').Obj = $AUDIO
Connect $spawn 'ReturnValue' $keep 'BgmAudioComponent'
Connect $spawn 'then' $keep 'execute'
# its volume, the game instance's way
$volume = New-Call $GI_CLASS 'UpdateBGMVolum' $false 2450 0
Add-Pin $volume 'self' 'in' 'object' '' $GI_CLASS
Connect $cast $GI_OUT $volume 'self'
Connect $keep 'then' $volume 'execute'
Write-Graph 'BP_TitleBgm_EventGraph.txt'
