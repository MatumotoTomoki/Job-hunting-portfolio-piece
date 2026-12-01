param([string]$OutDir, [switch]$Again)
# -Again (2026-11-29): the "onceagain" button the same way, to LV_Area1_Ruins (it opened the old Lvl_ThirdPerson):
#   GameClear_PlayAgain.txt, wired from OnClicked (onceagain).then in place of its RemoveFromParent -> OpenLevel.
# Paste text for WBP_GameClear's "return" button (2026-11-29): it only laid WBP_Title over the paused level, so LV_Title
# never started (no title BGM, the cleared area still loaded underneath). Now, like the pause menu's タイトル row:
#   Cast To BP_MyGameInstance -> SnapshotLevel = None (a new game snapshots again) -> unpause -> OpenLevel LV_Title.
# Wire: OnClicked (return).then -> this Cast (in place of its RemoveFromParent -> Create WBP_Title -> Add to Viewport,
# which are deleted). Output: Scripts/GameClear_ReturnTitle.txt.
if (-not $OutDir) { throw 'OutDir is required' }
$lightGen = Get-Content -LiteralPath (Join-Path $(if ($PSScriptRoot) { ($GenDir = $PSScriptRoot) } else { $GenDir }) 'gen_heaven_light.ps1') -Encoding UTF8
$cut = ($lightGen | Select-String -Pattern '^# ===== BP_LightBeam' | Select-Object -First 1).LineNumber - 1
. ([ScriptBlock]::Create(($lightGen[1..($cut - 1)] -join "`n")))

Reset-Graph 100
$cast = GameInstance 250 0
$clear = GiSet $cast 'SnapshotLevel' 'name' '' 550 0 'None'
Connect $cast 'then' $clear 'execute'
$unpause = New-Call $STATICS 'SetGamePaused' $false 850 0
Add-Pin $unpause 'bPaused' 'in' 'bool' '' $null 'false'
Add-Pin $unpause 'ReturnValue' 'out' 'bool'
# (2026-12-01) もう一度 is a new run: the checkpoint flags kept for the last one are forgotten (the title does it too).
$last = $clear
if ($Again) {
  $kx = 550
  foreach ($kept in 'KeptFlags', 'KeptBrokenFlags', 'KeptActiveFlag') {
    $n = GiSet $cast $kept 'string' '' $kx 300 ''
    Connect $last 'then' $n 'execute'
    $last = $n; $kx += 300
  }
}
Connect $last 'then' $unpause 'execute'
Connect $cast 'CastFailed' $unpause 'execute'
$open = OpenLevel 1150 0
(Get-Pin $open 'LevelName').Default = $(if ($Again) { 'LV_Area1_Ruins' } else { 'LV_Title' })
Connect $unpause 'then' $open 'execute'
# Written without Write-Graph's checks: the Cast's exec input is left for the user to wire.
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
$file = if ($Again) { 'GameClear_PlayAgain.txt' } else { 'GameClear_ReturnTitle.txt' }
$out = Join-Path (Resolve-Path -LiteralPath $OutDir).Path $file
[IO.File]::WriteAllText($out, $sb.ToString(), [Text.UTF8Encoding]::new($false))
"$file : $($script:nodes.Count) nodes"
