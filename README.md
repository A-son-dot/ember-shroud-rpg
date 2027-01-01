# Ember & Shroud — Godot 4 Vertical Slice

A zero-dependency, **Android + PC** classless discovery action RPG prototype built with **100% Typed GDScript** and the `gl_compatibility` renderer so it runs smoothly in the Godot Android editor and on low/mid-range phones.

## Pillars in This Slice
- **Classless Discovery Progression:** No fixed classes. Find weapons (`Iron Longsword`, `Warden Greataxe`, `Shadow Daggers`) and ancient runes (`Flame Brand`, `Frost Ward`, `Gale Step`) at world pedestals. Hits build per-weapon mastery XP saved automatically.
- **Souls + Witcher Combat:** Input-buffered 3-hit light combos, heavy posture-breakers, dodge roll i-frames, timed perfect parries (massive poise damage), Flame Oil blade coating, Hearth Flask healing, and **elemental synergies**:
  - `Frost Ward` (applies **Chilled**) + `Flame Brand` = **Thermal Shatter**
  - `Frost Ward` (**Chilled**) + **Heavy Attack** = **Frost Shatter**
  - `Flame Brand` / Flame Oil (**Burning**) + `Gale Step` = **Wildfire Detonation**
- **Enshrouded World Loop:**
  - **Hearth Shrine (Sanctuary Ridge):** Rest to heal, refill flasks & oils, extend your Rested buff, and save progress.
  - **Modular Snap-Building:** Build `Floor`, `Wall`, and `Brazier` pieces inside the Hearth's 14 m radius to raise **Comfort Level** (boosts Rested duration & Shroud resistance timer).
  - **Glider:** Press Jump while falling off Sanctuary Ridge to glide down into the Ruin Overlook or Shroud Basin.
  - **Shroud Zone & Sentinel Boss:** Lower valley fills with corrupted mist and counts down your Shroud Timer. Defeat the **Shroud Sentinel** to permanently clear the mist and unlock its Bestiary entry.
- **Multiplayer-Ready Architecture:** Autoloaded `NetworkManager` provides an `ENetMultiplayerPeer` scaffold (`host_game`, `join_game`, `disconnect_game`) ready to pair with `netfox` + `netfox.noray` for NAT-free co-op and 16–32 player faction realms.

---

## Opening on Godot for Android (No PC Required)
1. Install **Godot 4.3+** (4.4–4.7 recommended) on your Android device.
2. Copy or unzip the `ember_shroud_rpg` folder into a writable directory (e.g., `Documents/ember_shroud_rpg`).
3. Open Godot → **Import** → select `project.godot`.
   - **Tip:** If you use a Samsung phone, switch to **Gboard** before editing scripts (Samsung Keyboard has a known input bug in the Godot Android editor).
   - **Tip:** Note that `project.godot` selects `Jolt Physics` under `[physics]`. On Godot 4.3 (before built-in Jolt), Godot will safely ignore the setting and use default physics; on Godot 4.4+, Jolt activates automatically.
4. Tap **Run** (Play button) — Touch Controls appear automatically on touchscreen devices!

### Exporting Without a PC
- **Android APK on-device:** Use **GABE** (Godot Android Build Environment) with the Gradle Android build preset.
- **PC (Windows/Linux) + Android in the cloud:** Push this folder to GitHub, add `export_presets.cfg` with presets named `Linux/X11`, `Windows Desktop`, and `Android`, then run the workflow in `.github/workflows/export.yml` (push a `v*` tag or trigger `workflow_dispatch`).

---

## Controls

| Action | Touchscreen | Keyboard / Mouse | Gamepad |
| --- | --- | --- | --- |
| Move | Left Thumbstick | `W A S D` | Left Stick |
| Camera | Drag right side of screen | Mouse (or `Arrow` keys) | Right Stick |
| Jump / Glide | `JUMP` | `Space` | `A` / Cross |
| Light Attack / Place Piece | `ATK` | `J` or Left Click | `X` / Square |
| Heavy Attack (Posture) | `HVY` | `K` or Right Click | `Y` / Triangle |
| Dodge Roll (i-frames) | `DODGE` | `Shift` | `B` / Circle |
| Parry (Perfect Window) | `PARRY` | `Q` | `LB` / L1 |
| Cast Rune | `RUNE` | `E` | `RB` / R1 |
| Lock-On Target | `LOCK` | `Tab` | `R3` |
| Interact / Place Piece | `USE` | `F` | `LT` / L2 |
| Toggle Build Mode | `BUILD` | `B` | D-Pad Down |
| Cycle Build Piece | `PIECE` (in Build Mode) | `R` | D-Pad Up |
| Swap Discovered Weapon | `WPN` | `1` | D-Pad Left |
| Swap Discovered Rune | `RUNE+` | `2` | D-Pad Right |
| Apply Flame Oil | `OIL` | `3` | — |
| Drink Hearth Flask | `HEAL` | `4` | — |
| Toggle Touch UI | Top-right `Touch UI` btn | `F1` | — |

---

## Adding Your Own Weapons & Runes (No Code Needed)
1. In the Godot FileSystem dock, open `res://resources/weapons/` or `res://resources/runes/`.
2. Duplicate any `.tres` file (e.g., `iron_longsword.tres`).
3. Edit its exported fields in the **Inspector** (`id`, `display_name`, `damage`, `poise_damage`, `blade_color`, `element_tag`, etc.).
4. Drop a `discovery_pedestal.tscn` into `main.tscn` and assign your new `.tres` resource to its `weapon_resource` or `rune_resource` export!

---

## Project Layout
```
ember_shroud_rpg/
├── project.godot
├── .gitignore
├── .github/workflows/export.yml
├── README.md
├── resources/
│   ├── weapons/
│   │   ├── iron_longsword.tres
│   │   ├── warden_greataxe.tres
│   │   └── shadow_daggers.tres
│   └── runes/
│       ├── flame_brand.tres
│       ├── frost_ward.tres
│       └── gale_step.tres
├── scripts/
│   ├── core/          # Autoloads: InputSetup, GameEvents, SaveManager, NetworkManager
│   ├── data/          # Resource classes: WeaponData, RuneData
│   ├── player/        # PlayerController (state machine, combat, oil, glide, build)
│   ├── enemies/       # ShroudSentinel AI (telegraphs, posture, synergies)
│   ├── world/         # MainWorld, HearthShrine, ShroudZone, DiscoveryPedestal, BuildPiece
│   └── ui/            # HUD, TouchControls, VirtualJoystick
└── scenes/
    ├── main.tscn
    ├── player/player.tscn
    ├── enemies/shroud_sentinel.tscn
    ├── world/
    │   ├── hearth_shrine.tscn
    │   ├── shroud_zone.tscn
    │   ├── discovery_pedestal.tscn
    │   └── build_piece.tscn
    └── ui/hud.tscn
```

## Notes on Next Milestones
- Replace procedural box/cylinder character meshes with **CC0 KayKit / Quaternius `.glb` assets** (keep `gl_compatibility` palette materials).
- Add **`netfox` + `netfox.noray`** to `NetworkManager` for NAT-free co-op with client-side prediction.
- Expand `SaveManager` with inventory stacks, faction banners, and multi-zone Shroud shrines.
