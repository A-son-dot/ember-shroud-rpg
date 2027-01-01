# Ember & Shroud — Godot 4.8 Vertical Slice

A zero-dependency, **Android + PC** classless discovery action RPG built with **100% Typed GDScript**, procedural audio/VFX, and the `gl_compatibility` renderer so it runs smoothly in Godot 4.8 on Android phones and PCs.

## Pillars & Features
- **Classless Discovery Progression:** No fixed classes. Find weapons (`Iron Longsword`, `Warden Greataxe`, `Shadow Daggers`) and ancient runes (`Flame Brand`, `Frost Ward`, `Gale Step`). Hits build per-weapon **Mastery Lv.** (`+8%/lvl`), and the **Forge Anvil** upgrades weapons up to `+5` (`+15%/tier`).
- **Souls + Witcher Combat Juice:**
  - Procedural 3D **weapon ribbon trail** (turns fiery orange with Flame Oil), hitstop, white hit-flash, floating 3D damage numbers, spark particles, camera shake, dynamic lock-on zoom, and a spinning 3D lock-on diamond.
  - Synthesized **zero-asset procedural audio** (sword swings, heavy thuds, metallic parry clang, rune bursts, synergy booms, discovery chimes, gather hits).
  - **Color-coded telegraphs:** **RED** = Unblockable Heavy Slam (dodge!), **GOLD** = Parryable Cleave/Lunge/Shadow Orb (parry to break posture or reflect orbs!).
  - **Elemental synergies** tracked in the **Warden Codex**: *Thermal Shatter* (Chilled + Flame Brand), *Frost Shatter* (Chilled + Heavy Attack), and *Wildfire Detonation* (Burning + Gale Step).
- **Enshrouded World & Gathering Loop:**
  - **Harvestable Nodes:** Timber, Stone, Emberbloom, and Frostmoss (gather with `USE` or swing your weapon at them!).
  - **6-Piece Modular Building (`B`):** Place `Floor`, `Wall`, `Roof`, `Brazier`, `Alchemy Table` (brew flasks/oils from herbs), and `Forge Anvil` (upgrade weapons with Stone + Shroud Essence). Rotate (`T`) and Dismantle (`X`) with 100% refund!
  - **Hearth Shrine & Comfort:** Higher Comfort (3+) unlocks full flask/oil refills on rest and longer Rested & Shroud timers.
  - **Glider, Shroud Zone & Obelisk:** Glide off the cliff archway into the basin; defeating the **Shroud Sentinel** permanently clears the mist and turns the basin's Shadow Anchor Obelisk golden.
- **Enemy Variety:** **Shroud Sentinel** (boss), **Shroud Stalker** (fast prowler), and **Cinder Wraith** (hovering caster with parry-reflectable Shadow Orbs).
- **Mobile-First Controls:** Dynamic left thumbstick, direct multitouch camera drag, context-smart `PIECE`/`ROT`/`DEL` buttons (shown only in Build Mode), glowing `USE` prompt button, and a touch-friendly **Codex** journal.
- **Drop-In 3D Models:** Drop CC0 KayKit / Quaternius `.glb` files into `res://assets/models/` (`player.glb`, `sentinel.glb`, `stalker.glb`, `wraith.glb`) to replace placeholder meshes automatically!

---

## Opening on Godot 4.8 for Android (No PC Required)
1. Install **Godot 4.8** on your Android device.
2. Unzip `ember_shroud_rpg` into a writable folder (e.g., `Documents/ember_shroud_rpg`). *(Delete old `.godot/` if replacing an earlier version.)*
3. Open Godot → **Import** → select `project.godot`.
   - **Tip:** Switch to **Gboard** before editing scripts on Samsung phones.
4. Tap **Run** — Touch Controls auto-show on mobile/touchscreens and on first touch.

---

## Controls

| Action | Touchscreen | Keyboard / Mouse | Gamepad |
| --- | --- | --- | --- |
| Move | Left Thumbstick (dynamic) | `W A S D` | Left Stick |
| Camera | Drag right side of screen | Mouse (or `Arrow` keys) | Right Stick |
| Jump / Glide | `JUMP` | `Space` | `A` / Cross |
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
| Open Warden Codex | Top-right `Codex` btn | `C` | — |
| Toggle Touch UI | Top-right `Touch UI` btn | `F1` | — |

---

## Project Layout
```
ember_shroud_rpg/
├── project.godot
├── .github/workflows/export.yml    # Free Linux/Windows/Android CI template
├── assets/models/README.md         # Drop-in CC0 .glb replacement guide
├── resources/
│   ├── weapons/                    # iron_longsword, warden_greataxe, shadow_daggers
│   └── runes/                      # flame_brand, frost_ward, gale_step
├── scripts/
│   ├── core/       # InputSetup, GameEvents, SaveManager, NetworkManager, SoundManager, VfxManager, ModelLoader
│   ├── data/       # WeaponData, RuneData
│   ├── player/     # PlayerController, WeaponRibbonTrail
│   ├── enemies/    # ShroudSentinel, ShroudStalker, CinderWraith, ShadowOrb
│   ├── world/      # MainWorld, HearthShrine, ShroudZone, DiscoveryPedestal, BuildPiece, GatherNode
│   └── ui/         # HUDController, TouchControls, TouchThumbstick, TouchActionButton, CodexPanel
└── scenes/
    ├── main.tscn
    ├── player/player.tscn
    ├── enemies/    # shroud_sentinel, shroud_stalker, cinder_wraith
    ├── world/      # hearth_shrine, shroud_zone, discovery_pedestal, build_piece, gather_node
    └── ui/hud.tscn
```
