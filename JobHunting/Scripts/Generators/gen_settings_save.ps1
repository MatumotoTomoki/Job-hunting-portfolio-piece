param([string]$OutDir)
# The new pause menu, step 5 (the user, 2026-12-04): the settings (Master / BGM / SE Volume, CameraLevel, AutoGrab on
# BP_MyGameInstance) are kept in their own save slot "Settings" (BP_SettingsSave, setup_settings_save.py) and come back
# at the next start.
#   GI_LoadSettings.txt          body of the GI function LoadSettings: if the slot exists, its five values go into the
#                                game instance. (No UpdateBGMVolum: it runs before the BGM starts, and the BGM's start
#                                reads BGM Volume x Master Volume itself.)
#   GI_SaveSettings.txt          body of the GI function SaveSettings: a new BP_SettingsSave with the five values,
#                                written to the slot.
#   GI_SettingsEvents.txt        for the GI event graph: Event Shutdown -> SaveSettings (catches the title screen's
#                                settings too), and a LoadSettings call the user puts right after Event Init, before
#                                the BGM starts.
#   WBP_PauseMenu_SaveOnClose.txt  for WBP_PauseMenu: Event Destruct -> SaveSettings. The menu is removed whenever it
#                                closes (resume, title, quit, reset), so one save per visit, not one per key press.
# Each body's first node is wired from the function's entry by hand (paste text cannot link to it).
if (-not $OutDir) { throw 'OutDir is required' }
$GenDir = if ($PSScriptRoot) { $PSScriptRoot } else { $GenDir }
$defs = Get-Content -LiteralPath (Join-Path $GenDir 'gen_hell_cage.ps1') -Encoding UTF8 | Select-Object -Skip 10 -First 172
. ([ScriptBlock]::Create(($defs -join "`n")))

# Const-ref pins and a class pin's chosen class (as gen_achievements.ps1).
function Format-Pin($p) {
  $obj = if ($p.Obj) { "`"$($p.Obj)`"" } else { 'None' }
  $ref = if ($p.PSObject.Properties['ConstRef'] -and $p.ConstRef) { 'True' } else { 'False' }
  $s = "PinId=$($p.Id),PinName=`"$($p.Name)`","
  if ($p.Dir -eq 'out') { $s += 'Direction="EGPD_Output",' }
  $s += "PinType.PinCategory=`"$($p.Cat)`",PinType.PinSubCategory=`"$($p.Sub)`",PinType.PinSubCategoryObject=$obj,PinType.PinSubCategoryMemberReference=(),PinType.PinValueType=(),PinType.ContainerType=$($p.Container),PinType.bIsReference=$ref,PinType.bIsConst=$ref,PinType.bIsWeakPointer=False,PinType.bIsUObjectWrapper=False,PinType.bSerializeAsSinglePrecisionFloat=False,"
  if ($null -ne $p.Default) { $s += "DefaultValue=`"$($p.Default)`"," }
  if ($p.PSObject.Properties['DefaultObject']) { $s += "DefaultObject=`"$($p.DefaultObject)`"," }
  if ($p.Links.Count) { $s += 'LinkedTo=(' + (($p.Links | ForEach-Object { "$_," }) -join '') + '),' }
  $s += 'PersistentGuid=00000000000000000000000000000000,bHidden=False,bNotConnectable=False,bDefaultValueIsReadOnly=False,bDefaultValueIsIgnored=False,bAdvancedView=False,bOrphanedPin=False,'
  return "   CustomProperties Pin ($s)"
}

$SAVEGAME = "/Script/CoreUObject.Class'/Script/Engine.SaveGame'"
$SAVE_CLASS = "/Script/Engine.BlueprintGeneratedClass'/Game/ThirdPerson/Blueprints/BP_SettingsSave.BP_SettingsSave_C'"
$SAVE_PATH = '/Game/ThirdPerson/Blueprints/BP_SettingsSave.BP_SettingsSave_C'
$SAVE_OUT = 'AsBP Settings Save'
$SLOT = 'Settings'
$USER_WIDGET = "/Script/CoreUObject.Class'/Script/UMG.UserWidget'"
# game instance variable, save variable, category, subcategory
$FIELDS = @(
  @('Master Volume', 'MasterVolume', 'real', 'double'),
  @('BGM Volume', 'BgmVolume', 'real', 'double'),
  @('SE Volume', 'SeVolume', 'real', 'double'),
  @('CameraLevel', 'CameraLevel', 'int', ''),
  @('AutoGrab', 'AutoGrab', 'bool', '')
)

function ConstRef($node, [string[]]$names) { foreach ($name in $names) { (Get-Pin $node $name) | Add-Member -NotePropertyName ConstRef -NotePropertyValue $true -Force } }
function Slot($func, [bool]$pure, [double]$x, [double]$y) {
  $n = New-Call $STATICS $func $pure $x $y
  Add-Pin $n 'SlotName' 'in' 'string' '' $null $SLOT
  Add-Pin $n 'UserIndex' 'in' 'int' '' $null '0'
  ConstRef $n 'SlotName'
  return $n
}
function SaveCast([double]$x, [double]$y) {
  $n = New-Node '/Script/BlueprintGraph.K2Node_DynamicCast' @("TargetType=`"$SAVE_CLASS`"") $x $y
  Add-Exec $n
  Add-Pin $n 'CastFailed' 'out' 'exec'
  Add-Pin $n 'Object' 'in' 'object' '' $OBJECT
  Add-Pin $n $SAVE_OUT 'out' 'object' '' $SAVE_CLASS
  Add-Pin $n 'bSuccess' 'out' 'bool'
  return $n
}
function SetVar($name, $owner, $cat, $sub, [double]$x, [double]$y) {
  $n = New-VarSet $name $owner $cat $null $x $y
  (Get-Pin $n $name).Sub = $sub; (Get-Pin $n 'Output_Get').Sub = $sub
  return $n
}
function SelfCall($func, [double]$x, [double]$y) {
  $n = New-Node '/Script/BlueprintGraph.K2Node_CallFunction' @("FunctionReference=(MemberName=`"$func`",bSelfContext=True)") $x $y
  Add-Exec $n
  return $n
}
function WidgetEvent($name, [double]$x, [double]$y) {
  $n = New-Node '/Script/BlueprintGraph.K2Node_Event' @("EventReference=(MemberParent=`"$USER_WIDGET`",MemberName=`"$name`")", 'bOverrideFunction=True') $x $y
  Add-Pin $n 'then' 'out' 'exec'
  return $n
}
# Write-Graph, except that the nodes in $loose may have an unfed exec input (wired by hand).
function Write-Out($file, [object[]]$loose = @()) {
  $sb = [System.Text.StringBuilder]::new()
  foreach ($n in $script:nodes) {
    [void]$sb.AppendLine("Begin Object Class=$($n.Class) Name=`"$($n.Name)`"")
    foreach ($prop in $n.Props) { [void]$sb.AppendLine("   $prop") }
    [void]$sb.AppendLine("   NodePosX=$([int]$n.X)")
    [void]$sb.AppendLine("   NodePosY=$([int]$n.Y)")
    [void]$sb.AppendLine("   NodeGuid=$([guid]::NewGuid().ToString('N').ToUpper())")
    foreach ($p in $n.Pins) { [void]$sb.AppendLine((Format-Pin $p)) }
    [void]$sb.AppendLine('End Object')
  }
  $text = $sb.ToString()
  if ($text.Contains('@{')) { throw "$file : a node object leaked into a pin" }
  $names = [regex]::Matches($text, '(?m)^Begin Object Class=\S+ Name="(\w+)"') | ForEach-Object { $_.Groups[1].Value }
  if (($names | Sort-Object -Unique).Count -ne $names.Count) { throw "$file : duplicate node names" }
  foreach ($m in [regex]::Matches($text, 'LinkedTo=\(([^)]*)\)')) {
    foreach ($link in ($m.Groups[1].Value -split ',' | Where-Object { $_ })) {
      if ($names -notcontains ($link -split ' ')[0]) { throw "$file : dangling link $link" }
    }
  }
  foreach ($n in $script:nodes) {
    foreach ($p in $n.Pins) {
      if ($p.Cat -eq 'exec' -and $p.Dir -eq 'out' -and $p.Links.Count -gt 1) { throw "$file : exec output with several links: $($n.Name).$($p.Name)" }
      if ($p.Cat -eq 'exec' -and $p.Dir -eq 'in' -and $p.Links.Count -eq 0 -and $loose -notcontains $n) { throw "$file : unreached node $($n.Name)" }
    }
  }
  [IO.File]::WriteAllText((Join-Path (Resolve-Path -LiteralPath $OutDir).Path $file), $text, [Text.UTF8Encoding]::new($false))
  "$file : $($names.Count) nodes"
}

# ===== LoadSettings ==========================================================================================
Reset-Graph 100
$exists = Slot 'DoesSaveGameExist' $false 300 0
Add-Pin $exists 'ReturnValue' 'out' 'bool'
$hasSave = New-Branch 650 0
Connect $exists 'then' $hasSave 'execute'
Connect $exists 'ReturnValue' $hasSave 'Condition'
$load = Slot 'LoadGameFromSlot' $false 950 0
Add-Pin $load 'ReturnValue' 'out' 'object' '' $SAVEGAME
Connect $hasSave 'then' $load 'execute'
$cast = SaveCast 1300 0
Connect $load 'then' $cast 'execute'
Connect $load 'ReturnValue' $cast 'Object'
$chain = @()
$x = 1650
foreach ($f in $FIELDS) {
  $set = SetVar $f[0] $null $f[2] $f[3] $x 0
  $get = New-VarGet $f[1] $SAVE_CLASS $f[2] $f[3] $null ($x - 200) 250
  Connect $cast $SAVE_OUT $get 'self'
  Connect $get $f[1] $set $f[0]
  $chain += $set; $x += 350
}
Connect $cast 'then' $chain[0] 'execute'
Chain $chain
Write-Out 'GI_LoadSettings.txt' @($exists)

# ===== SaveSettings ==========================================================================================
Reset-Graph 300
$create = New-Call $STATICS 'CreateSaveGameObject' $false 300 0
Add-Pin $create 'SaveGameClass' 'in' 'class' '' $SAVEGAME
(Get-Pin $create 'SaveGameClass') | Add-Member -NotePropertyName DefaultObject -NotePropertyValue $SAVE_PATH
Add-Pin $create 'ReturnValue' 'out' 'object' '' $SAVEGAME
$cast = SaveCast 650 0
Connect $create 'then' $cast 'execute'
Connect $create 'ReturnValue' $cast 'Object'
$chain = @()
$x = 1000
foreach ($f in $FIELDS) {
  $set = SetVar $f[1] $SAVE_CLASS $f[2] $f[3] $x 0
  Connect $cast $SAVE_OUT $set 'self'
  Connect (New-VarGet $f[0] $null $f[2] $f[3] $null ($x - 200) 300) $f[0] $set $f[1]
  $chain += $set; $x += 350
}
$write = New-Call $STATICS 'SaveGameToSlot' $false $x 0
Add-Pin $write 'SaveGameObject' 'in' 'object' '' $SAVEGAME
Add-Pin $write 'SlotName' 'in' 'string' '' $null $SLOT
Add-Pin $write 'UserIndex' 'in' 'int' '' $null '0'
Add-Pin $write 'ReturnValue' 'out' 'bool'
ConstRef $write 'SlotName'
Connect $cast $SAVE_OUT $write 'SaveGameObject'
$chain += $write
Connect $cast 'then' $chain[0] 'execute'
Chain $chain
Write-Out 'GI_SaveSettings.txt' @($create)

# ===== GI event graph: Shutdown -> SaveSettings; LoadSettings for after Event Init ==============================
Reset-Graph 500
$shutdown = New-Node '/Script/BlueprintGraph.K2Node_Event' @("EventReference=(MemberParent=`"$GAMEINST`",MemberName=`"ReceiveShutdown`")", 'bOverrideFunction=True') 0 -600
Add-Pin $shutdown 'then' 'out' 'exec'
$saveCall = SelfCall 'SaveSettings' 300 -600
Connect $shutdown 'then' $saveCall 'execute'
$loadCall = SelfCall 'LoadSettings' 300 -350
Write-Out 'GI_SettingsEvents.txt' @($loadCall)

# ===== WBP_PauseMenu: Destruct -> SaveSettings ===============================================================
Reset-Graph 9500
$destruct = WidgetEvent 'Destruct' 0 14000
$giCast = GameInstance 300 14000
Connect $destruct 'then' $giCast 'execute'
$menuSave = New-Call $GI_CLASS 'SaveSettings' $false 650 14000
Add-Pin $menuSave 'self' 'in' 'object' '' $GI_CLASS
Connect $giCast $GI_OUT $menuSave 'self'
Connect $giCast 'then' $menuSave 'execute'
Write-Out 'WBP_PauseMenu_SaveOnClose.txt'
