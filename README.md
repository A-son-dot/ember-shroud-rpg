# Ember & Shroud — Godot 4.8 Vertical Slice (`v0.5`)

A zero-dependency, **Android + PC** classless discovery action RPG built with **100% Typed GDScript**, bundled CC0 **KayKit** 3D animated characters/weapons/dungeon props, procedural textures/audio/VFX, and the `gl_compatibility` renderer so it runs smoothly in Godot 4.8 on Android phones and PCs.

## Pillars & Features (`v0.5`)
- **Bundled CC0 3D Characters, Weapons & Props (KayKit):**
  - Animated `Knight` (`player.glb`), `Skeleton_Warrior` (`sentinel.glb`), `Skeleton_Rogue` (`stalker.glb`), and `Skeleton_Mage` (`wraith.glb`) with real skeletal animations and bone-socketed weapons/shield (`sword_1handed`, `axe_2handed`, `dagger`, `shield_badge`).
  - Decorated dungeon archway, courtyard stone slabs, lit torches, faction banners, rubble, gold reliquary chest, and build-piece models (`floor_tile`, `wall`, `torch_lit`, `table_alchemy`).
- **Stylized Procedural Textures (`TextureFactory`):** Seamless 128×128 triplanar grass, cobble, ruin stone, Shroud basalt, and wood materials generated at startup.
- **Unmistakable Visual & Audio Combat Cues:**
  - Overhead **3D Enemy HUD** (`EnemyBillboardHUD`) with health/posture bars and pulsing `✦ PARRY ✦` (gold), `⚠ DODGE ⚠` (red), and `★ STAGGERED ★` (amber) cues.
  - Expanding 3D **shockwave rings** on parries, runes, synergies, posture breaks, hearth/forge/discovery moments, weapon ribbon trail, hitstop, hit-flash overlays, floating damage numbers, and sparks.
  - **Vertical light pillars** rising above unclaimed weapon & rune shrines.
  - Synthesized **procedural SFX + looping Sanctuary/Shroud ambience** with live volume control.
- **Compass, Title Screen & Settings:**
  - Top-center **Compass Ribbon** showing `N/E/S/W` plus markers for the Hearth (`◆`), unclaimed shrines (`✦`), and living Shroud Sentinel (`☠`).
  - Atmospheric **Title Overlay** (`v0.5 · KAYKIT 3D EDITION`) with `PLAY`, `SETTINGS`, and `RESET SAVE`.
  - **Settings Modal** with Camera Sensitivity slider, Audio Volume slider, and Dynamic Thumbstick toggle.
  - Crisp **vector icons** on every touch combat & utility button.
- **Classless Discovery & Enshrouded Survival Loop:**
  - Find weapons (`Iron Longsword`, `Warden Greataxe`, `Shadow Daggers`) and runes (`Flame Brand`, `Frost Ward`, `Gale Step`); build mastery (`+8%/lvl`) and Forge upgrades up to `+5` (`+15%/tier`).
  - Elemental synergies tracked in the **Warden Codex**: *Thermal Shatter*, *Frost Shatter*, and *Wildfire Detonation*.
  - Harvest Timber, Stone, Emberbloom, and Frostmoss; 6-piece modular building (`Floor`, `Wall`, `Roof`, `Brazier`, `Alchemy Table`, `Forge Anvil`) with rotate/dismantle refunds, Hearth Comfort, Glider, Shroud Zone, and Shadow Anchor Obelisk.

---

## Opening on Godot 4.8 for Android (No PC Required)
1. Install **Godot 4.8** on your Android device.
2. Unzip `ember_shroud_rpg` into a fresh writable folder (e.g., `Documents/ember_shroud_rpg_v05`). *(Delete old `.godot/` if replacing an earlier version.)*
3. Open Godot → **Import** → select `project.godot`.
   - **Tip:** Switch to **Gboard** before editing scripts on Samsung phones.
4. Tap **Run** — confirm the title screen shows **`v0.5 · KAYKIT 3D EDITION`** and tap **PLAY**. Touch Controls auto-show on mobile/touchscreens and on first touch.

---

## Controls

| Action | Touchscreen | Keyboard / Mouse | Gamepad |
| --- | --- | --- | --- |
| Move | Left Thumbstick (dynamic) | `W A S D` | Left Stick |
| Camera | Drag right side of screen | Mouse (or `Arrow` keys) | Right Stick |
| Jump / Glide | `GLIDE` | `Space` | `A` / Cross |
| Light Attack / Gather / Place | `ATK` | `J` or Left Click | `X` / Square |
| Heavy Attack (Posture) | `HVY` | `K` or Right Click | `Y` / Triangle |
| Dodge Roll (i-frames) | `DODGE` | `Shift` | `B` / Circle |
| Parry / Reflect Orbs | `PARRY` | `Q` | `LB` / L1 |
| Cast Rune | `RUNE` | `E` | `RB` / R1 |
| Lock-On Target | `LOCK` | `Tab` | `R3` |
| Interact / Gather / Place | `USE` | `F` | `LT` / L2 |
| Toggle Build Mode | `BUILD` | `B` | D-Pad Down |
| Cycle Piece *(Build Mode)* | `PIECE` | `R` | D-Pad Up |
| Rotate Piece *(Build Mode)* | `ROT` | `T` | — |
| Dismantle *(Build Mode)* | `DEL` | `X` | — |
| Swap Discovered Weapon | `WPN` | `1` | D-Pad Left |
| Swap Discovered Rune | `RUNE+` | `2` | D-Pad Right |
| Apply Flame Oil | `OIL` | `3` | — |
| Drink Hearth Flask | `HEAL` | `4` | — |
| Settings | Top-right Gear btn | — | — |
| Open Warden Codex | Top-right `Codex` btn | `C` | — |
| Toggle Touch UI | Top-right `Touch UI` btn | `F1` | — |

---

## Project Layout
```
ember_shroud_rpg/
├── project.godot
├── .github/workflows/export.yml    # Free Linux/Windows/Android CI template
├── assets/models/                  # Bundled CC0 KayKit characters, weapons & dungeon props
│   ├── LICENSE_KAYKIT_CC0.txt
│   ├── player.glb / sentinel.glb / stalker.glb / wraith.glb
│   ├── weapons/                    # sword_1handed, axe_2handed, dagger, shield_badge + texture atlases
│   └── props/                      # wall, wall_arched, pillar_decorated, floor_tile, torch_lit, etc.
├── resources/
│   ├── weapons/                    # iron_longsword, warden_greataxe, shadow_daggers
│   └── runes/                      # flame_brand, frost_ward, gale_step
├── scripts/
│   ├── core/       # InputSetup, GameEvents, SaveManager, NetworkManager, SoundManager, VfxManager, TextureFactory, ModelLoader
│   ├── data/       # WeaponData, RuneData
│   ├── player/     # PlayerController, WeaponRibbonTrail
│   ├── enemies/    # EnemyBillboardHUD, ShroudSentinel, ShroudStalker, CinderWraith, ShadowOrb
│   ├── world/      # MainWorld, HearthShrine, ShroudZone, DiscoveryPedestal, BuildPiece, GatherNode
│   └── ui/         # HUDController, CompassBar, TitleOverlay, SettingsPanel, TouchControls, TouchThumbstick, TouchActionButton, CodexPanel
└── scenes/
    ├── main.tscn
    ├── player/player.tscn
    ├── enemies/    # shroud_sentinel, shroud_stalker, cinder_wraith
    ├── world/      # hearth_shrine, shroud_zone, discovery_pedestal, build_piece, gather_node
    └── ui/hud.tscn
```

## Asset Credits
- 3D characters, weapons, shield, and dungeon props by **Kay Lousberg (KayKit)** — licensed under **CC0 1.0 Universal (Public Domain)**. See `assets/models/LICENSE_KAYKIT_CC0.txt`.
- Procedural textures, audio SFX/ambience, shockwave VFX, and vector HUD icons generated directly in GDScript.
