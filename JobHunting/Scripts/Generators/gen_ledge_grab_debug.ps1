param([string]$OutDir)
# Temporary debug paste for the ledge grab fix (2026-12-09: hanging from a falling floor rode it down): prints, every
# tick while following, the grabbed component's owner / name and whether its collision is on. The user wires it after
# the follow chain's last node (Set ClimbTarget) and removes it afterwards. Output: Character_LedgeDebug.txt.
if (-not $OutDir) { throw 'OutDir is required' }
$GenDir = if ($PSScriptRoot) { $PSScriptRoot } else { $GenDir }
$defs = Get-Content -LiteralPath (Join-Path $GenDir 'gen_hell_cage.ps1') -Encoding UTF8 | Select-Object -Skip 10 -First 172
. ([ScriptBlock]::Create(($defs -join "`n")))
$SCENE = "/Script/CoreUObject.Class'/Script/Engine.SceneComponent'"
$COMPONENT = "/Script/CoreUObject.Class'/Script/Engine.ActorComponent'"
$OBJ = "/Script/CoreUObject.Class'/Script/CoreUObject.Object'"

Reset-Graph 7900
function Str($a, $aPin, $b, $bPin, $bText, [double]$x, [double]$y) {
  $n = New-Call $STRINGS 'Concat_StrStr' $true $x $y
  Add-Pin $n 'A' 'in' 'string'; Add-Pin $n 'B' 'in' 'string'; Add-Pin $n 'ReturnValue' 'out' 'string'
  foreach ($p in 'A', 'B') { (Get-Pin $n $p) | Add-Member -NotePropertyName ConstRef -NotePropertyValue $true }
  Connect $a $aPin $n 'A'
  if ($b) { Connect $b $bPin $n 'B' } else { (Get-Pin $n 'B').Default = $bText }
  return $n
}
$comp = New-VarGet 'GrabComponent' $null 'object' '' $PRIMITIVE 0 300
$owner = New-Call $COMPONENT 'GetOwner' $true 250 250
Add-Pin $owner 'self' 'in' 'object' '' $COMPONENT; Add-Pin $owner 'ReturnValue' 'out' 'object' '' $ACTOR
Connect $comp 'GrabComponent' $owner 'self'
$ownerName = New-Call $SYSTEM 'GetDisplayName' $true 500 250
Add-Pin $ownerName 'Object' 'in' 'object' '' $OBJ; Add-Pin $ownerName 'ReturnValue' 'out' 'string'
Connect $owner 'ReturnValue' $ownerName 'Object'
$compName = New-Call $SYSTEM 'GetDisplayName' $true 500 400
Add-Pin $compName 'Object' 'in' 'object' '' $OBJ; Add-Pin $compName 'ReturnValue' 'out' 'string'
Connect $comp 'GrabComponent' $compName 'Object'
$on = New-Call $SCENE 'IsCollisionEnabled' $true 500 550
Add-Pin $on 'self' 'in' 'object' '' $SCENE; Add-Pin $on 'ReturnValue' 'out' 'bool'
Connect $comp 'GrabComponent' $on 'self'
$onText = New-Call $STRINGS 'Conv_BoolToString' $true 750 550
Add-Pin $onText 'InBool' 'in' 'bool'; Add-Pin $onText 'ReturnValue' 'out' 'string'
Connect $on 'ReturnValue' $onText 'InBool'
$s1 = Str $ownerName 'ReturnValue' $null $null ' / ' 750 250
$s2 = Str $s1 'ReturnValue' $compName 'ReturnValue' $null 950 300
$s3 = Str $s2 'ReturnValue' $null $null '  collision: ' 1150 350
$s4 = Str $s3 'ReturnValue' $onText 'ReturnValue' $null 1350 450
$print = New-Call $SYSTEM 'PrintString' $false 1600 0
Add-Pin $print 'InString' 'in' 'string'
Add-Pin $print 'bPrintToScreen' 'in' 'bool' '' $null 'true'
Add-Pin $print 'bPrintToLog' 'in' 'bool' '' $null 'true'
Add-Pin $print 'Duration' 'in' 'real' 'float' $null '0.0'
(Get-Pin $print 'InString') | Add-Member -NotePropertyName ConstRef -NotePropertyValue $true
Connect $s4 'ReturnValue' $print 'InString'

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
$text = $sb.ToString()
if ($text.Contains('@{')) { throw 'a node object leaked into a pin' }
[IO.File]::WriteAllText((Join-Path (Resolve-Path -LiteralPath $OutDir).Path 'Character_LedgeDebug.txt'), $text, [Text.UTF8Encoding]::new($false))
"Character_LedgeDebug.txt : $($script:nodes.Count) nodes"
