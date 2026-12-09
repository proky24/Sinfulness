# PRD: Corruption system (Sinfulness, Godot 4)

- **Owner:** Proke
- **Date:** 2026-12-08
- **Status:** ready for implementation, phase by phase
- **Type:** gameplay logic + visual effects. Claude Code builds all of it (manager, death, buffs, enemies, effects).
- **Design source:** Notion page "Sinfulness" (id `379f4675-ea8f-808d-97a9-d3fa80343d85`, Czech), callout "Corruption", and the Claude Doc "Sinfulness – Corruption: návrh logiky". If this PRD and Notion disagree, ask the user.

---

## 0. How to use this document (Claude Code)

1. Read `CLAUDE.md` first. State assumptions, make surgical changes, verify each step.
2. Work **one phase at a time**. At the end of each phase, write a short report **in the chat message** (not only in a tool box) and wait for the user's OK before the next phase.
3. **No Git commands at all**, not even `git status` or `git diff`. Find changes by reading files and file times.
4. Re-read a file right before editing it.
5. Change `.tscn` / `.tres` only through the Godot editor or MCP tools, never by hand while the editor has them open. After saving, check the file on disk.
6. A new `class_name` file: write it alone, run `extensions_refresh`, then write the scripts that use it.
7. Before `game_start`, check for unsaved editor tabs (titles ending in `(*)`); `game_start` saves them.
8. Tests go in `res://Tests/Scripts/Cases/` and run through `Tests/TestRunner.tscn`. `execute_code` does not see autoloads by name; use `get_node("/root/Name")`.
9. `runtime_screenshot` returns linear colours (`hdr_2d = true`), so convert to sRGB before judging how dark something is.
10. Do not invent features. If something is ambiguous or contradicts what you find, stop and ask.

---

## 1. Goal

Corruption (0..`max_corruption`, today 100) already exists in `PlayerStats`. Corrupted abilities, enemy hits and the Decay potion raise it; Cleanse, Gods Soldier and Maturation lower it. **Nothing reacts to it yet.** This PRD makes the game react:

| Level | `ratio` = corruption / max_corruption | Effects |
| --- | --- | --- |
| Blessed | ≤ 0.25 | normal state |
| Tainted | > 0.25 | eyes glow dark blue / purple (phase 7: proposal only) |
| Corrupted | > 0.50 | stronger damage and crit chance (step buff), HUD starts to crumble, screen darkens |
| Abyssal | > 0.75 | screen darkens more, the player leaves shadow afterimages, some enemies flee |
| Death | ≥ 1.0 | the player dies, loses **all** orbs, corruption resets to 0 |

Decisions already made by the user:
- **Visual effects scale smoothly** with corruption, both by value (no steps at 25 / 50 / 75 %) and over time (no jump when corruption rises by 5 at once).
- **Gameplay effects step by level** (buffs, fleeing enemies) so the player feels the change.
- **Thresholds are "greater than"**, not "from 26 %": corruption is a float (durability and gain produce values like 25.4).
- **Hysteresis** for the step effects: going down a level happens only below `threshold - hysteresis` (default 0.05). The exact value is for playtesting.
- **Death at 100 %:** all orbs lost, corruption reset to 0. A normal death (health 0) stays as it is today: orbs and corruption are kept.
- **Screen darkening** is a layer above the game (`CanvasLayer` + `ColorRect` with a shader), independent of the floor scene.

Out of scope: the corruption progress bar in the HUD (separate todo), boss "Corrupted Being", balancing numbers beyond placeholder exports, eye-glow art.

---

## 2. Current state (verified 2026-12-08, re-check in phase 0)

- **`Entities/StatSystem/Scripts/player_stats.gd`** (`PlayerStats extends Stats`):
  - `signal corruption_changed(corruption, max_corruption)`; `@export var max_corruption = 100.0`; `var corruption: float = 50.0`.
  - `player_stats.tres` does not set `corruption`, so the game starts at **50 % (Corrupted)**, while `test_stats.gd` expects 0. Probably a debug value. **Ask the user in phase 0; do not change it on your own.**
  - `add_corruption(amount)`: positive amounts reduced by `CORRUPTION_DURABILITY` and × `(1 + CORRUPTION_GAIN)`, result `clampf`-ed to 0..max, so max is reached exactly. Emits only when the value changes.
  - `setup()` emits `corruption_changed` once.
  - Orbs: `orbs`, `set_orbs(n)` (emits `orbs_changed`).
  - `restore_all()`: full health and mana; orbs, points, corruption and buffs stay.
- **`Stats`**: `add_buffs(buffs, source)` replaces earlier buffs of the same source, `remove_buffs(source)`. Armor uses `&"equipment"`, potions their item key. Crit chance = `base_crit_chance + LUCK × crit_chance_per_luck` (1 luck = +1 %), so a crit buff is a `LUCK` ADD buff. `kill()` sets health to 0; `health_depleted` is emitted once (guarded by `_depleted`).
- **Death flow:** `health_depleted` → `StateDestroy` (`state_destroy.gd`) plays `destroy` → `death_anim_finished` → `player.gd _die()`: `notify_player_died()` → `reclaim_player()` → `restore_all()` → `player_spawned = false` → `reload_current_scene()`.
- **`GlobalPlayerManager`** (autoload) creates the runtime `player_stats` in `_ready()` and calls `setup()` there. Autoload order in `project.godot`: GlobalLevelManager, PlayerHud, GlobalPlayerManager, PauseMenu, MCPRuntimeServer, GlobalInventory, FpsShower, HitStopManager, GlobalEffectsManager.
- **Stub by the user (created today):** `res://GUI/PlayerHUD/corruption_manager.gd`, `class_name GLobalCorruptionManager extends Node`, `var ratio`, connects `corruption_changed` in `_ready()`, empty handler. **Not an autoload yet.** Build on this file (see phase 0 questions).
- **Enemies:** `Entities/Enemies/Parent/Scripts/enemy.gd`; states idle, wander, chase, attack, stun, destroy. `enemy_state_chase.gd` moves toward `GlobalPlayerManager.player`.
- **HUD:** `PlayerHud` autoload, `GUI/PlayerHUD/PlayerHUD.tscn` (CanvasLayer), script `player_hud.gd`. PauseMenu and CampfireUI are CanvasLayers too, all on the default layer.
- **Floor1** already has a `CanvasModulate` (light purple tint) under `WorldEnvironment`. The darkening layer must not replace it.
- **Rendering:** `hdr_2d = true`, nearest filtering.

---

## 3. Target design

### 3.1 CorruptionManager (autoload)

It only **translates the number into a state**. It does not touch the player sprite, HUD or enemies directly; those read the manager or listen to its signals.

Public API (names may follow the existing stub; keep them short):

```
var ratio: float            # corruption / max_corruption, raw, for logic
var display_ratio: float    # ratio smoothed over time, for all visual effects
var tier: Tier              # enum Tier { BLESSED, TAINTED, CORRUPTED, ABYSSAL }, with hysteresis

signal tier_changed(old_tier: Tier, new_tier: Tier)
signal corruption_maxed     # once per reaching max
```

Rules:
- Use the `max_corruption` from the signal, never a hard-coded 100.
- **Startup:** `setup()` emits the first `corruption_changed` before this autoload connects. In `_ready()`, read the current value once yourself. The autoload must come **after GlobalPlayerManager**.
- **Tier with hysteresis:** going up when `ratio > threshold`; going down when `ratio <= threshold - hysteresis`. Thresholds and hysteresis are `@export`s (0.25 / 0.50 / 0.75, hysteresis 0.05). Put the tier calculation in a pure function (old tier + ratio → new tier) so it can be unit-tested.
- **`display_ratio`** follows `ratio` with exponential smoothing in `_process` (same idea as the camera: `lerp` by `1 - exp(-speed × delta)`), `@export var display_speed` (start around 4.0). Snap when the difference is tiny. Visual effects use only `display_ratio`, so they stay in sync.
- `tier_changed` is emitted only when the tier really changes. `corruption_maxed` is emitted once when corruption reaches max (`>=` is enough because of the clamp) and not again until corruption has dropped below max.

### 3.2 Death at 100 %

- On reaching max, the player dies through the **existing** death flow (for example `player_stats.kill()` → `health_depleted` → `StateDestroy` → `_die`). No second death system.
- It must be possible to tell in `_die` (or right after it) that this was a corruption death. Then: `set_orbs(0)` and corruption to 0 (through `PlayerStats`, so `corruption_changed` fires). A normal death keeps orbs and corruption, as today.
- Guard against a double trigger: during the death animation corruption is still at max, and more hits may arrive.
- After the reset, `display_ratio` **snaps** to the new value instead of slowly fading back from black on the respawned floor.
- Mention in the handoff that `restore_all()`'s comment ("corruption stays") is still true for normal deaths.

### 3.3 Buffs by tier

- Source `&"corruption"`, applied with `add_buffs` / `remove_buffs` on `tier_changed`.
- CORRUPTED and ABYSSAL: `DAMAGE` MULTIPLY and `LUCK` ADD. Placeholder exports on the manager: `corrupted_damage_multiplier = 1.2`, `corrupted_luck_bonus = 10.0`. ABYSSAL uses the same buffs (Notion lists them only for Corrupted; ask if you think Abyssal needs more).
- BLESSED and TAINTED: no corruption buffs.

### 3.4 Screen darkening

- A scene with `CanvasLayer` + full-screen `ColorRect` + `.gdshader` (vignette: dark edges first, then the whole screen). Instanced by the manager (or its own autoload; choose the simpler and say why).
- Intensity from `display_ratio`: 0 below 0.50, rising to the maximum at 1.0 (`remap` + `clampf`, `@export`s for start, end and max darkness). Abyssal is darker simply because the ratio is higher.
- Draw order: above the world, **below** HUD, PauseMenu and CampfireUI. Verify with screenshots, not only by layer numbers.
- `mouse_filter = IGNORE`. Must not affect the torch / player lights' behaviour beyond darkening the final image. Keep Floor1's `CanvasModulate` as it is.

### 3.5 Abyssal effects

- **Shadow afterimages:** while moving, the player leaves fading copies of the current sprite frame (respect `sprite.scale.x` flipping). Strength (spawn rate / alpha) from `display_ratio`, starting at 0.75. Keep it cheap: a small pool, no per-frame allocations if avoidable.
- **Fleeing enemies:** an `@export var flees_when_abyssal: bool = false` on the enemy (or chase state). When true and `tier == ABYSSAL`, the chase state moves away from the player instead of toward it and does not attack. Enemies **read** the tier when deciding; enemies spawned later get no `tier_changed`. Turn it on for one enemy type only for testing, then ask the user which enemies should keep it.

### 3.6 HUD crumbling (Corrupted+)

- No art exists. Propose a shader-based look (for example noise dissolve / jitter on the HUD controls), driven by `display_ratio` from 0.50. Show screenshots at 50 / 75 / 95 % and **wait for the user's approval** before finishing it. Do not change `player_hud.gd` behaviour (appear / disappear / timer).

### 3.7 Eyes (Tainted+)

- No eye art exists and the sprite changes per frame and direction. **Proposal only:** audit the player sprite sheet and suggest options (for example a shader mask, a tiny light, or new art the user draws). Do not implement without the user's decision.

---

## 4. Phases

| Phase | Work | Verify |
| --- | --- | --- |
| 0 | Audit only, nothing changed. Re-check section 2. Baseline screenshots of Floor1 (normal, with HUD visible). Ask the questions in section 5. | Report in chat with findings and answers needed. |
| 1 | Manager core (3.1): autoload, ratio, tier + hysteresis, display_ratio, signals. New test file `test_corruption.gd`. | Tests: 25.0 → BLESSED, 25.01 → TAINTED, 50.0 → TAINTED, 50.01 → CORRUPTED, drop from CORRUPTED to 0.46 stays CORRUPTED, to 0.45 → TAINTED; `corruption_maxed` once per reaching max. All existing tests still pass (known exception: torch light test). Game runs, console clean. |
| 2 | Death at 100 % (3.2). | In game: raise corruption to max (debug call) → death animation once → respawn with orbs 0, corruption 0, darkening not fading in. Normal death: orbs and corruption kept. |
| 3 | Buffs (3.3). | Test + in game: damage and luck change on entering CORRUPTED, go back on leaving (with hysteresis). Armor and potion buffs untouched. |
| 4 | Darkening (3.4). | Screenshots (converted to sRGB) at 0 / 50 / 75 / 100 %; smooth change when corruption jumps by 20; HUD and menus not darkened. |
| 5 | Abyssal (3.5). | Afterimages visible while moving at 80 %, none at 70 %; test enemy flees at Abyssal, chases below 0.70. |
| 6 | HUD crumble (3.6). | User approves the look from screenshots. |
| 7 | Eyes (3.7). | Proposal in chat; no code. |
| 8 | Play-through on Floor1 (use abilities, Cleanse, Gods Soldier, Maturation / Decay potions), handoff `Tests/PRDs/Corruption_Handoff.md` (files, API, where to tune, known limits). | Console clean, tests pass. |

---

## 5. Questions for the user in phase 0

1. The stub is `GUI/PlayerHUD/corruption_manager.gd` with `class_name GLobalCorruptionManager` (capital L looks like a typo). Other globals live in `Floors/00_Global/` and have no `class_name`. Rename and move it (for example `Floors/00_Global/global_corruption_manager.gd`, autoload `GlobalCorruptionManager`, no `class_name`), or keep it where it is? An autoload name must not clash with a `class_name`.
2. `var corruption: float = 50.0` in `player_stats.gd`: debug value to keep for now, or set to 0?
3. Anything else you find in phase 0 that contradicts this PRD.
