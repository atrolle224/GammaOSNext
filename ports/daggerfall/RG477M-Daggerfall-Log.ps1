# RG477M-Daggerfall-Log.ps1: copies the logs Daggerfall Unity 477M puts in Download from
# the RG477M, plugged in on File transfer, to C:\Daggerfall477M\logs.
#
# Run it in PowerShell:
#   powershell -ExecutionPolicy Bypass -File .\RG477M-Daggerfall-Log.ps1

param([string]$Out = "C:\Daggerfall477M\logs")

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
# the app copies its logs to Download at every start; its own folder isn't readable over USB
$found = $null
foreach ($device in $shell.NameSpace(17).Items() | Where-Object { $_.Path -match '\\\\\?\\usb' -or $_.Name -match '477' }) {
    foreach ($storage in $device.GetFolder.Items()) {
        $folder = $storage.GetFolder
        if (-not $folder) { continue }
        $item = Child $folder "Download"
        if ($item) { $found = $item.GetFolder; break }
    }
    if ($found) { break }
}
if (-not $found) { Write-Host "The RG477M's Download folder wasn't found (plugged in, File transfer?)."; Stop-Transcript | Out-Null; exit 1 }

$target = $shell.NameSpace($Out)
foreach ($item in $found.Items()) {
    if (-not $item.IsFolder -and $item.Name -like "Daggerfall Unity log*") {
        Write-Host "  $($item.Name)"
        $target.CopyHere($item, 16)
    }
}
Start-Sleep -Seconds 15
Get-ChildItem $Out | Format-Table Name, Length
Stop-Transcript | Out-Null
