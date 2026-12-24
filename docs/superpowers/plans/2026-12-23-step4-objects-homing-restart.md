# Step 4 — Objects, Homing, Death, Restart, Saves, Room Pause: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Doors, lifts, crates, springs, crushers and grates work; lost words and the carried word on death go home; the player dies, respawns, restarts the room and resumes from a save; only the room the player is in simulates.

**Architecture:** The C++ addon gains four generic tools: a cell-exact active rectangle with per-body pause, copying/writing/moving rectangles of cells, and static box colliders with an optional pass-through direction. Everything that knows about words, rooms and rules is GDScript: a pure `ObjectRules` turns the rule table into object settings (door and lift *cells* get their `WEAK`/`HOT`/`COLD`/`HAS`/transform behaviour by riding on the engine's existing per-material matter rules); an `ObjectSystem` node runs doors, lifts, crates, springs, crushers and grates; `Homing`, `RoomTracker`, `RoomSnapshot`, `Life` (death and restart) and `SaveGame` handle the rest; `main.gd` wires them.

**Tech Stack:** Godot 4.8 GDScript, C++17 GDExtension (godot-cpp, Box2D v3) built with the addon's `build.sh`, the repo's headless test runner.

**Spec:** `docs/superpowers/specs/2026-12-23-step4-objects-homing-restart-design.md`

## Global Constraints

- Never edit `/home/jeremy/Development/Godot/AllKindsOfRendering/noita-engine`; only `res://addons/noita_engine/` changes. The C++ addon never learns game words; it takes material names, rectangles and plain settings.
- Rebuild after C++ changes: `cd addons/noita_engine && ./build.sh`, then `godot --headless --path . --import`. Also run `--import` after adding a `class_name` script.
- Tests: `godot --headless --path . -s res://tests/run_tests.gd` prints `ALL TESTS PASSED`, exit 0. Every task ends with the full suite passing.
- Commit every `.gd.uid` file; never regenerate a uid.
- Level format is additive (step 1): new fields get a default that never changes; new kinds are new classes; existing rooms keep loading unchanged.
- `game/player.gd` is being rewritten by the director. Touch it only through the hooks this plan names (`NOUNS`, `objects`, `run_scale`, `respawn`); keep each hook a few lines so it merges with the rewrite.
- `Cell` stays 8 bytes; randomness only via the existing deterministic `hash5`.
- Units: cells, seconds, degrees C; physics tick 1/60 s. Screen 480×270 cells.
- Numbers (starting values; tune within the spec): slider top speed 135 c/s, slider accel and decel 270 c/s²; crate push run scale 0.65; spring default rate 60 c/s; word lost after 2.0 s at ≥ 32 cells of liquid depth or fully buried; homing fade 0.2 s out + 0.2 s in; body grace after leaving the room 1.0 s; restart hold 0.5 s; death fade 0.3 s; trackless-door blocker scan up to 540 cells.
- Directions: a net direction is a `Vector2i` with each axis in {−1, 0, 1}, quantised with `MatterRules.net`.

## Review Focus

1. **A homing word whose home slot is under water or lava** → it arrives and stays (a word at home is never lost); no fade loop. Test in Task 10 (`test_home_under_lava_stays`).
2. **Restart after the carried-in word was dropped in lava and homed to another room** → the remote switch stays switched; the word stays at its home. Test in Task 12 (`test_restart_keeps_remote_switch`).
3. **A door sliding toward a word or crate resting against a wall** → the door stops; the word is never pushed into terrain. Test in Task 7 (`test_pinned_word_stops_door`).
4. **A crate shoved out of the room or down a shaft into the next room** → it keeps falling for 1 s, then freezes; restarting the room it came from brings it back. Tests in Task 11 (`test_body_grace_then_freeze`) and Task 12 (`test_restart_fetches_crate_from_neighbour`).
5. **The respawn marker flooded with lava** → the player respawns at the next safe marker; with none safe, the room restores first. Test in Task 13 (`test_unsafe_marker_uses_next`, `test_no_safe_marker_restores`).

---

## File Structure

```
addons/noita_engine/engine/core/simulator.h, .cpp        cell-exact active rect (clip partial chunks)
addons/noita_engine/engine/core/physics.h, .cpp          paused bodies; static boxes with a pass direction
addons/noita_engine/engine/godot/pixel_world.h, .cpp     active_cells, get_cells/set_cells/move_cells, add/remove_static_box
addons/noita_engine/engine/godot/pixel_rigid_body.h,.cpp paused
addons/mm_level/room_crusher.gd, room_grate.gd           new kinds
addons/mm_level/room_spring.gd, room_door.gd             + rate, + track
addons/mm_level/level_loader.gd, mockup.gd               validate / draw new kinds
tools/level.gd                                           add crusher / grate
game/materials/door.tres, lift.tres, material_set.tres   door and lift cell materials
game/rules/grammar.gd                                    inert object sentences
game/rules/object_rules.gd                               ObjectRules: rule table -> object settings (pure)
game/objects/slider.gd                                   Slider: one door or lift, eased motion (data + pure maths)
game/objects/crate.gd                                    Crate: PixelRigidBody of one material
game/objects/spring.gd                                   Spring: emitter data
game/objects/object_system.gd                            ObjectSystem: runs every object
game/rooms/room_map.gd                                   RoomMap: room rects, lookup, neighbours, entrances (pure)
game/rooms/room_tracker.gd                               RoomTracker: current room, active cells, body pause + grace
game/rooms/room_snapshot.gd                              RoomSnapshot: capture / restore one room
game/rooms/life.gd                                       Life: death, respawn, restart, entry snapshots
game/rooms/save_game.gd                                  SaveGame: per-room cell files + state file
game/homing.gd                                           Homing: lost words, send home, home glyphs
game/matter_system.gd                                    merge door/lift cell rules
game/words/word_system.gd                                free_spot public, words_in(rect)
game/player.gd                                           hooks only
game/main.gd                                             wiring, quit save, load
playtest/step4/                                          play-test rooms
tests/test_room_engine.gd test_cell_rects.gd test_static_boxes.gd test_object_rules.gd
tests/test_sliders.gd test_crates.gd test_springs_hazards.gd test_homing.gd
tests/test_room_tracker.gd test_snapshot.gd test_life.gd test_save_game.gd   new
tests/test_level_loader.gd test_grammar.gd test_main.gd                      updated
```

---

### Task 1: Engine — room-exact simulation and paused bodies

**Files:**
- Modify: `addons/noita_engine/engine/core/simulator.h`, `simulator.cpp`, `core/physics.h`, `physics.cpp`, `engine/godot/pixel_world.h`, `pixel_world.cpp`, `pixel_rigid_body.h`, `pixel_rigid_body.cpp`
- Test: `tests/test_room_engine.gd`

**Interfaces:**
- Produces: `PixelWorld.active_cells: Rect2i` (live property; a zero-size rect = off, the old `active_radius` behaviour). `PixelRigidBody.paused: bool` (live; a paused body is disabled in Box2D: no motion, no gravity, no contacts).

- [ ] **Step 1: Write the failing tests** in `tests/test_room_engine.gd` (use `world_fixture.gd`; world 256×128, bedrock border):

```gdscript
func test_sand_outside_active_cells_stays() -> bool:
	# sand column at x=100 (inside) and x=180 (outside); active_cells = Rect2i(0, 0, 150, 128)
	# after 60 frames: inside column has fallen (cell at (100, 10) is air), outside unchanged
	return world.get_material_at(Vector2i(100, 10)) == &"" and world.get_material_at(Vector2i(180, 10)) == &"sand"

func test_cell_crossing_edge_stops_then_resumes() -> bool:
	# water poured at x=140 flowing right across the edge x=150 piles at x in 150..155;
	# then active_cells = Rect2i(150, 0, 106, 128): those cells move on within 30 frames

func test_partial_chunk_clip() -> bool:
	# active_cells = Rect2i(10, 10, 100, 50) (not chunk aligned): sand at (5, 20) and (112, 20)
	# never moves; sand at (50, 20) falls

func test_paused_body_frozen() -> bool:
	# a falling PixelRigidBody with paused = true keeps its position for 30 frames;
	# paused = false and it falls again

func test_zero_active_cells_is_old_behaviour() -> bool:
	# active_cells = Rect2i(): sand anywhere within active_radius falls as before
```

- [ ] **Step 2: Run the suite** — Expected: the five new tests FAIL (`active_cells` / `paused` not found).

- [ ] **Step 3: Implement.**
  - `PixelWorld.active_cells`: when non-empty, `tick_world` gives the simulator the chunk rect covering it (not the `active_radius` rect) plus the cell rect, and gives physics **no** chunk rect (`nullopt`): bodies are then governed by `paused` only.
  - `Simulator::set_active_cells(std::optional<Rect>)`: in tick step 1, a chunk wholly inside the cell rect works as today; a chunk partly inside sets `cur` = `next` clipped to the rect's local part and **keeps** `next` (so marks outside the rect survive until it wakes). A chunk outside the chunk rect sleeps as today. Mark the clip with `// ponytail: border chunks rescan their inside part every tick; split DirtyRect if it shows in sim_ms`.
  - `PhysicsWorld::wants_enabled` returns false for a body whose props say paused (joined groups already propagate "not wanted").
  - `PixelRigidBody.paused` stored in its props, pushed to physics like `body_collision`.

- [ ] **Step 4: Rebuild and run the suite** — `cd addons/noita_engine && ./build.sh && cd ../.. && godot --headless --path . --import && godot --headless --path . -s res://tests/run_tests.gd` — Expected: `ALL TESTS PASSED`.

- [ ] **Step 5: Commit** — `git add addons/noita_engine/engine tests/test_room_engine.gd && git commit -m "feat(engine): cell-exact active rect and paused bodies"`

---

### Task 2: Engine — rectangles of cells

**Files:**
- Modify: `addons/noita_engine/engine/godot/pixel_world.h`, `pixel_world.cpp` (helpers in `engine/core/world_grid.*` if cleaner)
- Test: `tests/test_cell_rects.gd`

**Interfaces:**
- Produces:
  - `PixelWorld.get_cells(rect: Rect2i) -> PackedByteArray` — the rect's `Cell`s, row-major, 8 bytes each.
  - `PixelWorld.set_cells(rect: Rect2i, data: PackedByteArray) -> bool` — writes them back; false (and nothing written) when `data.size() != rect.get_area() * 8`. Marks every touched chunk render-, shape- and light-dirty and wakes it for the sim.
  - `PixelWorld.move_cells(rect: Rect2i, material: StringName, step: Vector2i) -> bool` — moves every cell of `material` inside `rect` by `step` (one of the four unit vectors), keeping each cell's temperature and flags; the cells it leaves become air. Powder and liquid cells in the way are displaced the way `displace_cells` throws them out. Returns false and changes nothing if any destination holds a solid cell of another material.

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_round_trip() -> bool:
	# paint sand/water/rock pattern; a = get_cells(r); fill_rect(r, &"rock"); set_cells(r, a); get_cells(r) == a

func test_set_cells_rejects_wrong_size() -> bool:
	return world.set_cells(Rect2i(0, 0, 4, 4), PackedByteArray([1, 2, 3])) == false

func test_set_cells_wakes_sim() -> bool:
	# set_cells writes sand mid-air; within 30 frames it has fallen

func test_move_cells_shifts_only_material() -> bool:
	# a 4x8 "door" block with one air hole and a hot cell (set_temperature_rect); move_cells(r, &"door", Vector2i.RIGHT)
	# -> block one cell right, hole moved with it, hot cell still hot, old left column air

func test_move_cells_displaces_water() -> bool:
	# water column right of the block: move right succeeds; water count in the room unchanged after 60 frames

func test_move_cells_blocked_by_rock() -> bool:
	# rock right of the block: returns false, block unchanged
```
(Use `&"wood"` as the moved material: the `door` material only lands in Task 4, and the engine doesn't care which material it is.)

- [ ] **Step 2: Run the suite** — Expected: the new tests FAIL.
- [ ] **Step 3: Implement** the three bindings in `PixelWorld` (between ticks only; document that).
- [ ] **Step 4: Rebuild and run the suite** — Expected: `ALL TESTS PASSED`.
- [ ] **Step 5: Commit** — `git commit -m "feat(engine): get, set and move rectangles of cells"`

---

### Task 3: Engine — static boxes for grates

**Files:**
- Modify: `addons/noita_engine/engine/core/physics.h`, `physics.cpp`, `engine/godot/pixel_world.h`, `pixel_world.cpp`
- Test: `tests/test_static_boxes.gd`

**Interfaces:**
- Produces: `PixelWorld.add_static_box(rect: Rect2i, pass_dir: Vector2i) -> int` (an id ≥ 0) and `PixelWorld.remove_static_box(id: int) -> void`. A Box2D static body, bodies only (no cells, so matter passes). `pass_dir == Vector2i.ZERO`: solid from every side. Otherwise bodies may pass through it travelling along `pass_dir`: a contact is kept only when the body's centre lies beyond the box's far edge in `pass_dir` (for `(0, 1)`: below its bottom edge, so it's a ceiling from below and nothing from above). Implement with Box2D's pre-solve callback (as in Box2D's one-way platform sample).

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_box_stops_body() -> bool:
	# a word body dropped onto add_static_box(Rect2i(40, 60, 64, 4), Vector2i.ZERO) rests above y=60 after 60 frames

func test_matter_passes_box() -> bool:
	# sand poured above the same box reaches the floor below it

func test_pass_dir_down_lets_body_fall_through() -> bool:
	# with pass_dir (0, 1) the dropped body ends below the box

func test_pass_dir_down_blocks_from_below() -> bool:
	# a body launched upward from below (linear_velocity (0, -400)) stops under the box's bottom edge

func test_player_stopped_by_box() -> bool:
	# a Player walking right into a vertical box (pass_dir ZERO) stays left of it for 60 frames

func test_remove_box() -> bool:
	# after remove_static_box(id) a body falls through
```

- [ ] **Step 2: Run the suite** — Expected: FAIL.
- [ ] **Step 3: Implement.** If `CharacterSystem`'s grid correction pushes the player through a box in `test_player_stopped_by_box`, fix it there (`addons/noita_engine/demo/character_system.gd`) by not undoing a Box2D stop; keep the fix minimal.
- [ ] **Step 4: Rebuild and run the suite** — Expected: `ALL TESTS PASSED`.
- [ ] **Step 5: Commit** — `git commit -m "feat(engine): static boxes with a pass direction"`

---

### Task 4: Level format — crushers, grates, spring rate, door track, door and lift materials

**Files:**
- Create: `addons/mm_level/room_crusher.gd`, `addons/mm_level/room_grate.gd`, `game/materials/door.tres`, `game/materials/lift.tres`
- Modify: `addons/mm_level/room_spring.gd`, `room_door.gd`, `level_loader.gd`, `mockup.gd`, `tools/level.gd`, `game/materials/material_set.tres`
- Test: `tests/test_level_loader.gd`, `tests/test_level_cli.gd`

**Interfaces:**
- Produces: `RoomCrusher extends RoomObject` with `@export var size: Vector2i = Vector2i.ZERO` (top-left = position). `RoomGrate extends RoomObject` with `size` (same) and `@export var drop: bool = false`. `RoomSpring.rate: float = 60.0`. `RoomDoor.track: Vector2i = Vector2i.ZERO` (`(0, 0)` = no track). Materials `door` and `lift`: solid (`material_class` and `collision_solid` as `rock.tres`), no word, distinct colours (door: warm brown-grey; lift: steel blue), not in any palette.

- [ ] **Step 1: Write the failing tests** (loader): `test_crusher_and_grate_load` (a room with one of each loads, no errors); `test_crusher_outside_room_errors` (error names the room and `crusher`); `test_grate_zero_size_errors`; `test_spring_rate_must_be_positive`; `test_old_spring_defaults_to_60` (a spring node without `rate` loads with 60); `test_old_door_has_no_track`. CLI: `test_add_crusher_and_grate` (`add <id> crusher 10 200 size=(32,8)` and `add <id> grate 40 100 size=(48,4) drop=true` succeed and round-trip).
- [ ] **Step 2: Run the suite** — Expected: FAIL.
- [ ] **Step 3: Implement** the classes (draw like the other objects: crusher as a row of teeth, grate as a hatched box), the loader checks in `_check_object` (same messages pattern as doors), mockup drawing, CLI kinds `crusher` and `grate`, the materials added to `material_set.tres`. The editor plugin treats any `RoomObject` as a format node (`level_session.gd`), so it needs no change: confirm by opening a room in the Godot editor and adding a `RoomCrusher` and a `RoomGrate`.
- [ ] **Step 4: Run the suite** — Expected: `ALL TESTS PASSED`; `godot --headless --path . -s res://tools/check_levels.gd` reports no errors for `res://levels`, `res://playtest/step2`, `res://playtest/step3`.
- [ ] **Step 5: Commit** — `git commit -m "feat(levels): crushers, grates, spring rate, door track, door and lift materials"`

---

### Task 5: Rules — `ObjectRules` and inert object sentences

**Files:**
- Create: `game/rules/object_rules.gd`
- Modify: `game/rules/grammar.gd`, `game/matter_system.gd`
- Test: `tests/test_object_rules.gd`, `tests/test_grammar.gd`

**Interfaces:**
- Consumes: `RuleTable.active`, `MatterRules.net(own, gravity_sum, floats)`, `MatterRules.MATERIALS`, `HOT_TEMP`, `COLD_TEMP`.
- Produces `class_name ObjectRules extends RefCounted`:
  - `static func build(table: RuleTable) -> ObjectRules`
  - `var door_dir: Vector2i`, `var lift_dir: Vector2i` — each kind's own `X IS dir` sum, quantised, gravity **not** added.
  - `var crate_direction: Vector2i` — `net(own CRATE, gravity sum, CRATE IS FLOAT)` (like `word_direction`).
  - `var crate_hot: bool`, `var crate_cold: bool` (both cancel), `var crate_weak: bool`, `var crate_not_solid: bool`
  - `var crate_leaves: Array[StringName]`, `var crate_into: Array[StringName]` (material names; `crate_into` empty while `CRATE IS CRATE` stands)
  - `var spring_into: Array[StringName]` (empty while `SPRING IS SPRING` stands, or with no `SPRING IS <matter>`)
  - `func cell_rules() -> Dictionary` — `{&"door": {...}, &"lift": {...}}` in `set_matter_rules` format: `"weak"`, `"leaves"`, `"into"` (empty under `X IS X`), and `"hold_temperature"` when exactly one of HOT/COLD stands.
- `MatterSystem.apply` passes `matter.materials.merged(ObjectRules.build(table).cell_rules())` to `world.set_matter_rules`.

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_door_lift_dirs() -> bool:
	var o := _o(["GRAVITY IS DOWN", "DOOR IS UP", "LIFT IS LEFT", "LIFT IS UP"])
	return o.door_dir == Vector2i(0, -1) and o.lift_dir == Vector2i(-1, -1)

func test_opposites_cancel() -> bool:
	return _o(["LIFT IS UP", "LIFT IS DOWN"]).lift_dir == Vector2i.ZERO

func test_crate_direction() -> bool:
	return (_o(["GRAVITY IS DOWN", "CRATE IS LEFT"]).crate_direction == Vector2i(-1, 1)
		and _o(["GRAVITY IS DOWN", "CRATE IS FLOAT"]).crate_direction == Vector2i.ZERO)

func test_crate_props() -> bool:
	var o := _o(["CRATE IS WEAK", "CRATE HAS SAND", "CRATE IS WATER", "CRATE IS HOT", "CRATE IS NOT SOLID"])
	return o.crate_weak and o.crate_leaves == [&"sand"] and o.crate_into == [&"water"] and o.crate_hot and o.crate_not_solid

func test_crate_is_crate_protects() -> bool:
	return _o(["CRATE IS WATER", "CRATE IS CRATE"]).crate_into.is_empty()

func test_spring_into() -> bool:
	return (_o(["SPRING IS LAVA"]).spring_into == [&"lava"]
		and _o(["SPRING IS LAVA", "SPRING IS SPRING"]).spring_into.is_empty())

func test_cell_rules() -> bool:
	var r := _o(["DOOR IS WEAK", "DOOR HAS SAND", "LIFT IS HOT", "DOOR IS WATER"]).cell_rules()
	return (r[&"door"].weak and r[&"door"].leaves == [&"sand"] and r[&"door"].into == [&"water"]
		and r[&"lift"].hold_temperature == MatterRules.HOT_TEMP and not r[&"lift"].weak)

func test_rock_is_sand_not_crate() -> bool:
	return _o(["ROCK IS SAND"]).crate_into.is_empty()
```
Grammar (`test_grammar.gd`): `DOOR IS FLOAT`, `LIFT IS SOLID`, `DOOR IS LIFT`, `SPRING IS UP`, `SPRING IS HOT`, `SPRING HAS SAND` don't fit; `DOOR IS UP`, `LIFT IS WEAK`, `DOOR HAS SAND`, `SPRING IS LAVA`, `SPRING IS SPRING`, `CRATE IS FLOAT`, `CRATE IS SOLID` fit.

- [ ] **Step 2: Run the suite** — Expected: FAIL.
- [ ] **Step 3: Implement** `ObjectRules.build` (one pass over `table.active`, same pattern as `MatterRules.build`), the `Grammar.fits` changes (SPRING: `IS` matter or itself only; DOOR/LIFT: no `FLOAT`, no `SOLID`), and the `MatterSystem.apply` merge.
- [ ] **Step 4: Run the suite** — Expected: `ALL TESTS PASSED`.
- [ ] **Step 5: Commit** — `git commit -m "feat(rules): ObjectRules and inert object sentences"`

---

### Task 6: Doors and lifts — eased sliding

**Files:**
- Create: `game/objects/slider.gd`, `game/objects/object_system.gd`
- Modify: `game/main.gd`
- Test: `tests/test_sliders.gd`

**Interfaces:**
- Consumes: `ObjectRules` (Task 5), `PixelWorld.move_cells` / `get_cells` (Task 2).
- Produces:
  - `class_name Slider extends RefCounted` — `kind: StringName` (`&"DOOR"`/`&"LIFT"`), `material: StringName` (`&"door"`/`&"lift"`), `rect: Rect2i` (current, world cells), `home: Vector2i` (placed top-left), `axis: RoomObject.Axis`, `bolted: bool`, `track: Vector2i`, `room: StringName`, `speed: float` (cells/s along the axis, signed), `gone: bool`. `func offset() -> int` (current offset from `home` along the axis). `static func next_speed(speed: float, remaining: float, delta: float) -> float` — ease-in-out: accelerate at 270 c/s² up to 135 c/s, capped by `sqrt(2 * 270 * remaining)` so it decelerates into the target; `remaining` ≤ 0 → 0.
  - `class_name ObjectSystem extends Node` — set before adding: `world: PixelWorld`, `words: WordSystem`. `var player: Player` (optional). `var current_room := &""` (`&""` = every object runs, for tests). `signal player_crushed`. `func add_slider(kind: StringName, rect: Rect2i, axis: RoomObject.Axis, bolted: bool, track: Vector2i, room: StringName) -> Slider` (fills its rect with its material). `func sliders() -> Array[Slider]`. `func apply(table: RuleTable) -> void`. Ticks on `world.bodies_stepped`.
  - `main.gd`: builds `ObjectSystem` after `MatterSystem`, adds every `RoomDoor`/`RoomLift`, connects `words.rules_changed` to `objects.apply` after `matter.apply`, calls `objects.apply(words.rules)`.

Per tick, for each slider in the current room that isn't `bolted` or `gone`:
1. `net` = the kind's dir projected on its axis (`x` for H, `y` for V), a sign. `net == 0` → `speed = 0`, done.
2. If `net` opposes `speed`, `speed = 0`. Target: the track end in `net`'s direction (`track.y` when `net > 0`, `track.x` when `net < 0`); a trackless door (`track == Vector2i.ZERO`) scans along its path from its leading edge for the first cell that's solid and not its own, up to 540 cells, once when it starts moving, and uses that distance.
3. `speed = Slider.next_speed(abs(speed), remaining, delta) * net`; accumulate the fraction; for each whole cell: check bodies in the leading strip (Task 7 adds them), then `world.move_cells(rect.grow(1 cell along the axis), material, step)`; false → stop (`speed = 0`), keep the rest of the move for the next tick's re-scan.
4. `gone = true` when `get_cells(rect)` holds none of its material (converted by `DOOR IS <matter>` or fully crumbled).

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_ease_profile() -> bool:
	# from 0 with 1000 cells to go: speed rises and never exceeds 135; with 4 cells to go it is <= sqrt(2*270*4)
	var s := 0.0
	for i in 60: s = Slider.next_speed(s, 1000.0, 1.0 / 60.0)
	return is_equal_approx(s, 135.0) and Slider.next_speed(135.0, 4.0, 1.0 / 60.0) <= sqrt(2160.0) + 0.01

func test_lift_moves_to_track_end() -> bool:
	# V lift 32x8 at (100, 200), track (-120, 0); LIFT IS UP; after 180 frames offset() == -120, speed == 0

func test_lift_ignores_other_axis() -> bool:
	# V lift, LIFT IS LEFT: offset stays 0

func test_net_zero_stays() -> bool:
	# lift moving up; mid-way rules become LIFT IS UP + LIFT IS DOWN: it stops where it is (offset unchanged for 30 frames)

func test_bolted_never_moves() -> bool

func test_trackless_door_slides_until_blocked() -> bool:
	# H door 8x32, DOOR IS LEFT, rock wall 40 cells left: ends flush with the wall

func test_door_holds_water() -> bool:
	# water basin closed by a V door: no water passes for 120 frames; DOOR IS UP: water flows out

func test_door_pushes_sand() -> bool:
	# sand in a door's path: the door completes its travel; sand cell count conserved (±0)

func test_room_paused_slider_waits() -> bool:
	# current_room = &"B"; a lift in room &"A" with LIFT IS UP doesn't move; current_room = &"A": it moves

func test_door_is_water_goes() -> bool:
	# DOOR IS WATER: within 120 frames the door's cells are water and its Slider.gone is true
```
(`test_pinned_word_stops_door` lands in Task 7 with the body checks.)

- [ ] **Step 2: Run the suite** — Expected: FAIL.
- [ ] **Step 3: Implement** `Slider` and the slider half of `ObjectSystem`, and the `main.gd` wiring.
- [ ] **Step 4: Run the suite** — Expected: `ALL TESTS PASSED`.
- [ ] **Step 5: Commit** — `git commit -m "feat(objects): doors and lifts slide, eased, along their tracks"`

---

### Task 7: Riders, pushing, crushing, and refills on doors and lifts

**Files:**
- Modify: `game/objects/object_system.gd`, `game/player.gd` (hook: `NOUNS`)
- Test: `tests/test_sliders.gd`

**Interfaces:**
- Consumes: `ObjectSystem.bodies() -> Array[PixelRigidBody]` (new here: every loose word in the tree, every crate from Task 8 once it exists, and `player`).
- Produces: riders and pushes as below; `player_crushed` emitted on a crush. `Player.NOUNS` gains `&"door": &"DOOR"` and `&"lift": &"LIFT"` (so `JUMP NEEDS DOOR`/`LIFT` refill through the existing `touching()` ring).

Before each one-cell step of a slider, with `g` = `MatterRules.gravity` as a `Vector2i`:
- **Riders:** bodies whose box touches the slider's side facing `-g` (resting on top) move by the step with it (`teleport`), whatever the step's direction. None when `g` is zero.
- **Pushed:** bodies overlapping the leading strip move by the step if their pushed box is free of solid cells (`probe_boxes`, `RAY_SOLID`); a word or crate whose pushed box isn't free blocks the step (slider stops). The player whose pushed box isn't free does **not** block: the step happens and `player_crushed` is emitted.

- [ ] **Step 1: Write the failing tests:** `test_lift_carries_player` (player standing on a lift under `LIFT IS UP` ends 120 cells higher, still on it); `test_lift_carries_word_sideways` (H lift, word on top, `LIFT IS LEFT`: word x moves with it); `test_door_pushes_word` (free space beyond: word pushed along); `test_pinned_word_stops_door` (word between door and rock wall: the door stops ≥ 0 cells short, the word's box never overlaps rock); `test_door_crushes_player` (player between closing door and wall: `player_crushed` emitted once); `test_jump_needs_door` (`JUMP NEEDS DOOR`: standing on a door refills, standing on rock doesn't).
- [ ] **Step 2: Run the suite** — Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the suite** — Expected: `ALL TESTS PASSED`.
- [ ] **Step 5: Commit** — `git commit -m "feat(objects): lifts carry riders, doors push and crush"`

---

### Task 8: Crates

**Files:**
- Create: `game/objects/crate.gd`
- Modify: `game/objects/object_system.gd`, `game/player.gd` (hooks: `objects`, `run_scale`), `game/main.gd`
- Test: `tests/test_crates.gd`

**Interfaces:**
- Produces:
  - `class_name Crate extends PixelRigidBody` — `matter: StringName`, `size: Vector2i`, `room: StringName`; built like `Word` (`pixel_material = matter`, a filled texture of `size`, `lock_rotation = true`, `cell_proxies = true`); `func rect() -> Rect2i` (world cells from its centre).
  - `ObjectSystem.add_crate(rect: Rect2i, matter: StringName, room: StringName) -> Crate`, `func crates() -> Array[Crate]`, `func enter_room(id: StringName) -> void` (sets `current_room`; converts that room's crates while `crate_into` is non-empty), `func touched_nouns(box: Rect2) -> Array[StringName]` (`&"CRATE"` when `box` overlaps a crate; `&"SPRING"` from Task 9).
  - `Player.objects: ObjectSystem` (optional) — `touching()` appends `objects.touched_nouns(<hitbox grown by 1>)`. `Player.run_scale := 1.0` — `_run` targets `RUN_SPEED * run_scale`.
  - `main.gd` adds every `RoomCrate` and sets `player.objects`.

Per tick, for crates in the current room:
- `gravity_direction`, `linear_damping` and `body_collision` from `crate_direction` / `crate_not_solid`, as `MatterSystem.apply` does for words.
- `crate_hot`/`crate_cold`: `world.set_temperature_rect(rect().grow(1), HOT_TEMP or COLD_TEMP)`.
- `crate_into` non-empty: the crate becomes cells — `fill_rect` its rect with the material (several targets: pick per cell with `hash5`-style hash of the cell, as `player._place_leaves` does) — and is freed.
- Push slowdown: `player.run_scale = 0.65` while the player walks into a crate (hitbox shifted 1 cell along the walking direction overlaps `crate.rect()`) and that crate is moving; else 1.0.
- `crate_weak`: a thrown word hitting a crate (`Word.hit` with `other` a `Crate`) at ≥ `MatterSystem.IMPACT_SPEED`, or the player dashing into one, breaks it: `fill_rect` with `crate_leaves` (picked per cell) if any, else `spawn_visual_particles` in its material's colour; the crate is freed.

- [ ] **Step 1: Write the failing tests:** `test_player_pushes_crate` (crate moves right ≥ 32 cells in 60 frames of walking right); `test_push_slows_player` (`run_scale == 0.65` while pushing, `1.0` after); `test_crate_falls_and_steers` (`GRAVITY IS DOWN` + `CRATE IS LEFT`: moves left and down; `CRATE IS FLOAT`: stays); `test_crate_hot_heats_neighbour` (wood beside a `CRATE IS HOT` crate ignites within 120 frames, the crate still exists); `test_crate_weak_breaks_on_throw` (thrown word: crate freed, no cells left); `test_crate_has_sand` (`CRATE IS WEAK` + `CRATE HAS SAND`: broken crate leaves its rect's worth of sand, ±10%); `test_crate_is_water` (all crates in the current room become water; a crate in a paused room stays until `enter_room`); `test_crate_is_crate_protects`; `test_rock_is_sand_leaves_rock_crate`; `test_crate_not_solid` (player walks through); `test_jump_needs_crate`.
- [ ] **Step 2: Run the suite** — Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the suite** — Expected: `ALL TESTS PASSED`.
- [ ] **Step 5: Commit** — `git commit -m "feat(objects): crates push, steer, heat, break and dissolve"`

---

### Task 9: Springs, crushers and grates in the game

**Files:**
- Create: `game/objects/spring.gd`
- Modify: `game/objects/object_system.gd`, `game/main.gd`
- Test: `tests/test_springs_hazards.gd`

**Interfaces:**
- Produces:
  - `class_name Spring extends RefCounted` — `cell: Vector2i`, `emits: StringName`, `rate: float`, `room: StringName`.
  - `ObjectSystem.add_spring(cell: Vector2i, emits: StringName, rate: float, room: StringName) -> Spring`; `add_crusher(rect: Rect2i, room: StringName) -> void`; `func crushers() -> Array[Rect2i]`; `add_grate(rect: Rect2i, drop: bool, room: StringName) -> void` (calls `world.add_static_box(rect, Vector2i(0, 1) if drop else Vector2i.ZERO)` and draws the mesh).
  - `touched_nouns` returns `&"SPRING"` when the box overlaps a spring's 8×8 box (centred on `cell`).
  - `main.gd` adds every `RoomSpring`, `RoomCrusher`, `RoomGrate`.

Springs in the current room: accumulate `rate * delta`; for each whole cell, `set_cell(cell, m)` if the cell is air, else stop and keep at most 1 pending. `m` = `emits`, or while `spring_into` is non-empty, its entries in turn (cell by cell).

Crushers draw a row of teeth; the kill check is in Task 13.

- [ ] **Step 1: Write the failing tests:** `test_spring_rate` (rate 60 in open air: 60 ± 2 water cells after 60 frames; rate 6: 6 ± 1); `test_spring_waits_when_blocked` (rock on its cell: nothing created, no error); `test_spring_is_lava` (emits lava while `SPRING IS LAVA` stands, water again after); `test_spring_is_spring_protects`; `test_spring_paused_with_room`; `test_jump_needs_spring`; `test_grate_from_room` (a loaded room's grate stops the player and passes sand; a `drop` grate lets the player fall through).
- [ ] **Step 2: Run the suite** — Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the suite** — Expected: `ALL TESTS PASSED`.
- [ ] **Step 5: Commit** — `git commit -m "feat(objects): springs emit at their rate; crushers and grates placed"`

---

### Task 10: Homing

**Files:**
- Create: `game/homing.gd`
- Modify: `game/words/word_system.gd` (`_free_spot` → `free_spot`, public, same body), `game/main.gd`
- Test: `tests/test_homing.gd`

**Interfaces:**
- Produces `class_name Homing extends Node` — set before adding: `world`, `words: WordSystem`; optional `var room_rect := Rect2i()` (zero = check every word; Task 11 sets it each room change). `const LOST_AFTER := 2.0`, `const DEPTH := 32`, `const FADE := 0.2`.
  - `func is_safe(word: Word) -> bool` — never lost: carried, in a slot, its group contains a `FixedWord`, or its centre within 2 cells of its home centre (`Vector2(home_pos) + Vector2(Word.SIZE) / 2`).
  - `func send_home(word: Word) -> void` — the word must be in the tree; `unlink_all`, `paused = true`, fade out over `FADE`, then: a different word whose centre is within 4 cells of home moves to `words.free_spot([Vector2.ZERO], <its centre>)`; `world.displace_cells` clears powder and liquid from home's 16×8 box; the word is placed at home, `paused = false`, fades in. The snap pass then slots or links it and the rules re-parse.
  - Each physics tick, for every loose word not safe whose centre is in `room_rect`: lava in or on its 1-cell ring → `send_home` now; centre outside the world rect → now; liquid on every cell of the column from its top up `DEPTH` cells, or every ring cell powder/solid (any `SOLID`-held liquid counts), for `LOST_AFTER` seconds in a row → `send_home`.
  - A faint glyph of the word's text at its home while it is farther than 2 cells away (a `Node2D` child drawn with `Word.draw_tile` at low alpha).
  - `main.gd` adds `Homing` after `ObjectSystem`.

- [ ] **Step 1: Write the failing tests:** `test_lava_homes_now` (word dropped into lava is home within `FADE * 2 + 0.1` s); `test_deep_water_homes_after_two_seconds` (sinks into a 48-deep pool: not home at 1.5 s, home by 2.6 s); `test_shallow_water_stays` (16-deep pool: still there after 4 s); `test_buried_homes` (sand poured over it); `test_out_of_world_homes`; `test_home_reforms_sentence` (`LIFT IS UP` with `UP` homed from far away: `words.rules.describe()` contains `LIFT IS UP` within 0.6 s); `test_occupied_home_displaces_other` (the occupant moves ≥ 16 cells away and doesn't overlap); `test_home_under_lava_stays` (home slot inside lava: the word arrives and is still at home after 3 s); `test_slotted_and_anchored_safe` (a word in a slot under 64 cells of water stays for 4 s).
- [ ] **Step 2: Run the suite** — Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the suite** — Expected: `ALL TESTS PASSED`.
- [ ] **Step 5: Commit** — `git commit -m "feat(words): lost words go home"`

---

### Task 11: Room tracking and the room pause

**Files:**
- Create: `game/rooms/room_map.gd`, `game/rooms/room_tracker.gd`
- Modify: `game/main.gd`
- Test: `tests/test_room_tracker.gd`

**Interfaces:**
- Produces:
  - `class_name RoomMap extends RefCounted` — `static func build(data: WorldData, rooms: Array[Room]) -> RoomMap`; `func ids() -> Array[StringName]`; `func rect(id: StringName) -> Rect2i` (`data.room_origin(room)`, `room.screens.size * data.screen_size`); `func room_at(p: Vector2) -> StringName` (`&""` when none); `func neighbours(id: StringName) -> Array[StringName]` (rects sharing an edge segment); `func entrances(id: StringName) -> Array[Vector2]` (world feet positions of its `RoomEntrance` nodes); `func world_rect() -> Rect2i`.
  - `class_name RoomTracker extends Node` — set before adding: `world`, `map: RoomMap`, `player: Player`, `words: WordSystem`, `objects: ObjectSystem`, `homing: Homing`. `const GRACE := 1.0`. `var current := &""`. `signal room_entered(id: StringName, crossing: Vector2)`. The bodies it pauses are `objects.bodies()` minus the player.
  - On `_physics_process`: when `map.room_at(player.position)` is a room other than `current` → `world.active_cells = map.rect(id)`, `objects.enter_room(id)`, `homing.room_rect = map.rect(id)`, `current = id`, emit `room_entered(id, player.position)`.
  - Body pause: a body whose centre is inside `map.rect(current)` → `paused = false`; one outside that was inside, or was released inside, less than `GRACE` seconds ago → unchanged; otherwise `paused = true`. Carried words aren't in the tree and are skipped.
  - `main.gd` builds the `RoomMap` from the loader result and adds `RoomTracker` last among the systems.

- [ ] **Step 1: Write the failing tests:** `test_room_map` (fixture rooms A (2 screens) and B: `room_at` of points in each and outside, `neighbours(&"A") == [&"B"]`, `entrances` positions); `test_enter_sets_active_cells` (walking from A to B: `room_entered(&"B", …)` once, `world.active_cells == map.rect(&"B")`); `test_other_room_paused` (sand in B doesn't fall while in A; does after entering B); `test_body_grace_then_freeze` (a crate pushed off a ledge across the A/B border keeps falling for ~1 s (position changes during 0.9 s after crossing), then holds still for 60 frames while the player stays in A); `test_body_crossing_back_keeps_going`.
- [ ] **Step 2: Run the suite** — Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the suite** — Expected: `ALL TESTS PASSED`.
- [ ] **Step 5: Commit** — `git commit -m "feat(rooms): only the player's room simulates"`

---

### Task 12: Entry snapshots and restart

**Files:**
- Create: `game/rooms/room_snapshot.gd`, `game/rooms/life.gd`
- Modify: `game/player.gd` (hook: `respawn`), `game/main.gd` (remove the `reload` handling in `_process`)
- Test: `tests/test_snapshot.gd`

**Interfaces:**
- Produces:
  - `class_name RoomSnapshot extends RefCounted` — `room: StringName`, `rect: Rect2i`, `cells: PackedByteArray`, `words: Dictionary` (`Word` → centre `Vector2`), `crates: Array` (each `[Crate or null, Rect2i, matter]` — null once freed), `sliders: Dictionary` (`Slider` → `[rect, speed]`), `carried: Array[Word]`, `respawn: Vector2`.
    - `static func capture(world: PixelWorld, map: RoomMap, room: StringName, words: WordSystem, objects: ObjectSystem, carried: Array[Word], respawn: Vector2) -> RoomSnapshot` — words and crates whose centre is in the rect, sliders whose `room` is it.
    - `func restore(world: PixelWorld, words: WordSystem, objects: ObjectSystem, player: Player) -> void` — `set_cells`; sliders back; crates back to their rects **wherever they are now**, re-created with `objects.add_crate` if freed since; each snapshot word whose centre is now in the rect or that the player holds goes back to its centre (unlinked first; the snap pass re-forms its sentences from the exact positions); the carried piece's words still in the room return to the player's hands as one piece; words not in the room now stay put; `player.respawn(respawn)`.
  - `Player.respawn(feet: Vector2) -> void` — `position = feet - Vector2(0, 8)`, velocity zero, state NORMAL, no dash/climb/glide/buffer/coyote in progress.
  - `class_name Life extends Node` — set before adding: `world`, `map`, `tracker: RoomTracker`, `words`, `objects`, `homing`, `player`. `const RESTART_HOLD := 0.5`. `var snapshot: RoomSnapshot`. Connects `tracker.room_entered`: computes the respawn point (Task 13 refines; here: the entrance nearest `crossing`) and captures `snapshot`. `func restart() -> void` (restores `snapshot`). Holding the `reload` action for `RESTART_HOLD` calls `restart()`.

- [ ] **Step 1: Write the failing tests:** `test_round_trip_room_identical` (flood a room, restart: `get_cells(rect)` equals the entry bytes); `test_restart_returns_words` (a room word moved and slotted elsewhere returns and its sentence re-forms); `test_restart_returns_carried_piece` (entered holding `LIFT IS UP`: after dropping it and restarting, `player.carried` holds those three words linked); `test_restart_keeps_remote_switch` (entered holding `UP*`, dropped it in lava, it homed to another room: restart leaves it at home and the rule stays); `test_restart_fetches_crate_from_neighbour`; `test_restart_recreates_dissolved_crate`; `test_restart_keeps_rules_from_other_rooms`; `test_hold_restart` (holding `reload` 0.5 s restores; tapping doesn't).
- [ ] **Step 2: Run the suite** — Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the suite** — Expected: `ALL TESTS PASSED`.
- [ ] **Step 5: Commit** — `git commit -m "feat(rooms): entry snapshots and hold-to-restart"`

---

### Task 13: Death and respawn

**Files:**
- Modify: `game/rooms/life.gd`, `game/main.gd`
- Test: `tests/test_life.gd`

**Interfaces:**
- Consumes: `objects.crushers()`, `objects.player_crushed`, `player.touching()`, `homing.send_home`, `words.release`.
- Produces: `Life.die() -> void`; `func respawn_point(room: StringName, near: Vector2) -> Variant` (the nearest of `map.entrances(room)` to `near` whose 8×16 player box at that feet position has no solid or powder cell, no lava cell and no crusher overlap; `null` when none).
  - Kill checks each physics tick: `&"LAVA" in player.touching()`; the player's hitbox overlaps any rect in `objects.crushers()`; `objects.player_crushed`.
  - `die()`: if the player carries a piece: `words.release(piece, player.position, Vector2.ZERO)` then `homing.send_home` each word (they split); `player.carried = []`; respawn point = `respawn_point(tracker.current, <crossing point of this entry>)`; if `null`, `snapshot.restore(...)` first and use the snapshot's respawn; `player.respawn(point)`; a 0.3 s fade (a full-screen `ColorRect` on a `CanvasLayer`); then capture a new entry snapshot (respawn counts as entering).

- [ ] **Step 1: Write the failing tests:** `test_lava_kills` (player walks into lava: respawned at the entrance within 1 s); `test_crusher_kills`; `test_crushed_by_door_kills`; `test_carried_word_homes_on_death` (carrying `UP*` into a crusher: `UP*` is at home and its sentence is back by the time the player respawns); `test_carried_group_splits_home`; `test_world_unchanged_on_death` (water level in the room unchanged); `test_unsafe_marker_uses_next` (nearest marker flooded with lava: respawn at the other); `test_no_safe_marker_restores` (both markers flooded after entry: room restored to entry, player at the nearest marker); `test_respawn_is_new_entry` (after a death, restart returns to the post-death state).
- [ ] **Step 2: Run the suite** — Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the suite** — Expected: `ALL TESTS PASSED`.
- [ ] **Step 5: Commit** — `git commit -m "feat(rooms): death, homing on death, safe respawn"`

---

### Task 14: Saves

**Files:**
- Create: `game/rooms/save_game.gd`
- Modify: `game/rooms/life.gd`, `game/main.gd`
- Test: `tests/test_save_game.gd`

**Interfaces:**
- Produces:
  - `class_name SaveGame extends RefCounted` — `var dir := "user://save"` (tests use their own). `func save_rooms(world: PixelWorld, map: RoomMap, ids: Array[StringName], overrides: Dictionary = {}) -> void` (each to `<dir>/rooms/<id>.cells` via `FileAccess.open_compressed(..., COMPRESSION_ZSTD)`; `overrides[id]` bytes instead of the live cells). `func save_state(state: Dictionary) -> void` (`<dir>/state.bin`, `store_var`). `func load_into(world: PixelWorld, map: RoomMap, levels_dir: String) -> Dictionary` (`{}` when no save or `state.levels_dir != levels_dir`; else `set_cells` every room file and return the state). `func clear() -> void`.
  - `Life.state() -> Dictionary` and `Life.apply_state(state: Dictionary) -> void`. State: `levels_dir`, `room`, `respawn`, the entry snapshot's words/crates/sliders/carried, and every other word (by index in `words.tiles()`: centre, or `"carried"`), crate (by index in `objects.crates()`: centre, or `"gone"`) and slider (by index: rect, speed). Each item stored once; entry-snapshot items aren't stored again live.
  - On `room_entered`: `save_rooms` for the room left and its `map.neighbours`, and the entered room with `overrides = {id: snapshot.cells}`, then `save_state(life.state())`. On quit (`NOTIFICATION_WM_CLOSE_REQUEST` in `main.gd`): `save_rooms([current], {current: snapshot.cells})` + `save_state`.
  - `main.gd`: after building, `SaveGame.load_into`; non-empty → `life.apply_state(state)` (positions everything, re-parses rules, player at `respawn` with the carried piece, new entry snapshot). The command-line flag `--new-game` calls `clear()` first.

- [ ] **Step 1: Write the failing tests:** `test_save_load_round_trip` (move words and a crate, cross into B, save, rebuild a fresh main from the same levels folder: words, crate, rules, room cells and player room match); `test_resume_at_entry_state` (flood the current room after entering, quit-save, load: the room is as at entry, player at the respawn point); `test_neighbour_spill_kept` (water that crossed into B's border before leaving A is there after load); `test_unvisited_room_from_png`; `test_other_levels_dir_ignored`; `test_new_game_flag_clears`.
- [ ] **Step 2: Run the suite** — Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the suite** — Expected: `ALL TESTS PASSED`.
- [ ] **Step 5: Commit** — `git commit -m "feat(rooms): save on room entry and quit, resume at the room entrance"`

---

### Task 15: Play-test rooms and manual check

**Files:**
- Create: `playtest/step4/world.tres`, `playtest/step4/rooms/*`
- Modify: `tests/test_main.gd` (the whole game boots with every system on `res://playtest/step4`)

**Interfaces:**
- Consumes: the level tool (`add <id> door|lift|crate|spring|crusher|grate …`), `check_levels`.

- [ ] **Step 1: Build `playtest/step4/`** with the level tool, every room with an anchored `GRAVITY IS DOWN` unless stated: a V door on a track and a trackless H door holding back water (`DOOR IS UP` / `DOOR IS LEFT`, loose `UP`/`LEFT`); a lift shaft with `LIFT IS UP` (loose `UP`) carrying the player and a crate; a rock-crate stopper behind a 4-cell step that only pushes one way; a crusher home puzzle across two rooms (die holding `UP*`, `LIFT IS UP*` re-forms in the next room); a deep pool to sink a word in; a sand grate catwalk and a one-way drop grate; a trickle spring (rate 6) and a gushing one (rate 120) with loose `SPRING IS LAVA` and `SPRING IS SPRING`; `CRATE IS WEAK` + `CRATE HAS SAND` with words to throw.
- [ ] **Step 2: Add `test_step4_boots`** in `tests/test_main.gd` (main with `res://playtest/step4`: no errors label, player in the start room, 60 frames run) and run the suite — Expected: `ALL TESTS PASSED`; `check_levels` on `res://playtest/step4` reports no errors.
- [ ] **Step 3: Manual play-test.** Run `godot --path . -- --levels res://playtest/step4 --new-game`; play every room; die, restart, quit and resume; watch `PixelWorld.get_stats()` `sim_ms` in the spring room: 60 fps. Replay `res://playtest/step3` and `res://levels`. Note any failure in the hand-off instead of tuning past the spec.
- [ ] **Step 4: Commit** — `git add playtest/step4 tests/test_main.gd && git commit -m "feat(levels): step 4 play-test rooms"`
