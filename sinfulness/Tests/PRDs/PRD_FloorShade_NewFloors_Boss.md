# PRD 8: FloorShade rule, Floor2, Floor3 and the boss arena (Sinfulness, Godot 4.7.2)

Owner: Proke. Status: ready for implementation. Builds on PRD 4 / PRD 5 (`Tests/PRDs/PRD_NewFloor1.md`, `Tests/PRDs/PRD_NewFloor1_Props.md`) and **their handoff `Tests/PRDs/NewFloor1_Handoff.md`. Read the handoff first.** §1 (working rules), §3 (layers and draw order), §5 (tile reference), §6 (pipeline), §7 (MCP tooling and pitfalls), §8 (verification) and §12 (props) all still apply unless this PRD says otherwise. Also read `Tests/PRDs/TorchLight_Handoff.md` (torches, occlusion). Notion page "Sinfulness" (`379f4675-ea8f-808d-97a9-d3fa80343d85`) has the project conventions and the progress callout "Svět – postup".

Note: `NewFloor1.tscn` from the handoff is now `res://Floors/Level1/Floor1/Floor1.tscn` (root node still named `NewFloor1`, root script `res://Floors/00_Global/level.gd`, `class_name Level`). It now also holds torches, chests, enemies, item pickups, a campfire and a `PlayerSpawn`. The handoff's file names are otherwise still valid.

## 1. Goal

1. Fix the `FloorShade` layer in Floor1 with one fixed rule, applied by a tool, so that the shade looks the same everywhere and can be reused on every new floor.
2. Build two new handmade floors, `Floor2` and `Floor3`, of the same type as Floor1 (same tile scenes, layers, draw order, props pipeline), each laid out differently.
3. Build a boss arena: one circular arena with the boss in it and an exit door (tiles only) at the far end.

### Out of scope (the user does these himself)
- Transitions between floors and levels (stairs triggers, scene changes, spawn handling). Do not add any trigger, `Area2D` for transitions, or scene-change code. Do not change `PlayerSpawn`, `GlobalPlayerManager` or `GlobalLevelManager`.
- Stronger enemies per floor (stat scaling). New floors use the same enemy stats as Floor1.
- The real boss ("The Blind King"), its AI and a BossStateMachine. Separate PRD later.
- Campfires on the new floors.
- A working exit door. The arena exit is an arch built from tiles only.
- New tileset art, new TileSet resources, edits to the shared tile scenes in `Floors/TilesSetsNodes/` (ask first, as before).
- Any change to Floor1 other than its `FloorShade` layer.

## 2. Diagnosis of the current FloorShade (verified, do not repeat)

The shade terrain (DecorativeFloorTile, terrain set 0, terrain 0 "WallShade", rows 8–14) is drawn as 3×3 blocks whose **outer edges are crumbly**. FloorShade is z −1, the wall layers draw over it.

- **Correct (user-approved): R3 north wall** (arch at x 51–52, shade cells x 46–47 and 49–52, rows 21–23). The shade starts on the **bottom brick row** (row 21, under WallFaces), so the crumbly top edge is hidden by the bricks. Visible: exactly two floor rows, a straight top edge touching the wall, only the bottom edge crumbly. The crumbly pieces are random variants chosen by the terrain, which the user likes.
- **Wrong:** wherever the shade starts on the first floor row instead of under the wall, the crumbly top edge shows and leaves holes along the wall, and the shade reaches one row too far. Examples in the current scene:
  - R8 (x 26–33, wall bottom row 38): almost no shade under the wall, a patch one row lower, a strip down the east wall.
  - R5 east (x 11–14, wall bottom row 9): shade 4 rows deep because it merged with the loose patch at (12–13, 12–13).
  - R1 east (x 12–20): scattered pieces on the floor at rows 40–43, far from any wall.
  - R2 north wall (row 17, x 25–41): no shade at all. Hand-painted vertical strips on the sides of R2 and R3.
- The current 325 shade cells were partly generated (old `shade_regions.json`) and partly hand-painted. The disk file and the editor state were identical on 2026-12-11.

## 3. The FloorShade rule (applies to Floor1, Floor2, Floor3 and the arena)

The shade is computed **only from the scene's own layers** (`Floor`, `WallFaces`, `WallTops`, plus `Water` to exclude water), not from a layout script. Hand edits to walls are then picked up automatically.

1. **North walls (brick fronts).** For every cell F = (x, y) on `Floor` whose cell above (x, y−1) is on `WallFaces` (the bottom brick row, an arch's lower row included): shade (x, y−1) (hidden under the bricks), (x, y) and (x, y+1). Cells below that are not plain floor are skipped (see 5).
2. **Niches.** A niche column has no `WallFaces` cell directly above the room floor (10:4 is empty). Do not leave a hole there: shade the niche floor cell (x, y−1) and the room cells (x, y) and (x, y+1), so the shade under the wall is one unbroken band. Verify this visually in Phase 1 next to R3's niche at x 48 and R5's niche at x 12. If it looks wrong, report with screenshots and ask.
3. **Side walls (west and east).** For every `Floor` cell (x, y) whose west neighbour (x−1, y) is a wall cell on `WallTops` and is not floor or a door cell: shade (x−1, y) (hidden under the wall) and (x, y), (x+1, y). Mirror for the east side. The visible band is **two columns**, the same as the two rows under north walls.
   - Skip side shade in corridors: where the horizontal floor run through (x, y) is 3 tiles or narrower, add no side shade on that row. Otherwise a corridor would turn completely dark.
   - Where a north band and a side band meet in a room corner, they are one region, so the terrain makes a proper inner corner.
   - The hidden column under a side wall must really be hidden. Check that the side-rim tiles on `WallTops` (1:2, 3:2, 5:x, 7:x and the corners) cover the whole cell. If the crumbly edge shows through anywhere, report it with a close-up and propose a fix (for example starting the band on the first floor column with a straight-edged tile) instead of guessing.
4. **No south-wall shade.** Walls south of a room get no shade.
5. **Where shade may go (visible cells).** Only plain floor cells: atlas 2:8 and the cracked light variants 7–8:13–14 on `Floor`, plus the hidden wall cells from 1 and 3. Never on water, the raised platform kit (1–3:7–10), stairs (10–11:10–11), the stairwell (5–7:7–9) or the pool strip.
6. **No loose patches.** Remove every shade patch that does not come from rules 1–3.
7. **How to paint.** Clear the layer, then paint the union of all cells with `set_cells_terrain_connect(cells, 0, 0)` in one call, so the terrain picks connected pieces and random crumbly variants.

### The tool
Add an eager MCP tool `sintiles_shade` to `addons/sinfulness_mcp_tools/tile_tools.gd` (same style as the other `sintiles_*` tools, with editor undo): parameters `node_path` (the FloorShade layer), and the paths of `floor`, `faces`, `walls`, `water` layers (defaults `Floor`, `WallFaces`, `WallTops`, `Water`), plus `dry_run` (return the cell list and counts without painting). It applies section 3 to the currently edited scene. After adding it, run `extensions_refresh` and confirm the tool shows up before using it (handoff §7).

## 4. Floor2 and Floor3

### Files and structure
- **No new folders for floors.** Create `res://Floors/Level1/Floor2.tscn` and `res://Floors/Level1/Floor3.tscn` (next to the existing `Floor1/` folder). Only the boss gets its own folder (section 5).
- Same structure as Floor1: root `Node2D` named `Floor2` / `Floor3`, y-sort on, script `level.gd`, `bounds_layer` = `WallTops`. The same 9 `TileMapLayer` nodes in the same order with the same z-index, y-sort and y-sort origins as Floor1 (handoff §3, check the actual values in `Floor1.tscn`, e.g. `WallFacesDecoration` now has y_sort_origin 12). Then the `Props` node.
- Add layers only with `sintiles_add_layer` (instances of the shared tile scenes). Never duplicate a layer node. After saving, grep the `.tscn`: no `[sub_resource` for TileSets, no `tile_set =` lines.
- A `PlayerSpawn` instance (`res://Floors/PlayerSpawn/PlayerSpawn.tscn`) in the entrance room, so the floor can be tested by running it directly. No player inside the floor scene.
- Copy the `WorldEnvironment` (with its `CanvasModulate` and dust `GPUParticles2D`) from Floor1, with the particle position adjusted to the new map centre.

### Layout
- About **64 × 48 tiles**, **6–8 rooms**, corridors 2–3 tiles (doors 2), at least one loop, dark void around the map. Same wall thickness rules as Floor1 (handoff §4: ≥4 rows above a brick front, a 5th for a niche, side walls ≥2 wide, no 1-wide walls).
- Each floor must have: an **entrance room** (PlayerSpawn), an **exit room with the stairwell/stairs on a raised platform** (tiles only, no trigger), at least two **dead-end side rooms** (for chests), at least two **arch doors** (new arch 4–5:24–25), **torch niches**, floor variety (cracked tiles), wall cracks.
- **Different character:**
  - **Floor2:** more and longer corridors, smaller rooms, at least one corridor that bends, at least one room with an irregular (non-rectangular) shape.
  - **Floor3:** fewer but larger halls, a water pool (bordered like Floor1's pool, with a platform strip, since there is no floor-to-water edge tile), at least one hall with a decorative gate (14–15:26–27).
  - Neither floor may reuse Floor1's room arrangement.
- **Blockout approval first:** for each floor, propose **2–3 ASCII blockouts** in the chat (with the legend from `newfloor1_maps.ps1`), the user picks one or asks for changes, and only then paint.

### Generator (one source of truth per floor)
- `Tests/Tools/newfloor1_maps.ps1` has Floor1's layout hard-coded. Split it into a **shared autotiler/detail generator** plus **one layout file per floor** (for example `Tests/Tools/floor_layouts/floor1.ps1`, `floor2.ps1`, `floor3.ps1`, `boss_arena.ps1`), run as `powershell -File Tests\Tools\floor_maps.ps1 -Layout floor2`. It writes to `user://floor_maps/<layout>/`.
- **Regression check:** run it for `floor1` and compare every layer JSON except shade with the files the old script produces. They must be identical (fixed seed 4242). Keep the old script until this passes, then tell the user it can be deleted (do not delete it yourself).
- The generator no longer writes `shade_regions.json`. Shade always comes from `sintiles_shade`.
- It must keep reporting `problems: 0`.

### Objects (props, torches, chests, enemies; no campfire)
- **Props:** same pipeline as PRD 5 (handoff §12). Generalize `newfloor1_props_check.ps1` to take the plan file and the layout name as parameters. Plans `Tests/Tools/floor2_props.json`, `floor3_props.json`. Same keep-clear zones, density rules, shield rules, `problems: 0`, then `sinprops_place`. Density similar to Floor1 (87 props for 8 rooms).
- **Torches:** `res://Entities/GeneralNodes/Props/Torches/Torch.tscn` under `Props/Torches`. Read how Floor1 places them (z_index 1, beside each arch and in niches, positions relative to the wall rows) and follow the same pattern. Verify the light is still blocked by walls (TorchLight handoff).
- **Chests:** `Chest.tscn` like in Floor1 (read how Floor1 sets the chest's contents). One chest in each dead-end side room, contents chosen from the items Floor1 already uses. List the contents in the report.
- **Enemies:** the same enemy scenes Floor1 uses (Skeleton, ArmoredSkeleton, Bat), placed as direct children of the root like Floor1, each with its own `EnemyStats` set up exactly the way Floor1 does it (local-to-scene resource) and **the same stat values as Floor1 for that enemy type**. No scaling. Roughly Floor1's count, none in the entrance room, none within 6 tiles of PlayerSpawn. Report the positions.
- No campfire, no item pickups lying on the floor unless the user asks.

## 5. Boss arena

- Folder `res://Floors/Level1/Boss/`, scene `BossArena.tscn`. Same root setup (`level.gd`, `bounds_layer` = WallTops), same 9 layers, `Props` node, `WorldEnvironment`, `PlayerSpawn`.
- **Shape: a circle.** One round arena, floor diameter about **26 tiles** (propose the exact value with the blockout; a stepped tile circle, built with the same autotiler, so the north half gets stepped brick fronts and the south half wall tops). The wall thickness rules apply to every step of the circle. Propose 2 blockouts (for example plain circle vs circle with 4 pillars), the user picks.
- **Entrance:** a 3-wide corridor from the south edge of the map into the arena, with `PlayerSpawn` in it.
- **Exit:** at the far (north) end, an arch door from tiles only (4–5:24–25 with `ArchTops` above) on a flat stretch of the north wall, with a short dead-end passage behind it (2–3 rows, then wall) so the player cannot leave the map. No door object, no trigger. The user will replace it when he does the transitions.
- **Boss:** a `Marker2D` named `BossSpawn` in the arena centre, and as a **temporary boss** one `GreatSwordSkeleton` instance at that position, named `BossPlaceholder`, with Floor1-like stats. Do not change the GreatSwordSkeleton scene.
- Shade with `sintiles_shade`. Floor variety and wall cracks as on the floors. Torches along the north wall. Props only along the walls, the centre of the arena stays free for the fight (keep at least the inner 18-tile diameter empty).

## 6. Phases and acceptance criteria

Stop after every phase, write the report **in the chat message** (with screenshots), and wait for the user's OK.

### Phase 0: audit (change nothing)
- Re-read the current `Floor1.tscn` layers (z, y-sort, origins), how it places torches, chests and enemies (with their stats), and `level.gd`.
- Check that the old generator still reproduces Floor1's wall/floor layers (compare with the live layers; the user may have edited tiles by hand). Report any difference.
- Check the side-rim tiles for rule 3 (do they hide a shade cell fully?).
- Report: findings, the planned generator split, and questions.

### Phase 1: `sintiles_shade` and Floor1
- Implement the tool, run it with `dry_run`, report the cell count and an ASCII map of the planned shade over Floor1.
- After OK: paint Floor1's `FloorShade` only. The other Floor1 layers and nodes must stay byte-identical (compare the `.tscn` outside the FloorShade `tile_map_data`).
- Acceptance: close-up screenshots of R3 north (must still look like before), R5 east, R8, R1 east, R2 north, one corner of a room with side shade, one niche, one corridor. No holes along walls, exactly two visible rows/columns, crumbly edge only on the side away from the wall, no loose patches.

### Phase 2: generator split
- Shared generator plus `floor1` layout file, regression check identical. `problems: 0`.

### Phase 3: Floor2 blockouts, then Floor2 tiles
- 2–3 ASCII blockouts → user picks → paint all tile layers from the generated maps, then `sintiles_shade`.
- Acceptance: walk every room and corridor (run the scene directly, PlayerSpawn), collisions, walk-behind at walls and doors, camera within bounds, full-floor screenshot and close-ups, console clean.

### Phase 4: Floor2 objects
- Props plan + checker `problems: 0` → place. Torches, chests, enemies.
- Acceptance: walk-through, nothing blocks a door, niche, corridor or the stairwell area, enemies react, chests open and give their items, torch light blocked by walls, console clean.

### Phase 5: Floor3 (blockouts → tiles → objects)
- Same as Phases 3 and 4 for Floor3, including the water pool (water must block the player).

### Phase 6: boss arena
- 2 blockouts → user picks → tiles, shade, torches, props along the walls, BossSpawn + BossPlaceholder.
- Acceptance: the circle has no wrong corner or gap tiles on any step, the player cannot leave through the exit arch, the placeholder fights, centre free of props, console clean.

### Phase 7: verification and handoff
- Run the test suite (`Tests/TestRunner.tscn`) and report the result versus the last known state (44/45, the torch energy test).
- Write `Tests/PRDs/NewFloors_Handoff.md`: files, layouts (room tables like handoff §4), the shade rule and tool, the generator usage, object placements, open items.

## 7. Working rules

- The user edits in VS Code with Copilot: **re-read a file right before editing it.**
- **No Git commands at all**, not even read-only ones.
- Never copy maps or cell lists by hand. Generate, paint from file, compare.
- Before `game_start`, check for unsaved editor tabs (handoff and Notion lessons: game_start saves them).
- Do not touch the shared tile scenes, `level.gd`, `PlayerSpawn`, the enemy scenes, `Torch.tscn`, `Chest.tscn` or `Prop.tscn` without approval. If something blocks you or this PRD disagrees with the code, stop and ask.
- Code conventions (Notion "Project structure"): typed variables, `class_name` in CamelCase, public `func update_x()` / private `func _update_x()`.

## 8. Notion progress

Add to the callout "Svět – postup" on the Notion page: one short Czech line per finished phase under *Hotovo*, one short line per real mistake under *Chyby a poučení* (read the existing lines first, do not repeat a lesson that is already there). No long text, no code, file names as code. If you have no Notion access, tell the user.
