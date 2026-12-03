# RG477M-Daggerfall-Clean.ps1: moves the downloaded Daggerfall mods, their laid-out copies and the
# Daggerfall Unity 477M APKs on this PC to the Recycle Bin, to start a mod list afresh.
# Keeps the scripts and C:\Daggerfall477M\tools.

param(
    [string]$Work = "C:\Daggerfall477M"
)

Add-Type -AssemblyName Microsoft.VisualBasic
$fs = [Microsoft.VisualBasic.FileIO.FileSystem]
$ui = [Microsoft.VisualBasic.FileIO.UIOption]::OnlyErrorDialogs
$bin = [Microsoft.VisualBasic.FileIO.RecycleOption]::SendToRecycleBin

Start-Transcript -Path (Join-Path $env:TEMP "RG477M-Daggerfall-Clean-log.txt") -Force | Out-Null
$items = @(
    (Join-Path $Work "cache"), (Join-Path $Work "Daggerfall Unity mods"), (Join-Path $Work "unpack"),
    (Join-Path $Work "477M"), (Join-Path $Work "logs"), (Join-Path $Work "Daggerfall Unity mods.zip")
) + @(Get-ChildItem $Work -Filter "RG477M-Daggerfall-*log*.txt" | ForEach-Object FullName) +
    @(Get-ChildItem $PSScriptRoot -Filter "DaggerfallUnity-477M*.apk" | ForEach-Object FullName)
foreach ($item in $items) {
    if (Test-Path -LiteralPath $item -PathType Container) {
        $fs::DeleteDirectory($item, $ui, $bin); Write-Host "  Recycle Bin: $item"
    } elseif (Test-Path -LiteralPath $item) {
        $fs::DeleteFile($item, $ui, $bin); Write-Host "  Recycle Bin: $item"
    }
}
Write-Host "Done."
Stop-Transcript | Out-Null
Copy-Item (Join-Path $env:TEMP "RG477M-Daggerfall-Clean-log.txt") $Work -Force
