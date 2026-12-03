# RG477M-Daggerfall-Copy.ps1: puts Daggerfall Unity 477M, Daggerfall's game files and the mods on
# the RG477M over USB, ready to play from the first start.
#
# Plug the RG477M into this PC and choose "File transfer" on it. This script then:
#  1. finds Daggerfall in Steam (free there; if it isn't installed, opens Steam's install window
#     and waits);
#  2. lays out the game's data folder: the game files (ARENA2) in assets\GameFiles, where the
#     game finds them by itself, and the mods made by RG477M-Daggerfall-Mods.ps1 in assets;
#  3. copies that folder to Internal storage\Android\data\net.dfworkshop.dfu.rg477m\files, and
#     the app (DaggerfallUnity-477M-32bit.apk and DaggerfallUnity-477M.apk, from this folder)
#     to Download, to install by tapping one there.
# The app can be installed before or after. A log is kept in C:\Daggerfall477M.
#
# Run it in PowerShell:
#   powershell -ExecutionPolicy Bypass -File .\RG477M-Daggerfall-Copy.ps1

param(
    [string]$Mods = "C:\Daggerfall477M\Daggerfall Unity mods\assets",
    [string]$Work = "C:\Daggerfall477M",
    # the 32-bit build runs every mod, if the device still runs 32-bit apps; the 64-bit one always runs
    # and OSRS Pad's updates, which go to Download the same way
    [string[]]$Apks = @(Get-ChildItem -Path $PSScriptRoot -Include "DaggerfallUnity-477M*.apk", "OSRS-Pad-477M*.apk" -File -Recurse -Depth 0 |
        Sort-Object Name | ForEach-Object Name)
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$Package = "net.dfworkshop.dfu.rg477m"

New-Item -ItemType Directory -Force $Work | Out-Null
$Log = Join-Path $Work "RG477M-Daggerfall-Copy-log.txt"
Start-Transcript -Path $Log -Force | Out-Null
trap {
    Write-Host "ERROR: $_" -ForegroundColor Red
    Write-Host $_.InvocationInfo.PositionMessage
    Stop-Transcript | Out-Null
    break
}

function Step($text) { Write-Host ""; Write-Host "== $(Get-Date -Format HH:mm:ss) $text" -ForegroundColor Cyan }
function Fail($text) {
    Write-Host $text -ForegroundColor Red
    Write-Host "The log is $Log"
    Stop-Transcript | Out-Null
    exit 1
}

$shell = New-Object -ComObject Shell.Application

function Child($folder, $name) {
    foreach ($item in $folder.Items()) {
        if ($item.IsFolder -and $item.Name -eq $name) { return $item.GetFolder }
    }
    return $null
}

# the storage of a phone-like device in "This PC": the folder holding Android and Download.
# Only USB (MTP) devices are opened: other shell items, like network places, can hang when opened.
function Find-Storage {
    $devices = @($shell.NameSpace(17).Items() | Where-Object { $_.Path -match '\\\\\?\\usb' -or $_.Name -match '477' })
    # the RG477M first
    $devices = @($devices | Where-Object { $_.Name -match '477' }) + @($devices | Where-Object { $_.Name -notmatch '477' })
    foreach ($device in $devices) {
        Write-Host "  $(Get-Date -Format HH:mm:ss) checking $($device.Name)"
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
    if ($devices.Count -eq 0) {
        Write-Host "  No USB device in This PC. Items there:"
        $shell.NameSpace(17).Items() | ForEach-Object { Write-Host "    $($_.Name)  [$($_.Path)]" }
    }
    return $null
}

# files under a device folder, counted through the shell
function Count-Files($folder) {
    $n = 0
    foreach ($item in $folder.Items()) {
        if ($item.IsFolder) { $n += Count-Files $item.GetFolder } else { $n++ }
    }
    return $n
}

# Shell copies run in the background inside this process: wait until the device holds them all
function Wait-Folder($parent, $name, $expected) {
    $last = -1; $still = 0
    for ($i = 0; $i -lt 480; $i++) {
        Start-Sleep -Seconds 30
        $folder = Child $parent $name
        $n = if ($folder) { Count-Files $folder } else { 0 }
        Write-Host "  $(Get-Date -Format HH:mm:ss) $n of $expected files"
        if ($n -ge $expected) { return $true }
        if ($n -eq $last) { $still++ } else { $still = 0 }
        # nothing new for 20 minutes: Windows' copy has stopped
        if ($still -ge 40) { return $false }
        $last = $n
    }
    return $false
}

# the device may report a size other than the file's: wait until it stops changing
function Wait-File($folder, $name) {
    $last = -1
    for ($i = 0; $i -lt 360; $i++) {
        Start-Sleep -Seconds 5
        $item = $folder.Items() | Where-Object { $_.Name -eq $name } | Select-Object -First 1
        if ($item) {
            if ($item.Size -eq $last) { return }
            $last = $item.Size
        }
    }
}

# Steam's libraries, from its own list; the game's largest ARENA2 folder (the Steam release has a
# full one and a partial CD copy)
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
    $best = $null; $bestSize = 0
    foreach ($library in $libraries | Select-Object -Unique) {
        $common = Join-Path $library "steamapps\common"
        if (-not (Test-Path $common)) { continue }
        foreach ($game in Get-ChildItem $common -Directory | Where-Object { $_.Name -match '(?i)daggerfall' }) {
            foreach ($arena2 in Get-ChildItem $game.FullName -Directory -Recurse -Depth 3 -Filter ARENA2 -ErrorAction SilentlyContinue) {
                $size = (Get-ChildItem $arena2.FullName -File -Recurse | Measure-Object Length -Sum).Sum
                if ($size -gt $bestSize) { $best = $arena2.FullName; $bestSize = $size }
            }
        }
    }
    return $best
}

Step "Daggerfall's game files"
$arena2 = Find-Daggerfall
if (-not $arena2) {
    Write-Host "Daggerfall isn't installed in Steam yet. Steam opens its install window now: click Install."
    Write-Host "(It is free; if Steam says you don't own it, click 'Play Game' on its store page first.)"
    Start-Process "steam://install/1812390"
    for ($i = 0; $i -lt 360 -and -not $arena2; $i++) {
        Start-Sleep -Seconds 5
        $arena2 = Find-Daggerfall
    }
    if (-not $arena2) { Fail "Daggerfall didn't appear in Steam's folders. Install it in Steam, then run this again." }
    # let Steam finish writing the last files
    Start-Sleep -Seconds 30
}
Write-Host "Found $arena2"

Step "Laying out the game's data folder"
if (-not (Test-Path $Mods)) { Fail "No mods at $Mods. Run RG477M-Daggerfall-Mods.ps1 first." }
$stage = Join-Path $Work "477M"
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
$assets = Join-Path $stage "DaggerfallUnity\assets"
New-Item -ItemType Directory -Force (Join-Path $assets "GameFiles") | Out-Null
Copy-Item -Path (Join-Path $Mods "*") -Destination $assets -Recurse -Force
Copy-Item -LiteralPath $arena2 -Destination (Join-Path $assets "GameFiles\ARENA2") -Recurse -Force
$source = Join-Path $stage "DaggerfallUnity"
$fileCount = @(Get-ChildItem $source -File -Recurse).Count
Write-Host "$fileCount files in $source"

Step "Looking for the RG477M"
$storage = Find-Storage
if (-not $storage) {
    Fail "No device found. Unplug the RG477M, plug it in again, choose File transfer on it, and run this again."
}
Write-Host "Found $($storage.Device) > $($storage.Name)"

Step "Copying the app to Download"
$download = Child $storage.Folder "Download"
foreach ($name in $Apks) {
    $apk = Join-Path $PSScriptRoot $name
    if (-not (Test-Path $apk)) { Write-Host "  (no $name here)"; continue }
    # Windows would stop to ask about replacing it: a newer build comes with a new file name
    if ($download.Items() | Where-Object { $_.Name -eq $name }) { Write-Host "  $name (already there)"; continue }
    $download.CopyHere($apk, 16)
    Wait-File $download $name
    Write-Host "  $name"
}

Step "Copying the game files and mods to Android\data\$Package\files"
$data = Child (Child $storage.Folder "Android") "data"
if (-not $data) { Fail "The RG477M's Android\data folder isn't reachable over USB." }
# the app's own folder: one made over USB before the app is installed can't be written by the app,
# which then hangs on its first start
$app = Child $data $Package
$files = if ($app) { Child $app "files" } else { $null }
if (-not $files) {
    Fail "Install Daggerfall Unity 477M on the RG477M and start it once (close it at the game files screen), then run this again."
}
# Copies what the device doesn't have yet, so Windows never stops to ask about a file that is
# already there (the app's own files, or an earlier copy); returns how many files it sent.
function Copy-Missing($local, $device) {
    $sent = 0
    $have = @{}
    foreach ($item in $device.Items()) { $have[$item.Name] = $item }
    foreach ($entry in Get-ChildItem -LiteralPath $local) {
        $existing = $have[$entry.Name]
        if ($existing) {
            if ($entry.PSIsContainer -and $existing.IsFolder) { $sent += Copy-Missing $entry.FullName $existing.GetFolder }
            continue
        }
        # 4: no progress window; 16: yes to all; 512: no new folder prompts; 1024: no error UI
        $device.CopyHere($entry.FullName, 4 + 16 + 512 + 1024)
        if ($entry.PSIsContainer) { $sent += @(Get-ChildItem -LiteralPath $entry.FullName -File -Recurse).Count }
        else { $sent++ }
    }
    return $sent
}

$there = Child $files "DaggerfallUnity"
if (-not $there) {
    $files.CopyHere($source, 4 + 16 + 512 + 1024)
    $copied = Wait-Folder $files "DaggerfallUnity" $fileCount
} else {
    $before = Count-Files $there
    Write-Host "  $before files there already"
    $sent = Copy-Missing $source $there
    if ($sent -eq 0) {
        Write-Host "Already there."
        $copied = $true
    } else {
        Write-Host "  copying $sent files"
        $copied = Wait-Folder $files "DaggerfallUnity" ($before + $sent)
    }
}
if ($copied) {
    Write-Host ""
    Write-Host "Done. On the RG477M: Files > Download, tap DaggerfallUnity-477M-32bit.apk (or, if Android" -ForegroundColor Green
    Write-Host "says it isn't compatible, DaggerfallUnity-477M.apk), then start Daggerfall Unity 477M." -ForegroundColor Green
    Stop-Transcript | Out-Null
} else {
    Fail "The copy stopped before every file reached the RG477M; run this again (it copies only what is missing)."
}
