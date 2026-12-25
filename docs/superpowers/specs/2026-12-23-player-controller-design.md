# Player controller rewrite — design

## Intent

The player controller (`game/player.gd`) feels bad: walking and falling are far too fast,
movement is instant, and the dash is a 2-frame click instead of a smooth burst. The director
wants it rebuilt along the lines of Celeste's `Player.cs`
(github.com/NoelFB/Celeste, `Source/Player/Player.cs`): its state-machine structure and its feel
(acceleration, variable jump, fall cap, timed dash with an end speed).

Two word-handling fixes come with it: pulling a single word off a sentence gets a clear input,
and grab shows what it will take.

## Why it is fast today

Every distance the levels are built on is fixed (step 2 spec, region docs): jump rise 72c,
level reach 144c at run speed, dash/dig 32c per count, `JUMP IS UP` 100c, glide 3:1, air-walk
48c per `COYOTE` count, comfortable throw ~140c. They were hit with run 480 c/s and gravity
6400 c/s² (a screen width per second, ~4–5× Celeste at this scale), and a dash of 960 c/s for
0.033 s. Velocity is set directly each tick: no acceleration, no fall cap, no variable jump.

## Goals

- **Same distances, Celeste timing.** Every distance above stays as documented and test-pinned;
  only speeds and durations change.
- **Celeste structure.** A state machine like `Player.cs`: per-state update functions that
  return the next state, with begin/end hooks (`SetCallbacks(update, coroutine, begin, end)`).
- **Celeste feel**, measured against `Player.cs`:
  - run approaches its target with `RunAccel`, and over-max speed bleeds off with `RunReduce`,
    both × `AirMult` (0.65) in the air (`NormalUpdate`, "Running and Friction");
  - jump sets a vertical speed held for up to `VarJumpTime` (0.2 s) while jump is held; releasing
    early ends the hold, so a tap is a short hop (`Jump()`, "Variable Jumping");
  - gravity approaches a max fall speed; half gravity near the apex while jump is held
    (`HalfGravThreshold`);
  - dash: a short freeze at the start (`DashBegin`: `Celeste.Freeze(.05f)`), then constant dash
    speed for the dash time, then an end speed (`DashCoroutine`);
  - jump buffer and ceiling-corner correction (both already exist).
- **Single-word pickup:** **down + grab while empty-handed takes only the nearest word.** Plain
  grab takes the whole piece, as now. Holding left/right while grabbing no longer pulls one word.
- **Grab target outline:** while empty-handed, the tiles grab would take (the whole group, or
  only the nearest word while down is held) are outlined.

## Non-goals

- **Drop is unchanged** (director: "pressing down while dropping is already good"): down + grab
  while carrying, standing, with no horizontal input, sets the piece down in front. Every other
  press while carrying throws, in 8 directions, as now.
- The rule system is unchanged: `RuleTable`, `ButtonRules`, `ButtonState`, charges, refills,
  `NEEDS`, directions, action defaults, one charge per press, `JUMP IS JUMP` + rebind firing both.
- No level, room or design-doc distance changes.
- **Celeste mechanics not taken (designer call):** wall jump, wall slide, grab-climb and stamina,
  ducking/crouch, super/hyper dashes, fast fall, `HoldingMaxRun`, and the `StPickup` pause.
  Wall jump, wall slide and grab-climb would bypass `JUMP NEEDS WALL`, `CLIMB` and charge-count
  puzzles. The step 2 spec says carrying doesn't slow movement. Puzzles grab often, so a 0.16 s
  freeze on every pickup would drag.
- No sprites, animation, particles, sound or screen shake.
- No gamepad bindings (none exist today).

## Anti-goals

- Any documented distance drifting: a puzzle that worked stops working, or a gate becomes
  passable. In particular, the end-of-dash carry must not lengthen a dash's reach (see Dash).
- Breaking the rules-driven buttons: any button can carry any action.

## Constraints

- The player stays a `PixelCharacter` (Box2D body; `velocity` read/written each physics tick;
  `gravity_scale` per tick). Box2D caps body speed at 960 c/s. Every new speed is well under it,
  so the directed-jump lowered-gravity workaround (`DIRECTED_GRAVITY`) and the run-speed clamp
  for the rise go away.
- World gravity is `world.body_gravity`, set in `game/main.gd` and `tests/world_fixture.gd`. It
  is shared by words (and later crates/lifts).
- Headless tests via `godot --headless --path . -s res://tests/run_tests.gd`. The player tests
  pin distances: `test_player_buttons.gd`, `test_player_actions.gd`, `test_player_carry.gd`,
  `test_word_carry.gd`.

## Approaches

| | Approach | Trade-off |
|---|---|---|
| A | Rewrite only the movement core inside today's structure | Smallest diff; keeps the flag-soup structure |
| **B** | **Port Celeste's state-machine structure and rebuild the button actions on it** | **Closest to the reference and clearer states; more rewriting and re-testing** |
| C | Change constants only | Doesn't fix instant movement or the missing short hop |

**Chosen: B (director).**

## The design

### Numbers (tuning targets; the distances are the contract, the numbers are not)

| Quantity | Today | New | Derivation |
|---|---|---|---|
| Run (max) | 480 | **200 c/s** | screen in ~2.4 s; 144c ÷ level airtime |
| Run accel / reduce | instant | **~2200 / ~900 c/s²** | Celeste 1000/400 at MaxRun 90, scaled by 200/90 |
| Air multiplier | — | **0.65** | Celeste `AirMult` |
| Gravity (world + player) | 6400 | **~1300 c/s²** | with var-jump: 72c rise, level airtime ≈ 0.72 s |
| Jump speed | 960 | **~245 c/s** | `v·0.2 + v²/2g = 72` at g≈1300 |
| Var-jump time | — | **0.2 s** | Celeste `VarJumpTime` |
| Apex half gravity | ×0.5 under 120 | **×0.5 under ~40·(245/105) ≈ 95 c/s** | Celeste `HalfGravThreshold` scaled |
| Max fall | none | **~480 c/s** | above the ~433 c/s landing speed of a full jump, so reach is unchanged |
| Dash | 960 for 0.033 s | **400 c/s for 0.08 s** | 32c; 2× run as today |
| Dash freeze | — | **0.05 s** | Celeste `Freeze(.05f)` |
| Dash end speed | 0 (resume rise) | **run speed, horizontal only** | see Dash |
| `JUMP IS UP` | 100c via ×0.72 gravity | **100c** at full gravity | speed solved for 100c with the same var-jump shape |
| Glide fall cap | 160 | **run/3 ≈ 67 c/s** | 3:1 |
| `COYOTE` step | 0.1 s | **48c ÷ run = 0.24 s** | 48c per count |
| Climb speed | 240 | **100 c/s** (pinned) | 100c per 1 s charge: the S-fire bypass envelope counts on it (`DASH IS CLIMB` = 400c on `DASH IS 4`) |
| Throw speed | 946 | **√(140·g) ≈ 427 c/s** | ~140c at 45° under the new gravity |

> The Dash, Dash freeze and Dash end speed rows are superseded by `2026-12-24-celeste-dash-design.md`
> (80c dash at 533 c/s, Celeste's end carry, cooldowns and dash tech).

The apex half gravity and the var-jump plateau both change the rise, so the builder solves
jump speed (and the `UP` speed) numerically or by test so that a full held jump rises
**72c ± 2** and `JUMP IS UP` rises **100c ± 2**. Reach is 144c ± 8 at run speed.

### States

A small explicit machine in `player.gd`: `enum State { NORMAL, DASH, CLIMB }`, a `_state` var,
`_set_state(s)` calling the old state's end and the new state's begin, and one
`_update_<state>(delta) -> State` per state called from `_physics_process`. The dash's timed
sequence (freeze → burst → end) is a timer inside the DASH state. GDScript has no
`IEnumerator`, so `await` or a timer stands in for Celeste's coroutine (builder's call; a timer
is simpler to test). No generic StateMachine class.

- **NORMAL.** Run (accel/reduce/air mult), gravity with apex half gravity and max fall,
  var-jump hold, glide (an active glide lowers the max fall to the glide cap; it ends on landing
  or release, as now), coyote air-walk (keeps level while the timer runs, as now), grab.
- **Directed jumps (designer call).** As in the step 2 spec, a directed jump is *the `JUMP IS UP`
  launch rotated to its direction*: same launch speed, same var-jump hold (release cuts it for any
  direction), horizontal control paused until the apex or the tuned window, as now. Sideways and
  diagonal jumps scale down with everything else. No room uses them yet, and the region
  envelopes don't list them. Check them when a room first does.
- **DASH.** Entered by a `DASH` or `DIG` action. Begin: freeze 0.05 s (see below), remember the
  direction (4-way aim, unchanged rules), gravity off. Update: velocity = dir × dash speed for
  the dash time; `DIG` bores every tick, as now; hitting a word knocks it loose, as now. End: see
  Dash. Returns NORMAL.
- **CLIMB.** Entered by a `CLIMB` action beside a surface (unchanged rule and per-charge time).
  Update: move along the surface at climb speed, gravity off; returns NORMAL when the time runs
  out, the button is released or the surface is lost.

**Buttons run in every state (designer call: keeps today's semantics and the documented
chains).** Every tick, in every state, both buttons refill and take presses, as today:
- A **dash or dig press during a DASH** is held (not timed out by the 0.1 s buffer) and fires
  the moment the current dash ends, so `DASH IS 4` still chains 4 × 32c = 128c with nothing lost.
- A **climb press during CLIMB** adds its time to the running climb, as now (`DASH IS CLIMB` on
  `DASH IS 4` = 400c of climbing).
- A **jump or dash press during CLIMB** acts immediately and ends the climb.
- A jump press during a DASH queues its rise to the dash end (see Dash end).

`BLINK` stays an instant action (no state). `GLIDE` and air-walk are NORMAL modifiers, not states.

### Dash end (keeping 32c exact)

Celeste sets `Speed = DashDir * EndDashSpeed` and keeps 0.75 of any upward part
(`EndDashUpMult`). Here:

- **Horizontal dash:** ends at run speed in the dash direction, then NORMAL's accel/reduce takes
  over. That matches what holding the direction gives, so with input held reach is unchanged.
  With no input the carry bleeds off in ~9c on the ground and ~14c in the air (designer call;
  accepted as feel). If a test shows a documented dash gap becoming crossable, set the end
  speed lower.
- **Up dash:** ends with zero vertical speed (no `EndDashUpMult`), so an up dash rises exactly
  32c.
- **Down dash:** keeps its speed and hands over to gravity and max fall, like Celeste
  (`if (DashDir.Y <= 0)` guard).
- **Rise queued by the same press** (`JUMP IS JUMP` + `JUMP IS DASH`, or jump pressed mid-dash):
  the jump starts when the dash ends, as now (`_rise`). **A queued jump starts as held**: its
  var-jump window opens when it starts, and only a release *after* that cuts it short. So a tap
  on a combined button still gives the full 72c, and the existing tests keep their intent
  (designer call).
- **A rise already in progress when a dash fires** is paused, not cancelled, as now: the dash
  stores the rising speed and the remaining var-jump time, and both resume at the dash end,
  added to the end speed above. The S-fire envelope (`288 + 128 + 48 = 464c`: jumps + dashes +
  coyote) assumes a dash doesn't eat the jump (designer call).

### Freeze

Celeste freezes the whole game for 0.05 s. Prefer a global hitstop if the pixel world and Box2D
pause cleanly under it (e.g. `Engine.time_scale`). Otherwise hold only the player still for
0.05 s before the burst starts. That is still Celeste-like, since its `DashCoroutine` also sits
at zero speed for one frame. Builder's call after a quick check.

### Grab

- Empty-handed, **grab** with down **not** held: take the nearest word in reach with its whole
  group (`words.grab(w, true)`). With down held: take only that word (`words.grab(w, false)`).
  Anchored groups still give up only the word, as `grab` already does.
- While carrying: unchanged (down + grab standing with no horizontal = drop; else throw).
- **Outline:** each physics tick while empty-handed, find the nearest word in reach (same query
  as grab) and draw a 1-cell outline around the tiles grab would take: its group, or just it
  while down is held. Nothing when carrying or nothing is in reach. Drawn by the player, or by
  the word system via a small helper (builder's call), in the same style as the carried tiles.

### World gravity and throw

`world.body_gravity` drops to the new gravity in `game/main.gd` and `tests/world_fixture.gd`.
The player's `gravity_scale` is 1 in normal movement, so player and words fall alike. The throw
speed is retuned so a 45° throw still lands ~140c out (`test_throw_forward_lands_ahead` and the
up-diagonal test re-pinned). `KNOCK_SPEED` (150) stays under the new throw speed, so thrown
words still knock words loose. Re-check that.

### Tests

- Re-pin the existing distance tests to the new numbers (72c, 100c, 32c, 144c reach, 3:1 glide,
  48c air-walk, 140c throw). They should pass unchanged in intent.
- New: a tap jump rises clearly less than a held jump (short hop); run speed ramps up instead of
  jumping to max on the first tick; falling never exceeds max fall; a horizontal dash ends at run
  speed and an up dash ends with no rise past 32c; down + grab empty-handed takes one word, and
  plain grab while holding right takes the whole group (replaces
  `test_grab_while_moving_pulls_one`); the outline target matches what grab then takes.

### Gravity frame and step 3 (designer call)

This rewrite lands **before** step 3 (not yet implemented; its plan's Task 9 rewrites the player
for any gravity). The movement maths keeps working in the gravity frame, as today: read velocity
into the frame with the existing `to_world` helper's inverse, do run / hold / max fall / apex /
dash end on the frame's x and y, and write back with `to_world`. Step 3 then only swaps
`GRAVITY_DIR` for its gravity variable. The plan for this rewrite ends with a task that updates
the step 3 plan's stale numbers: `body_gravity` 6400, buoyancy `body_gravity × 1.4`, the 946 c/s
throw and its damping note, and tests tuned to 6400 such as `test_jump_away_from_wall`.

## Left to the builder

Exact accel/reduce, apex threshold, max fall and climb values within the targets; timer vs
`await` for the dash sequence; global vs player-only freeze; where the outline is drawn; how
the update functions split helper code.

## As built (2026-12-23)

Implemented without a separate plan (director: "skip the plan and implement"). Where the build
differs from the text above:

- **Step 3 landed first** (merged while this was designed), so the rewrite starts from step 3's
  player and keeps its gravity frame, zero G, buoyancy, crumble and bore products. The "update the
  step 3 plan" task became: retune what step 3 tied to the old numbers. `MatterSystem.IMPACT_SPEED`
  500 → 265 (a 20-cell fall under 1800), `MatterRules.STILL_DAMPING` 6.75 → 3.6 (a throw coasts
  140c), and the centre and NE region docs' reference numbers.
- **Gravity is 1800, not ~1300.** Solved by simulating the ticks: at 1300 the apex half gravity
  stretches the level reach to ~170c. At 1800: jump speed 253 → 72c rise, 147c reach, apex at
  0.34 s, tap hop ~20c; `JUMP IS UP` speed 327 → 100c; max fall 540 (a full jump lands at ~500);
  throw 502 c/s.
- **Dash:** 3 freeze ticks, then 5 ticks at 384 c/s (exactly 32c). The freeze holds only the
  player (no global hitstop).
- **A dig ends stopped** (no run-speed carry): carrying on in a bored tunnel only shoves the end
  wall. The bore box shrinks by 0.01 so float drift over the burst never bores a column past the end.
- **Dash presses during a dash queue** (up to the charges left) rather than holding one press, so
  mashing `DASH IS 4` chains all four (test `test_dash_chain_128`).
- **A ceiling bump ends the var-jump hold** (as Celeste does), or the hold pins the player there.
- **Floating bodies** bob less under the lower gravity. `test_wood_floats` now averages the bob
  instead of sampling one instant.

## Feel pass: throw, catch, jump (2026-12-23)

Director: the throw, the catch and the jump felt light and airy; aim for Celeste's tightness.
The reference numbers come from Celeste's `Player.cs` and from `TheoCrystal` in the shipped
`Celeste.exe` (read statically: `Update`, `OnRelease`, `OnCollideH/V`). They are scaled by 200/90, the
ratio of our run speed to Celeste's. Distances stay as documented.

| What | Celeste (px, s) | Ours (cells, s) |
|---|---|---|
| Sideways throw velocity | `(1, −0.4) × 200` | `(1, −0.4)` normalised × 460: comes to rest ~144c out |
| Weightless start | 0.1 s | `WordSystem.THROW_FLOAT` 0.1 s |
| Drag across gravity in flight | 350 (175 rising) | `AIR_DRAG` 780 (390 rising) |
| Half gravity near the apex | \|vy\| ≤ 30 | `APEX_SPEED` 67 |
| Floor bounce | ×−0.6 above 140 | `FLOOR_BOUNCE` 0.6 above `BOUNCE_SPEED` 310 |
| Wall bounce | ×−0.4 | `WALL_BOUNCE` 0.4 |
| Throw recoil on the player | 80 | `THROW_RECOIL` 178 (not in zero G) |
| Pickup | 0.16 s CubeInOut lift, player frozen | `LIFT_TIME` 0.16, frozen in NORMAL only |
| Jump stretch / landing squash | (0.6, 1.4) / up to (1.6, 0.4) by fall ÷ 240, back at 1.75/s | the same, fall ÷ 533 |

- Words keep this flight only while `thrown`. Words that are dropped, falling or weightless are unchanged.
- **Our own calls:**
  - Up-diagonal throws leave at 55°, not 70°; with drag a 70° throw only moved 25c sideways. A 55° throw goes about 79c across and 71c up.
  - A thrown word crumbles WEAK matter at any speed, because drag leaves a far throw under `IMPACT_SPEED`.
  - Jump and dash presses during the lift wait for it, the same way presses wait during a dash.
  - A grab press during the lift ends it and throws.
  - An empty-handed grab press with nothing in reach waits 0.1 s (the jump buffer) and grabs the first word that comes into reach. Celeste instead picks up whenever grab is held; a held grab would keep re-grabbing a word just thrown.
  - The lift restores the full velocity the player had, fall included. Celeste cancels the fall, which would allow an air stall.
- The jump's timing was already Celeste's: apex at 0.34–0.39 s, about 0.7 s in the air. The 72c rise and 144c reach fix it.
- So the jump's "airy" feel is answered with squash and stretch, not new physics.
- Celeste's `JumpHBoost` was left out because it would add about 7c to the reach.
