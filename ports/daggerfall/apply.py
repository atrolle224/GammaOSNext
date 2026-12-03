#!/usr/bin/env python3
"""Daggerfall Unity 477M: controller play on a checkout of Vwing's Android port.

usage: apply.py <checkout> [mono]

mono: the 32-bit Mono build, which compiles mods' C# when the game starts; without it, the
64-bit IL2CPP build, which runs only mods without scripts.
"""
import json
import os
import shutil
import sys

root = sys.argv[1]
mono = sys.argv[2:] == ["mono"]
here = os.path.dirname(os.path.abspath(__file__))


def edit(rel, old, new, count=1):
    path = os.path.join(root, rel)
    with open(path, encoding="utf-8-sig", newline="") as f:
        s = f.read()
    if s.count(old) != count:
        sys.exit(f"{rel}: expected {count} of {old!r}, found {s.count(old)}")
    with open(path, "w", encoding="utf-8", newline="") as f:
        f.write(s.replace(old, new))


for name in ("Gamepad477M.cs", "ControlsHelp477M.cs", "CrtOverlay477M.cs", "Iliac477M.cs", "ModShaders477M.cs", "ModNames477M.cs", "LogExport477M.cs"):
    shutil.copy(os.path.join(here, name), os.path.join(root, "Assets/Scripts/Game", name))

# Unity's Input System for the controllers, beside the old input the game reads (already "Both")
manifest = os.path.join(root, "Packages/manifest.json")
with open(manifest) as f:
    m = json.load(f)
m["dependencies"].setdefault("com.unity.inputsystem", "1.11.2")
with open(manifest, "w") as f:
    json.dump(m, f, indent=2)
    f.write("\n")

# own app beside Daggerfall Unity
edit("ProjectSettings/ProjectSettings.asset", "  productName: Daggerfall Unity\n", "  productName: Daggerfall Unity 477M\n")
edit("ProjectSettings/ProjectSettings.asset", "    Android: net.dfworkshop.dfu\n", "    Android: net.dfworkshop.dfu.rg477m\n")

# the on-screen controls hide while the controller is in use, and return on touch
edit("Assets/Android/Scripts/TouchscreenInputManager.cs",
     "public static bool IsTouchscreenActive => IsTouchscreenInputEnabled && isMobilePlatform && !_isInDaggerfallGUI;",
     "public static bool IsTouchscreenActive => IsTouchscreenInputEnabled && isMobilePlatform && !_isInDaggerfallGUI"
     " && !Gamepad477M.Active;")

# the collection's setup steps (settings, presets, load order) when its mods are first found
edit("Assets/Game/Addons/ModSupport/ModManager.cs",
     "                LoadModSettings();\n                SortMods();\n",
     "                LoadModSettings();\n                SortMods();\n                Iliac477M.Apply(this, mods);\n")

# a mod asking for another by its original name finds that mod's renamed Android build
mm = "Assets/Game/Addons/ModSupport/ModManager.cs"
edit(mm, "            return mods.FirstOrDefault(x => x.FileName.Equals(name, StringComparison.Ordinal));",
     "            return mods.FirstOrDefault(x => x.FileName.Equals(name, StringComparison.Ordinal)) ??\n"
     "                mods.FirstOrDefault(x => ModNames477M.Same(x.FileName, name));")
edit(mm, "                if (mods[i].Title == modTitle)\n                    return i;\n            }\n            return -1;",
     "                if (mods[i].Title == modTitle)\n                    return i;\n            }\n"
     "            for (int i = 0; i < mods.Count; i++)\n            {\n"
     "                if (ModNames477M.Same(mods[i].Title, modTitle))\n                    return i;\n            }\n            return -1;")

# mods converted from Windows builds: the game's own shaders for theirs
mod_cs = "Assets/Game/Addons/ModSupport/Mod.cs"
edit(mod_cs, "la.Obj = AssetBundle.LoadAsset(assetname);", "la.Obj = ModShaders477M.Fix(AssetBundle.LoadAsset(assetname));")
edit(mod_cs, "AddAsset(assetname, request.asset);", "AddAsset(assetname, ModShaders477M.Fix(request.asset));")
edit(mod_cs, "asset = AssetBundle.LoadAsset<T>(assetName);", "asset = ModShaders477M.Fix(AssetBundle.LoadAsset<T>(assetName));")
edit(mod_cs, "la.Obj = AssetBundle.LoadAsset<T>(assetName);", "la.Obj = ModShaders477M.Fix(AssetBundle.LoadAsset<T>(assetName));")

# the app's assets are unpacked on the first start even when the game files and mods were copied
# into its data folder before
edit("Assets/Scripts/Paths.cs",
     "            if (!Directory.Exists(streamingAssetsPath))\n            {\n",
     "            string unpacked = Path.Combine(streamingAssetsPath, \".unpacked477m\");\n"
     "            if (!File.Exists(unpacked))\n            {\n")
edit("Assets/Scripts/Paths.cs",
     "                    fastZip.ExtractZip(apkPath, dataPath, @\".*;-^(?!assets);-^\\/assets\\/bin\");\n                }\n",
     "                    fastZip.ExtractZip(apkPath, dataPath, @\".*;-^(?!assets);-^\\/assets\\/bin\");\n                }\n"
     "                File.WriteAllText(unpacked, \"\");\n")

# Mono builds only for 32-bit ARM on Android
if mono:
    edit("ProjectSettings/ProjectSettings.asset", "  scriptingBackend:\n    Android: 1\n", "  scriptingBackend:\n    Android: 0\n")
    edit("ProjectSettings/ProjectSettings.asset", "  AndroidTargetArchitectures: 2\n", "  AndroidTargetArchitectures: 1\n")

# a handheld: landscape either way up, never portrait
edit("Assets/Plugins/Android/AndroidManifest.xml", 'android:screenOrientation="fullSensor"',
     'android:screenOrientation="sensorLandscape"')

# 60 fps; the platform default is 30
edit("Assets/Resources/defaults.ini.txt", "TargetFrameRate=0\n", "TargetFrameRate=60\n")
print(f"{root}: controller play, net.dfworkshop.dfu.rg477m, {'32-bit Mono' if mono else '64-bit IL2CPP'}")
