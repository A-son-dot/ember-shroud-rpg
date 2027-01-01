# Ember & Shroud — `v1.0 · Chronicles of the Hearth`

A full-featured, **Android + PC** classless discovery action RPG built for **Godot 4.8** (`gl_compatibility`, Jolt Physics, 100% Typed GDScript) with **zero paid dependencies**.

## What's Inside (`v1.0`)
- **Sculpted 4-Landmark Valley (`TerrainBuilder` + Triplanar Splat Shader):**
  - Organic rolling `ArrayMesh` + exact Jolt trimesh collision blending **cobble trails → meadow grass → triplanar cliff rock → pulsing violet Shroud basalt** (which visibly purifies to green grass when the boss falls!).
  - **Sanctuary Ridge** (Hearth courtyard, well, torches, build area), **Whispering Woods** (KayKit autumn pines, Lyra the Herbalist, hidden woods stash), **Ruined Watchtower** (East ridge landmark + Ember Crest chest), and **Sunken Shroud Crypt** (dead trees, glowing lanterns, gravestones, crypt, Obelisk, Warden Signet chest).
  - Framed by a distant **horizon mountain ring** for an atmospheric fantasy vista.
- **Real Fantasy Music & Foley Audio (`SoundManager`):**
  - **3-State Adaptive Crossfading Music:** Calm village strings (*Sanctuary*) → dark march (*Shroud*) → full orchestral boss theme (*Shroud Sentinel*).
  - **Kenney CC0 `.ogg` SFX:** Blade slices, heavy chops, metallic parry bell, riposte crit clang, cloth dodge, wood/mining gather impacts, coin loot, book open for Codex, and surface-matched **grass vs stone footsteps**.
- **Souls + Witcher Combat & 2-Phase Boss:**
  - **Riposte Critical Finisher (`2.4×` dmg):** Strike any staggered enemy for massive gold damage, heavy clang, shockwave, camera shake, and brief slow-mo (`Engine.time_scale = 0.38`, safely restored on exit).
  - **Weapon-Specific Combat Traits:** `Warden Greataxe` heavy attacks grant **Hyper-Armor** (50% dmg reduction, no stagger) + ground shockwave; `Shadow Daggers` heavy attacks trigger **Shadowstep i-frames** + lunge.
  - **2-Phase Boss (`ShroudSentinel`):** At 50% HP, awakens into **Phase II** with faster speed/telegraphs and erupting **violet Shroud Spikes**!
  - **Smarter Enemies:** `ShroudStalker` flanks in `STRAFE` arcs & back-hops; `CinderWraith` teleports (`_blink_evade`) away when cornered and fires parry-reflectable Shadow Orbs.
- **True Enshrouded RPG Loop:**
  - **Rescuable Hearth Survivors:** Rescue **Bram the Forge-Smith** (tempers weapons up to `+5`) and **Lyra the Herbalist** (crafts the **Frost Feather** talisman & brews flasks/oils). Each joins your Hearth camp and adds **+2 Comfort**.
  - **3 Build-Defining Talismans** (swap anytime inside the Codex!):
    - *Ember Crest* (Watchtower chest): Parrying ignites your blade (10s) & restores `+25 Focus`.
    - *Frost Feather* (Craft via Lyra): Glider drains 50% less stamina & landing triggers a **Frost Nova**.
    - *Warden Signet* (Crypt chest): Heavy attacks & Ripostes heal `+10 HP` & `+15 Stamina`.
  - **Hidden Chests & Smashable Barrels/Crates:** Persistent loot chests + 8 destructible barrels/crates across the valley.
  - **6-Piece Modular Building:** Snap `Floor`, `Wall`, `Roof`, `Brazier`, `Alchemy Table`, and `Forge Anvil` around the Hearth.
- **Crafted Fantasy UI (`Cinzel` + `Inter` OFL Fonts):**
  - Souls-style **delayed white HP damage-drain bar**, radial **screen vignette shader** (pulsing crimson low-HP, violet Shroud haze, golden Hearth rested rim), **cinematic discovery banner**, objective tracker, **rune cooldown sweep** on touch buttons, and a **clean single-row bottom bar** that swaps cleanly in Build Mode.
  - **Compass Ribbon** tracking `N/E/S/W`, Hearth (`◆`), shrines (`✦`), rescuable NPCs (`★`), unopened chests (`◈`), and Shroud Sentinel (`☠`).

---

## Opening on Godot 4.8 for Android (No PC Required)
1. Install **Godot 4.8** on your Android device.
2. **Download ZIP:** https://github.com/A-son-dot/ember-shroud-rpg/archive/refs/heads/main.zip
3. Unzip into a **fresh writable folder** (e.g., `Documents/ember_shroud_rpg_v10`). *(Delete old `.godot/` if replacing an earlier version.)*
4. Open Godot → **Import** → select `project.godot`.
   - **Tip:** Switch to **Gboard** before editing scripts on Samsung phones.
5. Tap **Run** — confirm the title screen shows **`v1.0 · CHRONICLES OF THE HEARTH`** in gold serif (`Cinzel`), then tap **PLAY**.

---

## Controls

| Action | Touchscreen | Keyboard / Mouse | Gamepad |
| --- | --- | --- | --- |
| Move | Left Thumbstick (dynamic) | `W A S D` | Left Stick |
| Camera | Drag right side of screen | Mouse / Arrows | Right Stick |
| Jump / Glide | `GLIDE` | `Space` | `A` / Cross |
| Light Attack / Smash / Gather | `ATK` | `J` / Left Click | `X` / Square |
| Heavy Attack (Posture / Trait) | `HVY` | `K` / Right Click | `Y` / Triangle |
| Dodge Roll (i-frames) | `DODGE` | `Shift` | `B` / Circle |
| Parry / Reflect Orbs | `PARRY` | `Q` | `LB` / L1 |
| Cast Rune | `RUNE` *(shows CD sweep)* | `E` | `RB` / R1 |
| Lock-On Target | `LOCK` | `Tab` | `R3` |
| Interact / Rescue / Loot / Rest | `USE` | `F` | `LT` / L2 |
| Toggle Build Mode | `BUILD` / `EXIT` | `B` | D-Pad Down |
| Cycle / Rotate / Dismantle | `PIECE` / `ROT` / `DEL` | `R` / `T` / `X` | D-Pad Up |
| Swap Weapon / Rune / Oil / Heal | `WPN` / `RUNE+` / `OIL` / `HEAL` | `1` / `2` / `3` / `4` | D-Pad L/R |
| Codex & Swap Talisman | Top-right `Codex` btn | `C` | — |
| Settings (Sens / Volume / Stick) | Top-right Gear btn | — | — |

See [CREDITS.md](CREDITS.md) for full CC0, OFL 1.1, and CC-BY 4.0 asset attributions.
