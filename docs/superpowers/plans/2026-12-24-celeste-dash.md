# Celeste-true Dash Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the 32c dash with Celeste's: 80c, 8 directions, end carry, cooldowns, supers, hypers, ultras, wallbounces, corner correction, plus a duck and fast fall. Everything works in the gravity frame and through the button rules.

**Architecture:** Everything extends the existing `State.DASH` / `State.NORMAL` machine in `game/player.gd`, the one file that holds the dash, jump, button and coyote state. Each technique is one small function called from `_update_dash`, `_jump`, `_physics_process` or `_update_normal`. DIG keeps its own constants and code path.

**Tech Stack:** Godot 4 GDScript; `PixelCharacter` (noita_engine addon) with Box2D bodies; the headless test runner `tests/run_tests.gd`.

**Spec:** `docs/superpowers/specs/2026-12-24-celeste-dash-design.md`. Read it with this plan. Celeste source reference: `Source/Player/Player.cs` in NoelFB/Celeste (`DashBegin`, `DashCoroutine`, `DashUpdate`, `SuperJump`, `SuperWallJump`, `OnCollideH`, `OnCollideV`, `NormalUpdate`).

## Global Constraints

- Tests: `godot --headless --path . -s res://tests/run_tests.gd` prints `ALL TESTS PASSED` and exits 0. **Every task ends with the full suite passing.** The runner has no filter, so "run the failing test" means running the suite and seeing that test's name in the failure list.
- Run `godot --headless --path . --import` after adding a new test file, as for any new script.
- Tests are `RefCounted` scripts with zero-argument `test_*` methods returning `bool`. New player tests reuse the world in `tests/test_player_buttons.gd` (`_setup`, `_hold`, `_tap`) the way `tests/test_player_actions.gd` does: `const Buttons := preload(...)` and a `_b` instance. Floor: standing centre y 192 (floor top row 200). Ledge: x 0..100, standing centre y 128. Wall from x 480.
- "Up / down / sideways" are in the gravity frame. Use `gravity_frame`, `to_frame`, `to_world`, `_walk_axis()`; never raw screen y. With `gravity == Vector2i.ZERO` none of the tech applies.
- Box2D clamps every body's total speed to **960 c/s** (`physics.cpp` `maximumLinearSpeed`). No velocity this plan sets may exceed it, except where Task 4 handles it.
- Physics is 60 Hz. Constant names, values and Celeste references are fixed by the table in Task 1 and the per-task Interfaces. Doc comments use the file's `##` style and name the Celeste original.
- DIG is unchanged: 32c per use, 384 c/s for 5 ticks, 4 directions, ends stopped, no cooldowns, no corner correction.
- Squash and stretch were removed in `e2d8858`. Add no sprite scaling; the sprite follows `body_size` (`_fit_sprite`).

## Review Focus

1. **Digging while ducked:** a dig must bore the *standing* tunnel height (16), not the ducked 9, or the player can't walk out of their own tunnel. Test `test_ducked_dig_bores_standing_height` goes in Task 3.
2. **Hyper into fast fall:** 722 sideways + 810 down is over the 960 cap. Box2D would trim the sideways speed, but the player expects to keep it, so the fast-fall cap shrinks instead. Test `test_fast_fall_keeps_sideways_speed` goes in Task 4.
3. **Sideways gravity:** under `GRAVITY IS LEFT`, the left key is "down" and must duck, and the duck hitbox turns to 9×8. Test `test_duck_under_gravity_left` goes in Task 3.
4. **Zero G:** a dash ends stopped, with no AutoJump and no end carry. Test `test_zero_g_dash_stops` goes in Task 1.
5. **Pickup while ducked:** down + grab must take one word, stand the player up, and not re-duck and drop it while down is still held. Test: an extended `test_down_grab_pulls_one` in Task 3.

---

### Task 1: Dash core: 80c, 8 directions, retention, end carry, AutoJump

**Files:**
- Modify: `game/player.gd`
- Modify: `tests/test_player_actions.gd`, `tests/test_player_weak.gd`
- Create: `tests/test_player_dash.gd`

**Interfaces:**
- Produces constants (replacing `DASH_TIME`/`DASH_LEN`/`DASH_SPEED`):
  `DASH_TIME := 9.0 / 60.0`, `DASH_LEN := 80.0`, `DASH_SPEED := DASH_LEN / DASH_TIME` (533.3, Celeste `DashSpeed` 240 × 200/90), `END_DASH_SPEED := 356.0`, `END_DASH_UP_MULT := 0.75`, `DIG_TIME := 5.0 / 60.0`, `DIG_LEN := 32.0`, `DIG_SPEED := DIG_LEN / DIG_TIME`. `DASH_FREEZE` stays 0.05.
- Produces vars: `_dash_vel: Vector2` (the burst's velocity, set once per dash), `_before_dash: Vector2` (velocity when the dash started, Celeste `beforeDashSpeed`), `_last_dash: Vector2` (world direction of the last dash; kept after it ends, reset by the next dash; Celeste `DashDir`), `_auto_jump: bool` (Celeste `AutoJump`).
- Produces `func _dash_aim(b: ButtonRules) -> Vector2`: the rule's direction via `to_world(b.direction)` (already normalized), else `_held_dir().normalized()`, else `_walk_axis() * facing`. `_aim` (dominant axis) stays for DIG and BLINK.
- Produces `func _begin_burst() -> void`: called on the first burst tick after the freeze. It sets `_dash_vel` and later tasks hook into it (Tasks 2, 3).

- [ ] **Step 1: Update the existing tests to the new numbers.** In `tests/test_player_actions.gd`:
  - Rename `test_dash_moves_32` → `test_dash_moves_80`: `r[0] >= 96.0 and r[0] <= 114.0 and r[1] < 1.0` (80c burst plus about 24c of ground carry from 356 at `RUN_ACCEL`).
  - `test_jump_is_dash_dashes_facing`: same bounds as above.
  - `test_one_charge_per_press`: teleport to `(30, 40)`, wait 24 frames between taps, and expect `moved[0..2] >= 76.0` and `absf(moved[3]) < 16.0`.
  - Rename `test_dash_diagonal_goes_horizontal` → `test_dash_diagonal_goes_diagonal`: over 14 frames, `player.position.x - start.x >= 52.0 and start.y - top >= 52.0` (80/√2 ≈ 56.6).
  - `test_jump_during_dash_rises`: teleport to `(160, 40)` first, so it's an air dash (a ground one becomes a super in Task 5). Read `dx` on the first frame `player._state == Player.State.NORMAL` after the dash, and expect `dx >= 70.0 and dx <= 90.0` and `start.y - top > 68.0`.
  - Rename `test_dash_ends_at_run_speed` → `test_dash_ends_at_end_speed`: `after >= Player.END_DASH_SPEED - Player.RUN_ACCEL / 60.0 - 1.0 and after <= Player.END_DASH_SPEED`. Keep the "stops with nothing held" part with 30 frames.
  - Rename `test_up_dash_rises_32` → `test_up_dash_carries`: `y0 - top >= 98.0 and y0 - top <= 106.0` over 50 frames. That's 80c plus the 0.75 up-carry (267 c/s) under AutoJump's half gravity near the apex, about 102c.
  - Rename `test_dash_chain_128` → `test_dash_chain_320`: `player.position.x - x0 >= 320.0`. Wait 60 frames at the end, and assert charges as before. The wall at x 480 stops it at about 376, which is fine.

  In `tests/test_player_weak.gd`, in the three `test_dash_*crumble*` tests, wait `16` frames instead of `12`. In `test_dash_crumbles_weak_on_last_tick`, change the start `228.0` → `177.0` so the gap is about 75c, which the dash reaches on its 9th tick.

- [ ] **Step 2: Write the new tests** in `tests/test_player_dash.gd` (same header and helpers as `test_player_actions.gd`):

```gdscript
## Celeste's beforeDashSpeed: a faster sideways speed in the dash's direction is kept.
func test_dash_keeps_faster_speed() -> bool:
	var player := await _setup(["DASH IS 1"])
	player.teleport(Vector2(100, 40))
	await Fixture.frames(tree, 1)
	player.velocity = Vector2(700, 0)
	await _b._hold([&"dash"], 1)
	await Fixture.frames(tree, 4)  # past the 3 freeze ticks
	return player._state == Player.State.DASH and player.velocity.x > 600.0

## AutoJump: after a dash, apex half gravity applies with no button held.
func test_dash_auto_jump_apex() -> bool:
	var player := await _setup(["DASH IS 1"])
	Input.action_press(&"move_up")
	await _b._hold([&"dash"], 1)
	Input.action_release(&"move_up")
	for i in 60:
		await Fixture.frames(tree, 1)
		if player._state == Player.State.NORMAL and absf(player.velocity.y) < Player.APEX_SPEED:
			return player._auto_jump and is_equal_approx(player.gravity_scale, Player.APEX_GRAVITY)
	return false

## Zero G: the dash ends stopped, with no carry and no AutoJump.
func test_zero_g_dash_stops() -> bool:
	var player := await _setup(["DASH IS 1"])
	player.rules = Fixture.table(["DASH IS 1"])
	await Fixture.frames(tree, 2)
	await _b._hold([&"dash"], 1)
	await Fixture.frames(tree, 14)
	return player._state == Player.State.NORMAL and player.velocity.length() < 1.0 and not player._auto_jump
```

- [ ] **Step 3: Run the suite.** Expected: the renamed and new tests fail (`test_dash_moves_80`, `test_up_dash_carries`, `test_dash_keeps_faster_speed`, `test_dash_auto_jump_apex`, …).

- [ ] **Step 4: Implement in `game/player.gd`.**
  - Constants as listed in Interfaces. The DIG paths (`_update_dash` bore, `_bore` offset, the dig's duration) use `DIG_*`.
  - `_act`: `&"DASH"` → `_start_dash(_dash_aim(b), false)`. `&"DIG"` keeps `_aim(b)`.
  - `_start_dash`: store `_before_dash = velocity`. Set `_dash_time` to `DIG_TIME` when `dig`, else `DASH_TIME`. Set `_last_dash = d` for a dash (not a dig). Keep `_rise` as is.
  - `_update_dash`: on the first tick after the freeze, call `_begin_burst()`. Each burst tick, velocity = `_dash_vel` for a dash and `_dash * DIG_SPEED` for a dig.
  - `_begin_burst()`: `_dash_vel = _dash * DASH_SPEED`. Then retention in the frame: let `b := to_frame(_before_dash).x` and `n := to_frame(_dash_vel).x`. If `signf(b) == signf(n)` and `absf(b) > absf(n)`, replace the frame x of `_dash_vel` with `b`. If the dash has a sideways part, set `facing` from it (Celeste sets `Facing` from `DashDir.X`). It's a no-op for digs.
  - `_end_dash` (Celeste `DashCoroutine` end): skip all of this for a dig or in zero G (end stopped, as now). Otherwise, if `to_frame(_dash).y <= 0`, end = `to_world(f)` where `f := to_frame(_dash) * END_DASH_SPEED`, with `f.y *= END_DASH_UP_MULT` when `f.y < 0`. If it's down or down-diagonal, end = the current velocity (keeps its speed). Set `_auto_jump = true`. Add `_rise` as now.
  - `_update_normal`: `held` becomes true also when `_auto_jump`. Clear `_auto_jump` where landing clears `_jumped_with` in `_physics_process`, and in `_jump` (Celeste `Jump()` sets `AutoJump = false`).

- [ ] **Step 5: Run the suite.** Expected: `ALL TESTS PASSED`.

- [ ] **Step 6: Commit.**

```bash
git add game/player.gd tests/test_player_actions.gd tests/test_player_weak.gd tests/test_player_dash.gd
git commit -m "feat(player): Celeste dash length, 8 directions, retention, end carry and AutoJump"
```

---

### Task 2: Dash cooldown and refill cooldown

**Files:**
- Modify: `game/player.gd`
- Test: `tests/test_player_dash.gd`

**Interfaces:**
- Consumes: `_act`'s `&"DASH"` branch from Task 1.
- Produces: `DASH_COOLDOWN := 0.2`, `DASH_REFILL_COOLDOWN := 0.1`; vars `_dash_cooldown: float`, `_refill_cooldown := {&"JUMP": 0.0, &"DASH": 0.0}`, `_dash_button: StringName` (the button word that fired the running dash).

- [ ] **Step 1: Write the failing tests** in `tests/test_player_dash.gd`:

```gdscript
## Celeste's DashCooldown: a press right after a dash waits until 0.2 s after the burst began.
func test_dash_cooldown_delays_press() -> bool:
	var player := await _setup(["DASH IS 2", "DASH NEEDS GROUND"])
	player.teleport(Vector2(60, 40))
	await Fixture.frames(tree, 1)
	await _b._hold([&"dash"], 1)
	var burst := -1
	var second := -1
	var was_normal := false
	for i in 40:
		await Fixture.frames(tree, 1)
		if burst < 0 and player._freeze <= 0.0 and player._state == Player.State.DASH:
			burst = i
		if burst >= 0 and player._state == Player.State.NORMAL and not was_normal:
			was_normal = true
			Input.action_press(&"dash")  # pressed the tick the dash ends
		elif was_normal and Input.is_action_pressed(&"dash"):
			Input.action_release(&"dash")
		if was_normal and second < 0 and player._state == Player.State.DASH:
			second = i
	Input.action_release(&"dash")
	return second - burst >= 12 and second - burst <= 14

## Celeste's DashRefillCooldown: a ground dash doesn't refill for its first 0.1 s.
func test_dash_refill_cooldown() -> bool:
	var player := await _setup(["DASH IS 1", "DASH NEEDS GROUND"])
	await _b._hold([&"dash"], 1)
	var charges := []
	for i in 14:
		await Fixture.frames(tree, 1)
		charges.append(player.dash_state.charges)
	# freeze ticks 0-2, burst from tick 3: still empty 4 ticks in, refilled by 8
	return charges[6] == 0 and charges[11] == 1
```

- [ ] **Step 2: Run the suite.** Expected: both new tests fail.

- [ ] **Step 3: Implement in `game/player.gd`.**
  - `_act` `&"DASH"`: record `_dash_button` from `input` (the button word is `StringName(String(input).to_upper())`), and set `_dash_cooldown = DASH_COOLDOWN` and `_refill_cooldown[_dash_button] = DASH_REFILL_COOLDOWN`.
  - Count both timers down once per tick at the top of `_physics_process`, **except while `_state == State.DASH and _freeze > 0`**. Celeste's `Freeze` stops every timer, so both count from the burst start. Setting them at the press and holding them through the freeze also stops a ground dash refilling during its freeze ticks.
  - `_button`: skip `state.refill(...)` while `_refill_cooldown[name] > 0`. A buffered press of a button whose `b.actions` has `&"DASH"` waits while `_dash_cooldown > 0`, exactly as it waits for a charge (`if state.charges == 0 or cooling:` decrements the buffer). Presses during a dash still queue as now, then go through this wait. DIG is never cooled.

- [ ] **Step 4: Run the suite.** Expected: `ALL TESTS PASSED` (including `test_dash_chain_320` with its new gaps).

- [ ] **Step 5: Commit.** `git add game/player.gd tests/test_player_dash.gd && git commit -m "feat(player): Celeste dash cooldown and refill cooldown"`

---

### Task 3: Ducking, the dash slide and the ultra

**Files:**
- Modify: `game/player.gd`
- Create: `tests/test_player_duck.gd`
- Modify: `tests/test_player_carry.gd` (`test_down_grab_pulls_one`)

**Interfaces:**
- Consumes: `_begin_burst()`, `_last_dash`, `_dash_vel` (Task 1).
- Produces constants: `DUCK_SIZE := Vector2i(8, 9)` (Celeste 8×11 → 8×6), `DUCK_FRICTION := 1111.0`, `DUCK_CORRECT := 4`, `DUCK_CORRECT_SLIDE := 111.0`, `DASH_SLIDE_MULT := 1.2` (`DodgeSlideSpeedMult`).
- Produces vars: `_ducking: bool`, `_duck_blocked: bool`, `_prev_velocity: Vector2` (last tick's velocity, for the ultra's landing check).
- Produces functions:
  - `func _duck() -> void`: if already ducking, return. Set `hitbox_size = DUCK_SIZE` and teleport the centre `gravity_frame * (16 - 9) / 2.0` toward the floor, so the feet stay put. If carrying, set the word down (`_set_down()`). Set `_ducking = true`.
  - `func _can_stand(offset := Vector2.ZERO) -> bool`: whether the standing box `_turned(Vector2i(8, 16))` at `global_position + offset - gravity_frame * 3.5` is free (`probe_boxes` against `BLOCKS`). Don't use `_fit`: it moves the player.
  - `func _unduck() -> bool`: if `_can_stand()`, restore `hitbox_size = Vector2i(8, 16)`, teleport the centre back 3.5 away from the floor, set `_ducking = false`, and return true.
  - `func _set_down() -> void`: the existing "towards the floor on the floor" branch of `_grab_or_release`, extracted unchanged.
  - Rename `_one_word()` → `_down_held()` (same body), updating its callers.

- [ ] **Step 1: Write the failing tests** in `tests/test_player_duck.gd` (header as in `test_player_dash.gd`; for the carry case preload `res://tests/test_player_carry.gd` and use its `_carrying(x)`).

```gdscript
func test_hold_down_ducks_and_stands() -> bool:
	var player := await _setup([])
	Input.action_press(&"move_down")
	await Fixture.frames(tree, 3)
	var ducked := player._ducking and player.body_size == Vector2i(8, 9) and absf(player.position.y - 195.5) <= 0.5
	Input.action_release(&"move_down")
	await Fixture.frames(tree, 3)
	return ducked and not player._ducking and player.body_size == Vector2i(8, 16) and absf(player.position.y - 192.0) <= 0.5

## DuckFriction: ducked on the floor, walk input is ignored and the run speed bleeds off.
func test_duck_friction() -> bool:
	var player := await _setup([])
	await _b._hold([&"move_right"], 20)
	Input.action_press(&"move_right")
	Input.action_press(&"move_down")
	await Fixture.frames(tree, 20)
	var still := absf(player.velocity.x) < 1.0
	Input.action_release(&"move_down")
	Input.action_release(&"move_right")
	return still

## Celeste's Drop(): ducking while carrying sets the word down beside the player.
func test_duck_drops_word() -> bool:
	# _carrying(40.0) from test_player_carry: player standing, carrying one word
	...  # press move_down 3 frames; expect player.carried.is_empty() and the word inside the tree beside the player

## A low ceiling keeps the duck; next to its edge (3c in) the player slides out and stands.
func test_duck_stuck_then_slides_out() -> bool:
	var player := await _setup([], 300.0, Rect2i(200, 0, 80, 188))  # 12c of room under x 200..279
	Input.action_press(&"move_down")
	await Fixture.frames(tree, 3)
	player.teleport(Vector2(250, 195.5))
	Input.action_release(&"move_down")
	await Fixture.frames(tree, 10)
	var stuck := player._ducking
	player.teleport(Vector2(281, 195.5))
	await Fixture.frames(tree, 20)
	return stuck and not player._ducking and player.position.x >= 284.0

func test_falling_unducks() -> bool:
	var player := await _setup([])
	Input.action_press(&"move_down")
	await Fixture.frames(tree, 3)
	Input.action_release(&"move_down")
	player.teleport(Vector2(240, 100))
	await Fixture.frames(tree, 4)
	return not player._ducking

func test_duck_under_gravity_left() -> bool:
	# use test_player_gravity.gd's LEFT setup (player standing on the left wall); press move_left 3 frames
	...  # expect player._ducking and player.body_size == Vector2i(9, 8)

## A dig while ducked bores the standing height, so the tunnel can be walked out of.
func test_ducked_dig_bores_standing_height() -> bool:
	# JUMP IS 1, JUMP IS DIG with a sand column ahead (as test_dig_bores_sand); hold down, then press jump
	...  # expect the bored rows to span the standing hitbox (16 rows), as test_dig_bores_sand checks

## Dash slide: a ground dash aimed down-diagonal goes sideways, 1.2x faster, ducked.
func test_dash_slide() -> bool:
	var player := await _setup(["DASH IS 1"])
	Input.action_press(&"move_down")
	Input.action_press(&"move_right")
	await _b._hold([&"dash"], 1)
	await Fixture.frames(tree, 4)
	var ok := player._ducking and absf(player.velocity.y) < 1.0 and player.velocity.x > 445.0 and player.velocity.x < 460.0
	Input.action_release(&"move_right")
	Input.action_release(&"move_down")
	return ok

## Delayed ultra: a down-diagonal air dash that lands after it ends gains 1.2x sideways on landing.
func test_ultra_after_dash() -> bool:
	var player := await _setup(["DASH IS 1"])
	player.teleport(Vector2(160, 60))
	await Fixture.frames(tree, 1)
	Input.action_press(&"move_down")
	Input.action_press(&"move_right")
	await _b._hold([&"dash"], 1)
	var before := 0.0
	var after := 0.0
	for i in 40:
		await Fixture.frames(tree, 1)
		if player.is_on_floor():
			after = player.velocity.x
			break
		before = player.velocity.x
	Input.action_release(&"move_right")
	Input.action_release(&"move_down")
	return before > 300.0 and absf(after - before * 1.2) <= before * 0.04 and player._ducking
```

  The `...` lines are setups this plan doesn't fix. Write them from the named helpers; each comment states what to assert.
  Extend `tests/test_player_carry.gd::test_down_grab_pulls_one`: after the grab, keep `move_down` held 5 more frames, then also require `not player._ducking and player.carried == [s[3]]`.

- [ ] **Step 2: Run the suite.** Expected: the new tests fail.

- [ ] **Step 3: Implement in `game/player.gd`.**
  - `func _update_duck(delta: float) -> void` is called in `_physics_process` **after** the grab block. Same-frame down + grab then sets the word down before the duck starts (`test_pick_up_and_drop`).
    - Start: state NORMAL, on the floor, `_down_held()`, `_fall_speed() >= 0`, `_lift <= 0`, not `_duck_blocked`.
    - Clear `_duck_blocked` once down is released.
    - End, on the floor: down not held and `_unduck()`. Otherwise, if it doesn't fit and the speed across is about 0, try `i` from `DUCK_CORRECT` down to 1. Take the first side `s` where `_can_stand(across * i * s)`, and teleport `across * s * DUCK_CORRECT_SLIDE * delta` (Celeste's `DuckCorrectSlide`).
    - End, in the air: `_fall_speed() > 0` and `_unduck()`.
  - `_run`: while `_ducking and is_on_floor()`, move the speed across to 0 at `DUCK_FRICTION` and ignore `dir` (Celeste `NormalUpdate`).
  - `_grab_or_release` pickup: if `_ducking`, `_unduck()`; set `_duck_blocked = true`.
  - Dig while ducked: `_bore` uses the standing size `_turned(Vector2i(8, 16))` positioned on the floor side, not `body_size`.
  - Dash slide in `_begin_burst()`: on the floor with `to_frame(_dash)` down-diagonal (x ≠ 0, y > 0), set `_dash = to_world(Vector2(signf(fx), 0))`, `_dash_vel = to_world(Vector2(to_frame(_dash_vel).x * DASH_SLIDE_MULT, 0))`, `_last_dash = _dash`, and `_duck()`.
  - Ultra (Celeste `OnCollideV` dash slide): when a tick lands (`is_on_floor() and not _grounded`) with `to_frame(_prev_velocity).y > 0` and `to_frame(_last_dash)` down-diagonal, scale the velocity across by `DASH_SLIDE_MULT`. Set `_last_dash` to its sideways sign (and `_dash` and `_dash_vel` to match if in DASH, so the end sets a sideways 356), then `_duck()`. Record `_prev_velocity = velocity` at the end of `_physics_process`.

- [ ] **Step 4: Run the suite.** Expected: `ALL TESTS PASSED`, including the existing carry tests that use down + grab.

- [ ] **Step 5: Commit.** `git add game/player.gd tests/test_player_duck.gd tests/test_player_carry.gd && git commit -m "feat(player): Celeste duck, dash slide and ultra"`

---

### Task 4: Fast fall

**Files:**
- Modify: `game/player.gd`
- Test: `tests/test_player_duck.gd`

**Interfaces:**
- Produces: `FAST_MAX_FALL := 810.0` (Celeste 240/160 × `MAX_FALL`), `FAST_MAX_ACCEL := 1013.0` (Celeste 300 × 540/160), var `_max_fall := MAX_FALL`.

- [ ] **Step 1: Write the failing tests.** Use a tall world built in the test file itself: `Fixture.image(512, 1024)` with a rock floor at rows 1000..1023, the player at `(256, 40)`, and rules `GRAVITY IS DOWN`.

```gdscript
func test_fast_fall_reaches_810() -> bool:
	# hold move_down from the start; track the fastest player.velocity.y over 50 frames
	...  # expect fastest >= 805.0 and fastest <= 811.0; a run without down never exceeds 541.0

func test_fast_fall_eases_back() -> bool:
	# hold down until velocity.y >= 805, release, wait 20 frames (> 270/1013 s)
	...  # expect velocity.y <= 541.0

## Box2D caps total speed at 960: fast fall gives way so the sideways speed is never trimmed.
func test_fast_fall_keeps_sideways_speed() -> bool:
	# in the air, set velocity (720, 540), hold move_down and move_right for 1 frame
	...  # expect velocity.x >= 720 - RUN_REDUCE * AIR_MULT / 60 - 1 and velocity.length() <= 960.5
```

- [ ] **Step 2: Run the suite.** Expected: the three new tests fail.

- [ ] **Step 3: Implement in `_update_normal`** (Celeste `NormalUpdate` fast fall). If `_down_held()` and `_fall_speed() >= MAX_FALL - 1.0`, move `_max_fall` toward `FAST_MAX_FALL`; otherwise move it toward `MAX_FALL`; either way at `FAST_MAX_ACCEL * delta`. The cap is `GLIDE_FALL` while gliding, else `minf(_max_fall, sqrt(960² − across²))`, where across is the velocity across gravity.

- [ ] **Step 4: Run the suite.** Expected: `ALL TESTS PASSED`.

- [ ] **Step 5: Commit.** `git add game/player.gd tests/test_player_duck.gd && git commit -m "feat(player): Celeste fast fall"`

---

### Task 5: Supers, hypers, wavedashes and wallbounces

**Files:**
- Modify: `game/player.gd`
- Test: `tests/test_player_dash.gd`; modify `tests/test_player_buttons.gd` (`test_running_dash_jump_rises_72`), `tests/test_player_actions.gd` (`test_both_actions_one_charge`)

**Interfaces:**
- Consumes: `_ducking`, `_unduck()`, `_can_stand()` (Task 3); `_dash_vel`, `_auto_jump` (Task 1).
- Produces constants: `SUPER_GRACE := 0.1` (`JumpGraceTime`), `SUPER_JUMP_H := 578.0`, `DUCK_SUPER_X := 1.25`, `DUCK_SUPER_Y := 0.5`, `SUPER_WALL_JUMP_H := 378.0`, `SUPER_WALL_JUMP_SPEED := 386.0`, `SUPER_WALL_VAR_TIME := 0.25`, `WALL_JUMP_CHECK := 3`.
- Produces vars: `_grace: float` (set to `SUPER_GRACE` each tick on the floor, else counted down), `_dash_fresh: bool` (true on the tick `_start_dash` ran; cleared at the end of `_physics_process`).
- Produces: `func _super(input: StringName) -> bool` and `func _wallbounce(input: StringName) -> bool`, each true when it fired.

- [ ] **Step 1: Write the failing tests** in `tests/test_player_dash.gd`. Shared shape: `_setup(["DASH IS 1", "JUMP IS 1"])`, press dash for 1 frame, wait 4 frames (burst running), then press and hold jump. Read the velocity 1 frame later.

```gdscript
func test_super() -> bool:             # ground dash right → vx > 530, vy < -240, state NORMAL
func test_reverse_super() -> bool:     # as test_super, holding move_left at the jump → vx < -530
func test_hyper() -> bool:             # down+right ground dash (slide) → vx > 690, -160 < vy < -90, not _ducking
func test_wavedash() -> bool:          # teleport (200, 170); down+right air dash lands mid-burst; jump the frame after landing → vx > 650
func test_wallbounce() -> bool:        # px 474 (2c from the wall), up dash → vx < -370, vy < -370
func test_directed_jump_no_super() -> bool:  # adds "JUMP IS UP": jump mid-burst → still DASH, vx within 1 of DASH_SPEED
func test_no_charge_no_super() -> bool:      # rules ["DASH IS 1"] only → jump mid-burst → still DASH
func test_super_off_ledge_grace() -> bool:   # px 60 on the ledge, dash right, jump 2 frames after x > 104 → vx > 530
```

  Each name pins one behaviour from the spec's "Supers, hypers, ultras and wallbounces" section. The values come from the Interfaces constants: 578, 1.25 × 578 = 722, 0.5 × 253 = 126, 378, 386.
  - Update `test_running_dash_jump_rises_72`: it's now a super, so hold jump for 20 frames instead of releasing it at frame 1. The rise is still 70..76.
  - In `test_both_actions_one_charge`, add `absf(player.velocity.x) <= Player.END_DASH_SPEED + 1.0`, read on the first NORMAL frame after the dash. The same press never supers.

- [ ] **Step 2: Run the suite.** Expected: the new tests fail, and so does `test_running_dash_jump_rises_72`.

- [ ] **Step 3: Implement.** In `_jump`, before the existing `_state == State.DASH` queueing, when `_state == State.DASH and not _digging and not _directed and gravity != Vector2i.ZERO and not _dash_fresh`: `if _super(input) or _wallbounce(input): return true`.
  - `_super` (Celeste `DashUpdate` → `SuperJump`): requires `to_frame(_dash).y == 0` (this includes the freeze), `is_on_floor() or _grace > 0`, and `not _ducking or _can_stand()` (Celeste `CanUnDuck`). Velocity = `_walk_axis() * facing * SUPER_JUMP_H − gravity_frame * JUMP_SPEED`. When ducking, multiply the sideways part by `DUCK_SUPER_X` and the up part by `DUCK_SUPER_Y`, then `_unduck()`. Then end the dash without `_end_dash`'s carry: `_set_state(State.NORMAL)`, `_dash = Vector2.ZERO`, `_rise = Vector2.ZERO`, `_jumped_with = input`, `_var_time = VAR_JUMP_TIME`, `_var_speed = velocity.dot(gravity_frame)`, `_var_auto = false`, `_auto_jump = false`, `_grace = 0`.
  - `_wallbounce` (Celeste `SuperWallJump`): requires `to_frame(_dash) == Vector2(0, -1)` and a blocked standing box at `global_position + to_world(Vector2(WALL_JUMP_CHECK * side, 0))`, checking `side = 1` first. Velocity = `to_world(Vector2(-side * SUPER_WALL_JUMP_H, -SUPER_WALL_JUMP_SPEED))`, `_var_time = SUPER_WALL_VAR_TIME`, otherwise ending the dash as `_super` does.
  - `facing` already follows the walk input every tick, so reverse supers need nothing extra.

- [ ] **Step 4: Run the suite.** Expected: `ALL TESTS PASSED`.

- [ ] **Step 5: Commit.** `git add game/player.gd tests/test_player_dash.gd tests/test_player_buttons.gd tests/test_player_actions.gd && git commit -m "feat(player): Celeste super, hyper and wallbounce"`

---

### Task 6: Dash corner correction, duck-under and floor snap

**Files:**
- Modify: `game/player.gd`
- Test: `tests/test_player_dash.gd`

**Interfaces:**
- Consumes: `_duck()` (Task 3), `_last_dash` (Task 1), `_begin_burst()` (sets `_dash_attack`).
- Produces: `DASH_CORNER := 4` (`DashCornerCorrection`), `DASH_FLOOR_SNAP := 3` (`DashVFloorSnapDist`), `DASH_ATTACK_TIME := 0.3`; vars `_dash_attack: float` (set in `_begin_burst` for a dash, counted down each tick, zeroed by every jump incl. `_super`/`_wallbounce`, as Celeste's `Jump()` does) and `_dash_on_floor: bool` (set in `_start_dash`).
- Produces: `func _dash_corner() -> void`, called each dash burst tick before velocity is set, never for digs; `func _floor_snap() -> void`, called each tick in `_physics_process`.

- [ ] **Step 1: Write the failing tests** in `tests/test_player_dash.gd`:

```gdscript
func test_dash_nudges_under_corner() -> bool:  # block Rect2i(300, 0, 40, 94); teleport (240, 100); dash right → x > 340, |y - 102| <= 1
func test_dash_nudges_over_corner() -> bool:   # block Rect2i(300, 106, 40, 30); teleport (240, 100); dash right → x > 340, |y - 98| <= 1
func test_down_dash_slips_ledge() -> bool:     # teleport (102, 60) (2c over the ledge corner); dash down → x >= 104, y > 140
func test_dash_floor_snap() -> bool:           # teleport (200, 190); dash right → on the floor at y 192 within 3 burst frames
func test_dash_ducks_under_gap() -> bool:      # block Rect2i(300, 0, 60, 188); dash right from px 240 → x > 300, _ducking
```

  The checks follow the spec's "Corner correction and floor snap": nudge down first, then up, 1..4c. The down slip happens only when the dash didn't start on the floor.

- [ ] **Step 2: Run the suite.** Expected: the five tests fail.

- [ ] **Step 3: Implement.**
  - `_dash_corner` (Celeste `OnCollideH`/`OnCollideV` dash branches), with box probes of the current `body_size` against `BLOCKS`. Let `f := to_frame(_dash_vel)`.
    - **Sideways** (`f.y == 0`): if the box one cell ahead is blocked, first duck-under. That means on the floor with a ducked box free one cell ahead: `_duck()` and return. Otherwise, for `i` in 1..`DASH_CORNER` and `s` in `[1, -1]`, use `o := gravity_frame * i * s`. If the boxes at `o` and at `o` plus one cell ahead are both free, teleport by `o` and return.
    - **Down** (`f.y > 0`): if `not _dash_on_floor` and the box one cell down is blocked, check sides `i` in 1..`DASH_CORNER`. The negative side goes first when `f.x <= 0`, and the positive side is checked when `f.x >= 0`. If there's no floor under the box at `across * i`, and that box is free, teleport `across * i + gravity_frame` and return.
  - `_floor_snap`: when `_dash_attack > 0`, `to_frame(_last_dash).y == 0`, not on the floor and gravity isn't zero, find the smallest `k` in 1..`DASH_FLOOR_SNAP` where the box at `gravity_frame * k` is free and the one at `k + 1` is blocked, and teleport there.

- [ ] **Step 4: Run the suite.** Expected: `ALL TESTS PASSED`.

- [ ] **Step 5: Commit.** `git add game/player.gd tests/test_player_dash.gd && git commit -m "feat(player): Celeste dash corner correction, duck-under and floor snap"`

---

### Task 7: Play-test and hand-off

- [ ] **Step 1: Full suite and level check.** `godot --headless --path . -s res://tests/run_tests.gd` gives `ALL TESTS PASSED`. `godot --headless --path . -s res://tools/check_levels.gd` reports no new errors. Distance warnings about dash reach are expected and are the designer's later redesign; list them in the hand-off.
- [ ] **Step 2: Manual play-test.** Run `godot --path . -- --levels res://playtest/step3` and try each technique with `DASH IS 1` and `JUMP IS 1` standing: a plain dash, a chained `DASH IS 4`, super, reverse super, hyper, wavedash, ultra, wallbounce, duck and slide-out, fast fall, corner nudges, and DIG through sand. Note anything that feels off in the hand-off instead of retuning past the spec.
- [ ] **Step 3: Update the controller spec's stale lines.** In `docs/superpowers/specs/2026-12-23-player-controller-design.md`, add one line under the Dash rows pointing to `2026-12-24-celeste-dash-design.md` as superseding them. Commit by path.
