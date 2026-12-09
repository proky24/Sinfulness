# Corruption system – session handoff (2026-12-09)

Implements `Tests/PRDs/PRD_Corruption.md`, phases 0–8. Phase 6 (HUD crumble shader) was replaced,
at the user's request, by swapping every HUD sprite to its hand-drawn `_corrupted` twin.

## 1. Files

| File | What it is |
| --- | --- |
| `Floors/00_Global/global_corruption_manager.gd` | Autoload `GlobalCorruptionManager` (last in the autoload list, after `GlobalPlayerManager`). Tier, ratio, `display_ratio`, buffs, death at max. No `class_name`. |
| `Floors/00_Global/CorruptionDarkness.tscn` + `corruption_darkness.gd` + `corruption_darkness.gdshader` | Screen darkening (vignette, then whole screen) and the blue Abyssal cracks. Instanced by the manager as its child 0. |
| `GUI/PlayerHUD/player_hud.gd` | `hud_texture()` and `_update_corrupted_sprites()`: from Corrupted on, HUD sprites use their `_corrupted.png` twin (not the potion). |
| `GUI/PlayerHUD/abilities_display.gd` | Stance switch goes through `PlayerHud.hud_texture()`. |
| `Entities/Player/Scripts/player_afterimages.gd` | `Afterimages` node in `Player.tscn` (before `Sprite2D`): Abyssal shadow copies while moving. |
| `Entities/Player/Scripts/player_eyes.gd` + `Entities/Player/corruption_eyes.gdshader` | Script and material on the player `Sprite2D`: glowing blue visor from Tainted on. Replaces the old `CorruptionEyes` PointLight2D (deleted). |
| `Entities/Enemies/Parent/Scripts/enemy.gd` | `@export var flees_when_abyssal` and `is_fleeing()`. Used by `enemy_state_chase.gd` and `enemy_state_attack.gd`. |
| `Entities/Enemies/Skeleton/Skeleton.tscn` | New plain Skeleton (inherits `Enemy.tscn`, flees). Floor1's `Enemy3` is now an instance of it. |
| `Entities/Player/Scripts/player.gd` | `_die()` calls `GlobalCorruptionManager.on_player_died()`; potion keys ignored while dead. |
| `Entities/Player/Scripts/state_machine.gd` | The death animation cannot be interrupted (`StateDestroy.death_anim_done`). |
| `Entities/StatSystem/Scripts/player_stats.gd` | Starting `corruption` is 0 (was a debug 50). |
| `Tests/Scripts/Cases/test_corruption.gd` | All corruption tests (17). |

## 2. Public API (`GlobalCorruptionManager`)

- `signal tier_changed(old_tier: Tier, new_tier: Tier)` – only on real changes; can jump several tiers.
- `signal corruption_maxed` – once each time corruption reaches max.
- `enum Tier { BLESSED, TAINTED, CORRUPTED, ABYSSAL }`, `var tier`.
- `var ratio` – `corruption / max_corruption`, for logic.
- `var display_ratio` – `ratio` smoothed over time, for every visual (darkness, cracks, afterimages, eyes).
- `func get_tier(old_tier, value) -> Tier` – pure; the hysteresis rule.
- `func bind_stats(new_stats)` – follow another `PlayerStats` (tests use it).
- `func on_player_died()` – called by `player._die()` after `restore_all()`.
- `const BUFF_SOURCE = &"corruption"` – buff source on the player stats.
- `Enemy.is_fleeing()` – true when `flees_when_abyssal` and the tier is Abyssal (read every frame).
- `PlayerHud.hud_texture(texture)` – the normal or `_corrupted` version of a HUD texture for the current tier.

## 3. How it works

- **Corruption sources** (unchanged): corrupted abilities add `corruption_on_use` (Rage Overflow 5, Meet The End 15, Taste Your Own Hate 30); Cleanse removes `round(c × faith / (faith + 10))`; Gods Soldier removes all; Maturation potion −10. Positive amounts are reduced by corruption durability (×100/105 at the start).
- **Tiers:** a tier starts above 25 / 50 / 75 % and is left only at its threshold minus 5 % (so Abyssal lasts down to 70 %).
- **Buffs:** Corrupted and Abyssal add DAMAGE ×1.2 and LUCK +10 under `&"corruption"`; armor and potion buffs are untouched.
- **Death at 100 %:** the manager calls `stats.kill()` → normal death flow (`StateDestroy` → `player._die()`). `on_player_died()` then sets orbs and corruption to 0 and snaps `display_ratio`, so the darkening does not fade out after the respawn. Reaching 100 % while already dying also counts as a corruption death. **`restore_all()`'s comment ("corruption stays") is still true for normal deaths.** Potion buffs survive both kinds of death.
- **Darkening:** 0 below 50 %, up to `max_darkness` 0.95 at 100 %, edges first. The layer is a CanvasLayer on layer 1, child 0 of the manager, so it draws below PlayerHud, PauseMenu and CampfireUI (same layer, earlier in the tree). Cracks from 75 % on their own `Cracks` CanvasLayer (layer 2, above the HUD); hidden while the tree is paused, so the pause menu and campfire stay clear (the darkness node runs with process mode Always for this).
- **HUD:** on `tier_changed`, every `TextureRect` (except `DisplayedPotion`) and both orb bars switch to `<name>_corrupted.png` if that file exists.
- **Afterimages:** from `display_ratio` 0.75, while the player really moves (`get_real_velocity()`), 8 pooled copies of the current frame, flipped like the sprite.
- **Fleeing:** at Abyssal a flagged enemy's chase moves away from the player and the attack state refuses to start. Flagged: Bat and Skeleton. Not flagged: base `Enemy.tscn`, ArmoredSkeleton, GreatSwordSkeleton.
- **Eyes:** the knight's visor slit uses three dark blues found nowhere else on `Knight.png` (#0e2838, #0a212f, #07161f). The shader repaints them; brightness rises with the cube of the intensity and the eyes turn slightly whiter when hot, so they stay visible through the Abyssal darkness.

## 4. Where to tune

| What | Where |
| --- | --- |
| Tier thresholds, hysteresis, smoothing speed, buff values | Exports on `global_corruption_manager.gd` (autoload; change the defaults in the script) |
| Darkness start / end / max, cracks start / end | Exports on `CorruptionDarkness.tscn` root |
| Darkness tint, edge | Shader parameters on the `ColorRect` material in `CorruptionDarkness.tscn` |
| Crack colour / reach / density / width / scale / pixel grid | Shader parameters on the `Cracks/ColorRect` material in `CorruptionDarkness.tscn` |
| Afterimage start, colour, lifetime, spawn rate, alpha | Exports on `Player.tscn` → `Afterimages` |
| Eyes start / end | Exports on `Player.tscn` → `Sprite2D` |
| Eye colour, max brightness, colour tolerance | Shader parameters on the `Sprite2D` material; the whitening amount (0.35) is in `corruption_eyes.gdshader` |
| Which enemies flee | `Flees When Abyssal` on each enemy scene's root |
| HUD sprites | Add or edit `<name>_corrupted.png` next to the normal file |

## 5. Verified

- Tests: 60 pass. The 2 failures are older than this work: `test_duplicated_enemy_stats_do_not_share_health` (Skeleton `orb_reward` 2000) and `test_torch_light` (energy 3.0, expected 3.5).
- Phase 8 play-through on Floor1, by key presses: R / X / Q / E in the corrupted stance took corruption 0 → 28.6 → 33.3 → 47.6 → 52.4 (Corrupted: damage 12, luck 10, corrupted HUD) → 81.0 (Abyssal). Cleanse (Faith 0) removed nothing; Gods Soldier → 0, Blessed, buffs and HUD back to normal. Decayed potion: Disgrace +5 for 60 s, corruption unchanged. X at 93.3 → 100 → death animation → respawn with orbs 0 (had 50), corruption 0, darkening snapped off. Game log: no errors or warnings.
- Screenshots were checked in sRGB; the eye look was also checked with captures of the real game window.

## 6. Known limits and open items

- **Cleanse removes nothing at Faith 0** (the starting value). Design question, not changed.
- **Maturation potion** is not in the starting inventory, so it was not used in the play-through; `test_stats` covers its −10.
- **Skeleton `orb_reward` 2000** (copied from Floor1's old override into `Skeleton.tscn` and Floor1). Looks like a debug value; it also fails the older enemy-stats test.
- **Skeleton spawns 66 px from the player spawn** in Floor1 and attacks right after a respawn (same position as the old `Enemy3`).
- **Rage Overflow stacks with the corruption buff** (≈ ×1.44 damage).
- **The campfire shows buffed stats as base stats** (older UI issue, seen during phase 3).
- **Darkness draw order** relies on same-layer CanvasLayers drawing in tree order (manager is the last autoload, darkness is its child 0).
- **Fleeing:** the enemy's vision cone turns away with it, so it gives up after `chasing_time` (5 s) and may wander back; cornered enemies push into walls; an attack already started still finishes.
- **Afterimages** copy only the texture, so they have no glowing eyes (the user's choice).
- **Eyes** depend on the three visor colours; a new or recoloured knight sheet needs new `visor_*` values. The floor's glow (`glow_bloom` 0.1) barely blooms.
- **HUD swap is by file name:** a new HUD sprite stays normal unless `<name>_corrupted.png` exists.
- `state_machine.gd` and `state_stun.gd` compare `curr_state == StateAbility` (a class, always false). Older code, left as it is.
- The removed stub `GUI/PlayerHUD/corruption_manager.gd` is gone; nothing else referenced it.

## 7. MCP notes from this session

- `execute_code` cannot use `load()`, singletons or lambdas. Reach autoloads with `get_node("/root/Name")`; the running level is `/root/NewFloor1`.
- Editor tab check before `game_start`: read the titles of the `EditorSceneTabs` TabBar with `execute_code` on the `editor` channel (an unsaved tab ends in `(*)`).
- After editing a script outside the editor, call `extensions_refresh` before setting its new exports with `node_set_property`.
- Tool groups activated with `discover_tools` (`scene_inheritance`, `scene_advanced`, `editor_advanced`) did not appear in the tool list, even after an MCP reset. The console warns "plugin 1.0.3, server 1.1.2"; updating the addon may fix it. `sintiles_add_layer` instances any scene with undo and worked as a stand-in for `scene_instantiate`.
- `input_simulate`: the first key press after a pause is sometimes dropped; send it twice (the second is ignored by the game if the first worked). Abilities need real key events (`event.as_text()` gives "Q" / "E" / "X"), not actions.
- `runtime_screenshot` images are linear; convert with `Image.linear_to_srgb()` before judging brightness. The game runs embedded in the editor window.
- Running a headless Godot script while the game runs breaks the MCP runtime connection: stop the game first.
