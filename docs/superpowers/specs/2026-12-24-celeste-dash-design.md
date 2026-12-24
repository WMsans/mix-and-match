# Celeste-true dash and dash tech

## Why

The 32c dash is too short and doesn't feel good. The goal is a dash that feels good to press and
that has Celeste's depth: supers, hypers, ultras and wallbounces, its cooldowns, its corner
correction, and the ducking and fast fall that go with them. Everything follows `Source/Player/Player.cs` in NoelFB/Celeste. Level distances that
depend on the dash get redesigned later, outside this work.

## Goals, non-goals, anti-goals

- **Goals:** Celeste's dash length, speed, end carry and tech, in our gravity frame, working through
  the button rules (`DASH IS n`, `JUMP IS DASH`, `NEEDS`, `DASH IS dir`).
- **Non-goals:** updating the region docs and level distances (the designer does that later);
  ordinary wall jumps and effects (trail, shake, particles).
- **Anti-goals:** breaking DIG. The NE bore puzzles (32c per use, chained without gaps) must keep
  working. Also: a super or wallbounce must never give a jump the rules don't allow (it spends a
  jump charge like any jump).

## Approaches

- **Celeste-true length (picked):** 80c bursts plus Celeste's tech. It fixes "too short" at the
  cause. Doc distances based on 32c go stale until the levels are redesigned.
- Keep 32c and add feel: no doc changes, but it still feels short.
- 48–64c in between: half the fix.

How to build it: extend today's `DASH` state in `game/player.gd`. This is the only sensible way,
because the dash, jump, coyote and button code all live there and share state.

## Scaling

Horizontal speeds and accelerations are Celeste's × 200/90, like the rest of the controller.
Vertical jump speeds are Celeste's × 253/105, keeping their ratio to our `JUMP_SPEED`. Distances
in cells stay unscaled, matching `CORNER` (4) ↔ Celeste's `UpwardCornerCorrection` (4). Times stay
as they are.

| Celeste | Value | Ours |
|---|---|---|
| `DashSpeed` | 240 | 533 c/s |
| `DashTime` | .15 | 0.15 s (9 ticks, 80c) |
| `EndDashSpeed` / `EndDashUpMult` | 160 / .75 | 356 c/s / 0.75 |
| `DashCooldown` / `DashRefillCooldown` | .2 / .1 | 0.2 s / 0.1 s |
| `DashAttackTime` | .3 | 0.3 s (floor snap only) |
| `DashCornerCorrection` / `DashVFloorSnapDist` | 4 / 3 | 4c / 3c |
| `JumpGraceTime` | .1 | 0.1 s (super grace, see below) |
| `SuperJumpH` | 260 | 578 c/s |
| `SuperJumpSpeed` | `JumpSpeed` | `JUMP_SPEED` (253) |
| `DuckSuperJumpXMult` / `YMult` | 1.25 / .5 | same |
| `DodgeSlideSpeedMult` | 1.2 | same |
| `DuckFriction` | 500 | 1111 c/s² |
| `SuperWallJumpH` | `MaxRun + JumpHBoost*2` = 170 | 378 c/s |
| `SuperWallJumpSpeed` | 160 | 386 c/s |
| `SuperWallJumpVarTime` | .25 | 0.25 s |
| `WallJumpCheckDist` | 3 | 3c |
| duck hitbox 8×11 → 8×6 | | 8×16 → 8×9 |
| `DuckCorrectCheck` / `DuckCorrectSlide` | 4 / 50 | 4c / 111 c/s |
| `MaxFall` / `FastMaxFall` | 160 / 240 | `MAX_FALL` 540 / 810 c/s (same 1.5 ratio) |
| `FastMaxAccel` | 300 | 1013 c/s² (same ratio to max fall) |

"Up", "down" and "sideways" below are in the gravity frame (`gravity_frame`), as everywhere in
the player. Ground, supers and wallbounces need gravity. In zero G none of the tech applies.

## The dash

- **Aim, 8 directions:** the rule's direction (`DASH IS dir`, already normalized) or else the held
  direction, normalized; else facing. This replaces `_dominant` for DASH and flips
  `test_dash_diagonal_goes_horizontal`. **DIG keeps 4 directions** (`_dominant`).
- **Begin** (`DashBegin`): the 0.05 s player-only freeze stays. Cooldown, refill-cooldown and
  dash-attack timers start when the burst starts (Celeste's freeze stops its timers too).
- **Burst** (`DashCoroutine`): velocity = dir × 533. **Speed retention:** if the speed across
  gravity before the dash has the same sign and is larger, keep it (Celeste checks only X). Gravity
  is off. It lasts 0.15 s.
- **Dash slide:** if the burst starts on the floor aimed down-diagonal, it becomes sideways: the
  part along gravity goes to zero, the sideways part × 1.2, and the player ducks (see Ducking).
- **End:** horizontal or up: velocity = dir × 356, with any part against gravity × 0.75. Down or
  down-diagonal: keeps its speed, then gravity and max fall take over. Zero G: stops. A paused rise
  or a queued jump (`_rise`) resumes on top, as now. After the end, **AutoJump**: apex half gravity
  and the var-jump hold apply as if the button were held, until landing (Celeste sets `AutoJump`
  at the dash end).
- **Last dash direction:** the last dash's direction is kept after it ends (Celeste's `DashDir`)
  and is reset only by the next dash or by an ultra.
- **DIG is unchanged:** 32c per use at the current 384 c/s for 5 ticks, 4 directions, ends stopped,
  no cooldowns. Its existing constants move to `DIG_*` names.

## Cooldowns

- **Dash cooldown, 0.2 s** from the burst start: a press of a button with a `DASH` action waits
  until it's over. Presses made during the dash still queue as now and fire once the cooldown
  ends (0.05 s after the dash ends). `DASH IS 4` = four 80c dashes, with a short gravity gap between
  them.
- **Refill cooldown, 0.1 s** from the burst start: the button that fired the dash doesn't refill
  its charges until it's over (so a ground dash doesn't refill on its first tick).
- Neither applies to DIG.
- *Builder's call:* a button with both a DASH action and another action (`JUMP IS JUMP` +
  `JUMP IS DASH`) waits out the cooldown as a whole press.

## Ducking

Celeste's duck (`Ducking`, `NormalUpdate`), with "down" meaning toward the floor in the gravity
frame. That is never the walking axis, so it never clashes with walking under sideways gravity.

- **Starts:** holding down on the floor while not rising (Celeste's `Speed.Y >= 0`), or a dash
  slide, an ultra, or a dash ducking under a gap (below). It squashes the sprite to (1.4, 0.6), and
  the hitbox shrinks along gravity from 8×16 to 8×9 with the feet kept on the floor (Celeste's
  8×11 → 8×6).
- **Ducking while carrying drops the word** beside the player, the same set-down that down + grab
  does on the floor (Celeste's `Drop()` on duck). It happens only when the duck starts. *Builder's
  call:* picking up a word while ducked (down + grab takes one word, so this always happens
  ducked) stands the player up if there's room, and a duck can't start again while carrying
  until down is let go and pressed again. Otherwise the pickup would drop the word at once.
  Grabbing stays allowed while ducked, unlike Celeste, so down + grab keeps working. No duck
  during the lift.
- **While ducked on the floor:** walk input is ignored and speed across gravity slows at
  1111 c/s² (`DuckFriction`).
- **Ends:** on the floor without holding down, if the standing hitbox fits (the fit check the
  player already uses when it turns, `_fit`). If it doesn't fit and the player is still, they slide
  at 111 c/s toward a side within 4c where it fits (`DuckCorrectSlide`). In the air it ends when
  falling, if it fits (Celeste's "falling unducking"). A super or hyper ends it.

## Supers, hypers, ultras and wallbounces

These happen when a **JUMP action** fires while a dash is running. A jump from a button whose rules
give it a direction (`JUMP IS UP`) never does these; it queues as now. Every one of them spends a
jump charge as usual, so if the rules allow no jump, none of them happens.

- **Super** (`DashUpdate` → `SuperJump`): the dash is sideways and the player is within **super
  grace** (on the floor, or left it under 0.1 s ago). The dash ends at once, with velocity =
  facing × 578 sideways and `JUMP_SPEED` up, the normal var-jump hold, and `_rise` dropped.
  Facing comes from the walk input at that moment, so reverse supers work.
- **Hyper:** a super while ducking. Sideways × 1.25, up × 0.5, and the duck ends. A wavedash is a
  hyper from an air dash that slides on landing (see Ultra), so it comes for free.
- **Super grace** is built in and separate from `COYOTE IS n`. It only decides whether a jump
  becomes a super; it never gives a charge. Coyote rules still decide whether the jump has a
  charge at all.
- **Wallbounce** (`SuperWallJump`): the dash is straight up and there's a solid within 3c beside
  the player. The dash ends at once, with velocity = 378 away from the wall and 386 up, and a
  0.25 s var-jump hold. The right wall is checked first.
- **Ultra** (`OnCollideV` dash slide): on landing (moving down onto the floor) while the last dash
  direction is down-diagonal, during or after the dash. Speed across gravity × 1.2, the last dash
  direction becomes sideways (so it happens once), and the player ducks. If it lands during the
  dash, the dash's end then sets a sideways 356, as in Celeste. Jumping before that end gives a
  hyper.
- **Otherwise** a jump during a dash queues to the dash end as today.
- *Builder's calls:* a jump pressed during the freeze counts as during the dash. The press that
  starts a dash can't also super it (`JUMP IS JUMP` + `JUMP IS DASH` queues its jump, as now),
  because Celeste's `DashUpdate` first runs the frame after `StartDash`. A dash sets facing from
  its sideways part, as Celeste does.
- Celeste's ordinary wall jump out of a non-vertical dash is left out: the game has no wall jump.

## Corner correction and floor snap

All checks are box probes, like `_corner_correction`. They only run in the DASH state, except the
floor snap.

- **Sideways dash blocked** (purely sideways, nothing along gravity): try shifting 1 to 4c along
  gravity, checking down then up at each distance, and take the first spot that's free one cell
  further on (`OnCollideH`).
- **Dash moving down onto a floor**, if the dash didn't start on the floor: try shifting 1 to 4c
  sideways to a spot with no floor under it, so a down dash slips past ledge corners. Check the
  negative side first if moving toward it or not sideways, then the positive side (`OnCollideV`).
- **Upward:** `_corner_correction` keeps running during the dash, as it does now.
- **Floor snap:** for 0.3 s after a sideways dash starts (`DashAttacking`), if in the air with a
  floor within 3c below, snap down onto it (`DashVFloorSnapDist`). This makes supers off slightly
  raised starts work.
- **Duck under:** a sideways dash on the floor blocked by something it would fit under ducked
  ducks instead of stopping (`OnCollideH`, `DuckFreeAt`). This runs before the sideways nudge.

## Fast fall

Celeste's `FastMaxFall`, in NORMAL. Holding down in the air while already falling at `MAX_FALL`
raises the fall cap toward 810 c/s at 1013 c/s². Letting go lowers it back toward 540 at the same
rate. Past halfway between the two, the sprite stretches toward (0.5, 1.5) (Celeste's sprite
lerp). Gliding's cap still wins while gliding. Jump reach is unchanged, because fast fall only
starts at max fall.

## Left out

Ordinary wall jumps, a separate duck hurtbox (nothing hurts by box here), `SwimDashSpeedMult`, the jump-through
nudge, and the dash-attack window for crumbling `WEAK` and knocking words (that stays limited to the
DASH state). Effects (afterimage trail, directional shake, particles) are left out too.

## Tests

Update: `test_dash_moves_32` → 80c; `test_up_dash_rises_32` → 80c plus its carry;
`test_dash_ends_at_run_speed` → 356 c/s; `test_dash_chain_128` → 320c with gaps; the diagonal
test → diagonal. The dig tests should pass unchanged. New tests, one per technique: speed
retention, dash slide, end up-carry × 0.75, AutoJump, cooldown blocking a press, refill cooldown,
super, reverse super, hyper, wavedash, ultra (delayed, after the dash), wallbounce, a directed jump
not supering, a super without a jump charge not happening, the sideways corner nudge, the down
corner slip, the floor snap, and super grace off a ledge. For ducking and fast fall: hold-down
ducks and shrinks the hitbox, ducking drops a carried word, down + grab picks up one word and
stands up, a duck under a low ceiling stays ducked and slides out, a dash ducks under a low gap,
a hyper under a low gap, fast fall reaching 810, and a full jump's reach unchanged.

## Left to the builder

How to structure ducking and the timers in code, probe details, test fixtures, and tick
rounding (9 ticks at 60 Hz).
