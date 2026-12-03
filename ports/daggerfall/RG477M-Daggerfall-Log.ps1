# RG477M-Daggerfall-Log.ps1: copies Daggerfall Unity 477M's logs (Player.log, Player-prev.log) from
# the RG477M, plugged in on File transfer, to C:\Daggerfall477M\logs.
#
# Run it in PowerShell:
#   powershell -ExecutionPolicy Bypass -File .\RG477M-Daggerfall-Log.ps1

param([string]$Out = "C:\Daggerfall477M\logs")

$Package = "net.dfworkshop.dfu.rg477m"
$shell = New-Object -ComObject Shell.Application

function Child($folder, $name) {
    foreach ($item in $folder.Items()) {
        if ($item.Name -eq $name) { return $item }
    }
    return $null
}

New-Item -ItemType Directory -Force $Out | Out-Null
Get-ChildItem $Out -File | Remove-Item -Force
Start-Transcript -Path (Join-Path (Split-Path $Out) "RG477M-Daggerfall-Log-run.txt") -Force | Out-Null
$found = $null
# only USB (MTP) devices: other shell items can hang when opened
foreach ($device in $shell.NameSpace(17).Items() | Where-Object { $_.Path -match '\\\\\?\\usb' -or $_.Name -match '477' }) {
    foreach ($storage in $device.GetFolder.Items()) {
        $folder = $storage.GetFolder
        foreach ($name in "Android", "data", $Package, "files", "DaggerfallUnity") {
            if ($folder) { $item = Child $folder $name; $folder = if ($item) { $item.GetFolder } else { $null } }
        }
        if ($folder) { $found = $folder; break }
    }
    if ($found) { break }
}
if (-not $found) { Write-Host "The RG477M's Daggerfall Unity folder wasn't found (plugged in, File transfer?)."; Stop-Transcript | Out-Null; exit 1 }

$target = $shell.NameSpace($Out)
foreach ($item in $found.Items()) {
    Write-Host "  on the device: $($item.Name) $($item.Size)"
}
foreach ($item in $found.Items()) {
    if (-not $item.IsFolder) {
        Write-Host "  $($item.Name)"
        $target.CopyHere($item, 16)
    }
}
Start-Sleep -Seconds 15
Get-ChildItem $Out | Format-Table Name, Length
Stop-Transcript | Out-Null
