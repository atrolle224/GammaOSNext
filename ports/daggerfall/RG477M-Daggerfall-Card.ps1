# RG477M-Daggerfall-Card.ps1: puts the Daggerfall card for Daijishou on the RG477M over USB:
# the platform file and cover picture in Download, and ROMs\daggerfall (with Daggerfall.port)
# on the SD card next to the other systems' folders.

$ErrorActionPreference = "Stop"
$Card = Join-Path $PSScriptRoot "Daggerfall card"
Start-Transcript -Path "C:\Daggerfall477M\RG477M-Daggerfall-Card-log.txt" -Force | Out-Null
$shell = New-Object -ComObject Shell.Application

function Child($folder, $name) {
    foreach ($item in $folder.Items()) {
        if ($item.IsFolder -and $item.Name -eq $name) { return $item.GetFolder }
    }
    return $null
}

$device = $shell.NameSpace(17).Items() | Where-Object { $_.Path -match '\\\\\?\\usb' -or $_.Name -match '477' } |
    Sort-Object { $_.Name -notmatch '477' } | Select-Object -First 1
if (-not $device) { Write-Host "No RG477M found (plugged in, File transfer?)."; Stop-Transcript | Out-Null; exit 1 }
$internal = $null; $sd = $null
foreach ($storage in $device.GetFolder.Items()) {
    $folder = $storage.GetFolder
    if (-not $folder) { continue }
    if (Child $folder "Android") { if (Child $folder "Download") { $internal = $folder } }
    if ((Child $folder "ROMs") -and -not (Child $folder "Download")) { $sd = $folder; Write-Host "SD card: $($storage.Name)" }
}
if (-not $internal) { Write-Host "The RG477M's internal storage wasn't found."; Stop-Transcript | Out-Null; exit 1 }
if (-not $sd) { $sd = $internal; Write-Host "No SD card with a ROMs folder: using internal storage." }

$download = Child $internal "Download"
foreach ($name in "Port - The Elder Scrolls II Daggerfall.json", "Daggerfall cover.png") {
    if ($download.Items() | Where-Object { $_.Name -eq $name }) { Write-Host "  Download\$name (already there)"; continue }
    $download.CopyHere((Join-Path $Card $name), 4 + 16 + 512 + 1024)
    Write-Host "  Download\$name"
}

$roms = Child $sd "ROMs"
if (-not $roms) { $sd.NewFolder("ROMs"); Start-Sleep -Seconds 3; $roms = Child $sd "ROMs" }
if (Child $roms "daggerfall") { Write-Host "  ROMs\daggerfall (already there)" }
else {
    $roms.CopyHere((Join-Path $Card "ROMs\daggerfall"), 4 + 16 + 512 + 1024)
    Write-Host "  ROMs\daggerfall"
}
# the copies run inside this process: give them time to finish
Start-Sleep -Seconds 20
Write-Host "Done."
Stop-Transcript | Out-Null
