# Natural Terrain and Agent Playtesting: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Sketch a room, turn it into natural rock, play it by scripted routes, and deliver `C-01`–`C-04` this way.

**Architecture:** Pure terrain code in `addons/mm_level/terrain/` turns a sketch image into room matter, a background and a list of issues; `LevelSession` stores the files and `tools/level.gd` exposes the commands. Two small engine changes draw the surface texture on painted worlds. `play` starts child game processes that run `main.tscn` and press real input actions.

**Tech stack:** Godot 4.8 GDScript, the `noita_engine` C++ addon, the headless runner `tests/run_tests.gd`, `xvfb-run` for pictures.

**Spec:** `docs/superpowers/specs/2026-12-24-terrain-playtest-design.md`. Read it with this plan. Recipe source: `.superpowers/brainstorm/terrain-spike/gen.py` (version 3).

## Global constraints

- Work on a new branch, `terrain-playtest`. On approval, copy this plan to `docs/superpowers/plans/2026-12-24-terrain-playtest.md`.
- Every task ends with the full suite printing `ALL TESTS PASSED`, then a commit. Run `godot --headless --path . --import` after adding a script or texture.
- New tests are `tests/test_<topic>.gd` in the existing style. Use small fixture worlds and keep each new file under 10 seconds.
- Nothing in `addons/mm_level/` depends on `game/` or the native addon.
- New materials go at the **end** of `material_set.tres`, so existing material ids don't move.
- "Bedrock" means any material whose name begins with `bedrock`.
- Player numbers: box 8×16, step 3 cells, word 16×8.
- `roughen` always writes; it refuses only to protect hand edits. Exit codes: 0 clean, 1 refused, 2 written with issues or errors.
- After `begin`, a route changes the game only through `Input.action_press` and `Input.action_release`.
- No floating chunks unless a sketch draws one.

## Review focus

1. A route with a typo, or with no checks, must fail before the game starts and never print `PASS` (Task 8).
2. The player dies in the middle of a step: the route fails and says so, unless it allowed that death (Task 8).
3. A room is moved or resized after area fixes: the fixes stay with the same rock (Task 5).
4. A room more than one screen wide is roughened as one piece, with no seam at the screen line (Task 3).
5. An `--area` partly outside the room is clipped; one fully outside is refused (Task 5).

---

### Task 1: Surface texture and new bedrocks

**Files**
- Create: `addons/noita_engine/engine/core/edge_crust_pass.{h,cpp}`, `game/materials/bedrock_loam.tres`, `game/materials/bedrock_gravel.tres`, 16×16 textures in `game/materials/textures/`
- Modify: engine `generator.{h,cpp}`, `material.{h,cpp}`, `pixel_material.{h,cpp}`; `game/materials/bedrock.tres`, `material_set.tres`; `game/player.gd` (blink); `levels/world.tres` (palette)
- Test: `tests/test_terrain_look.gd`

**Produces**
- `PixelMaterial.scatter_texture: bool = false`: texture pixel picked by a per-cell hash, not by position.
- `EdgeCrustPass(const MaterialTable&, uint32_t seed)`: flags solid cells that have a crust texture and lie within 2–6 cells (by noise) of air, liquid or gas. Used by `ImageGenerator` on the chunk plus its margin.
- Palette names `bedrock_loam` and `bedrock_gravel`.

**Steps**
- [ ] Write failing tests: a cell beside air has `FLAG_CRUST` (byte 5, value 4 in `get_cells`); one 12 cells deep does not; flags match across a chunk border; they survive `get_cells`/`set_cells`; two cells 16 apart in scattered bedrock differ somewhere in a 64×64 patch; blink is stopped by each of the three bedrocks.
- [ ] Run the suite and see those tests fail.
- [ ] Implement the engine parts and rebuild with `addons/noita_engine/build.sh`.
- [ ] Add materials and textures from the spike's `tex()` colours. Change blink's test to the "begins with `bedrock`" rule.
- [ ] Suite passes. Commit `feat(engine): surface texture on painted worlds, scattered textures, two bedrocks`.

### Task 2: Sketches

**Files**
- Modify: `addons/mm_level/level_session.gd`, `addons/mm_level/matter_paint.gd`, `tools/level.gd`
- Test: `tests/test_sketch.gd`

**Produces**
- `LevelSession.sketch(id: StringName, create := false) -> Image`: null when there is none; a new one is solid bedrock.
- `LevelSession.SMOOTH := Color8(255, 0, 255)`
- `MatterPaint.blob(img: Image, points: PackedVector2Array, c: Color) -> Rect2i`: closed Catmull-Rom curve, filled.
- Commands `sketch <id> <material|smooth|air> <shape…>`, `paint … blob …`, and `--sketch` on `room`, `cells` and `render`.

**Steps**
- [ ] Write failing tests: `sketch` creates the file and leaves the room's PNG alone; `smooth` is refused by `paint`; `blob` passes through its points; `resize` shifts the sketch as it shifts the PNG; `delete` trashes every extra file; `cuts_matter` ignores all three bedrocks.
- [ ] See them fail, then implement. `_cmd_paint` and the new command share one shape parser.
- [ ] Suite passes. Commit `feat(level-cli): room sketches and smooth blobs`.

### Task 3: Roughen

**Files**
- Create: `addons/mm_level/terrain/terrain_shaper.gd`
- Modify: `level_session.gd`, `tools/level.gd`
- Test: `tests/test_terrain_shaper.gd`

**Produces**
- `TerrainShaper.shape(sketch: Image, palette: Dictionary, origin: Vector2i, keep: Array[Rect2i], areas: Array[Dictionary]) -> Image`. `origin` is the room's world cell; `keep` holds object rectangles; an area is `{rect: Rect2i, amount: float, seed: int}`.
- `LevelSession.keep_rects(id) -> Array[Rect2i]`: entrances (8×16 above the feet), words, slots, crates, crushers and grates; doors and lifts including their whole track. Each grows by 2 cells.
- Command `roughen <id> [--force]`.

**Recipe, in order**
- Blur the sketch's solids, then warp by noise of about 45, 13 and 9 cells (strength 9, 7 and 4), scaled by a slow "calm" noise so quiet and busy stretches alternate.
- Add lumps 6–20 cells wide along the edges: low ones on floors, larger ones on walls and ceilings, with a few bites.
- Fade all of this to nothing over the 30 cells nearest the room's edge. `smooth` edges and `wood` stay as drawn.
- Parts thinner than 16 cells get lumps but no bites. Restore the sketch inside `keep`.
- Fill floor notches until no step is over 3 cells wherever the sketch was walkable.
- Drop loose pieces under 60 cells. Refill liquid and sand up to the drawn top line.
- Paint olive veins, and gravel under ceilings.

**Steps**
- [ ] Write failing tests: same input gives the same bytes; edge columns equal the sketch; a sketched 10-thick bridge stays whole; a flat floor has no step over 3; an object rectangle is unchanged; a `smooth` edge is unchanged; a 2×1-screen room has no straight seam at the screen line; water's top row stays level; the outline differs from the sketch on most wall cells.
- [ ] See them fail, then implement. Aim for under 10 seconds per screen.
- [ ] Roughen a copy of the spike's version 3 shape, without its floating chunks, and compare a picture with `2026-12-24-terrain-look.png`. Tune until it holds up beside it.
- [ ] Suite passes. Commit `feat(level-cli): roughen turns a sketch into natural rock`.

### Task 4: Issues

**Files**
- Create: `addons/mm_level/terrain/terrain_check.gd`
- Modify: `tools/level.gd`
- Test: `tests/test_terrain_check.gd`

**Produces**
- `TerrainCheck.issues(sketch: Image, matter: Image, palette: Dictionary, keep: Array[Rect2i]) -> Array[Dictionary]`, each `{text: String, rect: Rect2i}`.
- `LevelSession.issues: PackedStringArray`; any entry makes the exit code 2.
- `roughen <id> --check`, which writes nothing.

**Checks**
- An opening at the room's edge changed.
- A walkable floor gained a step over 3 cells.
- A thin part was cut through.
- An object's cells changed.
- Two places the player's box could travel between are now cut off, or two separate ones are joined.
- Liquid can flow down or sideways to somewhere the sketch doesn't allow.

**Steps**
- [ ] Write failing tests, one per check: hand-break a small room and expect exactly one issue whose rectangle covers the break, plus a `try: roughen <id> --area …` line. Include the snapped bridge and the drained pit.
- [ ] Test that a room with issues is still written and still loads.
- [ ] See them fail, then implement.
- [ ] Suite passes. Commit `feat(level-cli): roughen reports what it broke and where`.

### Task 5: Redo one area

**Files**
- Create: `addons/mm_level/terrain/roughen_settings.gd`
- Modify: `level_session.gd`, `terrain_shaper.gd`, `tools/level.gd`
- Test: `tests/test_roughen_area.gd`

**Produces**
- `RoughenSettings`, saved as a `ConfigFile` at `rooms/<id>.roughen`: `areas: Array[Dictionary]` and `cells: PackedByteArray` (the last output, compressed, so hand edits can be found by place).
- `roughen <id> --area <x> <y> <w> <h> [--amount <0..1>] [--seed <n>] [--force]`; the defaults are amount 1 and the next unused seed.

**Steps**
- [ ] Write failing tests: cells outside the rectangle are byte-identical; amount 0 gives the sketch's edge; a different seed gives different rock; a later full `roughen` keeps the fix; an edit outside the area needs no `--force`, one inside does; a full `roughen` after any edit is refused and names the place; moving or resizing the room moves its areas; partly outside is clipped; fully outside is refused.
- [ ] See them fail, then implement. Over the 8 cells inside the rectangle's border, blend old and new by mixing their distance-to-edge values, so shapes join instead of being cut.
- [ ] Suite passes. Commit `feat(level-cli): redo one area, keep hand edits`.

### Task 6: Background and light

**Files**
- Create: `addons/mm_level/terrain/terrain_back.gd`
- Modify: `level_session.gd`, `game/main.gd`
- Test: `tests/test_terrain_back.gd`

**Produces**
- `TerrainBack.paint(size: Vector2i, origin: Vector2i) -> Image`, saved as `rooms/<id>.back.png` by `roughen`, `move-room` and `resize`.
- In the game: one `Sprite2D` per room that has the file, at `z_index = -1`.

**Steps**
- [ ] Write failing tests: two side-by-side rooms equal one double-width room; the brightest background cell is darker than the darkest bedrock texture; a room without the file still loads.
- [ ] See them fail, then implement: boulders, hollows with teeth, and a few timber frames placed by world position.
- [ ] Set `ambient` near 1.0 with a near-white tint. Check pictures of `playtest/step4` and the test room: ground, words and exits must be readable without lights.
- [ ] Suite passes. Commit `feat(game): cave background and readable light`.

### Task 7: Lifts that cross rooms

**Why now:** `C-04`'s lift freezes when the player crosses into `C-05`, because only the current room's lifts run.

**Files**
- Modify: `game/objects/slider.gd`, `game/objects/object_system.gd`, `game/rooms/room_snapshot.gd`
- Test: `tests/test_sliders.gd`

**Produces:** `ObjectSlider.runs_in(room: StringName, rect: Rect2i) -> bool`: true in its own room, or when its track reaches into `rect`. The tick and the restart snapshot both use it.

**Steps**
- [ ] Write failing tests: a lift whose track ends 8 cells inside the room above carries the player there and stops at its end; restarting in the upper room puts the lift back as it was on entry; a lift with no track into the room stays frozen.
- [ ] See them fail, then implement.
- [ ] Suite passes. Commit `fix(objects): lifts keep moving across a room edge`.

### Task 8: Routes

**Files**
- Create: `tools/route.gd` (parser), `tools/route_runner.gd` (plays one route)
- Test: `tests/test_routes.gd`

**Produces**
- `Route.parse(text: String) -> Route`, with `errors: PackedStringArray` as `line N: …`.
- `RouteRunner.run(main: Node, route: Route) -> Dictionary`: `{ok, step, tick, text, path: PackedVector2Array}`.

**Spelling**
- Setup: `start <room> <entrance>` · `put <room>/<word> <room>/<slot>|hands` · `set <room>/<object> <x> <y>` · `begin [deaths=N]`
- Moves: `walk <x>|left|right` · `jump [left|right] [short]` · `dash <dir>` · `duck <ticks>` · `climb <dir> <ticks>` · `look <dir> <ticks>` · `grab [WORD]` · `throw <dir>` · `setdown` · `restart` · `keys <a+b> <ticks>`
- Waits: `wait <ticks>` · `until ground` · `until live|gone <SENTENCE>` · `until home <room>/<word>` · `until still <room>/<object>`
- Checks: `expect room|near|live|gone|slot|home|hands|object|cell|deaths …`
- Other: `never room <id>` · `never area <room> <x> <y> <w> <h>` · `shot <name>`

**Steps**
- [ ] Write failing parser tests: every form parses; a typo, setup after `begin`, and a route with no `expect` or `never` each give a line error.
- [ ] Write failing runner tests on small fixtures: one route passes; a wrong `expect` fails on its own step; walking into a wall times out after 10 game seconds; an unplanned death fails at once and `deaths=1` allows it; a broken `never` fails on that tick; inputs are all released afterwards.
- [ ] Test the no-cheating rule: the runner calls no player, word or rule setter after `begin`.
- [ ] See them fail, then implement. Coordinates are room-local cells.
- [ ] Suite passes. Commit `feat(playtest): routes played with real input`.

### Task 9: The `play` command

**Files**
- Modify: `tools/level.gd`, `game/main.gd` (a `sim_threads` setting passed to `PixelWorld.worker_threads`)
- Test: `tests/test_play_command.gd`

**Produces:** `play <route file|room id|all> [--trace] [--shots <dir>]`. The parent starts one child Godot per route with `--headless --fixed-fps 60`, at most 4 at a time and never more than half the processors, then prints the results in name order.

**Steps**
- [ ] Write failing tests: exit 0 when all pass and 1 when any fail; a failure prints step, tick, position, live sentences and the last 3 seconds of movement; a child that crashes or hangs counts as a failure; `--trace` draws the path on the character map; without `xvfb-run`, `--shots` says pictures were skipped and still plays.
- [ ] Run one route with loose words, water and a lift three times and compare end states. If they differ, set `sim_threads` to one for `play` and test again.
- [ ] See them fail, then implement. `--shots` runs the child under `xvfb-run -a` without `--headless`.
- [ ] Suite passes. Commit `feat(level-cli): play routes in the real game`.

### Task 10: Stand-ins and `C-02`

**Files**
- Create: `docs/level-authoring.md` (the working loop); rooms `C-02`, `CL-1a`, `CL-1b`, `C-05`, `C-06`, `CORE-2`; `levels/routes/C-02/`
- Modify: replace the demo `C-01` and `C-02`; `levels/world.tres`; `game/main.gd` (start on `res://levels`); tests that open the demo rooms
- Test: `tests/test_levels.gd`

**Steps**
- [ ] Test the starting sums: `DOOR` −1, `LIFT` −1, gravity down. Build the stand-ins until it passes, plus a plain temporary `C-01` to start in.
- [ ] Build `C-02` by the loop: sketch, objects, `roughen`, fix issues, look at a picture.
- [ ] Routes: west to east by pulling `DOWN*`; `DOWN*` sunk in the pit goes home and shuts the gate; the gate can't be passed while shut; the far side of the pit can't be reached; out of the pit; out of the stair pit.
- [ ] `play C-02` passes with no issues left. Commit rooms, routes and any doc changes together.

### Task 11: `C-01`

- [ ] Build it by the loop, with the start entrance, the `1*` crossing and the empty `NOT` slot.
- [ ] Routes: start to `C-02`; pull `1*`, find jumping dead, put it back; the `C-18` door and the ceiling plug can't be passed; back out from every ledge, with `1*` in hand too.
- [ ] `play all` passes. Commit.

### Task 12: `C-03`

- [ ] Build it by the loop: pillars, trench with a walkable way out, wooden catwalk over lower rock steps.
- [ ] Routes: both ways across; the lower path alone, without the catwalk; out of the trench with no jump; put `1*` in the empty `COYOTE IS` slot.
- [ ] `play all` passes. Commit.

### Task 13: `C-04` and the `C-05` landing

- [ ] Prove the ride first with flat rock: pull `DOWN*`, ride up, step off in `C-05`. Then shape both rooms.
- [ ] Routes: the ride; push the stopper and climb back by the chute; carry `DOWN*` up and still get back; the 60-cell chasm fails with every jump and coyote available now, and falling in is safe or a clean death.
- [ ] `play all` passes. Commit.

### Task 14: Whole run and report

- [ ] Add a route from a new game in `C-01` to the `C-05` landing, with no setup steps beyond `start`.
- [ ] Run the full suite, `check_levels`, `roughen --check` on each room, and `play all`.
- [ ] Go through all four rooms' pictures against the approved look. Fix anything boxy, unreadable or floating.
- [ ] Write the report: one picture per room, routes and results, every change from the region doc, doubts, and what the gate routes did and did not try.
- [ ] Commit, then **stop for the director to play**. No other rooms are started.

## Not in this plan

- An exploring bot, the other 108 screens, looks for NW, NE and S, and new art for doors and words.

## How to run it

- **Recommended: native.** One session does the tasks in order, then a fresh reviewer checks the branch. The terrain tasks build closely on each other, and the look needs one steady eye.
- **Alternative: subagent-driven.** A fresh agent per task and a review after each: more thorough, and more expensive.
