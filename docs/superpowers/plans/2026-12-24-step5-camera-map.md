# Step 5: Camera and Map Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A room-locked camera with look, and a pause map that shows the real pixels of visited screens and the sentences seen in the hovered room.

**Architecture:** A `RoomCamera` node drives the player's existing `Camera2D` (limits = room rect, Godot smoothing for the glide, `offset` for look). The map is split into pure pieces (`MapMemory` data, `MapSentences` lister, `MapPicture` sampler, `MapNav` selector) plus two nodes: `MapRecorder` (records while playing) and `MapScreen` (the pause UI). `main.gd` wires them and saves `MapMemory` with the state.

**Tech Stack:** Godot 4.8 GDScript; `noita_engine` `PixelWorld` (`get_color_at`, `backdrop_color`); headless runner `tests/run_tests.gd`.

**Spec:** `docs/superpowers/specs/2026-12-24-step5-camera-map-design.md`. Read it with this plan.

## Global Constraints

- Tests: `godot --headless --path . -s res://tests/run_tests.gd` prints `ALL TESTS PASSED` and exits 0. **Every task ends with the full suite passing.** The runner has no filter: "see it fail" = its name in the failure list. Run `godot --headless --path . --import` after adding any new script.
- Tests are `RefCounted` scripts with zero-argument `test_*` methods returning `bool`, `var tree: SceneTree`, and the `_expect` / `_frames` / `_start` helpers of `tests/test_room_tracker.gd` (fixture: room A = screens x 0..1, room B = x 2, screens 64×32 cells, `main.tscn` built from `levels_dir`).
- New input actions in `project.godot`: `map` = Tab (4194306), M (77); `look` = L (76), Shift (4194325). Physical keycodes, same format as the existing actions.
- New map files go in `game/map/`. One `class_name` per file. Doc comments use the `##` style.
- Map scale: `MapPicture.CELLS_PER_PIXEL := 3`, sampled at each 3×3 block's centre cell.
- Unseen screens and unvisited rooms are never drawn or listed (spec anti-goal).
- Restart and death never clear `MapMemory`.

## Review Focus

1. Opening the map while `reload` is held: the restart hold must not complete while paused, and resumes counting after closing (test in Task 6).
2. Arrow toward no visited room: the selector stays put, with no error (test in Task 6).
3. A save written before step 5 (no `map` key) loads with an empty map and no error (test in Task 3).
4. Look held while a lift carries the player off the ground: look ends and input unlocks (test in Task 2).
5. Restart or death inside a multi-screen room: the camera snaps, with no glide (test in Task 1).

---

### Task 1: Input actions and the room-locked camera

**Files:**
- Modify: `project.godot` (actions `map`, `look`), `game/player.gd` (signal), `game/main.gd` (wiring, drop world-bounds limits)
- Create: `game/room_camera.gd`
- Test: `tests/test_room_camera.gd`

**Interfaces:**
- Produces: `Player.respawned` signal, emitted at the end of `Player.respawn(feet)`.
- Produces: `class_name RoomCamera extends Node`. It is set before adding: `camera: Camera2D`, `map: RoomMap`, `tracker: RoomTracker`, `player: Player`. Functions: `snap() -> void` (calls `camera.reset_smoothing()`) and `set_room(id: StringName, glide: bool) -> void`. `main.gd` keeps a reference to it in `var room_camera`.

- [ ] **Step 1: Write the failing tests** in `tests/test_room_camera.gd`:
  - `test_limits_follow_room`: `_start`, a few frames. Then `camera.limit_left/top/right/bottom == map.rect(&"A")` edges. Teleport the player into B and wait a few frames: limits equal B's rect, and `camera.position_smoothing_enabled and camera.limit_smoothed`.
  - `test_first_room_snaps`: right after the first `room_entered`, `camera.get_screen_center_position()` already equals the clamped target (no glide from the origin).
  - `test_respawn_snaps`: in A, call `main.life` restart (or `player.respawn(entrance)`). Assert `respawned` fired once and the camera centre equals the clamped target that frame.
  - `test_actions_exist`: `InputMap.has_action(&"map") and InputMap.has_action(&"look")`, with the keycodes above.
- [ ] **Step 2: Run the suite.** The four new tests fail.
- [ ] **Step 3: Implement.**
  - Add the actions.
  - Add `signal respawned` to `Player`, emitted last in `respawn`.
  - `RoomCamera._ready` connects `tracker.room_entered` → `set_room(id, glide = previous room != &"")` and `player.respawned` → `snap`.
  - `set_room` sets the four limits from `map.rect(id)`, then `snap()` when `glide` is false.
  - In `_ready`: `position_smoothing_enabled = true`, `limit_smoothed = true`, smoothing speed 5, drag margins enabled at 0.2.
  - In `main.gd` `build`: remove the world-bounds limits and add `RoomCamera` after `tracker`.
- [ ] **Step 4: Run the suite.** `ALL TESTS PASSED`.
- [ ] **Step 5: Commit** `feat(camera): room-locked camera with glide between rooms`.

### Task 2: Look

**Files:**
- Modify: `game/player.gd`, `game/room_camera.gd`
- Test: `tests/test_room_camera.gd`

**Interfaces:**
- Consumes: `RoomCamera` from Task 1.
- Produces: `Player.input_locked: bool`. While it is true, every move, jump, dash and grab read returns not pressed / 0. Route all `Input.*` reads in `player.gd` through three helpers `_axis(neg, pos) -> float`, `_held(action) -> bool` and `_just(action) -> bool` that check it.
- Produces: `Player.can_look() -> bool`: `_state == State.NORMAL and &"GROUND" in touching()`.
- Produces: `RoomCamera.LOOK_SPEED := 480.0` (cells/s), `RoomCamera.looking: bool`.

- [ ] **Step 1: Write the failing tests:**
  - `test_look_pans_to_room_edge`: player standing in A. `Input.action_press(&"look")` and `&"move_right"`, then 60 frames. `looking`, the player's x unchanged, and `camera.offset.x` equals the clamp `rect.end.x - half_view.x - player.x` (half view = viewport/2). In the 64×32 fixture, compute the clamp the same way; it may be ≤ 0, so assert the formula rather than a positive number.
  - `test_look_release_returns`: release both, 60 frames: `offset == Vector2.ZERO` and `not player.input_locked`.
  - `test_look_refused_midair`: the player falling (teleport up), press look: `not looking`, and the player still responds to `move_right`.
  - `test_look_ends_off_ground`: start looking, then teleport the player up 20 cells (off the ground): within 2 frames `not looking and not player.input_locked`.
- [ ] **Step 2: Run the suite.** The new tests fail.
- [ ] **Step 3: Implement.** In `RoomCamera._physics_process`:
  - Start looking when `look` is held and `player.can_look()`. Keep looking while `look` is held and `&"GROUND" in player.touching()`.
  - While looking: `player.input_locked = true`; the target offset is the move-key direction × a large distance, clamped per axis to `[rect.position + half_view - player.global_position, rect.end - half_view - player.global_position]`.
  - When not looking, the target is zero and the input unlocks.
  - Move `offset` toward the target by `LOOK_SPEED * delta`.
- [ ] **Step 4: Run the suite.** `ALL TESTS PASSED`. The existing player tests must still pass, which proves the input helpers changed nothing.
- [ ] **Step 5: Commit** `feat(camera): hold look to pan to the room edge`.

### Task 3: Map memory, recorder and saves

**Files:**
- Create: `game/map/map_memory.gd`, `game/map/map_recorder.gd`
- Modify: `game/main.gd` (add the recorder, save and load the memory)
- Test: `tests/test_map_memory.gd`

**Interfaces:**
- Produces: `class_name MapMemory extends RefCounted`:
  - `seen: Dictionary`: `Vector2i` screen grid coordinate → `true`;
  - `sentences: Dictionary`: room id → `Array` of `{text: String, glow: bool}`;
  - `to_dict() -> Dictionary` and `static from_dict(d: Dictionary) -> MapMemory` (`{}` → empty);
  - `visited_rooms(map: RoomMap, screen_size: Vector2i) -> Array[StringName]`: rooms with at least one seen screen, in `map.ids()` order;
  - `room_screens(map, id, screen_size) -> Array[Vector2i]`: that room's seen screens.
- Produces: `class_name MapRecorder extends Node`. It is set before adding: `map`, `tracker`, `words: WordSystem`, `camera: Camera2D`, `screen_size: Vector2i`.
  - `var memory := MapMemory.new()`;
  - `var dirty := {}`: rooms left since the map last opened;
  - `flush() -> void`: stores the current room's list now;
  - `current_list() -> Array`: the current room's list, live.
  - Each physics tick, it marks seen every screen that intersects both the camera view rect (`camera.get_screen_center_position() ± viewport/2`) and `map.rect(tracker.current)`.
  - On `room_entered`, it stores the room left: `memory.sentences[prev] = MapSentences.list(...)`, and sets `dirty[prev] = true`.
- Consumes: `MapSentences.list` (Task 4). Until Task 4 lands, stub it as `return []` in `game/map/map_sentences.gd`, which Task 4 replaces.

- [ ] **Step 1: Write the failing tests:**
  - `test_memory_round_trip`: build a memory with two seen screens and one room list. `from_dict(to_dict())` gives equal `seen` and `sentences`.
  - `test_empty_dict`: `MapMemory.from_dict({})` has empty `seen`.
  - `test_records_seen_screens`: `_start`, frames. Every screen of A within the view is seen, and B's screen (x = 2) is not.
  - `test_dirty_on_leave`: teleport into B: `recorder.dirty.has(&"A")`.
  - `test_restart_keeps_memory`: after a restart in B, A's screens are still seen.
  - `test_save_round_trip`: with `save_dir` set (as `tests/test_save_game.gd` does), enter B, quit-save, build a new `main` on the same save: `recorder.memory.seen` is the same.
  - `test_old_save_loads`: write a state without a `map` key, load: no error, and `seen` is empty.
- [ ] **Step 2: Run the suite.** The new tests fail.
- [ ] **Step 3: Implement** the two classes. In `main.gd`:
  - add the recorder after `RoomCamera`;
  - in `_on_room_entered` and on the close request, `recorder.flush()`, then save `life.state()` merged with `{map = recorder.memory.to_dict()}`;
  - in `_resume`, `recorder.memory = MapMemory.from_dict(state.get("map", {}))`.
  `Life` itself is unchanged.
- [ ] **Step 4: Run the suite.** `ALL TESTS PASSED`.
- [ ] **Step 5: Commit** `feat(map): remember seen screens and room sentences, saved with the game`.

### Task 4: Sentence lister, including incomplete sentences

**Files:**
- Modify: `game/map/map_sentences.gd` (replace the stub), `game/words/word_system.gd` (`slots()` accessor)
- Test: `tests/test_map_sentences.gd`

**Interfaces:**
- Produces: `WordSystem.slots() -> Array[WordSlot]`.
- Produces: `class_name MapSentences extends RefCounted`:
  - `static list(words: WordSystem, rect: Rect2i, seen: Dictionary, screen_size: Vector2i) -> Array`: entries `{text: String, glow: bool}`, complete sentences first in `rules.sentences` order, then incomplete ones. An entry counts only if its first tile's (or first cell's) position is inside `rect` and its screen is in `seen`.
  - `static incomplete(words: WordSystem) -> Array`: entries `{text: String, at: Vector2}`.
- **Complete:** every `words.rules.sentences` entry. `text = s.text()`, `glow = s in words.rules.active`.
- **Incomplete algorithm** (the tests don't pin it down):
  1. Put every tile (`FixedWord`, `Word`) and every empty slot (`occupant == null`) on a grid keyed by `Vector2i(round(centre.x / 16), round(centre.y / 8))`.
  2. For each axis (RIGHT, then DOWN), start at each cell with no cell before it and walk while the next cell exists.
  3. Keep the run if it contains at least one `FixedWord` and at least one empty slot.
  4. `text` = the cells' words joined by spaces, with `_` for each empty slot. `at` = the first cell's centre.

- [ ] **Step 1: Write the failing tests.** Use a room fixture via `Fixture.edit_room` adding `RoomWord` (anchored) and `RoomSlot` nodes:
  - `test_lists_live_glowing`: `GRAVITY IS DOWN` anchored gives `{text = "GRAVITY IS DOWN", glow = true}`.
  - `test_cancelled_is_grey`: `CRATE IS HOT` plus `CRATE IS NOT HOT`: the positive one has `glow == false`.
  - `test_inert_is_grey`: `LIFT IS 2` has `glow == false`.
  - `test_gap_in_middle`: anchored `JUMP NEEDS`, an empty slot, then anchored `GROUND` gives `"JUMP NEEDS _ GROUND"`.
  - `test_gap_subject`: slot, then anchored `IS HOT` gives `"_ IS HOT"`.
  - `test_loose_debris_ignored`: loose `WATER` and `IS` snapped together with no anchor gives no incomplete entry.
  - `test_unseen_screen_excluded`: a sentence in a screen missing from `seen` is not listed.
- [ ] **Step 2: Run the suite.** The new tests fail.
- [ ] **Step 3: Implement** as specified above.
- [ ] **Step 4: Run the suite.** `ALL TESTS PASSED`.
- [ ] **Step 5: Commit** `feat(map): list a room's sentences, live, grey and incomplete`.

### Task 5: Room pictures

**Files:**
- Create: `game/map/map_picture.gd`
- Modify: `game/objects/object_system.gd` (store and return grate rects)
- Test: `tests/test_map_picture.gd`

**Interfaces:**
- Produces: `ObjectSystem.grates() -> Array[Rect2i]`, filled in `add_grate`.
- Produces: `class_name MapPicture extends RefCounted`:
  - `const CELLS_PER_PIXEL := 3`;
  - `static render(world: PixelWorld, rect: Rect2i, screens: Array[Vector2i], screen_size: Vector2i) -> Image`: RGBA8, size `rect.size / 3` (rounded up). A pixel inside a seen screen is `world.get_color_at(block centre)`, or `world.backdrop_color` when that is transparent. A pixel in an unseen screen is fully transparent;
  - `static overlays(objects: ObjectSystem, rect: Rect2i, material_set: PixelMaterialSet) -> Array`: entries `{rect: Rect2i, color: Color}` in world cells for the crates (their material's `color`), crushers (`Color(0.35, 0.35, 0.4)`) and grates (`Color(0.75, 0.75, 0.8)`) that intersect `rect`.

- [ ] **Step 1: Write the failing tests:**
  - `test_samples_block_centres`: fixture, render room A with all its screens. For several (x, y), `img.get_pixel(x, y)` equals `get_color_at(rect.position + Vector2i(x, y) * 3 + Vector2i.ONE)` (air → backdrop).
  - `test_unseen_transparent`: render A with only screen (0,0). Pixels in screen (1,0) have `a == 0`.
  - `test_overlays`: add a crate and a grate in A. `overlays` contains both rects with their colours, and nothing for B.
- [ ] **Step 2: Run the suite.** The new tests fail.
- [ ] **Step 3: Implement.** Add a `# ponytail:` comment on `render`: GDScript sampling, about 14,400 `get_color_at` calls per screen; add a native `PixelWorld.get_image(rect, step)` if opening the map hitches past ~50 ms.
- [ ] **Step 4: Run the suite.** `ALL TESTS PASSED`.
- [ ] **Step 5: Commit** `feat(map): render visited screens from the world's cells`.

### Task 6: The map screen

**Files:**
- Create: `game/map/map_nav.gd`, `game/map/map_screen.gd`
- Modify: `game/main.gd` (add `MapScreen`)
- Test: `tests/test_map_screen.gd`

**Interfaces:**
- Consumes: `MapMemory`, `MapRecorder.dirty` / `current_list()`, `MapSentences`, `MapPicture`, `RoomMap`, `RoomTracker.current`.
- Produces: `class_name MapNav extends RefCounted` with `static neighbour(map: RoomMap, rooms: Array[StringName], from: StringName, dir: Vector2i) -> StringName`:
  - consider the rooms in `rooms` other than `from` whose centre delta `d` has `d.dot(dir) > abs(d.cross(dir))` (inside the 90° cone);
  - return the nearest by centre distance, ties in `rooms` order;
  - return `from` when there are none.
- Produces: `class_name MapScreen extends CanvasLayer`, `process_mode = PROCESS_MODE_ALWAYS`, layer 90 (below `Life`'s fade at 100). Set before adding: `map`, `tracker`, `recorder`, `words`, `world`, `objects`, `material_set`, `screen_size`.
  - `var open := false`, `var selected := &""`, `var pan := Vector2.ZERO` (world cells at the view's top-left);
  - `toggle() -> void`, `select(id: StringName) -> void`, `box_lines() -> Array` (the entries shown for `selected`).
- **Behaviour:**
  - `map` just pressed calls `toggle()`. Opening sets `get_tree().paused = true`, then renders a picture (cached `ImageTexture` per room) for every visited room that has none, is the current room, or is in `recorder.dirty`, and then clears `dirty`. It centres `pan` on the current room and selects it. Closing unpauses.
  - Draw transform: world cells → canvas units × `1.0 / (CELLS_PER_PIXEL * window_scale)`, where `window_scale = get_window().size.x / get_viewport().get_visible_rect().size.x`. Texture filter nearest.
  - Background black. Each visited room's texture is drawn at its rect, then its overlays.
  - The current room's seen screens get `Color(1, 1, 1, 0.25)`.
  - The selected room gets a 2 px white outline traced around the union of its seen screens: draw each seen screen's edges that don't border another seen screen of that room.
  - The box is a `PanelContainer` with one `Label` line per entry (glow colour = the in-world glow colour from `Word.draw_tile`, grey otherwise), placed beside the selected room's rect and kept on screen. It is hidden when the list is empty.
  - `box_lines()` returns `recorder.current_list()` for the current room and `memory.sentences.get(id, [])` otherwise.
  - Mouse: motion selects the visited room under the cursor (`map.room_at`), and must have a seen screen there. Left-drag pans.
  - Keys: `move_*` just pressed → `select(MapNav.neighbour(...))`, and `pan` eases so the selected room's rect is fully in view.
  - `pan` is clamped so the view stays inside `map.world_rect()` (centred when the world is smaller).

- [ ] **Step 1: Write the failing tests:**
  - `test_neighbour_by_direction`: a three-room `RoomMap` from the fixture (A, B; `grid_w := 4` adds C if needed). `neighbour(A, RIGHT) == B`, `neighbour(B, LEFT) == A`, and `neighbour(A, UP) == A`.
  - `test_toggle_pauses`: `toggle()` gives `tree.paused` and `open`; `toggle()` again gives `not tree.paused`.
  - `test_pause_stops_world`: note a sand cell falling and a word's position, open, 30 frames: both unchanged. Close, 30 frames: changed.
  - `test_restart_hold_paused`: hold `reload` 0.3 s, open, wait 1 s of frames, close: no restart yet. Keep holding 0.3 s: the restart fires.
  - `test_opens_on_current_room`: after `toggle()`, `selected == tracker.current`, and `box_lines()` equals `recorder.current_list()`.
  - `test_unvisited_not_selectable`: `select(&"B")` before visiting B leaves `selected` unchanged.
  - `test_box_last_seen`: visit A (with `GRAVITY IS DOWN`), go to B, open, `select(&"A")`: `box_lines()` equals A's stored list.
  - `test_picture_cached_until_dirty`: open, close, open: A's texture is the same object. After leaving A and coming back, it is a new one.
- [ ] **Step 2: Run the suite.** The new tests fail.
- [ ] **Step 3: Implement** `MapNav`, then `MapScreen`. Wire it in `main.gd` after the recorder.
- [ ] **Step 4: Run the suite.** `ALL TESTS PASSED`.
- [ ] **Step 5: Commit** `feat(map): pause map with real pixels, hover sentences and panning`.

### Task 7: Play it

- [ ] **Step 1: Run the full suite and the level check.** `godot --headless --path . -s res://tests/run_tests.gd` gives `ALL TESTS PASSED`. `godot --headless --path . -s res://tools/check_levels.gd` reports no new errors.
- [ ] **Step 2: Launch the game** (`godot --path . -- --levels res://playtest/step4 --new-game`) and walk through it:
  - a one-screen room stays fixed, and a multi-screen room scrolls;
  - crossing rooms glides, and death and restart snap;
  - look pans to the room edge;
  - Tab and M open the map;
  - hovering and the arrow keys show sentences;
  - dragging pans.
  Time the map opening. If it is over ~50 ms, note it for the native `get_image` follow-up.
- [ ] **Step 3: Commit** any tuning (smoothing speed, drag margins) as `chore(camera): tune by feel`.
