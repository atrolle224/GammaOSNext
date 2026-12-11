RG477M DAIJISHOU SETUP
======================

Daijishou with every emulator and port wired to the RG477M builds. No root needed.

0. FIRST: THE CONTROLLER MODE
   Pull down the drop-down bar and set the controller mode to Xbox (if it is
   called Swap ABXY, turn the swap off). Everything here expects the Xbox
   layout: A is the bottom face button. To check, open OSRS Pad and press
   the bottom face button: its controller test should say BUTTON_A (96).

1. INSTALL THE APPS
   - Daijishou from the Play Store (it is free).
   - The APKs in the APKs folder you use. GameCube and Wii start Dolphin MMJR2
     477M; Dolphin 477M is the second player there. Both have RetroAchievements
     (MMJR2: Settings > Config > General > RetroAchievements Account).
     PrimeHack 477M is the third player, for the Metroid Prime games: long-press
     a Prime game, Set player, PrimeHack 477M. Right stick aims, R2 fires.

2. COPY THE FOLDERS
   - "Internal storage" goes to the root of internal storage (you get /RetroArch).
   - "SD card" goes to the root of the SD card (you get /ROMs, one folder per
     system, plus a folder with a placeholder file for each port).
   - "Daijishou platforms" goes anywhere on the device, e.g. Download.

3. IMPORT THE PLATFORMS IN DAIJISHOU
   In Daijishou's library settings, use Import platform and pick each .json in
   "Daijishou platforms" (the menu names can differ a little between Daijishou
   versions). An imported platform has the 477M app as its first player, which
   Daijishou uses unless you pick another.
   Then give each platform its sync path: its folder in ROMs on the SD card
   (gb, snes, ps2...; a port's own folder, e.g. ROMs/fallout).

   RETROARCH 477M
   - The cores for every console here are inside the app, nothing to download.
   - Internal storage/RetroArch/retroarch.cfg is the one config: the cards and
     the app's own icon use it. Copying it again logs RetroAchievements out:
     Settings > Achievements, sign in once (only a token is kept).
   - CRT look on every core: CRT Lottes Fast, one light pass (config/global.slangp
     for Vulkan cores, global.glslp for GL cores like Mupen64Plus-Next). Others:
     Quick Menu > Shaders > Load Shader Preset > shaders_slang > crt, then Save >
     Save Global Preset (zfast-crt lighter still, crt-royale the heaviest).
     CRT off (or on again): Settings > Video > Video Shaders, at the top.
   - The app puts this RetroArch folder (config, shaders, controller profiles)
     in place by itself, never replacing a file already there.
   - Refresh rate: Settings > Video > Output > Screen Resolution lists the
     screen's modes (60, 90, 120 Hz...) and switches to the one chosen.
   - Controllers: the built-in controls and any Bluetooth or USB controller
     (Xbox 360, 8BitDo...) all play as player 1, with RetroArch's controller
     profiles in RetroArch/autoconfig.

   PORT CARDS (Fallout, Fallout 2, Perfect Dark, Morrowind, Ultima Online,
   Old School RuneScape, Baldur's Gate 1 and 2, Icewind Dale, Planescape:
   Torment, Daggerfall, EverQuest Online Adventures, .hack//Epitaph): each folder holds one
   .port file, which is the "game" Daijishou shows and launches:
     ROMs/fallout        Fallout.port
     ROMs/fallout2       Fallout 2.port
     ROMs/perfectdark    Perfect Dark.port
     ROMs/morrowind      Morrowind.port
     ROMs/ultimaonline   Ultima Online.port
     ROMs/runescape      Old School RuneScape.port
     ROMs/baldursgate    Baldur's Gate.port
     ROMs/baldursgate2   Baldur's Gate II.port
     ROMs/icewinddale    Icewind Dale.port
     ROMs/planescape     Planescape Torment.port
     ROMs/daggerfall     Daggerfall.port
     ROMs/eqoa           EverQuest Online Adventures.port
     ROMs/epitaph        Epitaph.port (the game itself goes in GameNative/CustomGames/Epitaph
                         on internal storage: run Install-ReFragment-477M on the PC)
   If a card shows nothing: check its sync path is that folder, then sync the
   platform again (Daijishou only lists files after a sync).

4. RETROARCH 477M
   Start one RetroArch game from Daijishou, then in RetroArch:
   - Main Menu > Online Updater > Core Downloader: gambatte, mgba, fceumm,
     snes9x, genesis_plus_gx, mednafen_ngp, swanstation, pcsx_rearmed,
     dosbox_pure (DOS), mupen64plus_next (N64, "Mupen64Plus-Next GLES3").
   - Settings > Achievements > sign in to RetroAchievements (it is already on).
   RetroArch games from Daijishou use /RetroArch/retroarch.cfg, with the RG477M
   controller profile; BIOS files go in /RetroArch/system (Sega CD: bios_CD_U.bin;
   PlayStation: scph5501.bin).

   DOS (DOSBox Pure): put each game as a .zip in ROMs/dos (no unzipping needed).
   L3 opens its menu: the start menu, the on-screen keyboard (L/R switch tabs)
   and the controller mapper. Games it knows get a controller layout by
   themselves; others get the keyboard on the pad (d-pad/left stick arrows,
   Start Enter, Select Esc, A Ctrl, B Alt, X Space, Y Shift).
   MOUSE ON THE STICK for a game played with the mouse: L3 > Controls >
   port 1 > "Mouse w/ Left Analog": the left stick moves the pointer, A (the
   bottom button) clicks, B right-clicks, X middle-clicks, L2/R2 change the
   pointer's speed. DOSBox Pure keeps the choice for that game.

   WINDOWS 98 (DOSBox Pure, games that say "must be run under Windows"):
   ROMs/win98 has its own settings (64 MB, a fast Pentium, S3 video, Voodoo 3D),
   and the mouse on the left stick from the start: A clicks, B right-clicks,
   X middle-clicks, L2/R2 pointer speed (config/remaps/DOSBox-pure/win98.rmp).
   a. Put your Windows 98 SE CD image (.iso, or .cue/.bin) in ROMs/win98 and start
      it from the Windows 98 card. In DOSBox Pure's menu choose
      "[ Boot and Install New Operating System ]", then a 2 GB disk.
   b. Windows setup runs (about 30-60 minutes); type your product key when asked.
      The installed Windows is kept in RetroArch/system as a .img file.
   c. For each game: put its CD image or .zip in ROMs/win98, start it, choose
      "[ Run Installed Operating System ]" and install it from the CD (D: is the
      game's files, E: its CD). Start it the same way afterwards.
   Right stick = mouse, R2/L2 = mouse buttons, L3 = on-screen keyboard and menu.

5. LOOK AND FEEL
   - Wallpapers: Epic ArtBook Noir (by Jamesinorbit, from Daijishou's gallery).
     In Daijishou's settings, open Wallpaper packs and download Epic ArtBook
     Noir there; it matches the platforms by their short names, so every
     imported platform gets its wallpaper. Offline, the same pack for these
     platforms is in "Daijishou wallpapers/EpicArtBookNoir" (with its index.json)
     to import from the device, or to set per platform.
   - RetroAchievements: sign in in Daijishou's settings, then add its
     RetroAchievements widgets on the Widgets page.
   - Your Android apps: Daijishou's Android platform.

PHANTASY STAR ONLINE EPISODE I & II ON SCHTSERV
   Both Dolphin MMJR2 477M and Dolphin 477M start PSO Episode I & II (US) with
   SCHTSERV's Broadband Adapter (tapserver 3.18.217.27:9501) and a raw memory card.
   1. Register your game's serial at https://api.schtserv.com/MyHL/ first.
   2. In PSO: Options > Network Option > Provider Option > Yes. Create the network
      file on the memory card, then Network Setup > pick a provider > Edit Menu:
      "Automatically Obtain an IP Address", "Do not automatically Disconnect",
      DNS Manual, primary 3.18.217.27, secondary blank. Leave the proxy empty, save.
   3. Choose Online on the title screen.
   If you keep getting error 102: turn on the cheat "SCHTSERV: fix error 102" for
   your version in PSO's game settings, and Enable Cheats in Dolphin's settings.

PHANTASY STAR ONLINE (DREAMCAST) ON SYLVERANT
   Flycast 477M boots PSO on the emulated modem through DCNet, which is
   how Ives' patched PSO Ver. 2 reaches Sylverant on its own.
   1. Put Ives' patched PSO image in ROMs/dreamcast and start it from the Dreamcast card.
   2. Enter your serial number and access key when PSO asks (the one on your
      disc's case; a shared public key works but must never be registered on
      Sylverant's site).
   3. Choose Online. Don't use save states, fast forward or the menu while online.

MORROWIND WITH THE EXPANDED VANILLA MOD LIST
   On your PC, run RG477M-Morrowind.ps1 (GammaOSNext/ports/openmw). It makes
   C:\Morrowind477M\Morrowind Android and a zip of it; put that folder in the
   RG477M's Internal storage\Documents (you get Documents/Morrowind Android with
   Data Files and momw inside). In OpenMW Mali Mobile's settings keep "Use the
   installed mod list" ticked. The Morrowind platform starts the game directly
   with the list's load order and grass; the app uses its own handheld shadow
   and shader settings instead of the list's PC ones (change them in the app).

OLD SCHOOL RUNESCAPE WITH THE CONTROLLER (no root needed)
   1. Install Old School RuneScape from the Play Store, and OSRS-Pad-477M.apk.
   2. Open OSRS Pad > Accessibility settings and turn it on. If Android says
      it's a restricted setting: OSRS Pad > App info > the ⋮ menu (top right)
      > Allow restricted settings, then turn it on again.
   3. Start Old School RuneScape from the Ports. Start shows the controls.

BALDUR'S GATE, ICEWIND DALE AND PLANESCAPE: TORMENT WITH THE CONTROLLER
   Install Beamdog's Android versions from the Play Store and set up OSRS Pad as
   above. Their port cards open each game through OSRS Pad: the left stick is
   the cursor, the right stick or d-pad scrolls the map, A taps, B goes back,
   Y long-presses, L1/R1 zoom. Start shows the controls.

DAGGERFALL (DAGGERFALL UNITY 477M)
   Daggerfall itself is free in Steam. On the PC, with the RG477M plugged in on
   File transfer, run "Daggerfall mods.cmd" (the mods, below), then
   "Daggerfall copy to 477M.cmd": it puts the game files and the mods in the
   app's data folder on the RG477M and the APKs in Download. Then on the RG477M
   tap DaggerfallUnity-477M-32bit.apk in Download (it runs every mod; if Android
   says it isn't compatible, DaggerfallUnity-477M.apk). The game finds its files
   by itself. Both controllers work at once; the controls show at every start
   (Select + R3 brings them back): left stick moves, right stick looks, R2
   attacks, L2 casts, A activates, B jumps, X draws the weapon, Y inventory,
   Start pauses. Touching the screen brings the on-screen controls back.

   Mods (Cegmeister's Iliac Overhaul): "Daggerfall mods.cmd" downloads the
   collection with your Nexus key (Android builds where a mod has one; a mod
   with only a Windows build is converted for Android) into
   C:\Daggerfall477M\Daggerfall Unity mods\assets.
   The app does the collection's setup steps when it first finds its mods:
   Darker Dungeons below Climates & Calories, Iliac Puddle No More below World
   of Daggerfall, Roleplay & Realism's riding and archery off (Free Rein and
   Tome of Battle do those), Better Ambience's footsteps off, Tome of Battle's
   archery on Global, and the Vanilla Friendly and Wilhelm's Big Hud presets.
   Mods with scripts run only in DaggerfallUnity-477M-32bit.apk.

PLAYSTATION
   PlayStation starts RetroArch with SwanStation, the open-source branch of
   DuckStation's emulator, already set up for the RG477M: 4x resolution (sharp at
   1280x960), PGXP geometry and texture correction, true colour, fast boot, the
   controller profile and RetroAchievements. Its options are in
   /RetroArch/config/SwanStation/SwanStation.opt (Quick Menu > Core Options).
   It needs a PlayStation BIOS, e.g. scph5501.bin, in /RetroArch/system.
   The DuckStation app itself (Play Store) is the third player: hold the game in
   Daijishou to pick it. DuckStation is not open source any more, so it is used
   as it is; sign in to RetroAchievements in its Settings > Achievements.
