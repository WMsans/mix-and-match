# Centre region: implementation plan

**Goal:** the 29 remaining Centre rooms, playable and proved by routes, with the preview corners.

**Spec:** `docs/superpowers/specs/2026-12-25-centre-region-design.md` (binding). What each room must
do: `docs/design-docs/03-region-centre.md` §0 (sizes and rules) and its row in §4, with §5 for the
walkthrough. How to build a room: `docs/level-authoring.md`. How the look and the tools were
designed: `docs/superpowers/specs/2026-12-24-terrain-playtest-design.md`.

## Global Constraints

- Work only in this worktree. The director's editor is open on the main checkout; never touch it.
- Tools: `godot --headless --path . -s res://tools/level.gd -- <command>`; `play help` lists route
  steps. Tests: `bash tests/run.sh [test files]`. `play all` and the suite each take under a minute;
  run them side by side, not one after the other.
- For each room: sketch cave shapes (never boxes with rough edges), place objects, roughen, fix
  every issue, look at a picture (`play … --shots <dir>`), write routes, fix the room until they pass.
- Routes per room, where they apply: *through* each open exit, *solve* the puzzle in the state the
  player first meets it, *gate* (the best tries without the needed words, ending with `expect near`
  to show they reached the gate), *back out* of every pit and dead end. After `begin`, only key presses.
- Never weaken a check to make a route pass. If a promise can't be kept, stop and report it.
- No soft locks: a word thrown somewhere dry and unreachable never goes home by itself.
- When a room needs another size than its doc, change the doc in the same commit and keep the gate working.
- `C-01`–`C-04` are the director's: change only what a task names.
- Exits to NW, NE and S end in rock at the room's edge.
- Room facts live in the region docs, never in tool code. Styling numbers go in named constants or
  exported properties; don't spend time tuning them. Never rebuild what the Godot editor already does.
- Before each commit: `play all` and the test suite pass, and no `roughen` issue is left in a finished
  room (or it is named and explained in the report). Restore `.tscn` files that only lost their `uid`s.
- Preview-corner rules 1–8 of the spec bind every corner. Say in the report why any bedrock was used to seal one.
- Reports say "these attempts failed", never "no shortcut exists". List every change from the doc and every doubt.

### Task 1: The two open faults in `C-03` and `C-04`

- `C-03/coyote-two` fails: with `COYOTE 2` the player drops into a valley at about (179,164). Find the
  cause (the recent walk-speed and coyote changes are suspects). Fix the route if it is out of date;
  otherwise make the smallest change to the room that keeps the doc's promise.
- Replace the lava under `C-04`'s `COYOTE` gap with a dry, harmless pit, `60c` deep as in the doc, with
  a walkable way back to the west. Prove: out to the west works; a jump out to the east fails; the
  chasm routes still hold (`COYOTE 3` crosses, `COYOTE 2` and a run don't).

### Task 2: Grates stop `BLINK`; tools for far-off words

- `BLINK` refuses to cross a grate, as it refuses bedrock. Failing test first, then
  `game/player/player.gd`, then the `BLINK` rows of `01-gdd.md` §3.6.
- A route setup step that adds a loose word no room holds, into the player's hands or a slot. Test it, and add it to `play help`.
- A way to start the normal, windowed game from a route's setup and hand over the controls at
  `begin`, so the director can play rooms that need far-off words. It must not touch the player's
  save. Document it in `docs/level-authoring.md`.

### Task 3: The region's shell

- All 29 rooms exist at their grid places with their standing sentences and the openings agreed with
  their neighbours; the stand-ins (`C-05`, `C-06`, `CL-1a`, `CL-1b`, `CORE-2`) keep working or are
  replaced. Shells may be solid inside until their own task, but an opening may never lead a player
  into rock they get stuck in.
- A test shows `DOOR` and `LIFT` both add up to −1 at the start of a new game.
- In the Centre doc: the grid map, the preview corners, the dropped cross-room grates, and a table of
  every shared opening (room, edge, cell range) that later tasks build to.
- The preview-corner rules go into `docs/level-authoring.md`.

### Task 4: `C-05`, `C-06`, `CL-2a`, `CL-2b`

- The climb from `C-05` through `C-06` swings through the east edge of `CL-2b`, which shows the loose
  `IS`; it then comes back into `C-06`. `UP*` can't be thrown out of the corner, and restarting in
  `C-06` after coming back leaves the puzzle solvable.
- Prove: `CL-2a`'s return hatch works from inside at `DOOR` +1; `IS` is reached with `JUMP IS 2` and
  not with `JUMP IS 1`, nor with `JUMP IS UP`.

### Task 5: `C-07`, `C-08`

- First test the lift and the water across the `C-06`/`C-07` and `C-07`/`C-08` edges, before shaping rock.
- Prove Home Puzzle #1 from `C-06` to `C-08`; the NE ledge with `WATER IS SOLID` + `JUMP IS 2`; and the
  tries without them, including swimming. Get out of the basin with and without a jump.

### Task 6: `C-09`, `C-10`, `C-11`

- Prove `C-09`'s shelf with `JUMP IS UP`, its path with the wood bridge burnt, `C-10`'s column, and the
  `DOOR` flip in `C-11` opening its west gate and shutting `C-02`'s east gate. Keep the ground where
  `C-08` → `C-09` will later rise into `NE-04` and `SL-3a` free of words and objects.

### Task 7: `CL-3a`, `CL-3b`, `CORE-1`, `CORE-2`

- The way between `CL-3a` and `CL-3b` is a grated catwalk through the top corners of `CORE-2` and
  `CORE-1`, with `GRAVITY IS DOWN` and the three seals in open view.
- Prove: no way off the catwalk with any word available by then, `BLINK` included; each seal opens
  only by its own process; `GRAVITY` pulled, the player gets from `CORE-2` into `CL-2b`; `GRAVITY`
  dropped anywhere there can be got back.

### Task 8: `C-12`, `C-13`, `C-14`

- Prove the drop from `C-13`'s balcony onto `C-14`'s NW ledge with `JUMP IS 2`; that `JUMP IS 1`, and
  `JUMP IS UP` with `COYOTE 1`, don't reach the balcony; the decoy hole; and the stopper pushed out
  from inside, making the way two-way.

### Task 9: `C-15`, `C-16`, `C-17`

- Prove `C-15`'s drop, one-way with `JUMP IS 1` and two-way with `JUMP IS 2`; the `88c` chimney with
  `JUMP IS UP`, its stopper, and the way back down and up again. Keep `C-15`'s west edge and
  `C-17`'s floor free of words and objects for later corners.

### Task 10: `CL-1a`, `CL-1b`, `C-18`

- First test `CL-1b`'s pit lift and its `2c` vault door in a bare room, before shaping rock.
- Prove Home Puzzle #2 start to end with `2` in hand; the vault can't be entered without `UP*`; no
  state leaves the player in the pit; `C-18`'s door climbed both ways with `JUMP NEEDS DOOR`.
- Open `C-01`'s west edge to `C-18` and nothing else there. Prove `2` swapped into `C-01`.

### Task 11: `CL-4a`, `CL-4b`, `CL-4c`

- Open `C-04`'s east crawlway into `CL-4a`. Prove each `COYOTE` gap passes with its count and fails with
  one less; the throw into the overhead slot; the way back from each reset pit; the drop into `C-05`.

### Task 12: `CL-5a`, `CL-5b`

- Add the one-way drop grates into `C-01` and `C-02`, and nothing else there.
- Prove: in through the `ROCK` plug; `NOT` taken at `DOOR` 0; it can't be taken by other `DOOR` sums;
  no state shuts the player in; `NOT` snapped in `C-01` gives flight.

### Task 13: `APEX-1`, `APEX-2`

- Tests first: a wordless fluid material that follows `GRAVITY` and that no sentence about matter or
  springs affects; a beacon that lights once enough fluid rests in either bowl, stays lit, and is part of
  the saved state.
- Prove the beacon lights coming from the NW side and from the NE side, with the words placed in setup.

### Task 14: The whole region

- One route plays a new game from `C-01` through the critical path (Centre doc §5, steps 1–8) to the
  NW ledge.
- Write `docs/superpowers/reports/2026-12-25-centre-region.md` for the director: a picture of each
  room, route results, every change from the docs, every use of bedrock in a corner, and every doubt.
