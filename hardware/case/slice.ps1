param(
  [string]$Version = "v1.1.0",
  [Parameter(Mandatory = $true)][string]$Machine,   # e.g. "Bambu Lab P1S 0.4 nozzle"
  [Parameter(Mandatory = $true)][string]$Filament,  # e.g. "Bambu PLA Basic"
  [string]$Process = "0.20mm Standard",
  [string]$Studio  = "C:\Program Files\Bambu Studio\bambu-studio.exe"
)

# Bambu Studio's CLI needs a configured machine, filament and process preset. It has none until
# you have added a printer in the GUI once; preset names must match what the GUI shows exactly.
$ErrorActionPreference = "Continue"
Set-Location $PSScriptRoot

$rel = "releases\$Version"
if (-not (Test-Path "$rel\3mf")) { throw "no geometry at $rel - run build.ps1 -Version $Version first" }
New-Item -ItemType Directory -Force -Path "$rel\gcode" | Out-Null

foreach ($p in @("front", "back")) {
  & $Studio --slice 0 `
            --load-settings "machine:$Machine;process:$Process" `
            --load-filaments "$Filament" `
            --outputdir (Resolve-Path "$rel\gcode") `
            "$rel\3mf\bmo_case_$p.3mf" 2>&1 |
    Out-File -FilePath "$rel\logs\slice-$p.log" -Encoding utf8
  if ($LASTEXITCODE -ne 0) { Write-Error "slicing failed for $p - see $rel\logs\slice-$p.log" }
}

Get-ChildItem "$rel\gcode\*" -ErrorAction SilentlyContinue | Select-Object Name, Length
