# The jump power-up's effect (the user, 2026-12-07): the double-jump item's StatUp (orange: ground glow, rising band,
# chevrons, sparks) recoloured yellow, everything else the same.
#   SourceArt/Effects/StatUp/StatUp.efkproj        the original's project, copied in from Effekseer160Win\MyEffects
#                                                  (only the .efk was in the repo)
#   SourceArt/Effects/StatUp/StatUpYellow.efkproj  + .efk  the yellow copy
#   powershell -File build_statup_yellow_effect.ps1 [-Effekseer <path to Effekseer.exe>]
param([string]$Effekseer = (Join-Path $env:USERPROFILE 'Desktop\Effekseer160Win\Effekseer160Win\Tool\Effekseer.exe'))
$ErrorActionPreference = 'Stop'
$out = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\SourceArt\Effects\StatUp'))
$original = Join-Path $out 'StatUp.efkproj'
if (-not (Test-Path $original)) {
  Copy-Item (Join-Path $env:USERPROFILE 'Desktop\Effekseer160Win\MyEffects\StatUp\StatUp.efkproj') $original
}
$text = [IO.File]::ReadAllText($original, [Text.Encoding]::UTF8)

# Each colour block of the original (R left out = 255) -> its yellow, alpha kept.
$swaps = [ordered]@{
  '<CenterColor_Fixed>\s*<G>140</G>\s*<B>60</B>\s*</CenterColor_Fixed>'               = '<CenterColor_Fixed><R>255</R><G>225</G><B>40</B></CenterColor_Fixed>'              # GroundGlow
  '<CenterColor_Fixed>\s*<G>120</G>\s*<B>50</B>\s*<A>170</A>\s*</CenterColor_Fixed>'   = '<CenterColor_Fixed><R>255</R><G>215</G><B>30</B><A>170</A></CenterColor_Fixed>'    # RiseBand
  '<ColorAll_Fixed>\s*<G>135</G>\s*<B>55</B>\s*<A>255</A>\s*</ColorAll_Fixed>'         = '<ColorAll_Fixed><R>255</R><G>220</G><B>35</B><A>255</A></ColorAll_Fixed>'          # Arrow
  '<ColorAll_Fixed>\s*<G>190</G>\s*<B>110</B>\s*<A>255</A>\s*</ColorAll_Fixed>'        = '<ColorAll_Fixed><R>255</R><G>245</G><B>130</B><A>255</A></ColorAll_Fixed>'         # Spark
}
foreach ($k in $swaps.Keys) {
  $n = [regex]::Matches($text, $k).Count
  if ($n -ne 1) { throw "colour block found $n times: $k" }
  $text = [regex]::Replace($text, $k, $swaps[$k])
}
$project = Join-Path $out 'StatUpYellow.efkproj'
[IO.File]::WriteAllText($project, $text, [Text.UTF8Encoding]::new($true))

$efk = Join-Path $out 'StatUpYellow.efk'
Remove-Item $efk -ErrorAction SilentlyContinue
$p = Start-Process $Effekseer -ArgumentList '-cui', '-in', "`"$project`"", '-e', "`"$efk`"" -PassThru -Wait -WindowStyle Hidden
if ($p.ExitCode -ne 0 -or -not (Test-Path $efk)) { throw "Effekseer export failed ($($p.ExitCode))" }
"StatUpYellow.efk : $((Get-Item $efk).Length) bytes"
