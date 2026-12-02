# RG477M-Daggerfall-Mods.ps1: Cegmeister's Iliac Overhaul (Nexus collection bwwfyz, revision 1)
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
    @(43, 987, 'as-is', 'Taverns Redone'),
    @(307, 7539, 'android', 'Daggerfall Expanded Textures'),
    @(376, 5563, 'android', 'Dynamic Skies'),
    @(677, 5001, 'android', 'Quest Actions Extension'),
    @(2, 5453, 'android', 'Daggerfall Unity Quest Pack 1'),
    @(225, 6045, 'android', 'Fixed Dungeon Exteriors'),
    @(134, 3914, 'android', 'Basic Roads'),
    @(16, 3907, 'android', 'Roleplay and Realism'),
    @(61, 3912, 'android', 'Roleplay and Realism - Items'),
    @(249, 5677, 'android', 'World of Daggerfall Project'),
    @(14, 3911, 'android', 'Archaeologists'),
    @(549, 7287, 'as-is', 'NPC Flat Replacer'),
    @(528, 5673, 'android', 'RMB Resource Pack'),
    @(239, 6838, 'android', 'Lively Cities'),
    @(483, 6874, 'android', 'The Red Lantern Guild'),
    @(9, 4382, 'windows', 'Handpainted model replacements'),
    @(483, 6879, 'android', 'The Red Lantern Guild - Lively Cities Compatibility'),
    @(483, 6877, 'android', 'The Red Lantern Guild - FDA Compatibility'),
    @(483, 5771, 'as-is', 'The Red Lantern Guild - Beautiful Cities Compatibility'),
    @(18, 54, 'as-is', 'Birds in Daggerfall'),
    @(144, 1733, 'as-is', 'Improved Interior Lighting'),
    @(189, 3133, 'as-is', 'Convenient Quest Log'),
    @(139, 2258, 'as-is', 'Better Ambience'),
    @(33, 5185, 'android', 'Windmills of Daggerfall'),
    @(91, 1914, 'windows', 'Readied Spellcasting Hands'),
    @(344, 5993, 'android', 'Finding My Religion'),
    @(417, 2383, 'as-is', 'New Paintings'),
    @(242, 5343, 'as-is', 'Diverse Weapons'),
    @(333, 5994, 'android', 'Fixed Desert Architecture'),
    @(100, 6944, 'windows', 'Unofficial Block Location and Model fixes'),
    @(38, 3093, 'windows', 'Loading Screen'),
    @(41, 664, 'windows', 'Harvestable Crops'),
    @(882, 5773, 'android', 'DET Harvestable Crops'),
    @(509, 6558, 'android', 'Elves and Beastfolk - Resources'),
    @(509, 6559, 'android', 'Elves and Beastfolk - Replaces'),
    @(720, 5324, 'android', 'Beautiful Cities of Daggerfall'),
    @(229, 7056, 'android', 'Famous Faces of the Iliac Bay'),
    @(222, 3355, 'windows', 'Bestiary'),
    @(372, 5151, 'android', 'Daggerfall Enemy Expansion'),
    @(566, 5321, 'android', 'Beautiful Villages of Daggerfall'),
    @(276, 4887, 'android', 'Aquatic Sprites'),
    @(298, 3860, 'android', 'Viewable Skill Progress'),
    @(102, 5377, 'as-is', 'Prostitutes And Lovers'),
    @(176, 5089, 'android', 'Dungeon Loot - Lootable Dungeon Containers'),
    @(321, 3857, 'android', 'Temples Cure Poison'),
    @(70, 4093, 'android', 'Decorator'),
    @(561, 6468, 'android', 'Bards And Balladeers'),
    @(390, 4735, 'as-is', 'Wilderness Overhaul'),
    @(201, 5728, 'android', 'Quest Offer Locations'),
    @(204, 5459, 'android', 'Random Little Quests'),
    @(292, 3861, 'android', 'Rest Warning If Unwell'),
    @(76, 3869, 'android', 'Physical Combat And Armor Overhaul'),
    @(158, 1920, 'windows', 'World Tooltips'),
    @(520, 7668, 'android', 'Warm Ashes - Wilderness Events Encounters and Critters'),
    @(232, 5574, 'as-is', 'Usable Starting Equipment'),
    @(325, 4545, 'android', 'Bloodfall - Combat effects'),
    @(140, 1908, 'windows', 'Sneak and Crouch Combined'),
    @(286, 3420, 'as-is', 'Darker Dungeons'),
    @(881, 4660, 'android', 'Vanilla Combat Event Handler'),
    @(733, 6456, 'android', 'Shield Widget'),
    @(122, 3913, 'android', 'Travel Options'),
    @(49, 3288, 'as-is', 'Climates and Calories'),
    @(211, 3983, 'android', 'Drafty Secret Doors'),
    @(200, 4984, 'android', 'Jobs of the Thieves Guild'),
    @(71, 329, 'as-is', 'Start Saver'),
    @(666, 6562, 'android', 'Redguards of Hammerfell'),
    @(92, 2308, 'as-is', 'Realistic Wagon'),
    @(235, 1703, 'as-is', 'Skill Books'),
    @(257, 6513, 'as-is', 'Language Skills Overhaul'),
    @(515, 6832, 'android', 'Betony Restored'),
    @(106, 4330, 'android', 'Repair Tools'),
    @(300, 3329, 'as-is', 'The Penwick Papers'),
    @(719, 3694, 'as-is', 'First-Person-Lighting'),
    @(217, 3233, 'as-is', 'Skulduggery - A Thief Overhaul'),
    @(716, 6745, 'android', 'Thieves Guild Pimps And Pushers'),
    @(234, 3221, 'as-is', "Soldier's Luxury - Guild Renovation Project"),
    @(240, 3232, 'as-is', 'Paints And Dyes'),
    @(668, 6564, 'as-is', 'Regional NPCs'),
    @(586, 3608, 'as-is', 'Retro-Frame'),
    @(860, 8058, 'android', 'Weapon Widget'),
    @(485, 6952, 'android', 'Cities Overhauled - Armourers'),
    @(507, 4886, 'android', 'Varied Wealthy Homes'),
    @(697, 5548, 'as-is', "An Adventurer's Guide to Witch Covens"),
    @(491, 5718, 'as-is', 'Locations Overhauled - Privateers Hold'),
    @(680, 5086, 'android', 'Guaranteed Ingredient Lootdrops'),
    @(780, 8078, 'android', 'Handheld Torches'),
    @(178, 3618, 'as-is', 'Lives of Raiders - Banditry Events'),
    @(584, 6953, 'android', 'Village of Fishguard'),
    @(364, 5165, 'android', 'Villager Reactions'),
    @(183, 4892, 'android', 'Leveling Inspiration'),
    @(425, 7461, 'as-is', 'Dynamic Music'),
    @(464, 3852, 'android', 'Trimmable Armor'),
    @(199, 1846, 'as-is', 'Rumors of the Iliac Bay'),
    @(731, 5433, 'android', 'Advanced Dialogue'),
    @(914, 5542, 'android', 'No More LED Lights'),
    @(59, 1039, 'as-is', 'Inventory Filter'),
    @(879, 5600, 'android', 'Orsinium Belongs to the Orcs'),
    @(732, 6989, 'android', 'Guilds Overhauled - Thieves'),
    @(906, 8072, 'android', 'Tome of Battle'),
    @(984, 7053, 'android', 'Dramatic Deaths'),
    @(431, 6007, 'as-is', 'Expanded Info'),
    @(1076, 6011, 'as-is', 'Expanded Info - Detailed Descriptions'),
    @(422, 3013, 'as-is', 'Games And Gambling'),
    @(714, 6425, 'as-is', "Cheb's Necromancy"),
    @(337, 3108, 'as-is', 'Main Quest Identifier'),
    @(451, 5202, 'android', 'Locked Loot Containers - Chest And Loot Overhaul'),
    @(903, 6009, 'android', 'Simple Minimap'),
    @(121, 625, 'as-is', 'Realtime Reflections'),
    @(570, 6909, 'as-is', 'Forts Overhauled - Llugwych'),
    @(704, 3548, 'as-is', 'Fixed Dungeon Quest Markers'),
    @(885, 5167, 'android', 'Wandering Foes of Daggerfall'),
    @(571, 6888, 'as-is', 'Forts Overhauled - Woodborne Hall'),
    @(975, 5091, 'android', 'Piece of Chalk'),
    @(916, 4815, 'android', 'Sit And Loiter'),
    @(990, 5436, 'android', 'Seat of the Direnni'),
    @(788, 4091, 'android', 'Selfie Cam'),
    @(985, 5211, 'android', 'Warm Ashes High Seas - Pirates and Ship Encounters'),
    @(330, 2533, 'as-is', 'Ambient Weather'),
    @(103, 3866, 'android', 'Reasonable Blood'),
    @(1070, 6133, 'as-is', 'Calendar'),
    @(484, 7516, 'as-is', 'Crossbows'),
    @(909, 5488, 'android', 'SphincterVision Messages for your Eyes'),
    @(889, 6869, 'android', 'SphincterVision Feeling Lucky'),
    @(690, 6332, 'as-is', 'Witch Curses - Vampirism And Lycanthropy'),
    @(1080, 6868, 'android', 'Detailed Ships'),
    @(251, 2021, 'as-is', "Nine's Cathay"),
    @(1060, 5889, 'android', 'Tome of Battle Addendum'),
    @(1015, 5392, 'android', 'Arrow Variety'),
    @(1131, 8043, 'android', 'Come Sail Away'),
    @(989, 5228, 'windows', 'Daggerfall Enemy Expansion compat for Bestiary'),
    @(362, 2064, 'as-is', 'Lootable Villagers'),
    @(567, 6908, 'as-is', 'Cities Overhauled - Orsinium'),
    @(854, 7544, 'android', 'Free Rein'),
    @(194, 4896, 'android', 'Town Greetings of the Iliac Bay'),
    @(1032, 7100, 'android', 'Vampire Diversity ReVamped'),
    @(1198, 6840, 'android', 'Atlas of the Iliac Bay'),
    @(1074, 6810, 'as-is', 'Dress Code System'),
    @(804, 4154, 'windows', 'Reanimated Animals'),
    @(287, 1859, 'as-is', 'Better Dungeon Exits'),
    @(1048, 5640, 'android', 'SphincterVision Treachery'),
    @(1023, 5427, 'android', 'Falling Down'),
    @(1082, 6061, 'android', 'DaggerStats'),
    @(964, 5394, 'android', 'DaggerBlood'),
    @(1067, 5978, 'as-is', 'Kites'),
    @(1192, 6929, 'windows', 'Harmony'),
    @(1035, 7303, 'as-is', 'Big Red HUD'),
    @(728, 3722, 'as-is', 'Monster-University'),
    @(706, 3849, 'android', 'Immersive Footsteps'),
    @(1152, 6943, 'android', 'Get Your Bearings'),
    @(324, 1883, 'as-is', 'Subtitled Cinematics'),
    @(796, 4956, 'windows', 'Map Hours'),
    @(513, 2840, 'as-is', 'Argonians Remastered'),
    @(770, 4231, 'as-is', 'Spell Scrolls'),
    @(1196, 6594, 'android', 'Skulduggery Fixer'),
    @(1203, 7167, 'as-is', 'True Billboard Pitch'),
    @(366, 2100, 'as-is', 'Wilderness Herbalism'),
    @(1086, 6293, 'android', 'Die Harder'),
    @(1260, 7232, 'android', 'Foraging'),
    @(1165, 6706, 'android', 'Killer Instincts'),
    @(1274, 7108, 'as-is', 'Dungeons of Daggerfall - Vanilla Redux'),
    @(928, 6963, 'android', 'SphincterVision Paint the Town'),
    @(1272, 7070, 'as-is', 'Dungeons of Daggerfall'),
    @(550, 2999, 'as-is', 'Provinces of Iliac Bay (map)'),
    @(1341, 7565, 'as-is', 'Daggerfall Dungeon Variety'),
    @(902, 4655, 'as-is', 'Reputation Consequences'),
    @(1250, 7016, 'android', 'Guilds Overhauled - Dark Brotherhood'),
    @(1291, 7997, 'android', 'Tamriel Atelier'),
    @(1234, 7148, 'as-is', 'RVQ - Rebalanced Vanilla Quests'),
    @(1262, 6986, 'android', 'Locations Overhauled - Shedungent'),
    @(905, 4700, 'android', 'Helmet Material Fixes'),
    @(1362, 7433, 'android', 'WanderingNPCs'),
    @(1305, 7269, 'android', 'Improved Interior Lighting - Fixed'),
    @(363, 2195, 'as-is', "Nine's Unique Wear"),
    @(1285, 7139, 'android', 'Church Bells of Daggerfall'),
    @(1301, 7208, 'as-is', 'Dynamic Combat Feedback'),
    @(1236, 6805, 'android', 'SphincterVision Crowd Control'),
    @(1271, 7065, 'android', 'Guilds Overhauled - Knights of the Horn'),
    @(735, 6821, 'android', 'SphincterVision Snowless Swamp and Jungle'),
    @(1304, 7272, 'as-is', 'Iliac Puddle No More'),
    @(1313, 7311, 'as-is', "There's a Hole in the Bottom of the Ocean (Abyssal Dungeons)"),
    @(1366, 7420, 'as-is', 'Daggerfall - Living World'),
    @(1204, 6893, 'android', 'Improved Flat NPC Interaction'),
    @(1214, 6885, 'as-is', 'DoomFeud'),
    @(1292, 7159, 'as-is', 'Wild Ingredients'),
    @(1224, 6716, 'as-is', 'Daggerfall Fishing Framework'),
    @(1225, 6720, 'as-is', 'Smart Autosave'),
    @(1377, 7605, 'android', 'Seasons of the Iliac Bay (1.2)'),
    @(1264, 7105, 'android', 'Cloth Hats and Gloves'),
    @(1270, 7058, 'android', 'Roleplay and Realism Items Armor Adds'),
    @(1275, 7652, 'android', 'Jak-Be-Nimbel'),
    @(1396, 7576, 'as-is', 'Windfall'),
    @(1316, 7279, 'as-is', 'Potion Seller'),
    @(1397, 7588, 'as-is', 'Heat Haze'),
    @(1356, 7366, 'as-is', 'Climbing Overhaul'),
    @(1266, 7088, 'as-is', 'Restored Buildings (Orc Hovels and Towers)'),
    @(1390, 7556, 'as-is', "Sands of the Alik'r"),
    @(1401, 7621, 'as-is', 'Snowfall'),
    @(1311, 7259, 'windows', 'Handpainted Model Replacements 2.20 Fix'),
    @(1359, 7389, 'as-is', 'Weathermancy Magic Spell Pack'),
    @(717, 6586, 'as-is', "Wilhelm's Retro Experience - Big Hud"),
    @(717, 6347, 'as-is', "Wilhelm's Retro Experience - Free Rein"),
    @(717, 3657, 'as-is', "Wilhelm's Retro Experience - Retro-Frame"),
    @(391, 2475, 'as-is', 'HUD Torch Indicator'),
    @(717, 4142, 'as-is', "Wilhelm's Retro Experience - HUD"),
    @(1386, 7529, 'android', 'Better Town Performance'),
    @(838, 6296, 'as-is', 'Vanilla Friendly Loading Screens')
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
