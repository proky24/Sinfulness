# PRD: Alchemy UI nodes on the Potions page (Sinfulness, Godot 4.7.2)

Owner: Proke. Status: ready for implementation. **UI nodes only.** The user writes all crafting code himself, so this PRD adds no scripts and no logic.

## 1. Goal

Add the brewing UI to the right page of the Potions tab, under the item description: two display-only crafting slots next to each other (empty bottle on the left, mushroom on the right) and a progress bar under them.

```
┌──────────── right page ────────────┐
│ [icon] Item name                   │
│ Item description...                │  <- existing DescriptionHolder (72 px), unchanged
│                                    │
│        [ bottle ]  [ mushroom ]    │  <- new: two 20x20 slots, centered
│        [■■■■■■■■□□□□□□□□]          │  <- new: progress bar, centered under the slots
└────────────────────────────────────┘
```

Out of scope (do NOT do): any script or code, changes to `items_page.gd` or any other `.gd`, new item resources (`.tres`), changes to `starting_inventory.tres`, changes to `InventoryPage.tscn`, `PauseMenu.tscn` or the theme, brewing logic, recipes, timers, input handling.

## 2. Current state (verified, read these first)

- The Potions tab (`PotionsTab` in `res://GUI/PauseMenu/PauseMenu.tscn`) loads `res://GUI/PauseMenu/Inventory/UI/PotionsPage.tscn` into `Control/Tabs/ContentofTab` at runtime. **This is the scene to change.** `InventoryPage.tscn` is the "Items" tab (lore and keys) and must not be touched.
- `PotionsPage.tscn` (script `items_page.gd`, class `ItemsPage extends BookPage`):
  - `LeftPage/Column`: `PotionsTitle`, `PotionGrid`, `MaterialsTitle`, `MaterialGrid`. Unchanged.
  - `RightPage` (86 x 118 px) → `Column` (VBoxContainer, separation 2) → `DescriptionHolder` (unique name, min height 72; `BookPage._ready()` puts an `ItemDescriptionPanel` inside it) and `AlchemyArea` (Control, `size_flags_vertical = 3`, tooltip "Reserved for the alchemy UI"). **About 44 px of height is left for AlchemyArea.**
- Inventory slots in the grids are `InventorySlotUI.tscn` (Button, 20x20, icon TextureRect 16x16 at offset 2,2, theme variation `InventorySlot`, background `Slot_01_Empty.png`).
- `BookPage.get_slot_uis()` collects **every** `InventorySlotUI` in the page recursively, and `set_interactive(true)` makes them focusable. So the crafting slots must **not** be `InventorySlotUI` instances, or they become focusable and join keyboard navigation.
- Progress bar art: `res://Assets/UI pack/Individual files/1x/Sliders & Bars/` has `Slider01_*`, `Slider02_*`, `Slider03_*`, each with `_Box.png` (48x16), `_Bar01.png` to `_Bar08.png` (48x16) and `_Button.png` (16x16).
- Sprites for later (do not use them in the final scene, they are only for the preview check in section 5): `res://Assets/Potions/items/potion_bottle.png` (16x16) and `res://Assets/Edible_Mushrooms/items/Aspen.png`. `halfway_potion.png` may not be imported yet. Leave it alone.

## 3. Node tree to add

Under `RightPage/Column/AlchemyArea` (keep `AlchemyArea` and its settings as they are):

```
AlchemyArea (existing Control)
└ AlchemyColumn        VBoxContainer, full rect of AlchemyArea, separation 2, alignment center (or top, whichever looks better)
  ├ CraftSlots         HBoxContainer, alignment center, separation 4
  │ ├ BottleSlot       TextureRect 20x20 (custom_minimum_size), texture Slot_01_Empty.png, stretch keep
  │ │ └ BottleIcon     TextureRect 16x16 at offset (2, 2), stretch_mode keep centered, texture EMPTY, unique name
  │ └ IngredientSlot   TextureRect 20x20, texture Slot_01_Empty.png, stretch keep
  │   └ IngredientIcon TextureRect 16x16 at offset (2, 2), stretch_mode keep centered, texture EMPTY, unique name
  └ BrewProgress       TextureProgressBar, min 0, max 100, value 0, fill mode left to right,
					   size_flags_horizontal = shrink center, unique name
```

Rules for all new nodes:
- `mouse_filter = MOUSE_FILTER_IGNORE`, `focus_mode = FOCUS_NONE`. They are display only.
- `BottleIcon`, `IngredientIcon` and `BrewProgress` have `unique_name_in_owner = true`, so the user's script can reach them as `%BottleIcon`, `%IngredientIcon` and `%BrewProgress`.
- The slot backgrounds must look the same as the inventory grid slots (same texture, same 20x20 size, icon inset by 2 px). If a TextureRect cannot match the grid slot's look, use a `Panel` with the same `StyleBoxTexture` as the theme's `InventorySlot/normal`. It still must not be focusable.
- Pixel art: no filtering or scaling that blurs. Match how the existing slots and icons are set up.
- Everything must fit inside AlchemyArea (about 44 px tall, 86 px wide). Do not change `DescriptionHolder` or shrink the description. Nothing may overlap the book art or the description text.

## 4. Progress bar art (your choice)

1. Look at the three `Slider0X_Box` and `Slider0X_BarNN` textures (stage and view them) and work out how they are meant to be used: are `Bar01` to `Bar08` colors, or fill stages?
2. Pick the combination you think fits the book best. Set `texture_under` = the Box, and `texture_progress` = the full fill bar. Use `texture_progress_offset` if the fill has to sit inside the box frame. Use `texture_over` only if the pack clearly needs it.
3. If 16 px of height does not fit with the slots, tell the user. Do not scale the bar down in a way that blurs it.
4. In your report, list the other Box/Bar combinations that would work with the same node settings (only the textures change), so the user can swap them in the Inspector.

## 5. Verification

1. Open `PotionsPage.tscn` and check the node tree matches section 3.
2. Preview check: temporarily set `BottleIcon` to `potion_bottle.png`, `IngredientIcon` to `Aspen.png` and `BrewProgress.value` to 60. Run the game, open the pause menu (Tab), go to the Potions tab, and take a `runtime_screenshot`. Check alignment, spacing, that nothing is cut off and that nothing overlaps the description or the book edge.
3. **Revert the preview values:** both icon textures empty, `BrewProgress.value = 0`. Save the scene.
4. Check that keyboard navigation (WASD and arrows) on the Potions page never lands on the new nodes, and that hovering them with the mouse does nothing.
5. Check that the Inventory (Items) tab looks exactly as before.
6. `editor_get_console` has no new errors or warnings.

## 6. Acceptance criteria

- `PotionsPage.tscn` has the node tree from section 3 under `AlchemyArea`, with the three unique names.
- The slots look like the inventory grid slots. The bar is centered under them and uses UI pack art.
- The final scene has empty icons and a bar at 0.
- New nodes cannot be focused or clicked.
- No `.gd`, `.tres`, theme or other scene was changed.
- Report: final node paths, the chosen bar textures, the alternative combinations, and the screenshot from step 5.2.

## 7. Working rules

- Code is edited in VS Code (Godot's external editor) with GitHub Copilot active, so re-read a file right before editing it.
- Change scenes and nodes with the Godot editor or the `godot-mcp-toolkit` tools. Do not hand-edit `.tscn` or UIDs unless a tool cannot do it, and reopen the scene afterwards.
- Follow the Notion "Project structure" conventions. No Git commands.
- Do not change anything outside this PRD's scope. If something blocks you, or this PRD and the project disagree, stop and ask.

## 8. Notion progress callout

If a short Czech progress callout for this work exists in the Notion page "Sinfulness" (id `379f4675-ea8f-808d-97a9-d3fa80343d85`), add one line under "Hotovo", plus one short line per real mistake under "Chyby a poučení". No long text, no code. If you have no Notion access, tell the user and keep the notes in your reply.
