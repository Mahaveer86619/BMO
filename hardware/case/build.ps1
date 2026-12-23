param(
  [string]$Version  = "v1.1.0",
  [string]$OpenScad = "C:\Program Files\OpenSCAD\openscad.exe"
)

# Must stay "Continue": openscad writes its normal progress to stderr, and with "Stop"
# the 2>&1 redirect turns that into a terminating error on a successful render.
$ErrorActionPreference = "Continue"
Set-Location $PSScriptRoot

$rel = "releases\$Version"
foreach ($d in @("$rel\source", "$rel\stl", "$rel\3mf", "$rel\gcode", "$rel\logs")) {
  New-Item -ItemType Directory -Force -Path $d | Out-Null
}

$layout = python -I tools\check_layout.py bmo_case.scad 2>&1 | Out-String
$layout | Write-Host
if ($LASTEXITCODE -ne 0) { Write-Error "layout check failed; nothing exported"; exit 1 }

$shells = @("front", "back")
$press  = @("bezel", "dpad", "btn", "tri")

$report = @()
foreach ($p in ($shells + $press)) {
  foreach ($fmt in @(@("stl", "binstl"), @("3mf", "3mf"))) {
    $out = "$rel\$($fmt[0])\bmo_case_$p.$($fmt[0])"
    & $OpenScad -o $out --export-format $fmt[1] -D "part=\`"$p\`"" bmo_case.scad 2>&1 |
      Out-File -FilePath "$rel\logs\$p-$($fmt[0]).log" -Encoding utf8
    if ($LASTEXITCODE -ne 0) { Write-Error "openscad exited $LASTEXITCODE for $p/$($fmt[0])" }
  }
  $vol = (Select-String -Path "$rel\logs\$p-stl.log" -Pattern "Volumes:").Line
  $bod = python -I tools\stl_bodies.py "$rel\stl\bmo_case_$p.stl" 2>&1 | Select-Object -First 1
  $report += "  [$p] $($vol.Trim())  |  $bod"
}
$report += "  (btn is printed twice - BMO has two round buttons)"
$report | Write-Host

$manifest = @"
# BMO case $Version

Generated $(Get-Date -Format "yyyy-MM-dd HH:mm") from ``bmo_case.scad`` (snapshot in ``source/``).

## Verification

``````
$($layout.Trim())

$($report -join "`n")
``````

Both shells must report 2 CGAL volumes and 1 body. A higher count means a mount detached from the
shell or a sealed void was created, and the files must not be printed.

## Contents

| Folder | What |
|---|---|
| ``source/`` | Frozen copy of the ``.scad`` this release was built from |
| ``stl/`` | Binary STL, one per shell — import these if your slicer prefers STL |
| ``3mf/`` | 3MF, same geometry with units embedded — preferred for Bambu Studio |
| ``gcode/`` | Sliced output. Not generated automatically: needs your printer and filament profile |
| ``logs/`` | Raw OpenSCAD render logs |

## Printing

Front plate face down, back shell rotated 180° about X so the flat back wall is on the bed.
No supports. 0.2 mm layers, 3 walls, 20 % infill (35 % for stiffer screw bosses).
"@
$manifest | Out-File -FilePath "$rel\BUILD.md" -Encoding utf8

Copy-Item bmo_case.scad "$rel\source\bmo_case.scad" -Force

Get-ChildItem "$rel\stl\*", "$rel\3mf\*" | Select-Object Name, Length
Write-Host "`nReleased to $rel"
