# Level Editor (Godot plugin + agent tools) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rooms become Godot scenes with object nodes; a Godot editor plugin adds a World tab (drag/resize rooms) and a material brush; a headless `tools/level.gd` lets agents see rooms as character mock-ups and change them by material name.

**Architecture:** `addons/mm_level/` (still dependency-free) swaps its resource classes for `@tool` `Node2D` classes, and the loader reads `rooms/*.tscn`. Three shared helpers live there too: `MatterPaint` (painting on an `Image`), `Mockup` (text maps, stamping, preview image) and `LevelSession` (load, change and save rooms all-or-nothing). `tools/level.gd` (agents) and `addons/mm_level_editor/` (the plugin) are thin front ends over those helpers.

**Tech Stack:** Godot 4.8, GDScript, `EditorPlugin`, existing headless test runner.

**Spec:** `docs/superpowers/specs/2026-12-23-level-editor-design.md` (builds on `docs/superpowers/specs/2026-12-23-step1-rooms-design.md`)

## Global Constraints

- Never rebuild a Godot editor feature (snapping, running the game, deleting files, the Inspector, node undo). Nodes never snap themselves.
- `addons/mm_level/` depends on nothing outside itself: no `Pixel*` class, no `res://game/`, no `res://addons/noita_engine/`.
- Commit every `.gd.uid` file; never regenerate a uid. Converted classes keep their file and uid (`room_data.gd` is renamed to `room.gd` with `git mv`, uid file too).
- Defaults are frozen: `axis = RoomObject.Axis.V`, `RoomCrate.matter = &"wood"`, `RoomSpring.emits = &"water"`, `RoomLight.color = Color.WHITE`, `RoomLight.radius = 96.0`, `size = Vector2i.ZERO`, `anchored = false`, `bolted = false`, `track = Vector2i.ZERO`.
- Room id = scene file name without extension. Entrance id = the entrance node's name.
- Room-local cells: origin top-left, y down. Node `position` must be whole numbers; rotation 0, scale (1,1), skew 0.
- Room files load with `ResourceLoader.CACHE_MODE_IGNORE`.
- After adding or changing a `class_name` script, run `godot --headless --path . --import` before tests.
- Tests: `godot --headless --path . -s res://tests/run_tests.gd` prints `ALL TESTS PASSED`, exit 0.
- Error texts are `"<where>: <what>"`, parsed by tools; keep every step 1 text that still applies byte-for-byte.
- Air is alpha 0 whatever its RGB; painting air writes `Color(0, 0, 0, 0)`. Colour comparisons use `Color.to_rgba32()`.
- World tab and `resize` keep matter and nodes fixed in the world; new area is the palette's bedrock colour.

## Review Focus

1. **A node placed with Godot's snapping off lands on (12.5, 40.25)** → loader error naming the node, never rounded. Test in Task 1 (`test_err_fractional_position`).
2. **The Godot editor (or the director) adds a `Sprite2D` or nests a node under a word** → `unknown node '<path>'`, not ignored. Test in Task 1 (`test_err_unknown_node`, `test_err_nested_node`).
3. **A batch whose 5th line fails after 4 good paints** → nothing on disk changes. Test in Task 4 (`test_batch_all_or_nothing`).
4. **Resize from the left/top edge** → every node and pixel keeps its world position; shrinking over non-bedrock refuses without force. Tests in Task 3 (`test_resize_left_keeps_world_positions`, `test_shrink_refuses_without_force`).
5. **Painting, stamping or adding a node outside the room, or naming a material not in the palette** → refused with a message, exit 1, nothing written. Tests in Tasks 2 and 4 (`test_stamp_outside_refused`, `test_paint_unknown_material_refused`).

---

## File Structure

```
addons/mm_level/
  room.gd              Room (@tool Node2D): screens; editor-only matter/neighbour drawing   (was room_data.gd)
  room_entrance.gd room_word.gd room_slot.gd                @tool Node2D format nodes
  room_object.gd       RoomObject (@tool Node2D), enum Axis, static draw_box()
  room_door.gd room_lift.gd room_crate.gd room_spring.gd room_light.gd
  world_data.gd        unchanged except room_origin() takes a Room
  level_loader.gd      reads rooms/*.tscn; Result holds Room nodes
  matter_paint.gd      MatterPaint: rect/brush/line/circle/poly/fill on an Image
  mockup.gd            Mockup: letters, room/world text maps, stamp, preview image
  level_session.gd     LevelSession: load/edit/commit rooms, new/move/resize/delete
addons/mm_level_editor/
  plugin.cfg plugin.gd brush.gd world_view.gd
tools/level.gd         agent command line (static run_command for tests)
tools/check_levels.gd  unchanged
game/main.gd           adds room nodes to the world; placeholder.gd deleted
levels/                .gdignore removed; rooms/*.tscn replace *.tres
tests/level_fixture.gd writes scene fixtures
tests/test_level_loader.gd test_level_validation.gd   updated
tests/test_matter_paint.gd test_mockup.gd test_level_session.gd test_level_cli.gd test_editor_plugin.gd   new
```

---

### Task 1: Rooms become scenes (format, loader, game, fixtures, shipped levels)

One atomic switch: every file using the old resource classes changes together so the suite stays green.

**Files:**
- Rename: `addons/mm_level/room_data.gd` → `room.gd` (+ `.uid`)
- Modify: every other `addons/mm_level/room_*.gd`, `world_data.gd`, `level_loader.gd`
- Modify: `game/main.gd`, `tests/level_fixture.gd`, `tests/test_level_loader.gd`, `tests/test_level_validation.gd`, `docs/superpowers/specs/2026-12-23-step1-rooms-design.md` (one line under "Validation" pointing to the editor spec for the new error list)
- Delete: `game/placeholder.gd` (+ `.uid`), `levels/.gdignore`, `levels/rooms/*.tres`
- Create: `levels/rooms/C-01.tscn`, `levels/rooms/C-02.tscn`

**Interfaces:**
- Produces:
  - `Room extends Node2D` (`@tool`): `@export var screens: Rect2i`; `func room_id() -> StringName` (from `scene_file_path`, else `name`); `func entrance(id: StringName) -> RoomEntrance` (direct child of that name, or null); editor-only vars `editor_matter: Image`, `editor_screen_size: Vector2i`, `editor_neighbours: Array` (of `[Vector2 offset, Texture2D]`), `func editor_matter_changed() -> void` (rebuilds its `ImageTexture`, `queue_redraw()`). It draws matter, neighbours (modulate alpha 0.35), and screen lines only when `Engine.is_editor_hint()` and `editor_matter != null`.
  - `RoomEntrance`, `RoomWord` (`text: StringName`, `anchored: bool`; `_validate_property` gives `text` a `PROPERTY_HINT_ENUM` of `LevelLoader.VOCABULARY`), `RoomSlot`: `@tool extends Node2D`.
  - `RoomObject` (`@tool extends Node2D`, `enum Axis { H, V }`, `static func draw_box(item: CanvasItem, rect: Rect2, text: String, filled: bool) -> void`, the old `Placeholder._draw` look). `RoomDoor`/`RoomLift`/`RoomCrate`: `size: Vector2i` plus step 1 fields, `matter` replacing `material`. `RoomSpring` `emits`, `RoomLight` `color`, `radius`.
  - Every exported var has a setter calling `queue_redraw()`. Each node's `_draw` outlines itself (entrance 8×16 above its feet, word filled 16×8 with text and grey when anchored, slot outline `_`, rect objects outline with kind, spring 8×8, light small circle) in editor and game.
  - `WorldData.room_origin(room: Room) -> Vector2i`.
  - `LevelLoader.Result.rooms: Array[Room]` (instantiated, not in the tree, sorted by id). `Result` frees any room not inside the tree in `NOTIFICATION_PREDELETE`. `Result.find_room(id)` uses `room_id()`.
  - `LevelLoader.load_room_scene(path: String) -> Room` (static; null if unreadable or root is not a `Room`; used by `LevelSession`).

- [ ] **Step 1: Rewrite `tests/level_fixture.gd` for scenes**

Same world as now (3×1 grid, 64×32 screens, rooms A `(0,0,2,1)` entrance `w` at `(8,28)` word `JUMP` at `(20,4)`; B `(2,0,1,1)` entrance `e` at `(56,28)` word `UP`). Word nodes are named `Word`. Add a `grid_w := 3` parameter to `write_valid` for tests that need a free screen. Add `static func room_tscn(dir, id) -> String`, `static func save_room(dir: String, room: Room) -> void` (sets every child's `owner`, `PackedScene.pack`, `ResourceSaver.save`), `static func edit_room(dir: String, id: String, edit: Callable) -> void` (load with `CACHE_MODE_IGNORE`, instantiate, `edit.call(room)`, save, free). Remove `room_tres`.

- [ ] **Step 2: Port `tests/test_level_validation.gd` and `tests/test_level_loader.gd` to nodes (failing)**

Every `_edit_room` callback now edits nodes (`room.get_node("e").position = Vector2(100, 28)`, `room.add_child(crate)` with `crate.position`/`crate.size`). Keep every expected text except: delete `test_err_id`, the four `test_err_empty_*`, `test_err_empty_entrance_in_start_room`, `test_err_object_unknown_kind`; crate text becomes `"B: crate matter 'foo' unknown"`. Add:

```gdscript
func test_err_fractional_position() -> bool:  # crate named "Crate" at (12.5, 4)
	... return _only(_load(dir), "B: Crate not on a whole cell")
func test_err_rotated() -> bool:              # word rotation = 0.5
	... return _only(_load(dir), "A: Word is rotated or scaled")  # name the fixture word node "Word"
func test_err_unknown_node() -> bool:         # add Sprite2D named "Deco"
	... return _only(_load(dir), "B: unknown node 'Deco'")
func test_err_nested_node() -> bool:          # RoomCrate "Inner" added under word "Word" in A
	... return _only(_load(dir), "A: unknown node 'Word/Inner'")
func test_err_root_not_room() -> bool:        # save a Node2D-rooted scene as B.tscn
	... return _only(_load(dir), "B: root is not a Room")
func test_result_frees_rooms() -> bool:       # weakref(r.rooms[0]); r = null; ref must be gone
```

`test_rooms_in_id_order` copies `A.tscn`→`A-2.tscn` (no id edit needed). `test_room_round_trip` becomes a scene round trip of a Room with one of each node, checking every field and that the file text contains `text = &"JUMP"`. `test_reload_sees_resave` edits the word via `Fixture.edit_room`.

- [ ] **Step 3: Run tests, verify they fail** (class/field errors). Run: `godot --headless --path . -s res://tests/run_tests.gd` → FAIL.

- [ ] **Step 4: Convert the classes and the loader**

Loader: list `rooms/*.tscn`, `load_room_scene()` each (error `"<id>: room file unreadable"` or `"<id>: root is not a Room"`), keep the PNG pairing in `_Entry` (now `room: Room`). Walk the room's descendants: a direct child that is a format class is checked; anything else (any depth, including children of format nodes) is `unknown node '<room.get_path_to(node)>'`. For each format node, first `not on a whole cell` (`position != position.round()`), then `is rotated or scaled` (`rotation != 0 or scale != Vector2.ONE or skew != 0`); a node failing either skips its other checks. Then the step 1 checks with `Vector2i(position)` as pos and `Rect2i(pos, size)` as rect; entrance id = `node.name`. Start-entrance lookup uses `Room.entrance()`.

- [ ] **Step 5: Convert `game/main.gd`**

For each `result.rooms`: `room.position = Vector2(data.room_origin(room))`, `add_child(room)`; each `RoomLight` child gets a `PixelLight` child (color, radius). Player spawn: `room_origin(start) + Vector2i(start.entrance(data.start_entrance).position) - (0, 8)`. Delete `_spawn_contents`, `_placeholder`, `game/placeholder.gd`.

- [ ] **Step 6: Convert the shipped levels**

With a throwaway script in the scratchpad (not committed), run headless, build `C-01.tscn` (root `Room` named `C-01`, `screens (6,6,2,1)`, `RoomEntrance` `w` at `(40,240)`, `RoomWord` `Word` `JUMP` at `(120,180)`) and `C-02.tscn` (`(8,6,1,1)`, entrance `e` at `(440,240)`, word `UP` at `(320,180)`). Delete the `.tres` files and `levels/.gdignore`. Run `godot --headless --path . --import`; commit the generated `levels/rooms/*.png.import` files.

- [ ] **Step 7: Run tests, verify pass** → `ALL TESTS PASSED` (includes `test_shipped_levels_are_valid` and `test_main.gd`).

- [ ] **Step 8: Commit**

```bash
git add -A addons/mm_level game tests levels docs/superpowers/specs/2026-12-23-step1-rooms-design.md
git commit -m "feat(level): rooms are scenes with format nodes"
```

---

### Task 2: MatterPaint and Mockup

**Files:**
- Create: `addons/mm_level/matter_paint.gd`, `addons/mm_level/mockup.gd`
- Test: `tests/test_matter_paint.gd`, `tests/test_mockup.gd`

**Interfaces:**
- Consumes: `Room` and format nodes (Task 1).
- Produces (all static; `img` is RGBA8; each paint returns the changed area clipped to the image, `Rect2i()` if none):
  - `MatterPaint.rect(img: Image, r: Rect2i, c: Color) -> Rect2i`
  - `MatterPaint.brush(img: Image, center: Vector2i, size: int, c: Color) -> Rect2i` (square, top-left `center - Vector2i(size/2, size/2)`)
  - `MatterPaint.line(img: Image, a: Vector2i, b: Vector2i, width: int, c: Color) -> Rect2i` (Bresenham, `brush` at each step)
  - `MatterPaint.circle(img: Image, center: Vector2i, radius: int, c: Color) -> Rect2i` (cells with `dx²+dy² <= r²`)
  - `MatterPaint.poly(img: Image, points: PackedVector2Array, c: Color) -> Rect2i` (cells whose centre `(x+0.5, y+0.5)` is inside, `Geometry2D.is_point_in_polygon`)
  - `MatterPaint.fill(img: Image, p: Vector2i, c: Color) -> Rect2i` (4-connected; all alpha-0 pixels count as one colour)
  - `Mockup.AIR := "."`, `Mockup.MIXED_AIR := ","`
  - `Mockup.letters(palette: Dictionary) -> Dictionary` (material StringName → one lowercase letter)
  - `Mockup.room_map(room: Room, matter: Image, palette: Dictionary, area: Rect2i, scale: int) -> PackedStringArray`
  - `Mockup.legend(palette: Dictionary) -> PackedStringArray`
  - `Mockup.world_map(world: WorldData, screens_by_id: Dictionary) -> PackedStringArray`
  - `Mockup.stamp(matter: Image, palette: Dictionary, lines: PackedStringArray, at: Vector2i, scale: int) -> String` (`""` or the refusal; paints only when the whole stamp is valid)
  - `Mockup.preview(room: Room, matter: Image, scale: int) -> Image`

Rules the tests pin:
- **Letters:** materials sorted by name; each takes the first letter of its name not yet used, else the first unused `a`–`z`. With `bedrock rock sand water wood ice lava`: `b r s w o i l` (wood → `o`).
- **Block character:** count cells per material in the block (air = all alpha 0). Pure block → its letter (air `.`). Mixed block → majority wins, ties to the non-air one; if the majority is air → `,`; else the majority's letter **uppercased**.
- **Node markers** (drawn over matter, after it): `@` entrance (the block holding its feet cell), `=` word and `_` slot (every block their 16×8 covers), `|` door, `~` lift, `%` crate (every block of their rect), `^` spring, `*` light (one block).
- **World map:** one 5-character field per screen: the room id, left-aligned, truncated to 4, padded with spaces; empty screens `  .  `.
- **Stamp:** lowercase or uppercase material letter → that material, `.` → air, ` ` and `,` → unchanged; anything else is refused as `line <n> col <m>: unknown character '<c>'` (1-based); a stamp reaching outside the image is refused as `stamp leaves the room`.
- **Preview:** matter scaled by `scale` (air `Color(0.08, 0.08, 0.1)`), a 16-cell grid at 25% white, node outlines in one colour per kind; no text.

- [ ] **Step 1: Write failing tests**

`test_matter_paint.gd`: `test_rect_clips_and_reports` (rect half outside → returns the clipped rect, pixels set), `test_brush_square`, `test_line_width` (horizontal line width 3 covers 3 rows), `test_circle_cells` (radius 2 → 13 cells), `test_poly_ramp` (triangle `(0,8),(8,8),(8,0)` fills the lower-right half), `test_fill_air_any_rgb` (alpha-0 pixels with different RGB fill as one region), `test_fill_stops_at_other_colour`.
`test_mockup.gd`: `test_letters_collision` (the list above), `test_pure_and_mixed_blocks` (a 1-cell rock ledge across an air block shows `,`; an 8-wide block with one air cell shows `R`), `test_markers` (entrance at (4,15) on scale 8 → `@` at row 1 col 0; word at (8,0) → `==`), `test_world_map` (3×1 grid with A `(0,0,2,1)`, B `(2,0,1,1)` → `["A    A    B    "]`), `test_stamp_scale` (`["r.", " R"]` at (0,0) scale 2 paints 4×4 correctly, leaves the space block alone), `test_stamp_unknown_char` (`"rx"` → `"line 1 col 2: unknown character 'x'"`, image unchanged), `test_stamp_outside_refused` (→ `"stamp leaves the room"`, image unchanged), `test_preview_size` (64×32 room, scale 2 → 128×64).

- [ ] **Step 2: Run, verify fail** → `FAILED: test_matter_paint.gd`, `FAILED: test_mockup.gd`.
- [ ] **Step 3: Implement `matter_paint.gd` and `mockup.gd`** (`class_name MatterPaint` / `Mockup`, `extends RefCounted`), then `godot --headless --path . --import`.
- [ ] **Step 4: Run, verify pass** → `ALL TESTS PASSED`.
- [ ] **Step 5: Commit** — `git add addons/mm_level/matter_paint.gd* addons/mm_level/mockup.gd* tests/test_matter_paint.gd* tests/test_mockup.gd* && git commit -m "feat(level): matter painting and text mock-ups"`

---

### Task 3: LevelSession

**Files:**
- Create: `addons/mm_level/level_session.gd`
- Test: `tests/test_level_session.gd`

**Interfaces:**
- Consumes: `LevelLoader.load_room_scene`, `WorldData`, `MatterPaint` (Task 1–2).
- Produces `class_name LevelSession extends RefCounted`:
  - `static func open(dir: String) -> LevelSession` (null when `world.tres` is missing or unreadable); `var dir: String`, `var world: WorldData`
  - `func room_ids() -> PackedStringArray` (sorted; files on disk plus new, minus deleted)
  - `func room(id: StringName) -> Room` / `func matter(id: StringName) -> Image` (lazy, cached; null if no such room)
  - `func bedrock() -> Color` (the palette colour mapped to `&"bedrock"`)
  - `func mark_changed(id: StringName) -> void`
  - `func check_place(id: StringName, screens: Rect2i) -> String` (`""`, `"screens (x,y,w,h) outside the grid"` or `"overlaps room '<other>'"`)
  - `func new_room(id: StringName, screens: Rect2i) -> String` (refuses an existing id, an id that is not `is_valid_filename()` or contains spaces, and bad placement; the matter is all bedrock, the root `Room` is named `id`)
  - `func move_room(id: StringName, to: Vector2i) -> String`
  - `func cuts_matter(id: StringName, screens: Rect2i) -> bool` (a non-bedrock pixel, air included, falls outside the new area)
  - `func resize_room(id: StringName, screens: Rect2i, force: bool) -> String` (refuses `"resize would cut away matter (use --force)"` when `cuts_matter` and not `force`)
  - `func delete_room(id: StringName) -> String`
  - `func commit() -> String` (writes changed rooms' `.tscn` + `.png`, deletes deleted rooms with `OS.move_to_trash(ProjectSettings.globalize_path(path))`; returns the first error)
  - Frees its cached rooms on `NOTIFICATION_PREDELETE`.

Resize: `delta := (old.position - new.position) * world.screen_size`; the new image is filled with bedrock and the old one is blitted at `delta`; every format child gets `position += Vector2(delta)`.

- [ ] **Step 1: Write failing tests** on `Fixture.write_valid` folders (`grid_w = 4` for the new, move and resize tests):
`test_open_missing_world_is_null`, `test_new_room_files` (commit → `C.tscn`, `C.png` 64×32 all bedrock, loader reports only `"C: no entrance"` and its no-words warning), `test_new_room_refuses_overlap` (→ `"overlaps room 'A'"`), `test_move_room` (grid 4×1, move B to (3,0) → reloaded screens `(3,0,1,1)`), `test_move_outside_grid_refused`, `test_resize_left_keeps_world_positions` (grid 4×1, B moved to (3,0) first, then resized to `(2,0,2,1)`: entrance `e` now at `(120,28)`, pixel at old (63,5) now at (127,5), the new left half is bedrock), `test_shrink_refuses_without_force` (A `(0,0,2,1)` → `(0,0,1,1)` refused, files unchanged; with `force` the PNG is 64×32), `test_nothing_written_before_commit` (paint and move, then drop the session → files byte-identical), `test_delete_room` (commit → both files gone, `room_ids()` lacks it).

- [ ] **Step 2: Run, verify fail.**
- [ ] **Step 3: Implement `level_session.gd`**, `--import`.
- [ ] **Step 4: Run, verify pass.**
- [ ] **Step 5: Commit** — `git commit -m "feat(level): LevelSession edits rooms all-or-nothing"` (add the new files explicitly).

---

### Task 4: Agent command line `tools/level.gd`

**Files:**
- Create: `tools/level.gd`
- Test: `tests/test_level_cli.gd`

**Interfaces:**
- Consumes: `LevelSession`, `Mockup`, `MatterPaint`, `LevelLoader`, `CheckLevels.material_names` (`res://tools/check_levels.gd`).
- Produces: `extends SceneTree`; `static func run_command(session: LevelSession, args: PackedStringArray, out: PackedStringArray) -> String` (appends output lines, returns `""` or the refusal; never commits; used by tests and batch).

Invocation: `godot --headless --path . -s res://tools/level.gd -- [--levels <dir>] <command> <args…>` (default `res://levels`). `_initialize` opens the session, runs the command, and for write commands calls `commit()`. It then prints the output, `changed: <command line>` for writes, and the loader lines in `check_levels` format (`ERROR `/`WARN `/`OK`), and exits `0` if written and clean, `1` if refused (prints `REFUSED <text>`, nothing written) and `2` if written with level errors. Read commands exit 0 (1 if refused). A docstring at the top lists every command (the agent's help); `level.gd` with no command prints it.

Commands (exact names):
- Read: `world` · `room <id> [--scale N]` (default 8; prints `room <id> screens (x,y,w,h) size WxH cells`, then `nodes:` with one line each `  <name> <kind> (x,y)` followed by ` <field>=<var_to_str value>` per exported field, then `map (<N> cells per char):`, the map, the legend) · `cells <id> <x> <y> <w> <h>` (refuses an area over 200×200 as `area larger than 200x200`) · `render <id> <out.png> [--scale N]` (default 2; prints the legend of kind colours).
- Matter: `paint <id> <material|air> rect x y w h | line x1 y1 x2 y2 width | circle x y r | poly x1 y1 x2 y2 x3 y3 … | fill x y`. Refuses a material not in the palette (`unknown material 'foo'`) and any shape that does not touch the room (`shape is outside the room`).
- `stamp <id> <x> <y> <file> [--scale N]` (default 1).
- Nodes, with kinds `entrance word slot door lift crate spring light`: `add <id> <kind> <x> <y> [field=value …] [--name N]` (the default name is the capitalised kind, made unique by `add_child(node, true)`; owner = room; refuses a position outside the room) · `set <id> <node> field=value …` · `move <id> <node> <x> <y>` · `rename <id> <node> <new>` · `remove <id> <node>`. Values parse with `str_to_var`; if that gives null for anything but `null`, the raw string is used. A value whose type doesn't match the exported var's type (String → StringName allowed) is refused as `field '<f>' wants <type>`; an unknown field as `unknown field '<f>' on <kind>`.
- Rooms: `new <id> sx sy sw sh` · `move-room <id> sx sy` · `resize <id> sx sy sw sh [--force]` · `delete <id>`.
- `batch <file>`: one command per line, blank lines and `#` comments skipped. Read commands and nested `batch` are refused. On the first refusal: `line <n>: <text>`, exit 1, no commit.
- Unknown room id anywhere: `no room '<id>'`.

- [ ] **Step 1: Write failing tests** (mostly through `run_command` on a fresh `LevelSession`; two through `OS.execute` like `test_check_levels.gd`):
`test_room_listing` (fixture A: output has `"  w entrance (8,28)"` and `"map (8 cells per char):"`, map rows 4 at scale 8), `test_cells_limit_refused`, `test_paint_rect_then_commit` (rock rect in B, commit, PNG pixel is rock), `test_paint_unknown_material_refused`, `test_paint_outside_refused`, `test_add_crate_fields` (`add B crate 10 4 size=Vector2i(8,8) matter=sand --name Box` → node `Box`, `size (8,8)`, `matter &"sand"`), `test_set_wrong_type_refused` (`set B Box size=12` → `"field 'size' wants Vector2i"`), `test_batch_all_or_nothing` (4 valid paints + `paint B foo rect 0 0 1 1` → `"line 5: unknown material 'foo'"`, files unchanged), `test_exit_codes` (process: `paint B rock rect 0 0 4 4` → 0; `remove B e` → 2 with `ERROR B: no entrance`; `paint B foo …` → 1 with `REFUSED unknown material 'foo'`), `test_render_writes_png`.

- [ ] **Step 2: Run, verify fail.**
- [ ] **Step 3: Implement `tools/level.gd`**, `--import`.
- [ ] **Step 4: Run, verify pass.**
- [ ] **Step 5: Commit** — `git commit -m "feat(tools): level command line for agents"` (add files explicitly).

---

### Task 5: Plugin, material brush

**Files:**
- Create: `addons/mm_level_editor/plugin.cfg`, `plugin.gd`, `brush.gd`
- Modify: `project.godot` (`[editor_plugins] enabled=PackedStringArray("res://addons/mm_level_editor/plugin.cfg")`)
- Test: `tests/test_editor_plugin.gd`

**Interfaces:**
- Consumes: `Room.editor_*` (Task 1), `MatterPaint` (Task 2), `LevelSession` (for neighbours, Task 3).
- Produces: `plugin.gd` (`@tool extends EditorPlugin`) owns a `LevelBrush` and (Task 6) a `WorldView`. `brush.gd`: `@tool class_name LevelBrush extends HBoxContainer`, with `enum Tool { NONE, BRUSH, RECT, LINE, FILL, PICK }`, `var tool`, `var size: int` (1–64), `var color: Color`, `func set_palette(palette: Dictionary) -> void` (the swatches plus Air), and `static func apply(img: Image, tool: Tool, from: Vector2i, to: Vector2i, size: int, color: Color) -> Rect2i` (the pure stroke used by the plugin and tests).

Behaviour:
- `LEVELS := "res://levels"`. On `scene_changed(root)`: if `root is Room`, show the brush bar (`CONTAINER_CANVAS_EDITOR_MENU`), load `root.scene_file_path`'s PNG raw into `root.editor_matter` (RGBA8), set `editor_screen_size`, and set `editor_neighbours` to the other rooms whose screens grown by one screen touch it (offset = their origin − this origin, in cells; textures from `ImageTexture.create_from_image`). Otherwise hide the bar.
- `_handles(_o)` returns `EditorInterface.get_edited_scene_root() is Room`. `_forward_canvas_gui_input` consumes mouse events only when `tool != NONE`: brush and line paint while dragging, rect and line show their outline in `_forward_canvas_draw_over_viewport` and commit on release, fill acts on click, pick sets `color`. Alt+click picks with any tool. Cell = `floor(room.get_global_transform_with_canvas().affine_inverse() * mouse_pos)`.
- Each stroke is one `EditorUndoRedoManager` action (`"Paint matter"`) whose do/undo calls `_put_region(room, rect, image)` with the region after/before (`Image.get_region`, `blit_rect`), then `room.editor_matter_changed()`. Committing the action marks the scene unsaved.
- `_save_external_data()`: if the edited root is a `Room` with `editor_matter`, `save_png` it next to its scene.

- [ ] **Step 1: Write failing tests**: `test_plugin_scripts_load` (each of `plugin.gd`, `brush.gd` loads and `can_instantiate()`), `test_brush_apply_rect` (`LevelBrush.apply(img, RECT, (2,2), (5,4), 1, rock)` → `Rect2i(2,2,4,3)`), `test_brush_apply_line_size` (size 3 line from (0,5) to (9,5) → rows 4–6 set).
- [ ] **Step 2: Run, verify fail.**
- [ ] **Step 3: Implement**, `--import` (the plugin loads in the headless import; it must not error there).
- [ ] **Step 4: Run, verify pass.**
- [ ] **Step 5: Manual check in the Godot editor** (`godot --path . -e`): open `levels/rooms/C-01.tscn`; the matter, the C-02 neighbour (dimmed) and the screen line at x=480 show; paint rock, undo, redo, save; `godot --headless --path . -s res://tools/check_levels.gd` prints `OK`; the PNG changed on disk.
- [ ] **Step 6: Commit** — `git commit -m "feat(editor): material brush plugin"` (add files explicitly, plus `project.godot`).

---

### Task 6: Plugin, World tab

**Files:**
- Create: `addons/mm_level_editor/world_view.gd`
- Modify: `addons/mm_level_editor/plugin.gd` (`_has_main_screen` → true, `_get_plugin_name` → `"World"`, `_make_visible`, `_get_plugin_icon` from the editor theme)
- Test: `tests/test_editor_plugin.gd`

**Interfaces:**
- Consumes: `LevelSession` (Task 3), `LevelLoader`, `CheckLevels.material_names`.
- Produces: `@tool class_name WorldView extends Control`; `static func hit(screens: Rect2i, cell_px: Vector2, point: Vector2) -> String` (`"move"`, `"left"`, `"right"`, `"top"`, `"bottom"`, `"top_left"` … `"bottom_right"` within 6 px of an edge/corner, else `""`) and `static func drag_rect(start: Rect2i, mode: String, delta_screens: Vector2i) -> Rect2i` (a resize never goes below 1×1) for tests.

Behaviour:
- Draws the `world.grid_size` grid at 48×27 px per screen (1/10 scale) under `draw_set_transform` for zoom (wheel, 0.25–4×) and pan (middle drag). Each room is drawn as its PNG shrunk to its screens, its id on top, plus a start marker at the start entrance.
- Left drag: `hit` picks the mode, `drag_rect` gives the ghost, red when `session.check_place` refuses. On release with a changed rect: if the room's scene is open, `EditorInterface.save_all_scenes()` first. Then `move_room` or `resize_room`; when `cuts_matter`, a `ConfirmationDialog` asks first and the resize runs with `force = true`. Then `commit()`, `reload_scene_from_path` for open scenes, `get_resource_filesystem().scan()`, refresh.
- A click on an empty screen (no drag) opens an id dialog → `new_room` + commit. A double-click on a room → `EditorInterface.open_scene_from_path`, then switch to the 2D main screen.
- A **Check** button and an `ItemList` below the grid: `LevelLoader.load_levels(LEVELS, …)` errors, then warnings. Clicking an item whose prefix (text before `: `) is a room id opens that room. Refresh after every change, on `_make_visible(true)` and on `resource_saved`.
- Every session is opened fresh per action (no stale cache).

- [ ] **Step 1: Write failing tests**: `test_world_view_loads`, `test_hit_modes` (screens `(1,1,2,1)`, cell 48×27: centre → `"move"`, (49,40) → `"left"`, (143,54) → `"bottom_right"`), `test_drag_rect_min_size` (`"right"` with delta (−5,0) → width 1).
- [ ] **Step 2: Run, verify fail.**
- [ ] **Step 3: Implement**, `--import`.
- [ ] **Step 4: Run, verify pass.**
- [ ] **Step 5: Manual check:** in the World tab, move C-02 to (9,6) and back; resize C-01 from the left to (5,6,3,1) (entrance and word stay in the world; F5 still spawns at the same place), then back (asks to confirm the cut); create room `T-01` on an empty screen (files appear, Check lists `T-01: no entrance`); delete it in the FileSystem dock; double-click C-01 opens it; clicking an error opens its room.
- [ ] **Step 6: Commit** — `git commit -m "feat(editor): World tab for moving and resizing rooms"` (add files explicitly).
