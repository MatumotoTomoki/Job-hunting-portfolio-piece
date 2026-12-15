param([string]$OutDir)
# Paste text for WBP_AchievementList: while the list is open over the title, the title's buttons cannot take the
# focus (the user, 2026-12-15: from the last cells a pad press "down" / "right" found no cell, Slate looked over the
# whole screen and gave the focus to the title's buttons under the list - pause / start then happened by A, the
# list seemed stuck; the Grid's navigation Stop did not help).
#   Tick      every WBP_Title -> Hit Test Invisible (out of the hit-test grid: no focus by navigation, no clicks)
#   Destruct  (the list closed, by 戻る or B) every WBP_Title -> Self Hit Test Invisible (UserWidget's default: its
#             buttons work again; the title's own Tick then gives Start the focus)
# Opened from the pause menu there is no WBP_Title: both find nothing and do nothing.
# The array goes straight into Set Visibility's Target (Blueprint calls it on each).
# Output: Scripts/WBP_AchievementList_LockTitle.txt
if (-not $OutDir) { $OutDir = Split-Path $PSScriptRoot }
$src = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'gen_title_pad.ps1'), [Text.Encoding]::UTF8)
$helpers = $src.Substring(0, $src.IndexOf('# ----- Construct'))
$helpers = $helpers.Substring($helpers.IndexOf('$BUTTONS ='))
. ([ScriptBlock]::Create($helpers))
$script:n = 900
$TITLE = "/Script/UMG.WidgetBlueprintGeneratedClass'/Game/ThirdPerson/Blueprints/WBP_Title.WBP_Title_C'"
$VIS = "/Script/CoreUObject.Enum'/Script/UMG.ESlateVisibility'"

function TitlesTo($event, $vis, $y) {
  $find = Call $WBPLIB 'GetAllWidgetsOfClass' 300 $y
  Pin $find 'FoundWidgets' 'out' 'object' $USERWIDGET -container 'Array'
  Pin $find 'WidgetClass' 'in' 'class' $USERWIDGET "obj:$TITLE"
  Pin $find 'TopLevelOnly' 'in' 'bool' '' 'true'
  Chain $event 'then' $find
  $set = Call $WIDGET 'SetVisibility' 750 $y
  Pin $set 'self' 'in' 'object' $WIDGET -extra $TARGET
  Pin $set 'InVisibility' 'in' 'byte' $VIS $vis
  Connect $find 'FoundWidgets' $set 'self'
  Chain $find 'then' $set
}
TitlesTo (Ev 'Tick' 0 0) 'HitTestInvisible' 0
TitlesTo (Ev 'Destruct' 0 300) 'SelfHitTestInvisible' 300

$text = ($script:nodes.Values | ForEach-Object { Format-Node $_ }) -join "`r`n"
$out = Join-Path $OutDir 'WBP_AchievementList_LockTitle.txt'
[IO.File]::WriteAllText($out, $text + "`r`n", (New-Object Text.UTF8Encoding $false))
"{0}: {1} nodes" -f $out, $script:nodes.Count
