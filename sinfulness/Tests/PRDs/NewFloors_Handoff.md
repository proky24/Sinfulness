# Handoff: Floor2, Floor3, the boss arena and the floor tooling (PRD 8)

PRD: `Tests/PRDs/PRD_FloorShade_NewFloors_Boss.md`. Builds on `Tests/PRDs/NewFloor1_Handoff.md`: its §1 (working rules), §3 (layers and draw order), §5 (tile reference), §7 (MCP pitfalls), §8 (verification) and §12 (props) still apply. Torches and occlusion: `Tests/PRDs/TorchLight_Handoff.md`.

## 1. Status

| Phase | Result |
|---|---|
| 0 audit | done, nothing changed |
| 1 FloorShade | **dropped by the user.** Floor1 restored byte for byte (md5 `1468ea3b…`). FloorShade is left empty on every new scene; the user paints it by hand. |
| 2 generator split | done, Floor1 output identical to the old script |
| 3–4 Floor2 | tiles + objects, walked in game |
| 5 Floor3 | tiles + objects, walked in game, water blocks |
| 6 boss arena | tiles + props + torches + boss placeholder, fought in game |
| 7 tests | `Tests/TestRunner.tscn`: **60 passed, 2 failed** (see §8) |

Not touched (user's work): floor transitions, stronger enemies per floor, campfire, the real boss. Shared tile scenes, `level.gd`, `PlayerSpawn`, enemy scenes, `Torch.tscn`, `Chest.tscn`, `Prop.tscn`: unchanged.

## 2. Files

| File | What |
|---|---|
| `Floors/Level1/Floor2.tscn` | Floor2 (root `Floor2`) |
| `Floors/Level1/Floor3.tscn` | Floor3 (root `Floor3`) |
| `Floors/Level1/Boss/BossArena.tscn` | boss arena (root `BossArena`) |
| `Tests/Tools/floor_maps.ps1` | shared generator: wall autotiler, doors, niches, gates, pools, platforms, floor variety, wall cracks |
| `Tests/Tools/floor_layouts/floor1.ps1`, `floor2.ps1`, `floor3.ps1`, `boss_arena.ps1` | one layout per map (data only) |
| `Tests/Tools/floor_props_check.ps1` | prop plan checker, any map (`-PlanFile -Layout [-Image]`) |
| `Tests/Tools/floor_objects.ps1` | writes torches, chests and enemies from a plan into a scene |
| `Tests/Tools/floor2_props.json`, `floor3_props.json`, `boss_arena_props.json` | prop plans (also hold torches, chests, enemies and the `check` data) |
| `addons/sinfulness_mcp_tools/tile_tools.gd` | new tool `sintiles_shade` (unused, see §6) |

Old files kept unchanged, safe to delete when no longer wanted: `Tests/Tools/newfloor1_maps.ps1` (replaced by `floor_maps.ps1 -Layout floor1`), `Tests/Tools/newfloor1_props_check.ps1` (replaced by `floor_props_check.ps1`; `newfloor1_props.json` has no `check` section yet).

Every scene has the Floor1 structure: root `Node2D`, y-sort on, `level.gd`, `bounds_layer = WallTops` (`node_paths` present in the `.tscn`), `WorldEnvironment` (+ `CanvasModulate`, `GPUParticles2D`), the 9 layers in Floor1 order with Floor1's z-index / y-sort / y-sort origins, `Props`, `PlayerSpawn`.

## 3. Generator

```
powershell -ExecutionPolicy Bypass -File Tests\Tools\floor_maps.ps1 -Layout floor2
```
- Reads `Tests/Tools/floor_layouts/<Layout>.ps1` (dot-sourced), writes one JSON per layer to `user://floor_maps/<Layout>/` plus `layout.txt`, prints `problems: N` (must be 0). Fixed seed 4242, so the same layout always gives the same maps.
- Paint: `sintiles_paint { node_path, clear_first: true, map_file: "user://floor_maps/<Layout>/<file>.json" }` for Water `water`, Floor `floor`, FloorDecoration `floordeco`, WallFaces `wallfaces`, WallFacesUpper `wallfacesupper`, WallFacesDecoration `wallcracks`, WallTops `walltops`, ArchTops `archtops`. Then save and compare the `.tscn` with the maps (0 differences on all three new scenes).
- Layout file: `$W`, `$H`, `Init-Grid`, then `Rect x0 y0 x1 y1 [char]`. Chars: `#` wall, `.` floor, `D` door, `W` water, `P` pool strip. Optional lists (defaults are empty): `$doorStyle` (`'x,y' = 'o'` per door, top-left door cell), `$niches` (`@(x, r)`, r = first floor row), `$gates` (`@(, @(x, y))` – a single entry needs the leading comma or PowerShell flattens it), `$platforms` (`@{x0,y0,x1,y1,stairs,pitX,pitY}`), `$strips` (`@{x,y0,y1}`), `$floorDeco` (`@(x, y, 'l'|'t'|'r'|'m')`). Any code works, the arena circle is a loop.
- Doors: 4 `D` rows directly above the lower room's first floor row, plain corridor rows above them.
- Wall rules the checker enforces: ≥4 rows above a brick front, side walls ≥2 wide, no 1-wide walls. **A niche needs 6 wall rows** counted with the niche row (handoff §4 says 5; the generator rejects 5).

## 4. Layouts

### Floor2 (64 × 48, camera 0–1024 × 0–768) – corridor ring around a solid core

| Room | Floor rect | Notes |
|---|---|---|
| R1 entrance | (4,22)–(12,30) | PlayerSpawn (104, 456), niche (8,21) |
| R2 north room | (22,5)–(35,11), minus (22,5)–(25,7) | notched corner |
| R3 dead end NE | (48,5)–(57,11) | chest |
| R4 exit | (49,18)–(59,32) | platform (53,18)–(59,23), stairs x56–57, pit (54,19) |
| R5 south room | (24,37)–(37,44) | |
| R6 dead end SW | (4,37)–(13,44) | chest |
| R7 dead end SE | (44,38)–(56,44) | chest |

Ring: (18,16)–(45,32) around the core (20,19)–(43,29). Doors (arch): ring→R2 x30–31 y12–15, ring→R5 x30–31 y33–36, R4→R7 x52–53 y34–37. Loop: the ring itself. Niches: (8,21), (33,4), (52,4), (8,36), (47,37).

### Floor3 (64 × 48) – two halls side by side (draft A)

| Room | Floor rect | Notes |
|---|---|---|
| R1 entrance SW | (6,37)–(17,44) | PlayerSpawn (152, 664) |
| R2 west hall | (4,12)–(24,31) | gate x14–15 y10–11 in the north wall |
| R3 pool hall | (35,10)–(59,26) | pool W x55–59, strip P x53–54, touches N/E/S walls |
| R4 exit SE | (44,32)–(59,43) | platform (53,32)–(59,37), stairs x56–57, pit (54,33) |
| R5 dead end | (28,22)–(32,31) | chest |
| R6 dead end N | (6,4)–(18,7) | chest |

Corridors: R2→R3 (25,12)–(34,14), R2→R5 (25,26)–(27,28), R1→R4 (18,40)–(43,42) closes the loop R1→R2→R3→R4→R1. Doors (arch): R2→R1 x11–12 y33–36, R3→R4 x46–47 y28–31, R6→R2 x9–10 y8–11. Niches: (22,11), (40,9), (30,21).

### Boss arena (40 × 44, camera 0–640 × 0–704) – circle with 4 pillars (draft B)

- Circle: floor diameter 26, centre (20, 23) in tiles = (320, 368) px, rows 10–35, x 7–32. North half gets stepped brick fronts, south half wall tops with corners.
- Pillars 2 × 4: x11–12 / x27–28, rows 14–17 and 28–31 (outside the inner 18-tile circle).
- Exit: arch x19–20 y6–9 on the flat north stretch (x16–23), dead-end passage x19–20 y4–5, then wall. No door object, no trigger.
- Entrance: corridor x19–21 y36–42 (row 43 is wall), PlayerSpawn (328, 648).

## 5. Objects

| Scene | Props | Shields | Torches | Chests | Enemies |
|---|---|---|---|---|---|
| Floor2 | 57 in `Props/R1..R7_Props` | 6 | 17 | R3 honey agaric (901,87), R6 empty bottle (74,599), R7 aspen (786,718, default item) | 10 |
| Floor3 | 56 in `Props/R1..R6_Props` | 6 | 15 | R5 chanterelle (478,510), R6 bare mushroom (293,71) | 10 |
| Arena | 17 in `Props/Arena_Props` | 2 | 6 (north wall) | – | BossPlaceholder |

- Torches: `Props/Torches/TorchN`, `z_index = 1`. Beside an arch: x = d0·16 − 9 and (d0+2)·16 + 8, y = (r−2)·16 + 7 (d0 = left door column, r = first floor row below). On a wall: y = (r−2)·16 + 3..7 on a plain brick front. Not in niches (user's choice).
- Enemies: root children `EnemyN`, each with its own `EnemyStats` sub-resource (`resource_local_to_scene`), values copied from Floor1: Skeleton orb 2000 / hp 30 / dmg 8, Bat 12 / 10 / 5, ArmoredSkeleton 50 / 60 / 16. Floor2: 8 Skeleton, 1 Bat, 1 ArmoredSkeleton; Floor3 the same. None in the entrance room, all ≥6 tiles from the spawn. **Raising them per floor is the user's job.**
- Arena: `BossSpawn` (Marker2D) and `BossPlaceholder` (GreatSwordSkeleton instance, its own default stats hp 120 / dmg 25 / orb 100) at (320, 368). Replace the placeholder with the real boss; keep `BossSpawn`.

**Pipeline for a new map** (all must be 0 problems before painting / placing):
1. Write `floor_layouts/<name>.ps1`, run `floor_maps.ps1`, show the ASCII, paint, compare.
2. Write the plan `<name>_props.json` (groups, `torches`, `chests`, `enemies`, `check`), run `floor_props_check.ps1 -PlanFile <name>_props.json -Layout <name> -Image <png>`.
3. `sinprops_place { file: "res://Tests/Tools/<name>_props.json" }`, save.
4. `floor_objects.ps1 -PlanFile <name>_props.json -Scene <scene.tscn>` (pass the plan as a bare file name; the scene is reloaded in the editor afterwards with `sintiles_reload_scene`). It refuses a scene that already has torches, chests or `ob_` instances. Boss nodes are not covered by it.

`check` section: `rooms` (first rect = room, further rects = notches; non-walkable cells are ignored, so a circle can be one rect), `targets` per room, `keep` (named keep-clear rects; the arena's inner circle is one rect per row), `blocked`, `start`, `labels`, `total`, `shields`, `gold`.

## 6. FloorShade

- The rule is PRD 8 §3. The tool `sintiles_shade` (eager, with undo, `dry_run`) implements it on the edited scene with one `set_cells_terrain_connect`.
- Painting Floor1 with it showed the problem: every "full" shade tile in `DecorativeFloorTile` (rows 12–14) carries part of a round hole, so a two-row visible band shows broken holes, and 4:8 has a 3 px transparent edge. The user reverted and paints FloorShade by hand. All new scenes have an empty FloorShade layer.
- To make the tool usable: give the hole tiles probability 0 (or add one plain fill tile) and fix the terrain peering bits of 4:8 in the shared `DecorativeFloorTile` TileSet, then try it on a small region first.

## 7. Verification done

- Floor2 / Floor3: walked every room, door, corridor and the loop with the keyboard (position read after each leg), stairs onto the platform, niches, camera inside the bounds; Floor3 pool strip stops the player at x 843.85 (water unreachable); gate stops at y 191.7 (a plain wall at 196.3, the gate tile's own collision).
- Props: the walk was repeated with enemies paused (`process_mode` 4); chests open with F and the item lands in `GlobalInventory`; an awake skeleton attacks.
- Arena: the player cannot leave through the arch (stops at y 68.3, x 308–332); pillars block; the steps of the circle show no holes or wrong corners (screenshots); the placeholder hit the player for 81 and killed him twice, the player hit it 120 → 110.5.
- No run changed a project file (md5 of all `.tscn/.tres/.gd` before and after every `game_start`).

## 8. Tests

`Tests/TestRunner.tscn`: **passed 60, failed 2** (the last known state was 44/45; the suite has grown since).
- `test_torch_light:test_torch_light_casts_shadows_and_keeps_its_look` – expects energy 3.5, `Torch.tscn` has 3.0 (known).
- `test_stats:test_duplicated_enemy_stats_do_not_share_health` – expects `orb_reward` 2, `Entities/Enemies/Parent/enemy_stats.tres` has 2000 (file last changed 2026-11-20, before PRD 8; Floor1 skeletons also use 2000). Not caused by PRD 8.

## 9. Open items

- FloorShade on Floor2, Floor3 and the arena (user, by hand) – or fix the shade TileSet (§6) and run `sintiles_shade`.
- Floor transitions, the campfire, stronger enemies per floor, the real boss (user).
- Enemy attack direction: the enemy's attack box (`HurtBox`, +10 px) follows the facing, and the GreatSwordSkeleton sometimes kept facing left while the player stood to its right or below, so the swing missed. In `Enemy.tscn` / `enemy.gd`, not touched.
- GreatSwordSkeleton damage 25 takes 81 of 100 HP per hit, nearly one-shot on level 1.
- Under the Floor3 gate there is a lighter rectangle of floor (part of the gate tile 14–15:26–27).
- Cracked walls: `WallFacesDecoration` (DecorativeWallsTile) replaces about 200 wall cells in Floor1 on z 0 without occlusion. Proposal from phase 0: add `decorative_cracks_walls.png` as a second source of the FloorWallTile TileSet with collision and occluders, and paint the cracks on the real wall layers (separate task, touches a shared tile scene).
- Delete `newfloor1_maps.ps1` / `newfloor1_props_check.ps1` and remove `sintiles_shade` if they are not wanted.
- Saving Floor1 in phase 1 also rewrote 13 `.tres` files (time changed; content was not meant to change, not verified without Git). Worth a look in Git.
