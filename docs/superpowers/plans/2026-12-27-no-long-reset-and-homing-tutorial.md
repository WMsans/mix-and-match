# Remove Long Reset, Pure Softlock Fixes & Word-Homing Tutorial (`C-07b`) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Delete the hidden long reset and close all softlocks it was patching via pure level and rule design (removing horizontal throws, adding gentle zero-G float-steering, adding crate-push word displacement, and fixing Centre room geometry), while adding the optional east-of-`C-07` word-homing tutorial room (`C-07b`), its placeholder `NE-01` preview room, and global homing visual cues.

**Architecture:** Core engine/gameplay changes land first across five small, independently testable tasks (`Life`/`RoomSnapshot`, `Player` throws, `Player` zero-G steering, `ObjectSystem` crate displacement, and `Homing` global VFX), followed by Centre room geometry fixes, the new `C-07b` + placeholder `NE-01` rooms with synchronized design-doc updates, and finally migrating the route suite and running full verification.

**Tech Stack:** Godot 4.x (GDScript + `noita_engine` GDExtension), `tools/level.gd` CLI (sketch/roughen/play), `tests/run.sh` headless test runner.

**Spec:** [docs/superpowers/specs/2026-12-27-no-long-reset-and-homing-tutorial-design.md](../specs/2026-12-27-no-long-reset-and-homing-tutorial-design.md)

## Global Constraints

- **Global rules only (`01-gdd.md §1`):** zero local-only door/lift rules, zero hidden cross-room recall heuristics, zero pause-menu escape hatch.
- **Starting switchboard sums (`tests/test_levels.gd`):** `DOOR = -1`, `LIFT = -1`, `GRAVITY IS DOWN` = 1, `JUMP IS 1` = 1, `JUMP NEED GROUND` = 1 at game start.
- **Additive `WorldData` defaults:** never change `@export var grid_size := Vector2i(14, 12)` in `addons/mm_level/world_data.gd`; override `grid_size = Vector2i(15, 12)` only in `levels/world.tres`.
- **Purely visual homing cues:** `Homing.lost_after` (`2.0s`), `Homing.fade_time` (`0.2s`), physics collisions, and route determinism must remain unchanged.
- **Doc & test lockstep (`tests/test_levels.gd`):** every shared opening and room grid cell in `03-region-centre.md` and `03-region-ne-sand.md` must match the room `.tscn`/`.png` files and pass `roughen <room> --check` with 0 issues.

## Review Focus

- **Stuck player enters `C-07b` with `C-06`'s `UP*` already pulled (`LIFT = -1`) or in hand** — `C-07b`'s global `DOOR` opposing gates must still open and close identically (pinned in Task 7: `C-07b/solve-lift-down.txt`).
- **Player holds `UP` while moving sideways (`UP-LEFT`/`UP-RIGHT`) to throw into `CL-4b`'s chimney or `C-01`'s `NOT` slot** — must launch strictly straight up (`vx = 0`) with zero horizontal drift (pinned in Task 2: `test_throw_up_diagonal_goes_straight_up`).
- **Player grabs a word mid-drown or mid-fade** — buildup shimmer and homing trail must cancel cleanly with `modulate == Color.WHITE` and no ghost arrival flash (pinned in Task 5: `test_grabbed_mid_fade_clears_vfx`).
- **Pushed crate encounters a loose word directly beside a thin preview-corner grate** — displacement must never clip the word across a grate or wall into a locked area (pinned in Task 4: `test_crate_displacement_never_crosses_grate`).
- **Player tries `COYOTE 5`, `JUMP IS 2`, `JUMP IS UP`, or word-stairs along `C-07`'s east water channel to reach `C-07`'s NE ledge before `WATER IS SOLID`** — continuous deep water under `y=130` (`>130c` to `C-07b`'s dry bank) must reject every attempt (pinned in Task 7: `C-07/gate-east-ne.txt`).

---

### Task 1: Delete long reset & tighten `RoomSnapshot.restore()` border recall

**Files:**
- Modify: `game/rooms/life.gd`
- Modify: `game/homing.gd`
- Modify: `game/rooms/room_snapshot.gd`
- Modify: `tools/route.gd`
- Modify: `tools/route_runner.gd`
- Test: `tests/test_life.gd`, `tests/test_snapshot.gd`, `tests/test_routes.gd`

**Interfaces:**
- Consumes: `Life.restart()`, `RoomSnapshot.capture()`, `RoomSnapshot.restore()`
- Produces: `Life` with only short room-rewind (`restart_hold = 0.5`), no `home_hold`/`send_words_home()`; `RoomSnapshot.restore()` restoring every entry-room word in `words` even if moved across a room border during that visit (skipping only mid-homing words); `Route` rejecting `restart long`.

- [ ] **Step 1: Write failing tests in `tests/test_snapshot.gd`, `tests/test_life.gd`, and `tests/test_routes.gd`**

Add `test_restore_recalls_entry_word_crossed_border()` in `tests/test_snapshot.gd` (captures snapshot in room `A`, moves room `A`'s word into room `B`, calls `snap.restore(...)`, asserts the word returns to its room `A` entry position).
In `tests/test_life.gd`, remove all `send_words_home()` / `LONG` hold tests and add `test_holding_reload_past_restart_does_not_home_words()` asserting that holding `reload` for 120 ticks rewinds the room once and does NOT send loose words home.
In `tests/test_routes.gd`, replace `test_a_long_restart_sends_words_home()` with `test_restart_long_is_rejected()` asserting `Route.parse("start A w\nbegin\nrestart long")` returns a parse error (and remove `restart long` from the valid-syntax fixture).

- [ ] **Step 2: Run tests to verify they fail**

Run: `bash tests/run.sh test_snapshot.gd test_life.gd test_routes.gd`
Expected: FAIL on the new border-recall, no-long-restart, and `restart long` parse-rejection tests.

- [ ] **Step 3: Delete long reset from `game/rooms/life.gd`, `game/homing.gd`, `tools/route.gd`, and `tools/route_runner.gd`, and update `RoomSnapshot.restore()` in `game/rooms/room_snapshot.gd`**

- `game/rooms/life.gd`: remove `MOVES`, `home_hold`, `_kept`, `send_words_home()`, and the `restart_hold + home_hold` branch in `_physics_process()`. Keep `restart_hold`, `arrive_time`, `grip_time`, `restart()`, `die()`, and `_on_room_entered()` (no `_hold = INF` move-check needed beyond triggering `restart()` once per hold).
- `game/homing.gd`: remove `_home_sentences()`, `_slot_waits_for()`, `home_sentence_words()`, `words_raising()`, `_pull()`, and `jump_downs_for()`.
- `game/rooms/room_snapshot.gd`: in `restore()`, change `here` so any word in `words` (recorded inside the room at entry) or `carried` is restored even if its current `global_position` left `rect` during this visit, while still excluding `homing.is_homing(w)` and freed/removed words. Remove unused `set_home(w: Word)`.
- `tools/route.gd`: change `"restart"` arg spec from `["", "long"]` to `[""]` and update help text.
- `tools/route_runner.gd`: change `"restart"` handler to always wait `36` ticks (`_hold(&"reload"); await _wait(36)`).

- [ ] **Step 4: Run tests to verify they pass**

Run: `bash tests/run.sh test_snapshot.gd test_life.gd test_routes.gd test_homing.gd`
Expected: `ALL TESTS PASSED`

- [ ] **Step 5: Commit**

```bash
git add game/rooms/life.gd game/homing.gd game/rooms/room_snapshot.gd tools/route.gd tools/route_runner.gd tests/test_life.gd tests/test_snapshot.gd tests/test_routes.gd
git commit -m "refactor: remove long reset and recall border-crossed words on room restart"
```

---

### Task 2: Remove horizontal & up-diagonal throws in `Player`

**Files:**
- Modify: `game/player/player.gd` (`_grab_or_release()`)
- Test: `tests/test_player_carry.gd`, `tests/test_player_gravity.gd`, `tests/test_let_go.gd`, `tests/test_word_footing.gd`, `tests/test_release_walls.gd`

**Interfaces:**
- Consumes: `Player._set_down()`, `Player._release()`, `Player._carry_offset()`, `Player.to_frame()`, `Player.to_world()`
- Produces: `Player._grab_or_release()` where:
  - `aim.y == 0.0` (neutral, `LEFT`, or `RIGHT` in gravity frame) calls `_set_down()` (zero launch velocity, zero recoil, `w.thrown == false`).
  - `aim.y < 0.0` (`UP`, `UP-LEFT`, or `UP-RIGHT` in gravity frame) throws strictly along `to_world(Vector2(0, -1)) * throw_speed` (zero horizontal velocity, zero recoil).
  - `aim.y > 0.0` (`DOWN` in air, or `DOWN-LEFT`/`DOWN-RIGHT` on floor or in air) keeps existing downward / down-diagonal throw behavior (`DOWN` alone on floor still calls `_set_down()`).

- [ ] **Step 1: Update and add failing tests in `tests/test_player_carry.gd` and `tests/test_player_gravity.gd`**

In `tests/test_player_carry.gd`:
- Update `test_throw_forward_lands_ahead` and `test_throw_forward_faces_left` → `test_neutral_and_side_release_sets_down_without_recoil` asserting neutral `grab`, `move_right+grab`, and `move_left+grab` place the word beside the player on the facing side (`absf(dx) <= 16.0`), `w.thrown == false`, and player gets zero recoil.
- Replace `test_throw_up_diagonal_is_steeper_and_shorter` with `test_throw_up_diagonal_goes_straight_up` (Review Focus #2): holding `[&"move_right", &"move_up", &"grab"]` and `[&"move_left", &"move_up", &"grab"]` throws straight up (`r.thrown == true`, `r.rise > 55.0`, `absf(r.dx) < 4.0`, zero recoil).
- Keep `test_throw_up_goes_straight_up`, `test_down_while_moving_throws`, `test_down_throw_in_air_clears_the_player`, and down-diagonal air throw tests passing.
In `tests/test_player_gravity.gd`:
- Update `test_throw_up_is_screen_up` (under `GRAVITY IS LEFT`, `move_right` is away from the left wall, `aim.y < 0`) → verify `move_right+grab` throws straight right away from the left wall while `move_up+grab` (parallel to floor, `aim.y == 0`) sets down beside the player on the wall.

- [ ] **Step 2: Run tests to verify they fail**

Run: `bash tests/run.sh test_player_carry.gd test_player_gravity.gd test_let_go.gd test_word_footing.gd test_release_walls.gd`
Expected: FAIL on neutral/side set-down and up-diagonal straight-up assertions.

- [ ] **Step 3: Update `_grab_or_release()` in `game/player/player.gd`**

In `Player._grab_or_release()`:
- Compute `aim := to_frame(held if held != Vector2.ZERO else _walk_axis() * facing)`.
- If `aim.y == 0.0` (or `held == Vector2(floor_dir) and is_on_floor()`): call `_set_down()` and return (when `held != Vector2.ZERO` and `aim.y == 0.0`, face `signf(aim.x)` before `_set_down()` so holding left/right + grab sets down on that side).
- If `aim.y < 0.0`: clamp `aim = Vector2(0.0, -1.0)` (straight away from floor, zero horizontal component, zero recoil).
- If `aim.y > 0.0`: keep existing below-feet release at `at` with `to_world(aim.normalized()) * throw_speed` and `apart = true`.
- Check and update any remaining throw-recoil expectations in `test_let_go.gd`, `test_word_footing.gd`, `test_release_walls.gd` (e.g. if a test used sideways `grab` expecting a throw, switch it to `move_up+grab` or `move_down+move_right+grab` where testing thrown-word physics).

- [ ] **Step 4: Run tests to verify they pass**

Run: `bash tests/run.sh test_player_carry.gd test_player_gravity.gd test_let_go.gd test_word_footing.gd test_release_walls.gd test_player_weak.gd`
Expected: `ALL TESTS PASSED`

- [ ] **Step 5: Commit**

```bash
git add game/player/player.gd tests/test_player_carry.gd tests/test_player_gravity.gd tests/test_let_go.gd tests/test_word_footing.gd tests/test_release_walls.gd
git commit -m "feat(player): remove horizontal and up-diagonal throws, keep vertical and downward throws"
```

---

### Task 3: Add gentle zero-G float-steering in `Player`

**Files:**
- Modify: `game/player/player.gd` (`_run()` and zero-G export constants)
- Test: `tests/test_player_gravity.gd`

**Interfaces:**
- Consumes: `Player.gravity`, `Player._held_dir()`, `Player._state`
- Produces: `@export var zero_g_speed := 60.0`, `@export var zero_g_accel := 240.0`, `@export var zero_g_drag := 120.0` on `Player`; when `gravity == Vector2i.ZERO` and `_state == State.NORMAL` and `_no_control <= 0.0`, holding direction keys gently accelerates toward `held.normalized() * zero_g_speed` (without capping faster speed launched from a wall `JUMP`/`DASH` in the same direction, and gently dragging back down toward zero when no key is held or opposing direction is held).

- [ ] **Step 1: Write failing tests in `tests/test_player_gravity.gd`**

Update `test_no_gravity_floats()` so it verifies:
1. With no keys held, player stays stationary in mid-air (`distance_to(p0) < 1.0`).
2. Holding `move_right`, `move_left`, `move_up`, and `move_down` each gently accelerates the player in that direction (moving `>= 15.0` cells in 45 frames while staying `<= 70.0` cells/sec).
3. Pushing off a wall with `JUMP` in zero-G still launches faster than `zero_g_speed` (`> 120.0` c/s) without being clamped down to `zero_g_speed`.

- [ ] **Step 2: Run test to verify it fails**

Run: `bash tests/run.sh test_player_gravity.gd`
Expected: FAIL because holding direction keys in zero-G produces zero movement today.

- [ ] **Step 3: Implement gentle zero-G float-steering in `game/player/player.gd`**

Add `@export_group("Zero G")` properties (`zero_g_speed := 60.0`, `zero_g_accel := 240.0`, `zero_g_drag := 120.0`) and handle `gravity == Vector2i.ZERO` in `_run(v, dir, delta)`:
- When `_held_dir() != Vector2.ZERO`: let `d := _held_dir().normalized()`. Along `d`, if `v.dot(d) < zero_g_speed`, approach `zero_g_speed` at `zero_g_accel * delta`; perpendicular to `d`, damp toward `0` at `zero_g_drag * delta`.
- When `_held_dir() == Vector2.ZERO`: if `v.length() <= zero_g_speed`, damp gently toward `Vector2.ZERO` at `zero_g_drag * delta` (leaving faster wall-jump/dash drifts free, or damping slowly so the player stays controllable).

- [ ] **Step 4: Run tests to verify they pass**

Run: `bash tests/run.sh test_player_gravity.gd test_player_dash.gd test_player_actions.gd`
Expected: `ALL TESTS PASSED`

- [ ] **Step 5: Commit**

```bash
git add game/player/player.gd tests/test_player_gravity.gd
git commit -m "feat(player): add gentle omnidirectional float-steering in zero-G"
```

---

### Task 4: Add crate-push word displacement in `ObjectSystem`

**Files:**
- Modify: `game/objects/object_system.gd`
- Test: `tests/test_crates.gd`

**Interfaces:**
- Consumes: `WordSystem.free_spot()`, `WordSystem.group_of()`, `WordSystem.is_fixed_group()`, `WordSystem.unlink_all()`, `ObjectSystem._grates`, `ObjectSystem._crates`
- Produces: `ObjectSystem._displace_blocking_words()` invoked from `_tick()` whenever a crate in the current room is being pushed by the player or settling under gravity; displaces any loose, non-slotted, non-carried, non-fixed-group word obstructing the crate's forward/settling face to the nearest reachable free spot clear of the crate, never crossing walls or grates, and never homing the word.

- [ ] **Step 1: Write failing tests in `tests/test_crates.gd`**

Add four tests:
1. `test_pushed_crate_displaces_blocking_word_in_open_air()`: player pushes a crate east into a loose word sitting in front of it with open air beyond (`C-14/mouth-words-3` shape); asserts the crate advances `>= 24c` and the word stays in the room, unhomed and unobstructed.
2. `test_pushed_crate_displaces_word_in_tight_bowl()`: player pushes a crate into a recessed bowl containing a loose word (`CL-2b/bowl-word` shape); asserts the word pops up/aside out of the bowl and the crate settles into the bowl.
3. `test_pushed_crate_keeps_loose_group_intact_when_space_fits()`: pushing a crate into a 2-word loose snapped pair moves the pair cleanly without breaking it when room exists above.
4. `test_crate_displacement_never_crosses_grate()` (Review Focus #4): a thin `4c` grate stands `2c` behind a loose word in front of a pushed crate; asserts the displaced word stays on the crate's side of the grate (`x < grate.position.x`) and never clips past the grate.

- [ ] **Step 2: Run test to verify it fails**

Run: `bash tests/run.sh test_crates.gd`
Expected: FAIL because the loose word stops the crate dead.

- [ ] **Step 3: Implement `_displace_blocking_words()` in `game/objects/object_system.gd`**

In `ObjectSystem`:
- Detect active push direction for each crate in `room_rect`: if the player's hitbox extended 1 cell along the held walk axis intersects `c.rect()`, check a 2-cell forward probe band on the crate's leading face (and a 2-cell downward band along `_rules.crate_direction` when the crate is not yet resting on terrain).
- Find any loose `Word` (`is_inside_tree()`, `not w.carried`, `w.slot == null`, `not words.is_fixed_group(words.group_of(w))`) intersecting that band.
- Compute a target spot using `words.free_spot(offsets, start, Rect2(w.global_position - Vector2(4, 4), Vector2(8, 8)), crate_rects_expanded)` with `hands` reachability anchored at the word's own position (so `WordSystem._reachable` enforces walls AND grates, preventing any grate clip!), preferring upward (`-gravity_frame * 24`) then away from the crate; if a multi-word loose group returns `Vector2.INF`, fall back to `words.unlink_all(w)` and search for `w` alone; if still `Vector2.INF`, expand search radius up to `64c` while keeping wall/grate reachability. Teleport the word/group with `linear_velocity = Vector2.ZERO`. Never call `homing.send_home()`.

- [ ] **Step 4: Run tests to verify they pass**

Run: `bash tests/run.sh test_crates.gd test_sliders.gd test_release_walls.gd`
Expected: `ALL TESTS PASSED`

- [ ] **Step 5: Commit**

```bash
git add game/objects/object_system.gd tests/test_crates.gd
git commit -m "feat(objects): displace loose words blocking pushed or settling crates without crossing grates"
```

---

### Task 5: Add global homing visual cues in `Homing`

**Files:**
- Modify: `game/homing.gd`
- Create: `game/homing_vfx.gd` (lightweight `Node2D` overlay child created/owned by `Homing` for drawing homing trails and arrival flashes cleanly in world coordinates)
- Test: `tests/test_homing.gd`

**Interfaces:**
- Consumes: `Homing._lost`, `Homing._fades`, `Homing.home_centre()`, `Homing.lost_after`, `Homing.fade_time`, `Word.modulate`
- Produces:
  - `Homing.drown_progress(word: Word) -> float` (returns `clampf(_lost.get(word, 0.0) / lost_after, 0.0, 1.0)` for deterministic inspection/testing)
  - `Homing.active_trails() -> int` / `Homing.active_flashes() -> int` (testing/inspection hooks on the VFX overlay)
  - Global visual effects for **all** homing events (water, burial, lava, out-of-world, death):
    1. Buildup shimmer tint (`w.modulate` pulses toward bright warm gold/white with frequency ramping from `3 Hz` to `10 Hz` as `drown_progress` approaches `1.0`; restores `Color.WHITE` immediately if rescued or leaving danger).
    2. Homing mote + fading trail streaking from the word's lost position to `home_centre(w)` over `fade_time` (`0.2s`) on `send_home(w)`.
    3. Brief expanding square arrival flash (`0.25s`) at `home_centre(w)` when `place(w)` runs.

- [ ] **Step 1: Write failing tests in `tests/test_homing.gd`**

Add three tests:
1. `test_buildup_shimmer_progress_and_reset()`: word sitting in deep water for 60 frames has `homing.drown_progress(w) > 0.4` and `w.modulate != Color.WHITE`; lifting/moving it onto dry ground resets `drown_progress(w) == 0.0` and `w.modulate == Color.WHITE`.
2. `test_send_home_spawns_trail_and_arrival_flash()`: calling `homing.send_home(w)` spawns a trail (`homing.active_trails() == 1`); after `fade_time` (`place(w)`), an arrival flash spawns (`homing.active_flashes() >= 1`); after `40` frames both clean up to `0` and `w.modulate == Color.WHITE`.
3. `test_grabbed_mid_fade_clears_vfx()` (Review Focus #3): grabbing a word mid-drown or mid-fade cancels its trail/shimmer immediately (`homing.active_trails() == 0`, `w.modulate == Color.WHITE`, no ghost arrival flash after `30` frames).

- [ ] **Step 2: Run tests to verify they fail**

Run: `bash tests/run.sh test_homing.gd`
Expected: FAIL (`drown_progress` / `active_trails` / `active_flashes` not defined).

- [ ] **Step 3: Create `game/homing_vfx.gd` and wire global homing visuals in `game/homing.gd`**

- `game/homing_vfx.gd` (`class_name HomingVfx extends Node2D`, high `z_index` so trails draw cleanly over terrain/water): tracks active trails (`{word, from, to, t, duration}`) and arrival flashes (`{at, t, duration}`), steps them in `_physics_process(delta)`, redraws glowing quadratic/straight streak segments + bright head mote and expanding square outline flash at `at`, and exposes `add_trail(w, from, to, duration)`, `cancel_trail(w)`, `add_flash(at)`, `trail_count()`, `flash_count()`.
- `game/homing.gd`: instantiate and add `HomingVfx` child in `_ready()`; update buildup shimmer on words with `_lost.has(w)` (resetting `modulate` when erased from `_lost` or grabbed); call `_vfx.add_trail(w, w.global_position, home_centre(w), fade_time)` in `send_home()`; call `_vfx.cancel_trail(w)` when grabbed or freed mid-fade; call `_vfx.add_flash(home_centre(w))` in `place()`. Keep `lost_after`, `fade_time`, and all homing physics timing identical.

- [ ] **Step 4: Run tests to verify they pass**

Run: `bash tests/run.sh test_homing.gd test_room_tracker.gd test_life.gd`
Expected: `ALL TESTS PASSED`

- [ ] **Step 5: Commit**

```bash
git add game/homing.gd game/homing_vfx.gd tests/test_homing.gd
git commit -m "feat(homing): add global buildup shimmer, homing trail, and arrival flash VFX"
```

---

### Task 6: Pure-design softlock fixes in Centre rooms (`C-01`, `C-07`, `C-08`, `C-15`, `C-16`, `APEX-1`, `APEX-2`)

**Files:**
- Modify: `levels/rooms/C-01.tscn` (+ `.sketch.png`, `.png`, `.roughen`)
- Modify: `levels/rooms/C-07.tscn` (+ `.sketch.png`, `.png`, `.roughen`)
- Modify: `levels/rooms/C-08.tscn` (+ `.sketch.png`, `.png`, `.roughen`)
- Modify: `levels/rooms/C-15.tscn` (+ `.sketch.png`, `.png`, `.roughen` if slot adjustment needed)
- Modify: `levels/rooms/C-16.tscn` (+ `.sketch.png`, `.png`, `.roughen`)
- Modify: `levels/rooms/APEX-1.tscn` & `levels/rooms/APEX-2.tscn` (+ `.sketch.png`, `.png`, `.roughen`)
- Modify: `docs/design-docs/03-region-centre.md` (room tables & §1.1 shared opening for `C-08 ↔ C-07` stopper shaft)

**Interfaces:**
- Consumes: `tools/level.gd` (`sketch`, `add`, `roughen`, `play`), `Player` vertical-only throws (Task 2), zero-G float-steering (Task 3), crate displacement (Task 4)
- Produces: updated Centre rooms passing `roughen <room> --check` with 0 issues:
  - `C-01`: `~28c` step up on east exit to `C-02` (droppable coming west from `C-02`; blocks `JUMP = 0` exit east).
  - `C-07`: landing edge beveled/recessed on shaft side (words cannot overhang lift track); east waterline channel (`y=130..266`) prepared to meet `C-07b` in Task 7; matching landing/steps for `C-08`'s new stopper return shaft.
  - `C-08`: required pushable stone stopper (`24×16`) blocking west path to `C-09`, dropping into a flush recess and uncovering a permanent `≤44c` stepped shaft down to `C-07`.
  - `C-15`: grotto's vertical `[LIFT] [IS] _` slot reachable by hand / straight-up throw without horizontal throw.
  - `C-16`: west floor connected to `C-16`/`C-17` ramp by walkable `45°` slope (no `35c` jump-only step stranding `UP`).
  - `APEX-1` & `APEX-2` (and `CORE-2`/`CL-2b` doorway returns): antechamber ledges stepped (`≤44c` along both `x` and `y`) so `APEX-2`'s niche, `DOWN` pocket, and `CORE-2`/`CL-2b`'s shared doorway remain reachable under `UP`, `DOWN`, `LEFT`, and `RIGHT` gravity.

- [ ] **Step 1: Inspect current sketches/rooms and write verification routes for each geometry fix**

Write/update focused routes proving the new invariants before/as each room is edited:
- `levels/routes/C-01/no-jump-blocked.txt` (pull `1*`, try walking east to `C-02`: `never room C-02`).
- `levels/routes/C-08/stopper.txt` (arrive from `C-07` lift, push `C-08/Stopper` west into recess, climb down and back up the newly opened `C-07 ↔ C-08` stepped shaft with `LIFT = -1`).
- `levels/routes/C-16/up-lost.txt` (walk west floor to `UP` and back to slot with `JUMP IS DOWN` without any long restart).
- `levels/routes/APEX-2/stuck-left.txt` & `stuck-right.txt` (climb stepped walls to `APEX-2`'s niche, pull `LEFT`/`RIGHT`, slot `DOWN`, recover cleanly without long restart).

- [ ] **Step 2: Edit room sketches, add objects (`C-08/Stopper`), roughen, and run `roughen --check`**

Use `godot --headless --path . -s res://tools/level.gd -- ...` to update `C-01`, `C-07`, `C-08`, `C-15`, `C-16`, `APEX-1`, `APEX-2`, re-roughen, verify `roughen <id> --check` prints 0 issues for all 7 rooms, and visually inspect screenshots (`--shots`). Update `03-region-centre.md` §1.1 (new `C-08 ↔ C-07` stopper shaft opening) and §4 room descriptions in the same commit.

- [ ] **Step 3: Run tests and room routes to verify**

Run: `bash tests/run.sh test_levels.gd` and `godot --headless --path . -s res://tools/level.gd -- play C-01 C-08 C-15 C-16 APEX-1 APEX-2`
Expected: `test_levels.gd` passes and all edited room routes pass (except any pre-existing horizontal-throw routes scheduled for migration in Task 8).

- [ ] **Step 4: Commit**

```bash
git add levels/rooms/C-01.* levels/rooms/C-07.* levels/rooms/C-08.* levels/rooms/C-15.* levels/rooms/C-16.* levels/rooms/APEX-1.* levels/rooms/APEX-2.* levels/routes/C-01/ levels/routes/C-08/ levels/routes/C-16/ levels/routes/APEX-2/ docs/design-docs/03-region-centre.md
git commit -m "fix(levels): close JUMP, LIFT, C-16, and Apex softlocks in Centre room geometry"
```

---

### Task 7: Build optional word-homing tutorial `C-07b` at `(10,3)` & placeholder `NE-01` at `(11,3)`

**Files:**
- Modify: `levels/world.tres` (`grid_size = Vector2i(15, 12)`)
- Modify: `levels/rooms/C-07.tscn` (+ `.sketch.png`, `.png`, `.roughen`) — open `y=130..266` continuous water seam on east edge
- Create: `levels/rooms/C-07b.tscn` (+ `.sketch.png`, `.png`, `.roughen`) at `(10,3)`
- Create: `levels/rooms/NE-01.tscn` (+ `.sketch.png`, `.png`, `.roughen`) at `(11,3)` (placeholder room)
- Modify: `docs/design-docs/03-region-centre.md` (§1 map, §1.1 openings, §1.2 preview corners, §4.1 room table, §7.2 switchboard, §8 word counts)
- Modify: `docs/design-docs/03-region-ne-sand.md` (1-column shift of `x=10..13` → `x=11..14` with `2×1` west-border rooms `NE-06`, `NE-03`, `NE-02`, `NE-16`; note `NE-01` placeholder preview corner)
- Modify: `docs/design-docs/01-gdd.md`, `docs/design-docs/03-region-s-fire.md` (`S-08` no-horizontal-throw note), `docs/level-authoring.md`
- Modify: `tests/test_levels.gd` (update doc room count for `C-07b` + verify `NE-01` placeholder opening & starting sums `DOOR = -1`, `LIFT = -1`)
- Create routes: `levels/routes/C-07b/solve.txt`, `levels/routes/C-07b/solve-lift-down.txt`, `levels/routes/C-07/gate-east-ne.txt`

**Interfaces:**
- Consumes: global `DOOR` rules (`ObjectSystem`), `Homing` + `HomingVfx` (Task 5), `C-07` east water seam
- Produces:
  - `C-07b` at `(10,3)`: reserved upper rock strip (`y=32..56`), continuous `y=150` west water pool under `y=130` roof rising on 45° east bank at `x ≥ 40` (`>130c` east of `C-07`'s NE gap), balanced `0`-net global `DOOR` pair (anchored `[DOOR] [IS] [DOWN]`×2 in niche + loose `[DOOR] [IS] UP*`×2 crossing), ordinary vertical-track Bottom-open Gate 1 (`DOOR < 0` opens), `≥58c`-deep water well (local trickle `RoomSpring`, walkable 45° east bank, undercut west lip), ordinary vertical-track Top-open Gate 2 (`DOOR > 0` opens), east doorway into `NE-01` placeholder, and one-way upper `drop`-grate return path over Gate 1.
  - `NE-01` placeholder at `(11,3)`: grated west preview corner meeting `C-07b`'s east doorway (safe entrance marker inside corner, grate blocks player/words/`BLINK`, placeholder cave silhouette beyond grate, zero playable NE words/objects).

- [ ] **Step 1: Update `levels/world.tres`, docs (`03-region-centre.md`, `03-region-ne-sand.md`, `01-gdd.md`, `03-region-s-fire.md`, `level-authoring.md`), and `tests/test_levels.gd`**

Update `levels/world.tres` to set `grid_size = Vector2i(15, 12)`. Update `03-region-centre.md` and `03-region-ne-sand.md` with `C-07b (10,3)`, `NE-01 (11,3)`, the `C-07 ↔ C-07b` (`y=130..266`) and `C-07b ↔ NE-01` shared openings, and the updated word/switchboard/preview-corner tables. Update `tests/test_levels.gd` expected Centre room count from `33` to `34`.

- [ ] **Step 2: Sketch, populate objects, and roughen `C-07b.tscn`, `NE-01.tscn`, and `C-07`'s east water channel**

Build `C-07b` and placeholder `NE-01` via `tools/level.gd`, open `C-07`'s east water channel (`y=130..266`, no shallow floor in `C-07`), run `roughen --check` on `C-07`, `C-07b`, and `NE-01` (expect 0 issues), and visually inspect screenshots of `C-07`, `C-07b`, and `NE-01`.

- [ ] **Step 3: Write and run `C-07b` & `C-07` verification routes**

Create:
- `levels/routes/C-07b/solve.txt`: swim from `C-07` → walk onto `C-07b` floor → pull `UP*` → walk through open Gate 1 → drop/toss `UP*` into well → wait `until home C-07b/Up` → walk through open Gate 2 → enter `NE-01` placeholder preview corner → return via upper drop-grate walkway to `C-07`.
- `levels/routes/C-07b/solve-lift-down.txt` (Review Focus #1): same route with `C-06/Up` already pulled and left dry on `C-07`'s landing (`LIFT = -1`), proving `C-07b` works identically for the exact stuck player it rescues.
- `levels/routes/C-07/gate-east-ne.txt` (Review Focus #5): with `JUMP IS 2`, `JUMP IS UP`, `COYOTE 5`, and loose words, attempt from `C-07b`'s dry bank and `C-07`'s east water channel to reach `C-07`'s NE ledge (`never area C-07 380 0 100 80`).

- [ ] **Step 4: Run `test_levels.gd` and the new routes**

Run: `bash tests/run.sh test_levels.gd` and `godot --headless --path . -s res://tools/level.gd -- play C-07b` and `godot --headless --path . -s res://tools/level.gd -- play C-07/gate-east-ne`
Expected: `ALL TESTS PASSED` and all routes PASS.

- [ ] **Step 5: Commit**

```bash
git add levels/world.tres levels/rooms/C-07.* levels/rooms/C-07b.* levels/rooms/NE-01.* levels/routes/C-07b/ levels/routes/C-07/gate-east-ne.txt docs/design-docs/ docs/level-authoring.md tests/test_levels.gd
git commit -m "feat(levels): add C-07b word-homing tutorial room and NE-01 preview placeholder"
```

---

### Task 8: Migrate existing routes (horizontal throws & `restart long`) and run full verification

**Files:**
- Modify / Remove: affected route files under `levels/routes/` (all routes using `restart long` or `throw left`/`throw right`/`throw up-left`/`throw up-right`)

**Interfaces:**
- Consumes: all changes from Tasks 1–7
- Produces: 100% green `play all`, `C-01/critical-path.txt`, `bash tests/run.sh`, and `roughen --check` across every room.

- [ ] **Step 1: Run `play all` to list every failing route after Tasks 1–7**

Run: `godot --headless --path . -s res://tools/level.gd -- play all`
Expected: prints exact list of routes needing updates (horizontal throws and `restart long` migrations).

- [ ] **Step 2: Migrate horizontal-throw steps in existing routes**

Update routes that threw sideways into slots or water (e.g. `C-01/critical-path.txt`, `C-07/solve.txt`, `CL-1b/solve.txt`, `C-02/put-back.txt`, `C-11/flip.txt`, `C-15/sentence.txt`, etc.) to walk up and `setdown` / `throw up` (slots) or `throw down-right` / `throw down-left` (water pools), and update `CL-4a`/`CL-4b` `thrown-*` routes to reflect that sideways throw-recoil no longer exists.

- [ ] **Step 3: Migrate every `restart long` route to verify pure-design recovery**

- `C-02/jump-lost`, `CL-4a/one-in-coyote`, `CL-4b/no-jump`: prove `C-01`'s east step prevents leaving `C-01` with `JUMP = 0`.
- `C-07/up-in-west`, `up-in-west-drop`, `up-in-other-lift`, `up-in-jump`, `lift-down-own`: prove `C-08`'s pushed stopper keeps `C-07 ↔ C-08` passable at `LIFT <= 0`.
- `C-07/restart-long`, `C-07/restart-run`, `C-07/up-dry-hurry`, `C-07/up-left-hurry`: replace/remove long-restart-specific checks; keep `C-07` beveled-lip non-jam verification.
- `CORE-2/*`, `CL-1b/weightless*`, `CL-2b/slot-gravity`, `CL-2a/recall`: prove gentle zero-G float-steering recovers `GRAVITY*` cleanly.
- `APEX-1/*`, `APEX-2/*`: prove stepped walls + zero-G drift recover under all 4 cardinal gravities.
- `C-14/mouth-words-3`, `CL-2b/bowl-word`: prove crate push displaces blocking words cleanly.
- `CL-2a/word-on-landing`: prove `JUMP IS 1` + `throw up-left` cannot land a word on `CL-2a`'s `y=84` landing.
- `C-11/restart-long`, `C-11/recall`, `C-16/restart`: remove long-restart-only routes or convert to standard `restart` checks.

- [ ] **Step 4: Run complete verification suite**

Run:
1. `bash tests/run.sh`
2. `godot --headless --path . -s res://tools/level.gd -- play all`
3. `godot --headless --path . -s res://tools/level.gd -- play C-01/critical-path`
4. Verify `rg -n "restart long|send_words_home|home_hold" game/ tools/ tests/ levels/routes/` returns 0 matches.
Expected: `ALL TESTS PASSED`, 0 failed routes, `critical-path` PASS with 0 deaths, 0 leftover long-reset references.

- [ ] **Step 5: Commit**

```bash
git add levels/routes/
git commit -m "test(routes): migrate routes off long reset and horizontal throws"
```
