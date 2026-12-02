# RG477M-Daggerfall-Copy.ps1: copies Daggerfall Unity 477M and its mods to the RG477M over USB.
#
# Plug the RG477M into this PC and choose "File transfer" on it. This script then:
#  1. finds Daggerfall in Steam (free there; if it isn't installed, opens Steam's install window
#     and waits), zips its game files and puts the zip in the RG477M's Download folder, for the
#     game's first-start setup to import;
#  2. puts the app (DaggerfallUnity-477M-32bit.apk and DaggerfallUnity-477M.apk, from this folder)
#     in that Download folder too, to install by tapping one there;
#  3. copies the mods laid out by RG477M-Daggerfall-Mods.ps1 into the game's data folder,
#     Internal storage\Android\data\net.dfworkshop.dfu.rg477m\files\DaggerfallUnity.
# The game makes that folder the first time it starts: install it, start it once and finish its
# setup (the game files), close it, then run this script (again).
#
# Run it in PowerShell:
#   powershell -ExecutionPolicy Bypass -File .\RG477M-Daggerfall-Copy.ps1

param(
    [string]$Mods = "C:\Daggerfall477M\Daggerfall Unity mods\assets",
    [string]$GameZip = "C:\Daggerfall477M\Daggerfall game files.zip",
    # the 32-bit build runs every mod, if the device still runs 32-bit apps; the 64-bit one always runs
    [string[]]$Apks = @("DaggerfallUnity-477M-32bit.apk", "DaggerfallUnity-477M.apk")
)

$ErrorActionPreference = "Stop"
$Package = "net.dfworkshop.dfu.rg477m"

function Step($text) { Write-Host ""; Write-Host "== $text" -ForegroundColor Cyan }
function Fail($text) { Write-Host $text -ForegroundColor Red; Read-Host "Press Enter to close" | Out-Null; exit 1 }

$shell = New-Object -ComObject Shell.Application

function Child($folder, $name) {
    foreach ($item in $folder.Items()) {
        if ($item.IsFolder -and $item.Name -eq $name) { return $item.GetFolder }
    }
    return $null
}

# the storage of a phone-like device in "This PC": the folder holding Android and Download
function Find-Storage {
    foreach ($device in $shell.NameSpace(17).Items()) {
        if ($device.Path -notmatch '^::|\\\\\?\\usb') { continue }
        $root = $device.GetFolder
        if (-not $root) { continue }
        foreach ($storage in $root.Items()) {
            if (-not $storage.IsFolder) { continue }
            $folder = $storage.GetFolder
            if ($folder -and (Child $folder "Android") -and (Child $folder "Download")) {
                return @{ Device = $device.Name; Name = $storage.Name; Folder = $folder }
            }
        }
    }
    return $null
}

# Shell copies run in the background; wait until the copied item shows up and stops growing
function Wait-Copied($folder, $name) {
    $last = -1
    for ($i = 0; $i -lt 3600; $i++) {
        Start-Sleep -Seconds 2
        $item = $folder.Items() | Where-Object { $_.Name -eq $name } | Select-Object -First 1
        if ($item) {
            $size = $item.Size
            if ($item.IsFolder -or $size -eq $last) { return }
            $last = $size
        }
    }
}

# Steam's library folders, from its own list
function Find-Daggerfall {
    $steam = (Get-ItemProperty "HKCU:\Software\Valve\Steam" -ErrorAction SilentlyContinue).SteamPath
    $libraries = @()
    if ($steam) {
        $libraries += $steam
        $vdf = Join-Path $steam "steamapps\libraryfolders.vdf"
        if (Test-Path $vdf) {
            $libraries += [regex]::Matches((Get-Content $vdf -Raw), '"path"\s+"([^"]+)"') | ForEach-Object { $_.Groups[1].Value -replace '\\\\', '\' }
        }
    }
    $libraries += "C:\Program Files (x86)\Steam"
    # the folder's name differs between Steam releases; find the game's ARENA2 folder instead
    foreach ($library in $libraries | Select-Object -Unique) {
        $common = Join-Path $library "steamapps\common"
        if (-not (Test-Path $common)) { continue }
        foreach ($game in Get-ChildItem $common -Directory | Where-Object { $_.Name -match '(?i)daggerfall' }) {
            $arena2 = Get-ChildItem $game.FullName -Directory -Recurse -Depth 3 -Filter ARENA2 -ErrorAction SilentlyContinue |
                Select-Object -First 1
            if ($arena2) { return $arena2.Parent.FullName }
        }
    }
    return $null
}

Step "Daggerfall's game files"
if (-not (Test-Path $GameZip)) {
    $dagger = Find-Daggerfall
    if (-not $dagger) {
        Write-Host "Daggerfall isn't installed in Steam yet. Steam opens its install window now: click Install."
        Write-Host "(It is free; if Steam says you don't own it, click 'Play Game' on its store page first.)"
        Start-Process "steam://install/1812390"
        for ($i = 0; $i -lt 360 -and -not $dagger; $i++) {
            Start-Sleep -Seconds 5
            $dagger = Find-Daggerfall
        }
        if (-not $dagger) { Fail "Daggerfall didn't appear in Steam's folders. Install it in Steam, then run this again." }
        # let Steam finish writing the last files
        Start-Sleep -Seconds 30
    }
    Write-Host "Zipping $dagger"
    New-Item -ItemType Directory -Force (Split-Path $GameZip) | Out-Null
    tar.exe -a -c -f $GameZip -C (Split-Path $dagger) (Split-Path $dagger -Leaf)
    if ($LASTEXITCODE -ne 0) { Fail "Zipping the game files failed." }
}
Write-Host "Game files: $GameZip"

Step "Looking for the RG477M"
$storage = Find-Storage
if (-not $storage) {
    Fail "No device found. Plug the RG477M in, choose File transfer on it, and run this again."
}
Write-Host "Found $($storage.Device) > $($storage.Name)"

$download = Child $storage.Folder "Download"
Step "Copying the game files to Download"
$download.CopyHere($GameZip, 16)
Wait-Copied $download (Split-Path $GameZip -Leaf)
Write-Host "Done: when the game's first-start setup asks for the game files, pick $(Split-Path $GameZip -Leaf) in Download."

Step "Copying the app to Download"
foreach ($name in $Apks) {
    $apk = Join-Path $PSScriptRoot $name
    if (-not (Test-Path $apk)) { Write-Host "  (no $name here)"; continue }
    $download.CopyHere($apk, 16)
    Wait-Copied $download $name
    Write-Host "  $name"
}
Write-Host "On the RG477M, open Files > Download and tap DaggerfallUnity-477M-32bit.apk first: it runs every mod."
Write-Host "If Android says it isn't compatible with the device, install DaggerfallUnity-477M.apk instead."

Step "Copying the mods"
if (-not (Test-Path $Mods)) { Fail "No mods at $Mods. Run RG477M-Daggerfall-Mods.ps1 first." }
$data = Child $storage.Folder "Android"
foreach ($name in "data", $Package, "files", "DaggerfallUnity") {
    if ($data) { $data = Child $data $name }
}
if (-not $data) {
    Write-Host "The game's data folder isn't on the RG477M yet." -ForegroundColor Yellow
    Write-Host "Install Daggerfall Unity 477M, start it once and finish its setup, close it, then run this again."
    Read-Host "Press Enter to close (after Windows has finished copying the app)" | Out-Null
    exit 0
}
Write-Host "Copying $Mods into Android\data\$Package\files\DaggerfallUnity."
Write-Host "Windows shows its own copy window; if it asks about files that are already there, choose Replace."
# 16: yes to all; 512: no new folder prompts; 1024: no error UI
$data.CopyHere($Mods, 16 + 512 + 1024)
Wait-Copied $data "assets"
Write-Host ""
# the copy runs inside this window's process, so it must stay open until Windows is done
Read-Host "Wait for Windows' copy window to close, then press Enter here" | Out-Null
Write-Host "The mods are on the RG477M. Start Daggerfall Unity 477M: its Mods screen lists them, switched on." -ForegroundColor Green
