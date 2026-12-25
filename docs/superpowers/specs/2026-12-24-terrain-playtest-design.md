# Natural terrain and agent playtesting (design)

Extends the [level editor and its command line](2026-12-23-level-editor-design.md). Covers two
tools and the first four rooms (`C-01`–`C-04`). The other 108 screens follow region by region,
using what this proves. Marks: *(director)* = decided by the director; everything else is a
designer call, open to change.

## Intent

All regions are designed and the game base works, so the 112 screens can be built. Two things
are missing:

- **Rooms that look like caves.** The demo rooms are flat boxes. They should look as natural as
  Noita *(director)*. The terrain in `roguelike-star` is the counter-example: "still very mechanic".
- **An agent that plays what it builds.** The agent finds and fixes obvious bugs before the
  director sees a room *(director)*, so the director's playtime goes on whether puzzles are fun.

## Goals

- An agent draws a room's cave shape, runs one command, and gets natural rock saved in the room's
  normal PNG.
- The game shows the engine's inside and surface textures on painted rooms, over a cave background.
- An agent writes a route through a room; the command line plays it in the real game with real
  key presses and says what happened.
- `C-01`–`C-04` are playable from start to the ride up to `C-05`, look like the approved test
  image, and have passing routes. Then the work stops for the director to play them.

## Non-goals

- A bot that explores by itself *(director: scripted routes only)*. Shortcuts nobody thought of
  can therefore reach the director.
- Judging fun, clarity or difficulty.
- Procedural levels. Every shape is drawn; only its surface is roughened.
- Looks for NW, NE and S. Each region brings its own materials when it is built.
- New art for doors, words, lifts or the player.
- Re-crusting rock that is dug, broken or converted during play.

## Anti-goals

- **Boxes with rough edges.** Test version 1 kept the doc's straight layout and still looked
  mechanical. If a sketch is rectangles, the room fails whatever the roughening does.
- **Loose floating chunks.** None by default *(director: "no / minimal")*. Only a few, placed by
  hand, away from jumps and words. Hanging rock is attached to a wall or ceiling.
- **Roughening that quietly breaks a puzzle.** In the test it snapped a bridge and wore down a pit
  rim until the water drained out.
- **A playtest that cheats.** After a route starts, nothing may move the player or change rules
  except key presses.
- **Losing hand edits.** Re-roughening never silently overwrites brush work.
- **Forgetting a known problem.** `roughen` saves a flawed room, so it must say so every time.

## Approaches considered

| Choice | Options | Picked |
|---|---|---|
| How natural | Surface only · natural with exact puzzle spots · natural everywhere, sizes retuned | **Natural everywhere** *(director)* |
| Look | Three rendered versions of `C-02` | **Version 3, minus floating chunks** *(director)* |
| Making terrain | A. Sketch, then roughen into the PNG: the editor shows the real ground and the brush still works · B. Roughen when the game loads: simple files, but the editor and game disagree · C. Agent paints every pixel: slow, and the look drifts between rooms | **A** *(director)* |
| Playtesting | A. Scripted routes: prove a room can be solved, but only test what the agent thought of · B. Exploring bot: finds shortcuts, can't solve word puzzles · C. Both | **A** *(director)* |
| Order | Everything at once · tools, then four rooms, then a stop | **Tools, `C-01`–`C-04`, stop** *(director)* |

## Terrain

### The look (from the approved test)

![Approved look; ignore its floating chunks and orange glows](2026-12-24-terrain-look.png)

- **Shapes:** domed ceilings of different heights, rolling floors, necks, overhangs, rock arches.
  Lumps 6–20 cells wide do most of the work; fine noise does little. Busy stretches alternate
  with calm ones.
- **Inside:** dark slate with sparse dots, and swirling olive veins of a second rock.
- **Surface:** a speckled gold crust 2–6 cells thick along every edge.
- **Undersides:** patches of loose blue-grey gravel under ceilings and overhangs.
- **Background:** dark cave wall with cracked boulders, darker hollows with hanging teeth, and a
  few old timber frames. Always clearly darker than real ground, so it never reads as solid.

### Materials

- `bedrock` gains an inside and a surface texture. Two new materials, `bedrock_loam` (veins) and
  `bedrock_gravel` (undersides), join the set and the palette.
- All three have no word, so no rule touches them (`02-world.md` §2.12). Code that treats
  `bedrock` specially must treat all three alike; today that includes blink
  (`game/player.gd:1023`).
- Puzzle `rock`, `wood` and `ice` keep looks that can't be mistaken for bedrock.

### Engine changes

1. **Surface texture on painted worlds.** The engine draws the surface texture on cells flagged
   as crust, but only generated worlds set the flag. Painted worlds must set it when they load,
   for every solid material that has a surface texture. `CrustPass` may be reused if it matches
   the approved look; otherwise use distance to open space plus noise.
2. **No visible texture repeat.** Textures are 16×16 and picked by position, so sparse dots
   repeat every 16 cells. Materials need an option to pick their texture pixel at random per
   cell. The three bedrocks use it; patterned textures such as planks don't.

### Sketch files

- A room may have `rooms/<id>.sketch.png`: same size and palette as the room, drawn with flat
  shapes. It is the source; `rooms/<id>.png` stays what the game loads.
- One extra colour, **`smooth`**, allowed in sketches only and not in `world.tres`'s palette, means "bedrock whose edge stays exactly as drawn".
  Use it only where roughness breaks something, such as a door's frame.
- The room's `.png` format, the loader's checks and the brush don't change. `resize`,
  `delete` and the World tab carry the room's extra files along.

### Commands (added to `tools/level.gd`)

- `sketch <id> <material|smooth|air> <shape…>`: like `paint`, but on the sketch, which starts as
  solid bedrock. All `paint` shapes, plus `blob <x1> <y1> <x2> <y2> <x3> <y3> …`: a closed smooth
  curve through the points. `paint` gets `blob` too.
- `roughen <id> [--force]`: sketch → room PNG and background. The same sketch, settings and room
  position always give the same result. Works in `batch`.
  - **It always writes the rock, even when something is wrong, and lists the issues**
    *(director)*. See "What `roughen` checks".
  - If the PNG has changed since the last `roughen`, it refuses and says so. `--force` overrides.
  - A room with an existing PNG but no sketch also needs `--force`.
- `roughen <id> --area <x> <y> <w> <h> [--amount <0..1>] [--seed <n>]`: redo one part only
  *(director)*. `--amount` is how rough (0 = as sketched, 1 = normal); `--seed` tries different
  bumps. The rest of the room, hand edits included, stays as it is, and the new part blends into
  it at the edges. It needs `--force` only if there are hand edits inside the area.
- `roughen <id> --check`: list the room's current issues without changing anything, for use after
  a fix by brush or `paint`.
- Area settings are kept in a small text file, `rooms/<id>.roughen`, so a later full `roughen`
  applies them again instead of bringing the old problem back. It also holds what is needed to
  notice hand edits.
- `room`, `cells` and `render` take `--sketch` to show the sketch instead.

### What `roughen` checks

It aims for all of these, then checks the result:

1. **Openings line up.** Roughness fades to nothing at the room's edge, so neighbours match if
   their sketches match.
2. **Floors stay walkable.** Where the sketch's floor could be walked, no bump is taller than the
   player's 3-cell step.
3. **Thin parts survive.** Bridges, hanging rock and rims narrower than about 16 cells get bumps
   but no bites.
4. **Objects fit.** Entrances, words, slots, doors with their whole track, lifts with their whole
   track, crates, crushers and grates keep the air or solid cells the sketch gives them.
5. **Places stay connected or separate** as drawn, measured for a player-sized box.
6. **Liquid stays level and held.** Liquid and sand fill the rough hollow up to the drawn top
   line, and can't drain anywhere the sketch doesn't let it.
7. **`wood` keeps straight, built edges.** `rock` and `ice` are roughened.

Each miss is an **issue**: what broke, the rectangle in room cells, and a ready-to-run `--area`
command for it. For example (wording is the builder's):

```
ISSUE C-02: water can drain over the pit's rim at (318,160,24,14)
  try: roughen C-02 --area 306 148 48 38 --amount 0.4
```

- The room is saved, and the exit code is `2` (written, with errors), as for other commands.
- The agent then fixes it: redo the area gentler or with another seed, change the sketch there, or
  touch it up with `paint`.
- Issues never block the game from loading the room. They do block calling it finished: a room goes
  to the director with none left, or with each one named and explained in the report.

### Background

`roughen` also writes `rooms/<id>.back.png`, drawn behind the room. Its pattern follows world
position, so neighbouring rooms join without a seam. `move-room` and `resize` rebuild it; rooms without one show today's
plain backdrop.

### Light

The demo is almost black. Raise the ambient light so ground, words and exits are readable
everywhere without a light source, then add `RoomLight`s for mood. The approved images are the
target for overall brightness; their orange glows were placeholders.

## Playtesting

### Routes

A route is a text file, `levels/routes/<room id>/<name>.txt`: one step per line, `#` comments.
Exact spelling is the builder's; the steps are:

| Kind | Steps |
|---|---|
| Setup (only before `begin`) | start room and entrance · put a loose word in a slot or in the player's hands · change to a crate, door or lift position |
| Moves | walk to x, or until blocked · jump, short or full, with a direction · dash · duck · climb · look · grab the nearest word, or a named one · throw in a direction · set down · hold restart · raw keys for a number of ticks |
| Waits | a number of ticks · until on the ground · until a sentence is live or gone · until a word is home · until a door or lift stops |
| Checks | in a room · near a point · sentence live or not · word in a slot, home or in hand · door or lift position · material at a cell · number of deaths |
| Never | from here to the end, the player must not enter a room or area |
| Picture | save a screenshot |

- Setup exists because rooms are played in many rule states. It uses the game's own placing
  functions, then lets the world settle.
- After `begin`, steps only press and release real input actions. A step such as "walk to x"
  reads the player's position to decide when to let go; it never sets it.
- Every step has a time limit. A stuck step fails; it doesn't hang.

### Commands

- `play <route file | room id | all> [--trace] [--shots <dir>]`
- It runs the real `main.tscn` without a window, as fast as it can, with no save file.
- For each route it prints `PASS`, or `FAIL` with the step, tick, player position, live
  sentences and the last few seconds of movement. Exit code is non-zero on any failure.
- `--trace` prints the room's character map with the player's path on it.
- `--shots` needs real drawing, so it runs in an off-screen window (`xvfb-run` on Linux). Without
  one, it says pictures were skipped and still plays the route.
- `all` runs routes in several processes at once, a few at a time so the machine stays usable.
- The same route must give the same result every time. If the threaded simulation prevents that,
  `play` runs the simulation on one thread.

### What every room needs

1. **Through:** each open exit is reached from each entrance that should lead to it.
2. **Solve:** the puzzle, in the state the player first meets it.
3. **Gate:** for each gate, the solution's moves without the needed words must *never* reach the
   other side. Include the obvious tricks: best jump, dash and coyote time available by then.
4. **Back out:** from every place the player can get to with the words available there, a way out
   without restarting.

Gates prove only the attempts written down. Reports must say "these attempts failed", never "no
shortcut exists".

### Sizes

The region docs' measurements are targets; the finished rock decides *(director)*. When a room
needs a different size to look natural or play well, change it, keep the gate working, and update
the region doc in the same commit.

### The working loop

A short guide, `docs/level-authoring.md`, tells any agent the loop: read the room's doc row and
its neighbours → sketch → place objects → `roughen` → fix its issues
area by area → look at a screenshot → write routes → fix
until they pass → rerun the neighbours' routes → report. Word blocks are solid, so leave
room to walk past them. The report has a screenshot per
room, the routes and their results, every change from the doc, and anything that felt doubtful.

## The first rooms

- `C-01` `(6,6)`, `C-02` `(7,6)`, `C-03` `(8,6)`, `C-04` `(9,6)`, as specified in
  [the Centre doc](../../design-docs/03-region-centre.md). They **replace the two demo rooms**
  in `levels/`; tests that open those rooms are updated.
- **Stand-ins.** Doors and lifts add up sentences from the whole world, so these rooms need
  sentences from rooms that don't exist yet. Stand-in rooms sit at their real grid places, solid
  except for the loose words' own cells and a hidden entrance the loader requires:

  | Stand-in | Holds | Total it supplies |
  |---|---|---|
  | `CL-1a` | `DOOR IS UP`; crossed `LIFT IS UP*` ×2 | `DOOR` +1, `LIFT` +2 |
  | `C-06` | crossed `LIFT IS UP*` ×2 | `LIFT` +2 |
  | `CL-1b` | crossed `LIFT IS DOWN` ×2 | `LIFT` −2 |
  | `CORE-2` | `GRAVITY IS DOWN` | gravity |
  | `C-05` | `LIFT IS DOWN`; real landing, stone stopper and return chute top | `LIFT` −1 |

  With `C-02` (`DOOR` −2) and `C-04` (`LIFT` −2) this gives the doc's starting state: `DOOR` −1,
  `LIFT` −1. Each stand-in is replaced when its room is built.
- **Exits to unbuilt places** end in plain rock at the room's edge. `C-02`'s stair pit must be
  climbable, since the player can fall into it now.
- **Check early:** `C-04`'s lift rides up into `C-05`, but only the room the player is in
  simulates. Prove that the ride works across the room edge before shaping either room.
- `C-02` is built first, being the approved test room.
- The game starts on `res://levels` instead of `res://playtest/step2`. `--levels` still
  plays the old test rooms.

**Done when:** a new game goes from `C-01` to the `C-05` landing by route and by hand; each room
has the four kinds of route where they apply; all tests pass; and the report is ready. Then stop
for the director to play.

## Testing

- `roughen`: each check gets a small room that breaks it, including the snapped bridge and the
  drained pit from the test; the issue names the right place and the room is still written.
  `--area` changes nothing outside its rectangle, and a later full `roughen` keeps its settings.
  Same input gives same output. Refusal after hand edits.
- Engine: painted worlds get crust on edges and not inside; a save and load keeps it.
- Blink stops at all three bedrocks.
- `play`: a route that passes, one that fails with the right step, one that times out, one
  that breaks a `never`; three runs of one route agree.
- Existing tests keep passing. `play all` stays separate from the unit tests, so those stay fast.

## Left to the builder

Noise recipe and numbers; texture art; route spelling; layout of the `.roughen` file; where
the terrain code lives (it must be shared by the command line and the editor plugin, without
the game depending on either); how many routes run at once; ambient level. The test's
throwaway generator is kept, untracked, in `.superpowers/brainstorm/terrain-spike/`: use it for the
recipe, not as finished code.
