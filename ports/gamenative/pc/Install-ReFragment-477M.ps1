# Sets up .hack//Re-fragment on an RG477M plugged into this PC.
#  - finds the .hack//Fragment ISO in Downloads or on the Desktop and checks it
#  - unpacks Epitaph.zip (or the older Re-Fragmented-477M.zip)
#  - waits for the 477M, then copies the game to GameNative\CustomGames\<game folder>
#  - installs GameNative-477M.apk (over USB debugging), or copies it to Download
# Run it with Install-ReFragment-477M.bat. Windows PowerShell 5.1 or newer.

param(
    [string]$Iso = "",
    [string]$Zip = "",
    [string]$Apk = "",
    [switch]$Force
)

# Continue: Windows PowerShell 5.1 turns adb's stderr notes into errors under Stop.
$ErrorActionPreference = "Continue"
# Both disc images the client itself lists as supported.
$GoodSha = @("2343FA1FCD72634F3CEC644D96F141DF01B8DF9BE0EB45B692DB957537EF402D",
             "057D49A134A793B2A15526083CB254C1FDDA2E7622FD1CE80E311978B86BABFD")
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$Downloads = Join-Path $env:USERPROFILE "Downloads"
$Desktop = [Environment]::GetFolderPath("Desktop")
$Package = "app.gamenative"
$DeviceDir = "/sdcard/GameNative/CustomGames"

function Say($text, $color = "Gray") { Write-Host $text -ForegroundColor $color }
function Fail($text) { Say $text Red; exit 1 }

function Ask($text) {
    $a = Read-Host "$text [y/N]"
    return $a -match '^(y|yes)$'
}

# ---------- 1. The ISO ----------
function Find-Iso {
    $found = @()
    foreach ($dir in @($Here, $Downloads, $Desktop)) {
        if (-not (Test-Path $dir)) { continue }
        $found += Get-ChildItem -Path $dir -Recurse -Depth 3 -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '(hack|frag)' -and $_.Extension -match '^\.(iso|zip|7z)$' -and $_.Name -notmatch 'Re-Fragment' }
    }
    return $found | Sort-Object FullName -Unique
}

if ($Iso -eq "") {
    Say "Looking for the .hack//Fragment ISO in Downloads and on the Desktop..."
    $candidates = @(Find-Iso)
    if ($candidates.Count -eq 0) { Fail "No .hack//Fragment ISO found. Run again with -Iso ""C:\path\to\game.iso""." }
    $isos = @($candidates | Where-Object { $_.Extension -eq ".iso" })
    if ($isos.Count -gt 0) { $pick = $isos } else { $pick = $candidates }
    if ($pick.Count -gt 1) {
        for ($i = 0; $i -lt $pick.Count; $i++) { Say "  [$($i + 1)] $($pick[$i].FullName)" }
        $n = Read-Host "Which one"
        $Iso = $pick[[int]$n - 1].FullName
    } else {
        $Iso = $pick[0].FullName
    }
}
if (-not (Test-Path $Iso)) { Fail "Not found: $Iso" }

# A zipped or 7-zipped image is unpacked next to itself first.
if ($Iso -match '\.(zip|7z)$') {
    $out = Join-Path (Split-Path $Iso) ([IO.Path]::GetFileNameWithoutExtension($Iso))
    Say "Unpacking $Iso ..."
    if ($Iso -match '\.zip$') {
        Expand-Archive -Path $Iso -DestinationPath $out -Force -ErrorAction Stop
    } else {
        $7z = @("$env:ProgramFiles\7-Zip\7z.exe", "${env:ProgramFiles(x86)}\7-Zip\7z.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
        if (-not $7z) { Fail "The game is in a .7z file. Install 7-Zip, or unpack it yourself and run again." }
        & $7z x -y "-o$out" $Iso | Out-Null
    }
    $Iso = (Get-ChildItem $out -Recurse -Filter *.iso | Select-Object -First 1).FullName
    if (-not $Iso) { $Iso = "" }
    if ($Iso -eq "") { Fail "No .iso inside the archive." }
}

$IsoFile = Get-Item $Iso
Say "ISO: $($IsoFile.FullName) ($([math]::Round($IsoFile.Length / 1GB, 2)) GB)" Cyan
Say "Checking it (about a minute)..."
$sha = (Get-FileHash -Algorithm SHA256 $IsoFile.FullName -ErrorAction Stop).Hash
if ($GoodSha -contains $sha) {
    Say "It is the supported disc." Green
} else {
    Say "This ISO is not the one Re-fragment expects:" Yellow
    Say "  yours    $sha" Yellow
    Say "  expected $($GoodSha -join "`r`n        or   ")" Yellow
    if ($Force) { Say "Copying it anyway (-Force)." Yellow }
    elseif (-not (Ask "The game may refuse it. Copy it anyway?")) { exit 1 }
}

# ---------- 2. The game folder ----------
$Stage = Join-Path $env:TEMP "Re-Fragmented-477M"
# .hack//Epitaph is the current name of the game (Epitaph.zip); Re-Fragmented is the older release.
if ($Zip -eq "") {
    $Zip = @((Join-Path $Here "Epitaph.zip"), (Join-Path $Downloads "Epitaph.zip"),
             (Join-Path $Here "Re-Fragmented-477M.zip"), (Join-Path $Downloads "Re-Fragmented-477M.zip")) |
        Where-Object { Test-Path $_ } | Select-Object -First 1
}
if ($Zip) {
    Say "Unpacking $Zip ..."
    if (Test-Path $Stage) { Remove-Item $Stage -Recurse -Force }
    Expand-Archive -Path $Zip -DestinationPath $Stage -Force -ErrorAction Stop
    $Game = Get-ChildItem $Stage -Directory | Where-Object { Test-Path (Join-Path $_.FullName "Data") } |
        Select-Object -First 1 -ExpandProperty FullName
} else {
    $Game = Join-Path $Here "Re-Fragmented"
}
if (-not $Game -or -not (Test-Path (Join-Path $Game "Data"))) { Fail "Epitaph.zip not found. Put it next to this script or in Downloads." }
$GameName = Split-Path $Game -Leaf
# A fixed GameNative id for Epitaph, which its Daijishou card launches.
if ($GameName -eq "Epitaph") {
    [IO.File]::WriteAllText((Join-Path $Game ".gamenative"), '{"appId":870888232}')
}
$Card = Join-Path $Here "Port - .hackEpitaph.json"
New-Item -ItemType Directory -Force (Join-Path $Game "Iso") | Out-Null
Say "Game: $GameName" Cyan
# The ISO is sent on its own, so never leave a stray copy in the folder being sent.
Get-ChildItem (Join-Path $Game "Iso") -Filter *.iso -ErrorAction SilentlyContinue | Remove-Item -Force

if (-not $PSBoundParameters.ContainsKey("Apk")) {
    $Apk = @((Join-Path $Here "GameNative-477M.apk"), (Join-Path $Downloads "GameNative-477M.apk")) |
        Where-Object { Test-Path $_ } | Select-Object -First 1
    # A build download from GitHub Actions comes as gamenative-477m.zip; the newest one is used.
    $apkZip = @(Get-ChildItem -LiteralPath $Downloads -File -ErrorAction SilentlyContinue) + @(Get-ChildItem -LiteralPath $Here -File -ErrorAction SilentlyContinue) |
        Where-Object { $_.Name -like "gamenative-477m*.zip" } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($apkZip) {
        Say "Unpacking $($apkZip.Name) ..."
        Expand-Archive -Path $apkZip.FullName -DestinationPath $Downloads -Force -ErrorAction Stop
        $Apk = Join-Path $Downloads "GameNative-477M.apk"
    }
    if ($Apk) { Say "App: $Apk ($([math]::Round((Get-Item $Apk).Length / 1MB)) MB)" Cyan }
}
if (-not $Apk) {
    Say "GameNative-477M.apk not found next to this script or in Downloads; the game is copied without it." Yellow
    Say "Download it from your GammaOSNext releases on GitHub to install it next time." Yellow
}

# ---------- 3. Wait for the 477M ----------
$Adb = $null
foreach ($p in @((Get-Command adb -ErrorAction SilentlyContinue).Source,
                 (Join-Path $Here "platform-tools\adb.exe"),
                 "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe")) {
    if ($p -and (Test-Path $p)) { $Adb = $p; break }
}

$Shell = New-Object -ComObject Shell.Application
function Get-MtpDevice {
    foreach ($item in $Shell.Namespace(17).Items()) {
        if ($item.Name -match '477|Anbernic|RG ?477') { return $item }
    }
    return $null
}
function Get-AdbDevice {
    if (-not $Adb) { return $null }
    $lines = & $Adb devices 2>$null | Select-Object -Skip 1 | Where-Object { $_ -match '\tdevice$' }
    if ($lines) { return ($lines | Select-Object -First 1).Split("`t")[0] }
    return $null
}

Say ""
Say "Plug in the 477M (USB debugging on, or File transfer in its USB notification)..." Cyan
$serial = $null; $mtp = $null
while ($true) {
    $serial = Get-AdbDevice
    if ($serial) { break }
    $mtp = Get-MtpDevice
    if ($mtp) { break }
    Start-Sleep -Seconds 3
}

# ---------- 4a. Over USB debugging ----------
if ($serial) {
    Say "Found the 477M over USB debugging ($serial)." Green
    function AdbRun { & $Adb -s $serial @args; if ($LASTEXITCODE -ne 0) { Fail "adb $($args -join ' ') failed. Check the cable and run again." } }

    AdbRun shell mkdir -p "$DeviceDir/$GameName/Iso"
    Say "Copying the game folder..."
    foreach ($entry in Get-ChildItem $Game) {
        AdbRun push $entry.FullName "$DeviceDir/$GameName/" | Out-Null
    }

    $remoteIso = "$DeviceDir/$GameName/Iso/$($IsoFile.Name)"
    $remoteSize = "$(& $Adb -s $serial shell "stat -c %s '$remoteIso' 2>/dev/null")".Trim()
    if ($remoteSize -eq "$($IsoFile.Length)") {
        Say "The ISO is already on the 477M."
    } else {
        Say "Copying the ISO (a few minutes)..."
        AdbRun push $IsoFile.FullName $remoteIso
    }

    if ($Apk) {
        Say "Installing GameNative 477M..."
        $out = & $Adb -s $serial install -r $Apk 2>&1 | Out-String
        if ($out -match 'INSTALL_FAILED_UPDATE_INCOMPATIBLE') {
            Say "Another GameNative (the official one) is installed. It has to go first; its containers go with it." Yellow
            if (Ask "Uninstall the official GameNative now?") {
                AdbRun uninstall $Package | Out-Null
                $out = & $Adb -s $serial install $Apk 2>&1 | Out-String
            }
        }
        if ($out -match 'Success') {
            & $Adb -s $serial shell appops set $Package MANAGE_EXTERNAL_STORAGE allow 2>$null | Out-Null
            Say "GameNative 477M installed." Green
        } else {
            Say "GameNative was not installed: $out" Yellow
        }
    }
}

# ---------- 4b. Over File transfer (MTP) ----------
else {
    Say "Found $($mtp.Name) as a USB drive (File transfer)." Green
    $FOF = 4 + 16 + 512 + 1024   # no progress UI, yes to all, no new-folder prompt, no error UI

    function Get-Child($parent, $name) {
        foreach ($i in $parent.GetFolder.Items()) { if ($i.Name -eq $name) { return $i } }
        return $null
    }
    function Get-Dir($parent, $name) {
        $c = Get-Child $parent $name
        if (-not $c) {
            $parent.GetFolder.NewFolder($name)
            for ($t = 0; $t -lt 40 -and -not $c; $t++) { Start-Sleep -Milliseconds 500; $c = Get-Child $parent $name }
            if (-not $c) { Fail "Could not make the folder $name on the 477M." }
        }
        return $c
    }
    function Size-Of($item) {
        try { return [int64]$item.ExtendedProperty("System.Size") } catch { return -1 }
    }
    # MTP copies run in the background; wait until the file is there at full size.
    function Wait-File($dir, $name, [int64]$size, $minutes) {
        $until = (Get-Date).AddMinutes($minutes)
        while ((Get-Date) -lt $until) {
            $c = Get-Child $dir $name
            if ($c -and (Size-Of $c) -eq $size) { return $true }
            Start-Sleep -Seconds 3
        }
        return $false
    }
    function Send-Folder($localDir, $remoteDir) {
        foreach ($entry in Get-ChildItem $localDir) {
            if ($entry.PSIsContainer) {
                Send-Folder $entry.FullName (Get-Dir $remoteDir $entry.Name)
            } else {
                $have = Get-Child $remoteDir $entry.Name
                # GameNative may have written its own .gamenative there already (the same id).
                if ($have -and ($entry.Name -eq ".gamenative" -or (Size-Of $have) -eq $entry.Length)) { continue }
                $remoteDir.GetFolder.CopyHere($entry.FullName, $FOF)
                if (-not (Wait-File $remoteDir $entry.Name $entry.Length 10)) { Fail "Copying $($entry.Name) did not finish." }
            }
        }
    }

    $storages = @($mtp.GetFolder.Items())
    $storage = $storages | Where-Object { $_.Name -match 'internal|shared|phone' } | Select-Object -First 1
    if (-not $storage) { $storage = $storages | Select-Object -First 1 }
    if (-not $storage) { Fail "The 477M shows no storage. Unlock it and pick File transfer in its USB notification, then run again." }

    $custom = Get-Dir (Get-Dir $storage "GameNative") "CustomGames"
    $dest = Get-Dir $custom $GameName
    Say "Copying the game folder..."
    Send-Folder $Game $dest

    $isoDir = Get-Dir $dest "Iso"
    $have = Get-Child $isoDir $IsoFile.Name
    if ($have -and (Size-Of $have) -eq $IsoFile.Length) {
        Say "The ISO is already on the 477M."
    } else {
        Say "Copying the ISO (several minutes over File transfer; keep the 477M awake)..."
        $isoDir.GetFolder.CopyHere($IsoFile.FullName, $FOF)
        if (-not (Wait-File $isoDir $IsoFile.Name $IsoFile.Length 45)) { Fail "The ISO copy did not finish. Run the script again; it skips what is already there." }
    }

    if ($Apk) {
        $dl = Get-Dir $storage "Download"
        # Every build has the same size, so a dated name makes sure the newest one is sent.
        $sendName = "GameNative-477M-$((Get-Item $Apk).LastWriteTime.ToString('yyyyMMdd-HHmm')).apk"
        $send = Join-Path $env:TEMP $sendName
        Copy-Item $Apk $send -Force
        $apkItem = Get-Item $send
        $have = Get-Child $dl $apkItem.Name
        if (-not ($have -and (Size-Of $have) -eq $apkItem.Length)) {
            Say "Copying $sendName to Download..."
            $dl.GetFolder.CopyHere($apkItem.FullName, $FOF)
            if (-not (Wait-File $dl $apkItem.Name $apkItem.Length 20)) { Say "The APK copy did not finish." Yellow }
        }
        Say "On the 477M, open Files > Download and tap $sendName to install it" Yellow
        Say "(uninstall the official GameNative first if you have it)." Yellow
    }

    # The Daijishou card: its platform file in Download, its .port file in Roms/epitaph on the SD card.
    if ($GameName -eq "Epitaph" -and (Test-Path $Card)) {
        $dl = Get-Dir $storage "Download"
        $cardItem = Get-Item $Card
        $have = Get-Child $dl $cardItem.Name
        if (-not ($have -and (Size-Of $have) -eq $cardItem.Length)) {
            $dl.GetFolder.CopyHere($cardItem.FullName, $FOF)
            [void](Wait-File $dl $cardItem.Name $cardItem.Length 2)
        }
        $sd = $storages | Where-Object { $_.Name -notmatch 'internal|shared|phone' } | Select-Object -First 1
        $roms = $null
        if ($sd) { $roms = @("Roms", "ROMs", "roms") | ForEach-Object { Get-Child $sd $_ } | Where-Object { $_ } | Select-Object -First 1 }
        if ($roms) {
            $port = Join-Path $env:TEMP "Epitaph.port"
            [IO.File]::WriteAllText($port, "Daijishou launches .hack//Epitaph from this file; leave it here.`n")
            $epi = Get-Dir $roms "epitaph"
            if (-not (Get-Child $epi "Epitaph.port")) {
                $epi.GetFolder.CopyHere($port, $FOF)
                [void](Wait-File $epi "Epitaph.port" (Get-Item $port).Length 2)
            }
            Say "Daijishou card: import Download/$($cardItem.Name), sync path $($roms.Name)/epitaph on the SD card." Yellow
        } else {
            Say "Daijishou card: import Download/$($cardItem.Name); no Roms folder found on the SD card for Epitaph.port." Yellow
        }
    }
}

Say ""
Say "Done. On the 477M: open GameNative 477M, Skip Login, allow storage access," Green
Say "swipe the top bar to Custom, pick $GameName and press Play." Green
Say "Epitaph starts without its launcher on the 477M; press F1 in game for graphics settings." Green
