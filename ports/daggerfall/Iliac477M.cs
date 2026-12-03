using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;
using DaggerfallWorkshop.Game.Utility.ModSupport;
using DaggerfallWorkshop.Game.Utility.ModSupport.ModSettings;

// The setup steps of Cegmeister's Iliac Overhaul, done once for each mod when it is first found.
public static class Iliac477M
{
    const string Done = "Iliac477M.";

    struct Setting
    {
        public string Mod, Section, Key, Value;
        public Setting(string mod, string section, string key, string value) { Mod = mod; Section = section; Key = key; Value = value; }
    }

    static readonly Setting[] Settings =
    {
        // Free Rein does the riding, Tome of Battle the archery
        new Setting("roleplayrealism", "EnhancedRiding", "enhancedRiding", "False"),
        new Setting("roleplayrealism", "Modules", "advancedArchery", "False"),
        new Setting("better ambience", "Better Footsteps", "enable", "False"),
        new Setting("tome of battle", "ImprovedArchery", "Mode", "1"), // Global
    };

    static readonly string[][] Presets =
    {
        new[] { "big red hud", "Wilhelm" },
        new[] { "loadingscreen", "Vanilla Friendly" },
    };

    public static void Apply(ModManager manager, List<Mod> mods)
    {
        try
        {
            foreach (Mod mod in mods)
                Configure(mod);

            // every mod below the ones it depends on, as the game's own sort puts them
            bool sorted = mods.Any(m => m.Enabled && m.ModInfo.Dependencies != null &&
                m.ModInfo.Dependencies.Any(d =>
                {
                    Mod target = d.IsPeer ? null : manager.GetModFromName(d.Name);
                    return target != null && m.LoadPriority < target.LoadPriority;
                }));
            if (sorted)
                manager.AutoSortMods();

            // Darker Dungeons' campfires need it below Climates & Calories
            bool moved = LoadAfter(manager, mods, Named(mods, "darker dungeons"), Named(mods, "climates & calories"), sorted);
            moved |= LoadAfter(manager, mods, Named(mods, "puddle"), mods.Where(m => Matches(m, "world of daggerfall")).ToList(), sorted);
            moved |= sorted;
            if (moved)
            {
                manager.SortMods();
                ModManager.WriteModSettings();
            }
            PlayerPrefs.Save();
        }
        catch (Exception e)
        {
            Debug.LogException(e);
        }
    }

    static bool Matches(Mod mod, string name)
    {
        return mod.FileName.IndexOf(name, StringComparison.OrdinalIgnoreCase) >= 0;
    }

    static List<Mod> Named(List<Mod> mods, string name)
    {
        return mods.Where(m => Matches(m, name)).ToList();
    }

    static void Configure(Mod mod)
    {
        string key = Done + mod.FileName;
        if (PlayerPrefs.GetInt(key, 0) == 1 || !mod.HasSettings)
            return;

        var settings = Settings.Where(s => Matches(mod, s.Mod)).ToList();
        var presets = Presets.Where(p => Matches(mod, p[0])).ToList();
        if (settings.Count > 0 || presets.Count > 0)
        {
            ModSettingsData data = ModSettingsData.Make(mod);
            data.LoadLocalValues();
            foreach (string[] p in presets)
            {
                data.LoadPresets();
                Preset preset = data.Presets.FirstOrDefault(x => x.Title != null &&
                    x.Title.IndexOf(p[1], StringComparison.OrdinalIgnoreCase) >= 0);
                if (preset != null)
                    data.ApplyPreset(preset);
            }
            foreach (Setting s in settings)
            {
                Key k;
                if (data.TryGetKey(s.Section, s.Key, out k))
                    k.TextValue = s.Value;
            }
            data.Save();
        }
        PlayerPrefs.SetInt(key, 1);
    }

    // puts each of mods after (below) every one of anchors, once, or again after a sort; the mods
    // that need one of them below it go along, so no mod ends up above one it depends on
    static bool LoadAfter(ModManager manager, List<Mod> all, List<Mod> mods, List<Mod> anchors, bool again)
    {
        if (mods.Count == 0 || anchors.Count == 0)
            return false;
        string key = Done + "order." + mods[0].FileName;
        if (!again && PlayerPrefs.GetInt(key, 0) == 1)
            return false;
        PlayerPrefs.SetInt(key, 1);

        var order = all.OrderBy(m => m.LoadPriority).ToList();
        int last = anchors.Max(a => order.IndexOf(a));
        if (mods.All(m => order.IndexOf(m) > last))
            return false;

        var moving = new List<Mod>(mods);
        for (int i = 0; i < moving.Count; i++)
        {
            foreach (Mod m in order)
            {
                if (moving.Contains(m) || anchors.Contains(m) || order.IndexOf(m) > last || m.ModInfo.Dependencies == null)
                    continue;
                if (m.ModInfo.Dependencies.Any(d => !d.IsPeer && manager.GetModFromName(d.Name) == moving[i]))
                    moving.Add(m);
            }
        }
        moving = moving.OrderBy(m => order.IndexOf(m)).ToList();
        foreach (Mod m in moving)
            order.Remove(m);
        last = anchors.Max(a => order.IndexOf(a));
        order.InsertRange(last + 1, moving);
        for (int i = 0; i < order.Count; i++)
            order[i].LoadPriority = i;
        return true;
    }
}
