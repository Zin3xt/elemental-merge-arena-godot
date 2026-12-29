# Elemental Merge Arena (Godot 4)

A faithful Godot 4.3+ port of **Elemental Merge Arena** (Suika-style elemental merge jar + wave-based auto-battler).

## Project Structure

- `project.godot` — 480×800 portrait viewport (`canvas_items` stretch), `GameData` & `SfxPlayer` autoloads.
- `scenes/Main.tscn` — Main scene with `ArenaCanvas`, `JarWalls` (`StaticBody2D`), `JarBodies`, HUD, Evolution Guide modal, and Game Over modal.
- `scripts/GameData.gd` — Elements (`fire`, `water`, `leaf`, `spark`), 5-tier evolution chains, stats, elemental advantages (`BEATS`), and `user://elemental_merge_arena.cfg` persistence.
- `scripts/SfxPlayer.gd` — Procedural Web Audio-style sound synthesizer using `AudioStreamGenerator` (`sfx_pop`, `sfx_chime`, `sfx_hit`, `sfx_zap`, `sfx_mythic`, `sfx_win`, `sfx_lose`).
- `scripts/CreatureRenderer.gd` — Procedural vector renderer for all 4 elements × 5 evolution tiers (plus silhouette mode for undiscovered guide entries).
- `scripts/CreatureBody.gd` — `RigidBody2D` physics creature with pop-in animation and merge collision detection.
- `scripts/CreaturePreviewControl.gd` — UI `Control` for Evolution Guide cells.
- `scripts/ArenaCanvas.gd` — Custom `Node2D` renderer for the arena background, glass jar, danger line, spawn guide, battle units, HP bars, projectiles, particles, confetti, and floating text.
- `scripts/Main.gd` — Core game loop, jar merge & Mythic Burst logic, 45s phase timer & 3s danger-line trigger, and auto-battle AI.

## Running

Open `/home/antigravity/elemental-merge-arena-godot/project.godot` in **Godot 4.3+** and press **F5** (Play).
