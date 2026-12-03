# RG477M-Daggerfall-Mods.ps1: a light Android mod list built on the Worldbuilding collection
# (Nexus collection xq3iqo, revision 3): its mods with Android builds (Unofficial Block Location
# and Model Fixes, Wilderness Overhaul and Taverns Redone have Windows builds only and are left
# out), plus a few light quality-of-life mods with Android builds.
# for Daggerfall Unity 477M on Android.
#
# Downloads every mod of the collection with your Nexus key, taking each mod's Android build
# where it has one, and lays them out as the game's data folder expects:
#   C:\Daggerfall477M\Daggerfall Unity mods\assets\Mods\*.dfmod  (and the loose Textures,
#   Models, Sound, Text, WorldData... folders beside it)
# A mod whose only .dfmod is a Windows build is converted: its bundle is unpacked and marked as
# an Android one (the game draws its models with its own shaders). The list of those is at the
# end of the run and in the log.
#
# Run it in PowerShell:
#   powershell -ExecutionPolicy Bypass -File .\RG477M-Daggerfall-Mods.ps1
# It can be run again: finished downloads are reused.
#
# Then, on the RG477M: start Daggerfall Unity 477M once and finish its setup (game files), close
# it, and copy the "assets" folder into
#   Internal storage\Android\data\net.dfworkshop.dfu.rg477m\files\DaggerfallUnity
# (merging with the assets folder there).

param(
    [string]$Work = "C:\Daggerfall477M"
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$Out = Join-Path $Work "Daggerfall Unity mods"
$Assets = Join-Path $Out "assets"
$Cache = Join-Path $Work "cache"
$Temp = Join-Path $Work "unpack"
$Tools = Join-Path $Work "tools"
New-Item -ItemType Directory -Force $Work, $Cache, $Tools | Out-Null

$Log = Join-Path $Work "RG477M-Daggerfall-Mods-log.txt"
Start-Transcript -Path $Log -Force | Out-Null
trap {
    Write-Host "ERROR: $_" -ForegroundColor Red
    Write-Host $_.InvocationInfo.PositionMessage
    Write-Host "The log is $Log"
    Stop-Transcript | Out-Null
    break
}

function Step($text) { Write-Host ""; Write-Host "== $text" -ForegroundColor Cyan }
function Fail($text) {
    Write-Host $text -ForegroundColor Red
    Write-Host "The log is $Log"
    try { Stop-Transcript | Out-Null } catch { }
    exit 1
}

# mod id, file id (the Android build where the mod has one), kind, name.
# kind: android = an Android build; windows = only a Windows build exists; as-is = the
# collection's own file, which may be loose files (fine) or a Windows .dfmod (left out)
$Collection = @(
    @(307, 7539, 'android', 'Daggerfall Expanded Textures'),
    @(249, 5677, 'android', 'World of Daggerfall Project'),
    @(134, 3914, 'android', 'Basic Roads'),
    @(122, 3913, 'android', 'Travel Options'),
    @(33, 5185, 'android', 'Windmills of Daggerfall'),
    @(276, 4887, 'android', 'Aquatic Sprites'),
    @(221, 5997, 'android', 'Detailed City Walls'),
    @(229, 7056, 'android', 'Famous Faces of the Iliac Bay'),
    @(344, 5993, 'android', 'Finding My Religion'),
    @(225, 6045, 'android', 'Fixed Dungeon Exteriors'),
    @(333, 5994, 'android', 'Fixed Desert Architecture'),
    @(239, 6838, 'android', 'Lively Cities'),
    @(83, 1041, 'as-is', 'New Canon Locations'),
    @(376, 5563, 'android', 'Dynamic Skies'),
    @(677, 5001, 'android', 'Quest Actions Extension'),
    @(2, 5453, 'android', 'Daggerfall Unity Quest Pack 1'),
    @(201, 5728, 'android', 'Quest Offer Locations'),
    @(211, 3983, 'android', 'Drafty Secret Doors'),
    @(298, 3860, 'android', 'Viewable Skill Progress'),
    @(176, 5089, 'android', 'Dungeon Loot - Lootable Dungeon Containers')
)

# the folders Daggerfall Unity reads loose mod files from, inside its assets folder
$LooseFolders = @("Textures", "Models", "Sound", "Text", "WorldData", "Quests", "Factions", "BIOGs",
    "Fonts", "Spellbooks", "SpellIcons", "Images", "Movies", "Tables", "Terrain", "Mods", "Presets",
    "QuestPacks", "Books", "SoundFonts")

# Android can't load a .dfmod built for Windows; this rewrites one as an Android build
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Text;

public static class DfmodRetarget
{
    const int Android = 13;

    static int I32(byte[] b, int i) { return (b[i] << 24) | (b[i + 1] << 16) | (b[i + 2] << 8) | b[i + 3]; }
    static long I64(byte[] b, int i) { return ((long)(uint)I32(b, i) << 32) | (uint)I32(b, i + 4); }
    static int U16(byte[] b, int i) { return (b[i] << 8) | b[i + 1]; }

    static string CStr(byte[] b, ref int i)
    {
        int j = Array.IndexOf(b, (byte)0, i);
        string s = Encoding.UTF8.GetString(b, i, j - i);
        i = j + 1;
        return s;
    }

    static byte[] Lz4(byte[] src, int offset, int length, int size)
    {
        byte[] dst = new byte[size];
        int i = offset, end = offset + length, o = 0;
        while (i < end)
        {
            int token = src[i++];
            int lit = token >> 4;
            if (lit == 15) { int b; do { b = src[i++]; lit += b; } while (b == 255); }
            Buffer.BlockCopy(src, i, dst, o, lit);
            i += lit; o += lit;
            if (i >= end) break;
            int back = src[i] | (src[i + 1] << 8);
            i += 2;
            int match = token & 15;
            if (match == 15) { int b; do { b = src[i++]; match += b; } while (b == 255); }
            match += 4;
            for (int k = 0; k < match; k++, o++) dst[o] = dst[o - back];
        }
        return dst;
    }

    static byte[] Unpack(byte[] src, int offset, int length, int size, int flags)
    {
        switch (flags & 0x3f)
        {
            case 0:
                byte[] copy = new byte[length];
                Buffer.BlockCopy(src, offset, copy, 0, length);
                return copy;
            case 2:
            case 3:
                return Lz4(src, offset, length, size);
            default:
                throw new NotSupportedException("compression " + (flags & 0x3f));
        }
    }

    // offset of the target platform field in a SerializedFile
    static int PlatformOffset(byte[] d, int start)
    {
        int version = I32(d, start + 8);
        int i = start + (version >= 22 ? 48 : 20);
        while (d[i] != 0) i++;
        return i + 1;
    }

    // The platform a .dfmod was built for (13 = Android), or -1 if unreadable.
    // Rewrites a bundle built for another platform as an uncompressed Android one at dst.
    public static int Convert(string src, string dst)
    {
        byte[] b = File.ReadAllBytes(src);
        int i = 0;
        if (CStr(b, ref i) != "UnityFS") return -1;
        int version = I32(b, i); i += 4;
        CStr(b, ref i);
        string unity = CStr(b, ref i);
        i += 8;
        int infoPacked = I32(b, i), infoSize = I32(b, i + 4), flags = I32(b, i + 8);
        i += 12;
        if (version >= 7) i = (i + 15) & ~15;
        int infoAt, dataAt;
        if ((flags & 0x80) != 0) { infoAt = b.Length - infoPacked; dataAt = i; }
        else { infoAt = i; dataAt = i + infoPacked; }
        if ((flags & 0x200) != 0) dataAt = (dataAt + 15) & ~15;
        byte[] info = Unpack(b, infoAt, infoPacked, infoSize, flags);

        int j = 16;
        int blockCount = I32(info, j); j += 4;
        var blocks = new List<int[]>();
        long total = 0;
        for (int k = 0; k < blockCount; k++, j += 10)
        {
            blocks.Add(new[] { I32(info, j), I32(info, j + 4), U16(info, j + 8) });
            total += (uint)I32(info, j);
        }
        byte[] data = new byte[total];
        int p = dataAt, o = 0;
        foreach (int[] block in blocks)
        {
            byte[] chunk = Unpack(b, p, block[1], block[0], block[2]);
            Buffer.BlockCopy(chunk, 0, data, o, chunk.Length);
            p += block[1]; o += chunk.Length;
        }

        int nodeCount = I32(info, j); j += 4;
        int platform = -1;
        var nodes = new MemoryStream();
        for (int k = 0; k < nodeCount; k++)
        {
            long offset = I64(info, j), size = I64(info, j + 8);
            int nodeFlags = I32(info, j + 16);
            int nameAt = j + 20;
            j = nameAt;
            CStr(info, ref j);
            if ((nodeFlags & 4) != 0)
            {
                int at = PlatformOffset(data, (int)offset);
                platform = BitConverter.ToInt32(data, at);
                BitConverter.GetBytes(Android).CopyTo(data, at);
            }
            nodes.Write(info, nameAt - 20, j - nameAt + 20);
        }
        if (platform == Android || platform < 0) return platform;

        var head = new MemoryStream();
        Put(head, Encoding.ASCII.GetBytes("UnityFS\0"));
        PutI32(head, 7);
        Put(head, Encoding.ASCII.GetBytes("5.x.x\0"));
        Put(head, Encoding.ASCII.GetBytes(unity + "\0"));
        int infoLength = 16 + 4 + 10 + 4 + (int)nodes.Length;
        int infoStart = ((int)head.Length + 20 + 15) & ~15;
        int dataStart = (infoStart + infoLength + 15) & ~15;
        PutI64(head, dataStart + data.LongLength);
        PutI32(head, infoLength);
        PutI32(head, infoLength);
        PutI32(head, 0x40 | 0x200);
        head.SetLength(infoStart);
        head.Position = infoStart;
        Put(head, new byte[16]);
        PutI32(head, 1);
        PutI32(head, data.Length);
        PutI32(head, data.Length);
        head.WriteByte(0); head.WriteByte(0x40);
        PutI32(head, nodeCount);
        nodes.WriteTo(head);
        head.SetLength(dataStart);
        using (var file = File.Create(dst))
        {
            head.WriteTo(file);
            file.Write(data, 0, data.Length);
        }
        return platform;
    }

    static void Put(Stream s, byte[] b) { s.Write(b, 0, b.Length); }
    static void PutI32(Stream s, int v) { Put(s, new[] { (byte)(v >> 24), (byte)(v >> 16), (byte)(v >> 8), (byte)v }); }
    static void PutI64(Stream s, long v) { PutI32(s, (int)(v >> 32)); PutI32(s, (int)v); }
}

'@

# ---------------------------------------------------------------------------- tools and key

Step "7-Zip"
$sevenZip = @("C:\Morrowind477M\tools\7zmo.exe", (Join-Path $Tools "7za.exe"), "C:\Program Files\7-Zip\7z.exe") |
    Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $sevenZip) {
    $7zr = Join-Path $Tools "7zr.exe"
    Invoke-WebRequest "https://www.7-zip.org/a/7zr.exe" -OutFile $7zr
    $extra = Join-Path $Tools "7z-extra.7z"
    Invoke-WebRequest "https://www.7-zip.org/a/7z2409-extra.7z" -OutFile $extra
    & $7zr e $extra "-o$Tools" 7za.exe -y | Out-Null
    $sevenZip = Join-Path $Tools "7za.exe"
    if (-not (Test-Path $sevenZip)) { Fail "Could not get 7-Zip." }
}
Write-Host "Using $sevenZip"

Step "Nexus Mods key"
$keyFile = Join-Path $Work "nexus-key.txt"
$nexusKey = $null
foreach ($file in @($env:LOCALAPPDATA, $env:APPDATA) | ForEach-Object { Join-Path $_ "umomwd" } |
        Where-Object { Test-Path $_ } | ForEach-Object { Get-ChildItem $_ -Recurse -Filter config.json }) {
    $settings = Get-Content $file.FullName -Raw | ConvertFrom-Json
    $key = $settings.PSObject.Properties | Where-Object { $_.Name -match 'api.?key' -and $_.Value } | Select-Object -First 1
    if ($key) { $nexusKey = [string]$key.Value; break }
}
if (-not $nexusKey -and (Test-Path $keyFile)) { $nexusKey = (Get-Content $keyFile -Raw).Trim() }
if (-not $nexusKey) {
    Write-Host "Paste your personal API key from https://www.nexusmods.com/settings/api-keys"
    Write-Host "(it is kept in $keyFile on this PC only)"
    $nexusKey = (Read-Host "Nexus API key").Trim()
    if (-not $nexusKey) { Fail "No key." }
    [IO.File]::WriteAllText($keyFile, $nexusKey)
}
$headers = @{ apikey = $nexusKey; "Application-Name" = "RG477M-Daggerfall"; "Application-Version" = "1.0" }
try { $who = Invoke-RestMethod "https://api.nexusmods.com/v1/users/validate.json" -Headers $headers }
catch { Fail "Nexus didn't accept the key: $($_.Exception.Message)" }
Write-Host "Signed in as $($who.name)$(if ($who.is_premium) { ' (Premium)' })"
if (-not $who.is_premium) {
    Write-Host "Downloading through the Nexus API needs Premium; without it each download may be refused." -ForegroundColor Yellow
}

# ---------------------------------------------------------------------------- mods

Step "Downloading and laying out $($Collection.Count) files (the first run takes a while)"
if (Test-Path $Out) { Remove-Item $Out -Recurse -Force }
New-Item -ItemType Directory -Force (Join-Path $Assets "Mods") | Out-Null
$added = 0
$left = New-Object Collections.Generic.List[string]
$converted = New-Object Collections.Generic.List[string]
$failed = New-Object Collections.Generic.List[string]

foreach ($entry in $Collection) {
    $mod, $fileId, $kind, $name = $entry
    try {
        $api = "https://api.nexusmods.com/v1/games/daggerfallunity/mods/$mod/files/$fileId"
        $info = Invoke-RestMethod "$api.json" -Headers $headers
        $archive = Join-Path $Cache $info.file_name
        if ((Test-Path -LiteralPath $archive) -and $info.size_in_bytes -and
                (Get-Item -LiteralPath $archive).Length -ne [int64]$info.size_in_bytes) {
            Remove-Item -LiteralPath $archive -Force
        }
        if (Test-Path $Temp) { Remove-Item $Temp -Recurse -Force }
        foreach ($try in 1, 2) {
            if (-not (Test-Path -LiteralPath $archive)) {
                $links = Invoke-RestMethod "$api/download_link.json" -Headers $headers
                Invoke-WebRequest $links[0].URI -OutFile "$archive.part"
                Move-Item -LiteralPath "$archive.part" -Destination $archive -Force
            }
            & $sevenZip x $archive "-o$Temp" -y | Out-Null
            if ($LASTEXITCODE -eq 0) { break }
            Remove-Item -LiteralPath $archive -Force
            if (Test-Path $Temp) { Remove-Item $Temp -Recurse -Force }
            if ($try -eq 2) { throw "could not unpack $($info.file_name)" }
        }
        # an archive holding its own unpacked archive (a .dfmod inside a zip inside a zip)
        foreach ($inner in Get-ChildItem $Temp -Recurse -File -Include *.zip, *.7z, *.rar) {
            & $sevenZip x $inner.FullName "-o$($inner.DirectoryName)" -y | Out-Null
        }

        $mods = @(Get-ChildItem $Temp -Recurse -File -Filter *.dfmod)
        if ($kind -ne 'android' -and $mods.Count -gt 0) {
            # a multi-platform archive: only its Android folder
            $android = @($mods | Where-Object { $_.FullName.Substring($Temp.Length) -match '(?i)android' })
            if ($android.Count -gt 0) { $mods = $android }
            else {
                # one platform's builds: Windows where the archive has several
                $windows = @($mods | Where-Object { $_.FullName.Substring($Temp.Length) -match '(?i)windows' })
                if ($windows.Count -gt 0) { $mods = $windows }
                else {
                    $mods = @($mods | Where-Object { $_.FullName.Substring($Temp.Length) -notmatch '(?i)\b(linux|osx|mac)\b' })
                }
            }
        } elseif ($kind -eq 'android' -and $mods.Count -gt 1) {
            $android = @($mods | Where-Object { $_.FullName.Substring($Temp.Length) -match '(?i)android' })
            if ($android.Count -gt 0) { $mods = $android }
        }
        $windowsOnly = $false
        $placed = 0
        foreach ($m in $mods) {
            $dest = Join-Path (Join-Path $Assets "Mods") $m.Name
            try { $platform = [DfmodRetarget]::Convert($m.FullName, $dest) }
            catch {
                $left.Add("$name ($($m.Name) can't be converted: $($_.Exception.InnerException.Message))")
                continue
            }
            $placed++
            if ($platform -eq 13 -or $platform -lt 0) {
                Copy-Item -LiteralPath $m.FullName -Destination $dest -Force
            } else {
                $windowsOnly = $true
            }
            # settings presets beside the mod
            Get-ChildItem -LiteralPath $m.DirectoryName -File | Where-Object { $_.Extension -in '.json', '.ini' } |
                ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $Assets "Mods") -Force }
        }

        # loose files: a StreamingAssets folder, or Textures, Models, Sound... folders anywhere inside
        $loose = 0
        $roots = @(Get-ChildItem $Temp -Recurse -Directory | Where-Object { $_.Name -eq "StreamingAssets" })
        if ($roots.Count -eq 0) {
            $roots = @(Get-ChildItem $Temp -Recurse -Directory | Where-Object { $_.Name -in $LooseFolders } |
                Where-Object { $_.Parent.Name -notin $LooseFolders } | ForEach-Object { $_.Parent } |
                Sort-Object FullName -Unique)
        }
        foreach ($root in $roots) {
            if ($root.FullName.Substring($Temp.Length) -match '(?i)\b(windows|linux|osx|mac)\b') { continue }
            foreach ($folder in Get-ChildItem -LiteralPath $root.FullName -Directory | Where-Object { $_.Name -in $LooseFolders }) {
                if ($folder.Name -eq "Mods") { continue }
                $dest = Join-Path $Assets $folder.Name
                New-Item -ItemType Directory -Force $dest | Out-Null
                Copy-Item -Path (Join-Path $folder.FullName "*") -Destination $dest -Recurse -Force
                $loose++
            }
        }
        if ($roots.Count -eq 0) {
            # bare building and dungeon files, and bare quest packs (a folder with a QuestList)
            $blocks = @(Get-ChildItem $Temp -Recurse -File | Where-Object { $_.Name -match '(?i)\.(RMB|RDB)-.*\.json$' })
            if ($blocks.Count -gt 0) {
                New-Item -ItemType Directory -Force (Join-Path $Assets "WorldData") | Out-Null
                $blocks | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $Assets "WorldData") -Force }
                $loose++
            }
            foreach ($list in Get-ChildItem $Temp -Recurse -File -Filter "QuestList-*.txt") {
                $dest = Join-Path (Join-Path $Assets "QuestPacks") $list.Directory.Name
                New-Item -ItemType Directory -Force $dest | Out-Null
                Copy-Item -Path (Join-Path $list.DirectoryName "*") -Destination $dest -Recurse -Force
                $loose++
            }
        }
        if ($placed -gt 0 -or $loose -gt 0) {
            $added++
            if ($windowsOnly) {
                $converted.Add($name)
                Write-Host "  $name (converted from the Windows build)"
            } else {
                Write-Host "  $name"
            }
        } elseif (-not ($left | Where-Object { $_.StartsWith($name) })) {
            $left.Add("$name (nothing Daggerfall Unity reads in the archive)")
        }
    } catch {
        $failed.Add("$name ($($_.Exception.Message))")
        Write-Host "  $name failed: $($_.Exception.Message)" -ForegroundColor Yellow
    }
}
if (Test-Path $Temp) { Remove-Item $Temp -Recurse -Force }

# ---------------------------------------------------------------------------- summary

Step "Done"
Write-Host "$added of $($Collection.Count) files laid out in $Assets"
if ($converted.Count -gt 0) {
    Write-Host ""
    Write-Host "Converted from their Windows builds ($($converted.Count)):"
    $converted | ForEach-Object { Write-Host "  $_" }
}
if ($left.Count -gt 0) {
    Write-Host ""
    Write-Host "Left out:" -ForegroundColor Yellow
    $left | ForEach-Object { Write-Host "  $_" }
}
if ($failed.Count -gt 0) {
    Write-Host ""
    Write-Host "Failed (run again; if one keeps failing, send the log):" -ForegroundColor Yellow
    $failed | ForEach-Object { Write-Host "  $_" }
}
$zip = Join-Path $Work "Daggerfall Unity mods.zip"
if (Test-Path $zip) { Remove-Item $zip -Force }
tar.exe -a -c -f $zip -C $Out "assets"
Write-Host ""
Write-Host "Ready: $Assets (and $zip)" -ForegroundColor Green
Write-Host "On the RG477M: start Daggerfall Unity 477M once and finish its setup, close it, then copy"
Write-Host "this assets folder into Internal storage\Android\data\net.dfworkshop.dfu.rg477m\files\DaggerfallUnity"
Write-Host "Log of this run: $Log"
Stop-Transcript | Out-Null
