# Elemental Merge Arena — Godot 4 Port Context

## Overview

This repository ([Zin3xt/elemental-merge-arena-godot](https://github.com/Zin3xt/elemental-merge-arena-godot)) is a **Godot 4.3+** port of **Elemental Merge Arena**, extracted and recreated from the Android APK in [Joerozvicariato/elemental-merge-arena-apk](https://github.com/Joerozvicariato/elemental-merge-arena-apk).

### Source Analysis
- The original APK (`Elemental-Merge-Arena.apk`, 15 MB) is a Capacitor-wrapped HTML5 game (`assets/public/index.html`, 967 lines) powered by `matter.min.js` (Matter.js 2D physics) and synthesized Web Audio API sound effects.
- All game logic, procedural vector creature rendering, physics parameters, wave scaling, and audio synthesis were ported into native GDScript and Godot 4 nodes/scenes with zero external art or audio assets required.

---

## Repository & Commit History

- **Repository:** `https://github.com/Zin3xt/elemental-merge-arena-godot`
- **Branch:** `main`
- **Initial Commit:** `0c8817b` — `Initial commit: Elemental Merge Arena in Godot 4.3+`
- **Local VM Path:** `/home/antigravity/elemental-merge-arena-godot`

---

## Architecture & File Breakdown

| File | Purpose |
| :--- | :--- |
| `project.godot` | 480×800 portrait viewport (`canvas_items` stretch, `keep` aspect), mobile renderer, clear color `#1a1030`, `GameData` and `SfxPlayer` autoloads. |
| `icon.svg` | Procedural SVG icon of a Tier 1 Fire creature (`Ember`). |
| `.gitignore` | Ignores `.godot/`, `*.translation`, `export_presets.cfg`, and `builds/`. |
| `README.md` | Quickstart instructions and project structure overview. |
| `scenes/Main.tscn` | Root `Node2D` scene containing `ArenaCanvas`, `JarWalls` (`StaticBody2D`), `JarBodies` (`Node2D`), and `HUD` (`CanvasLayer` with top pill bar, `GuideModal`, and `OverModal`). |
| `scripts/GameData.gd` | Autoload singleton holding world constants, element palettes, 5-tier evolution chains, HP/ATK/radius/score tables, elemental advantage matrix (`BEATS`), and `ConfigFile` persistence (`user://elemental_merge_arena.cfg`). |
| `scripts/SfxPlayer.gd` | Autoload singleton synthesizing all SFX procedurally via `AudioStreamGenerator` (`sfx_pop`, `sfx_chime`, `sfx_hit`, `sfx_zap`, `sfx_mythic`, `sfx_win`, `sfx_lose`) with mute support. |
| `scripts/CreatureRenderer.gd` | Static procedural vector renderer (`draw_creature`) supporting all 4 elements × 5 tiers, animated features (flickering flames, bubble spots, whale spouts, bunny ears, vines, wings), aura glows (T3+), squash/stretch, and silhouette mode for undiscovered guide entries. |
| `scripts/CreatureBody.gd` | `RigidBody2D` physics body for creatures inside the jar with pop-in animation, `merging` lock to prevent double-merges, `born_time` tracking, and `merged_collision` signal emission. |
| `scripts/CreaturePreviewControl.gd` | Custom `Control` used inside the Evolution Guide modal to render live creature previews or silhouettes. |
| `scripts/ArenaCanvas.gd` | Custom `Node2D` renderer drawing the vertical gradient arena, twinkling stars, glass jar with shine curve, dashed `⚠ DANGER` line, dotted spawn guide, held/next creature previews, battlefield floor/divider, unit HP bars, tier badges, projectiles, particles, confetti, and outlined floating text. |
| `scripts/Main.gd` | Core game state machine (`JAR`, `BATTLE`, `TRANSITION`, `OVER`), pointer/touch aiming and dropping, merge & Mythic Burst collision handling, 45s countdown & 3s danger-line trigger, wave-based auto-battle AI, HUD updates, and Evolution Guide builder. |

---

## Gameplay & Mechanics Mapping (HTML5/Matter.js → Godot 4)

### 1. World & Jar Physics
- **Logical Coordinates:** `480 × 800`, Jar rect `Rect2(70, 170, 340, 590)`, Wall thickness `24`, Danger line `y = 230`, Spawn `y = 120`.
- **Physics:** Matter.js bodies mapped to `RigidBody2D` (`CreatureBody.gd`) with `CircleShape2D` (`RADII = [17, 23, 31, 42, 56]`), `PhysicsMaterial(friction=0.5, bounce=0.15)`, `linear_damp=0.6`, and `StaticBody2D` jar walls (`friction=0.4, bounce=0.1`).
- **Spawning:** Drops only Tier 1 (`0`, 75% chance) or Tier 2 (`1`, 25% chance) across `fire`, `water`, `leaf`, `spark`.

### 2. Merging & Mythic Burst
- **Standard Merge:** Same element + same tier (`tier < 4`) locks both bodies (`merging = true`), increments combo if within `1.2s`, awards `SCORE_T[nt] * (1 + combo / 3)` points and `nt` coins, marks discovery in `GameData`, plays pentatonic `sfx_chime`, and spawns the next tier at the midpoint with a small upward impulse.
- **Max Evolution:** Reaching Tier 5 (`tier == 4`) triggers screen shake (`8.0`) and `"MAX EVOLUTION!"`.
- **Mythic Burst:** When any two Tier 5 (`tier == 4`) creatures collide, both are removed after `60ms`, awarding `+2000` score, `+100` coins, screen shake (`14.0`), white flash (`0.6`), `sfx_mythic()`, and 40 gold particles.

### 3. Phase Transitions & Auto-Battle
- **Triggers:** `BATTLE NOW!` button (enabled at `>= 3` jar creatures), 45s phase timer expiring, or any settled creature (`velocity < 36 px/s`, `age > 0.8s`) staying above `DANGER_Y` for `3.0s`.
- **Team Selection:** Top 8 creatures sorted by `tier DESC`, `born_time ASC` enter battle on the left; remaining jar creatures are frozen and hidden (`freeze = true; visible = false`) until the next jar phase.
- **Enemy Wave:** `min(3 + wave, 8)` enemies spawn on the right with `1 + (wave - 1) * 0.15` HP/ATK scaling.
- **Combat AI:** Nearest-target selection, `IDLE` → `WINDUP` → `STRIKE` → `RECOVER` states. Tier 4–5 (`tier >= 3`) units attack at range (`190` preferred distance, firing projectiles when `dist > 110`); Tier 1–3 units lunge in melee.
- **Elemental Advantage (`1.5x` `"SUPER!"`):** `fire → leaf`, `leaf → water`, `water → fire`, `spark → water`.
- **Victory / Defeat:** Victory awards `200 + wave * 100` score and `50 + wave * 10` coins, spawns confetti, and after `2.4s` increments `wave`, clears any jar creatures above `DANGER_Y`, and resumes `JAR` phase. Defeat shows `OverModal` with Wave reached, High Score, and Top Evolution.

---

## Known Notes / Next Steps for Local Development

- Godot is not installed on the remote VM, so the project has not yet been opened or exported in the Godot editor there.
- **First-run check locally:** Open `project.godot` in **Godot 4.3+** and press **F5** to verify scene loading, physics tuning (`gravity`, `linear_damp`, and `linear_velocity` threshold for the danger line), and `AudioStreamGenerator` playback.
- **Android export:** Configure an Android export preset in Godot (`Project → Export → Add → Android`) if building a new `.apk`.
