# Centre region: 29 rooms and preview corners (design)

Builds the rest of [the Centre doc](../../design-docs/03-region-centre.md) with the tools from
[natural terrain and playtesting](2026-12-24-terrain-playtest-design.md). Marks: *(director)* =
decided by the director; everything else is a designer call, open to change.

## Intent

The whole world should be playable, so the puzzles can be judged by playing them. It is built
region by region, and the director plays each region before the next starts *(director)*. Centre
is first. The player should also catch sight of places they will only reach much later, and
wonder how to get there *(director)*.

## Goals

- `C-05`–`C-18`, `CL-1a`–`CL-5b`, `CORE-1`–`2` and `APEX-1`–`2` built, looking like `C-01`–`C-04`.
- The Centre doc's critical path (§5, steps 1–8) is playable from a new game, up to the NW ledge.
- Preview corners as described below.
- Every room has passing routes: through, solve, gate and back out, where they apply.

## Non-goals

- NW, NE and S rooms. Exits to them end in rock.
- New mechanics only those regions need: crate dispensers, sand you can walk through, rideable words.
- An ending sequence. The Apex beacon lights and stays lit; nothing else happens yet.
- Reworking `C-01`–`C-04`, which the director has played and tuned. The only changes there are the
  openings the finished region needs: `C-01`'s west edge (to `C-18`) and drop grate from `CL-5a`,
  `C-02`'s ceiling grate from `CL-5b`, `C-04`'s east crawlway to `CL-4a`, and the way back in
  `C-04` (done, see below). Nothing else in them moves.
- Turning saves back on. `game/main.gd` clears the save at every launch for now, and stays so.

## Anti-goals

- **A preview that reads as a wall.** Too much solid bedrock kills the eureka *(director)*. It
  must look like a place you could almost step into.
- **A preview that is a shortcut**, or that swallows a word the player needs.
- **Boxes with rough edges**, and the other anti-goals of the terrain design.
- **Moving a puzzle's sizes without checking its gate.**

## Approaches

| Choice | Options | Picked |
|---|---|---|
| When to stop | After each region · all 104 rooms at once · smaller batches | **After each region** *(director)* |
| Order in Centre | By puzzle group: linked rooms are proved together; a late group may change an early one · whole region rough, then finished: finds region-wide faults first, but works on every room twice · several agents at once: fastest, but they collide on shared doors, lifts, edges and docs | **By puzzle group, in walking order** *(director)* |
| Previews | Viewing grates between rooms, as in the docs: the camera locks to one room, so they show nothing · the path crosses a corner of the later room | **Corners** *(director)* |
| Sealing a corner | Solid bedrock: safest, looks closed · distance and grates: open, needs gate routes | **Minimal bedrock** *(director)* |

## Preview corners

![The director's drawing: the blue area is the corner](2026-12-25-preview-corner.png)

The path leaves a room, crosses the corner of a room the player can't properly enter yet, and
comes out in the next one. Where the grid has no such diagonal, it may cross two later rooms side
by side, or dip into one and come back to the room it left. In the corner, the camera locks to the later room and shows all of it.
This needs no camera change.

### Rules

1. **Open first.** Keep the player out of the rest of the room with the first of these that holds:
   1. distance: a drop, a gap or a height;
   2. a grate, which stops the player and words but can be seen through;
   3. bedrock, as thin as will hold, only where the first two fail. Say why in the report.
2. **Use a grate, not distance, where a loose word can be carried in.** A word thrown out of reach
   doesn't go home by itself, so it could end the game.
3. The later room's main prize or lock is in plain view, with no rock in front of it.
4. Crossing at a run takes at least 1.5 seconds (about 190 cells of path).
5. No jump, word or rule is needed to cross, in either direction. Dropping in from above is fine
   only if the way back is also open.
6. It has its own entrance marker, so dying there puts the player back in the corner.
7. The later room's loose words are more than 20 cells from the path: grabbing reaches through grates.
8. A gate route proves the attempts to leave it with every word available by then.

`BLINK` ignores grates today. It will refuse to cross one, as it does bedrock; otherwise it would
skip the Core's seals. `01-gdd.md` §3.6 changes to match.

### In Centre

- **The Core, from the window loop.** The way between `CL-3a` and `CL-3b` dips through the top
  corners of `CORE-2` and `CORE-1` where the two rooms meet, as a grated catwalk hung over the
  vault. It shows `GRAVITY IS DOWN` in one room and the three seals in the other. This replaces
  the floor grates of `CL-3a` and `CL-3b`.
- **`IS`, from `C-06`.** The climb to `C-07` swings west through the east edge of `CL-2b`, which
  shows the loose `IS`. The player carries `UP*` here for Home Puzzle #1, so rule 2 applies. The path comes back into
  `C-06`, which counts as entering it again: check that restarting there still leaves the puzzle
  solvable.

### Later regions

Carved when the region is built, because an unbuilt room shows bare rock. Until then the Centre
rooms have an ordinary path, and the ground where the corner will go holds no words or objects.

| Region | Path | Corner of |
|---|---|---|
| S | `C-17` → `C-18` | `S-14`, then `S-15` |
| NW | `C-15`, out through its west edge and back | `NW-16` |
| NE | `C-08` → `C-09` | `NE-04`, then `SL-3a` |
| NE | the top of `C-08`'s bolted pillar | `NE-04` (reached by the climb, so rule 5 doesn't apply; grated) |
| NE | the top of `C-10`'s bolted column | `SL-3c` (reached by the climb, so rule 5 doesn't apply; grated) |
| NE | the top of `CL-4c`'s pillar | `NE-16` (reached by the climb, so rule 5 doesn't apply; grated) |

NW is not between `C-12` and `C-13`: a jump-free path there would reach the drop into NW without
`JUMP IS 2`.

These replace the cross-region viewing grates of `C-09`, `C-13` and `CL-4c`. `C-08`, `C-10` and
`CL-4c` keep their bolted lifts as **climb peeks**: `JUMP NEEDS LIFT` is global, so one discovery
(`C-18`'s `JUMP NEEDS DOOR`, the first `JUMP NEEDS _` sentence built) turns every bolted `LIFT`
column into a climb, and their tops look into `NE-04`, `SL-3c` and `NE-16` (grate the mouth so a
carried word can't be thrown early; each future corner must rest stable because entering it wakes
that room's simulation). `C-13`'s bolted lift and `CORE-1`'s bolted door are cut; they only
repeated the climb lesson. All `JUMP NEEDS _` frames in `C-08`, `C-10`, `C-13` and `CORE-1` are
removed (pure connector/foreshadowing rooms may hold no local sentence); `C-07` keeps an empty
frame for NW's `WATER`, `C-18` holds `DOOR`, and `CL-4c` keeps the one extra `LIFT` frame.
`C-11`'s Apex skylight stays as light only.
NW, NE and S get corners inside their own rings by the same rules.

## Build order

**0. Groundwork**
- Two of the 23 routes failed: `C-03/coyote-two` and `C-04/stopper`. Find out why. `C-04/stopper` is
  fixed. For `C-03`,
  fix the route if it is out of date; if the room no longer keeps its doc's promise, make the
  smallest change to the room and report it.
- Put all 29 rooms in the world with their openings agreed with their neighbours, and their
  standing sentences. This replaces the solid stand-ins, and `DOOR` and `LIFT` must still start
  at −1.

**Then, each group finished before the next:**

| Group | Rooms | Proved by |
|---|---|---|
| 1 | `C-05`–`C-08`, `CL-2a`, `CL-2b` | Home Puzzle #1; `IS` reached with `JUMP IS 2`; the `CL-2b` corner |
| 2 | `C-09`–`C-11`, `CL-3a`, `CL-3b`, `CORE-1`, `CORE-2` | The `DOOR` flip; the Core corner; seals; weightless walk to `CL-2b` |
| 3 | `C-12`–`C-17` | The drop from `C-13` onto `C-14`'s NW ledge; the chimney |
| 4 | `C-18`, `CL-1a`, `CL-1b` | Home Puzzle #2; the circuit closed into `C-01` with `2` |
| 5 | `CL-4a`–`CL-4c` | The `COYOTE` trial, up to `COYOTE 5` |
| 6 | `CL-5a`, `CL-5b` | `NOT` taken at `DOOR` 0, then used in `C-01` |
| 7 | `APEX-1`, `APEX-2` | The beacon lit from the NW side and from the NE side |

After each group, every earlier route runs again. If a group forces a change in an earlier room,
the change and its reason go in the report.

## Rooms that need words from elsewhere

Their routes place those words during setup, before play begins: `WEAK`, `WATER`, `HOT` and the
rest for the Core seals and `C-01`'s `ROCK` plug (the way into `CL-5a`), `SOLID` for `C-07`'s NE
ledge, `LEFT` and `RIGHT` for the Apex. After setup, only key presses.

Two small tools come before group 2, because neither exists:
- A route setup step that adds a word no room holds yet. Today `put` only moves existing words.
- A way to run a route's setup in the normal game and then hand over the controls, so the director
  can play these rooms too.

## New for the Apex

- The **wordless fluid** is a new liquid material that follows `GRAVITY` and has no word, so no
  sentence about water, springs or anything else affects it.
- The **beacon** lights when enough fluid rests in either bowl. It uses the existing light
  object, and the lit state is part of the saved state (checked by a test, since
  saves are off in play).

## `C-04`'s way back (done)

The stopper used to land against a wall where the player could not pull it out, and removing its
ledge left no way back up. Now a pit in the floor catches the stopper for good, and a fixed ledge
makes the climb, so the way back never depends on where the stopper lies. *(The director asked for
steps, as long as the room can be beaten.)*

## Constraints

- `03-region-centre.md` says what each room must do. Its sizes are targets: when a room needs
  another size, the doc changes in the same commit. The preview corners, the dropped grates and
  the grid map are changed there too.
- Falling sand blocks the player for now, so `C-06`'s sand chute stands beside the path, never across it.
- `C-06`, `C-07` and `CL-1b` have linked lifts and water across room edges, and only the player's
  room runs. Test those crossings before shaping the rock around them.
- Use the working loop in `docs/level-authoring.md`. Add the preview-corner rules to it.

## Done when

- A route plays a new game from `C-01` through the critical path to the NW ledge.
- All rooms have their routes, `play all` passes, and the test suite passes.
- No `roughen` issue is left, or each one left is named and explained.
- The report is ready: a picture of each room, route results, every change from the doc, every
  use of bedrock in a corner, and anything that felt doubtful. Reports say "these attempts failed",
  never "no shortcut exists".

Then stop for the director to play.

## Left to the builder

Cave shapes, exact corner positions, which wall or floor each grate replaces, the fluid's look,
how full a bowl must be, and room and route names.
