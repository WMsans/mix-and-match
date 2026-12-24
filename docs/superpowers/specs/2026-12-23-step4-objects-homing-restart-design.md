# Step 4 — Objects, homing, death, restart, saves, room pause (design)

Part of building the Mix and Match engine described in
[01-gdd.md](../../design-docs/01-gdd.md), in five steps (see
[step 1](2026-12-23-step1-rooms-design.md)):

1. Room files, loader, walking around ✅
2. Words, snapping, rule parser, button rules ✅
3. Matter rules in C++ ✅
4. **Objects, homing, death, restart, saves, room pause** ← this document
5. Rule book, map, camera

Marking: *(director)* = decided with the director in this conversation. *(designer call)* =
my call, open to change. Unmarked = follows from the GDD, region docs or earlier steps.

## Intent

Make every room in the region docs buildable and playable from end to end. After step 3 the
world's matter obeys the rules, but `DOOR`, `LIFT`, `CRATE` and `SPRING` are still inert
outlines, nothing ever goes home, the player can't die, and nothing resets or saves. The home
puzzles ("die in the crusher holding `LEFT*`, it homes and the sump levels") are the heart of
every region (02-world §2.9), and none of them can be played yet.

The region docs also rely on contraptions the level format doesn't have: crushers, stoppers,
grates and spring rates. Step 1 deferred them to step 4 "if they survive the region redesign".
They did, and they come in here *(director: option A)*.

## Goals

- **Objects behave:** doors and lifts slide (eased), crates push and obey `CRATE` sentences,
  springs emit. Every `DOOR`/`LIFT`/`CRATE`/`SPRING` sentence in the region docs does what
  the docs say.
- **Contraptions:** crushers, grates and one-way drop grates are placeable in the level editor
  and work in the game. Stoppers are rock crates (below).
- **Homing:** lost words and the carried word on death go home, re-forming their sentences.
- **Death** by lava, crusher or being crushed, with respawn at the room's safe entrance.
- **Restart** (hold a button) returns the room to its state at entry.
- **Saves:** quitting and coming back resumes at the room you were in.
- **Only the room you're in simulates** *(director)*.
- `JUMP NEEDS DOOR`/`LIFT`/`CRATE`/`SPRING` refill on touch.

## Depends on

- Step 3 as merged: `MatterRules`, `MatterSystem`, per-body gravity, crumble, `HAS`.
- The player controller rewrite ([spec](2026-12-23-player-controller-design.md)) is a work in
  progress by the director. Step 4 touches the player only through small hooks (push
  slowdown, death, riding lifts, refill on objects); the plan must keep those hooks narrow so
  they merge cleanly with the rewrite.

## Non-goals (this step)

- Rule book, map, home glyphs on the map, camera (step 5).
- The second layer (`NOT` on objects beyond what already works, `BLINK` through objects).
- Exported-build packaging, multiple save slots, a title screen.
- Changing the region docs. Where this design differs from them, it's listed at the end for
  the director.

## Anti-goals

- **A soft lock** made by any of this: a word that can't get home, an object stuck so a room
  can't be finished, a save that resumes into a hazard.
- **Rooms that do something while you aren't in them.** If a puzzle works only because of
  off-screen simulation, it's broken (02-world §2.14).
- **Restart or death changing anything outside the current room** other than what homing does.
- **Luck.** A door, lift or spring must behave the same every time from the same state.

## Constraints

- Godot 4.8, the `noita_engine` addon copy in `addons/noita_engine` (C++, Box2D for bodies).
  The source addon in `AllKindsOfRendering/noita-engine` is never edited.
- Level format rules (step 1): additive only. A new field gets a default and that default
  never changes; new object kinds are new classes. Existing rooms keep loading.
- Screen = 480×270 cells; rooms are whole screens (`Room.screens`). Engine chunks are 64×64,
  so room edges don't fall on chunk edges.
- The world is an image arena held whole in memory (`arena_resident`), ~175 MB of cells.
- 60 fps in the play-test rooms.

## Approaches considered

| Choice | Options | Picked |
|---|---|---|
| Scope | A: GDD objects + region-doc contraptions · B: GDD objects only | **A** *(director)*: without crushers and stoppers the home puzzles and crossings can't be built |
| Stoppers | Wordless push block that never falls · rock crate | **Rock crate** *(director)*. One-way-ness comes from level geometry: the player can't pull, so a small step makes a crate pushable one way only |
| Crate material | Crate is only `CRATE` · crate also answers to its material's sentences | **Only `CRATE`** *(director)*: otherwise `ROCK IS SAND` dissolves every rock stopper |
| Resume after quit | Exactly where you stood · room entrance | **Room entrance** *(director)*: reuses the restart snapshot, no mid-simulation save |
| What simulates | Only your room · your room + neighbours · radius (today) | **Only your room** *(director)*: designers know exactly what's live |
| Doors and lifts | A: blocks of cells moved in the grid · B: physics bodies | **A** *(director)*: matter meets them like any wall (water gates, sand on lifts) |
| Door/lift motion | Linear · eased | **Eased, both** *(director)* |
| Saving | Whole-world dump · per-room cell files | **Per-room** *(designer call)*: only the current room changes, so only it (and its border) needs writing |

## Objects

### Doors and lifts

- **What they are:** a rectangle of cells of a new wordless material, `door` or `lift`
  (solid, unburnable, distinct look per kind). They live in the cell grid, so matter, the
  player and words collide with them as terrain *(director: A)*.
- **Direction:** each object kind sums its `X IS dir` sentences into a net vector (GDD §3.4).
  An object moves along its **track axis only**: a vertical-track object uses the y part, a
  horizontal one the x part (02-world §2.8). Net 0 on its axis = it stays where it is, no
  return to home *(decided in the region docs)*. **Bolted** objects never move but still count
  as their noun (for `JUMP NEEDS`, `WEAK`, `HOT`).
- **Travel limits:**
  - Lifts: `track` (min, max offset from the placed position along the axis), as in the format.
  - Doors: new field `RoomDoor.track`, same meaning. Default `(0, 0)` means **no track: slide
    until blocked** *(designer call; keeps existing door files' meaning)*.
- **Motion is eased** *(director)*: when a move starts, the object picks its target (track end,
  or for a trackless door the first cell along its path that blocks it, scanned at start) and
  travels with ease-in-out at a fixed top speed *(builder tunes; region docs assume ~1 screen
  height in about 2 s)*. If the net direction changes mid-move, it re-plans from where it is,
  starting from its current speed. Movement is in whole cells per tick (the grid has no
  sub-cells); the easing decides how many cells per tick.
- **What blocks it:** any solid cell that isn't its own (terrain, ice, `SOLID` matter, another
  door or lift), and crates or words it would pin against something solid (they're
  indestructible: the object stops instead). It stops at the blocker and resumes if the
  blocker goes.
- **What it pushes:** powder and liquid cells in its way are shoved out (the engine's
  `displace_cells`). Bodies in its path (player, words, crates) are carried along if there's
  room beyond them.
- **Riding:** anything resting on top of a lift or door (player, words, crates) moves by the
  same cell step each tick. Things beside or below are pushed, not carried.
- **Crushing:** if the player would be pushed into something solid with no room left, the
  player dies (§Death). The object keeps moving.
- **Sentences:**
  | Sentence | Doors and lifts |
  |---|---|
  | `X IS dir` | moves as above |
  | `X IS WEAK` | crumbles on a thrown-word or dash impact, like `WEAK` matter (step 3): a ragged hole in its cells. A broken object stays broken |
  | `X IS HOT` / `COLD` | its cells are held at that temperature; the simulation does the rest |
  | `X HAS Y` | crumbled cells become Y, like matter |
  | `X IS <matter>` | while it stands, every door (or lift) in the current room becomes cells of that matter, permanently; doors in paused rooms convert when you enter, as step 3 does for matter |
  | `X IS X` | protects from `X IS <matter>` |
  | `DOOR IS LIFT`, `LIFT IS DOOR`, `X IS FLOAT`, `X IS SOLID` | inert: don't glow, do nothing *(designer call: region docs use no object-to-object transforms; objects are always solid and gravity never moves them)* |

### Crates (and stoppers)

- **What they are:** a physics body (`PixelRigidBody`, rotation locked, cell proxies on), a
  rectangle of one material's look (`RoomCrate.matter`) and weight. A crate is **only a
  `CRATE`** *(director)*: matter sentences and chemistry never reach it. A wood crate next to
  lava doesn't burn; `ROCK IS SAND` leaves rock crates alone.
- **Stoppers are rock crates** *(director)*. The level designer makes them one-way with a
  small step or notch: the player can push but never pull. The format needs nothing new.
- **Pushing:** walking into a crate pushes it through physics. **Pushing slows the player a
  little** *(director)*: while the player is walking into a crate and moving it, its run
  speed is reduced (builder tunes; around 60–70% of run speed). The player can't push a crate
  upward except by standing on a lift.
- **Sentences:**
  | Sentence | Crates |
  |---|---|
  | gravity, `CRATE IS dir`, `CRATE IS FLOAT` | steer the crate exactly as step 3 steers words |
  | `CRATE IS HOT` / `COLD` | the crate holds that temperature and heats or cools the cells around it, like `WORD IS HOT`. It never burns away itself: a pushable fire |
  | `CRATE IS WEAK` | a thrown word or a dash hitting it fast enough breaks the whole crate. It leaves nothing, unless `CRATE HAS Y` |
  | `CRATE HAS Y` | a broken crate becomes Y cells filling its rectangle |
  | `CRATE IS <matter>` | while it stands, every crate in the current room becomes cells of that matter filling its rectangle, permanently; crates in paused rooms convert when you enter |
  | `CRATE IS CRATE` | protects from `CRATE IS <matter>` |
  | `CRATE IS NOT SOLID` | player and words pass through crates (same as `WORD IS NOT SOLID`) |
- **Lost crates:** a crate is not a word and has no home. A crate pushed into lava stays there
  (lava doesn't affect crates). A crate can't leave the world (bedrock border).

### Springs

- **Emitting:** a spring creates cells of its material at its position at its **rate**: new
  field `RoomSpring.rate`, cells per second *(director: trickle vs gushing)*. Default 60
  *(designer call)*. A spring whose cell is occupied waits.
- **Sentences:** `SPRING IS <matter>` changes what every spring emits while it stands (two
  transforms alternate cell by cell, the GDD's flicker); `SPRING IS SPRING` protects. Every
  other `SPRING` sentence is inert and doesn't glow *(designer call: a spring is a point, it
  has nothing to move, heat or break)*.
- Springs pause with their room like everything else.

### Crushers *(new kind)*

- `RoomCrusher`: a rectangle (`size`), drawn as a strip of teeth. Placed at the bottom of pits,
  recesses and slopes.
- The player dies when its hitbox overlaps the rectangle. Matter can fill over a crusher: if
  sand buries it, the player standing on the sand no longer overlaps it and is safe (NE SL-2a).
- Words and crates pass through crushers unharmed. A crusher has no word; no rule touches it.

### Grates *(new kind)*

The region docs use "grate" for two things:

- **Mesh grate** (sand grates, floor drains, viewing grates, NE's "crusher grate", "perforated
  catwalk"): matter flows through, bodies don't. `RoomGrate` with `size`; it has **no cells**:
  it's a static collider for bodies only (player, words, crates), so the cell simulation
  passes straight through it. Dashes and thrown words stop on it. `DIG` bores cells, and a
  grate has none, so a digging player is stopped by the collider. Drawn as a mesh over the
  cells. No word; no rule touches it.
- **One-way drop grate** (C-01, C-02): `RoomGrate` with new field `drop = true`. The player
  and words pass through it **downward** (world down) and land on it from below as a ceiling
  *(the region docs' "solid from below")*. Matter passes through as with any grate.
- The engine needs static body colliders, with an optional one-way side for the drop grate
  (Box2D one-way contacts, as in Box2D's one-way platform sample).

## Rules

- `Grammar.fits` changes so that the inert object sentences above don't glow.
- `MatterRules` (or a sibling `ObjectRules`, builder's call) turns the rule table into object
  settings: door and lift net direction, per-kind `WEAK`/`HOT`/`COLD`/`HAS`/transforms, crate
  direction/float/heat/weak/not-solid, spring emission.
- `JUMP NEEDS DOOR`/`LIFT`/`CRATE`/`SPRING`: charges refill while the player touches that
  object (standing on, or against, its cells or body; for a spring, its 8×8 box).

## Only your room simulates *(director)*

- The **current room** is the room whose rectangle holds the player's centre. When the player
  crosses into another room, that room becomes current.
- **Cells:** the simulator runs only the cells inside the current room's rectangle. The
  engine's `Simulator::set_active_rect` today works in whole chunks; it needs a cell-exact
  clip. Cells inside the room may move out into a neighbouring room's cells, where they stop
  (they're paused there) and resume when that room becomes current. That's how C-07's
  overflow reaches C-02. Temperature, burning and transforms follow the same clip.
  Transforms reach a paused room when it becomes current (as step 3 does for paused chunks).
- **Bodies:** words and crates outside the current room are frozen in place (no gravity, no
  motion) until their room becomes current. Carried words move with the player. A body that
  crosses out of the current room **keeps moving for 1 more second, then freezes** where it is
  *(director)*: a word thrown through a doorway lands or nearly lands instead of stopping dead
  at the border. Matter still stops exactly at the room edge. A body that crosses back in
  within that second just keeps going.
- **Objects:** doors, lifts and springs outside the current room don't move or emit. A rule
  changed meanwhile takes effect when you enter (no catch-up).
- **Always global and instant:** the rule table, word homing.

## Homing

- **Home** is the word's placed position and room (step 2 already records `home_room` and
  `home_pos`). A word placed in a slot has that slot as home.
- **Lost:** a loose word is lost when:
  - it touches lava: at once;
  - it has sat **at least 32 cells deep** in liquid, or fully buried in matter (powder or any
    solid cells, including `SOLID` water), for **2 s** *(depth from the centre doc's "≥32c
    depth"; 2 s is a designer call for "several seconds")*;
  - its centre leaves the world rectangle.
- **Never lost** *(designer call, from the region docs: WL-1a★'s home slot is on a lakebed)*:
  a word at its home position, a word in a slot, a word linked to an anchored word, a carried
  word, an anchored word. Loss checks run only in the current room (paused rooms are paused).
- **Going home:** the word fades out over a short beat and pops in at home *(builder tunes;
  under 0.5 s total)*. If it was snapped in a group, it unlinks first; the rest of the group
  stays. Its home room may be paused; homing happens anyway.
- **Occupied home:** the homing word takes its home; whatever word sits there is pushed to the
  nearest free floor spot (GDD §3.1). Powder and liquid cells there are shoved out
  (`displace_cells`); a crate there is pushed aside like any body. A word at home is never
  lost, so homing into a flooded or lava-filled slot can't loop *(designer call)*.
- **Death:** the carried piece goes home at once. A carried group splits and each word goes to
  its own home (GDD §3.1).
- **Rules:** the rule table re-parses as soon as the word lands home, so its sentence's rule is
  back everywhere on that frame.
- **Home marker** *(designer call)*: a faint glyph of the word at its home, visible while the
  word is away. (The map's glyphs are step 5.)

## Death

- **Causes:** the player touches lava, overlaps a crusher, or is crushed by a door or lift.
- **Order:** the carried piece homes, the rule table updates, then the player reappears at the
  room's **respawn point**. The world is otherwise unchanged: no reset (home puzzles depend on
  matter staying as it is). A short fade covers it.
- **Respawn point** *(designer call)*: the room's entrance marker nearest to where the player
  crossed into the room. The same point is used for death, restart and loading a save, so
  the player never resumes mid-air at a border.
- **Unsafe respawn** *(designer call)*: if that marker is in lava, a crusher or solid cells
  (the player flooded it, a door closed over it), the next-nearest safe marker is used. If none
  is safe, death acts as a restart: the room returns to its entry snapshot first.
- **Respawn counts as entering** the room: it takes a new entry snapshot (GDD §6 proposal), so
  a later restart returns here. It's taken only after a safe respawn.

## Restart

- **Input:** hold the restart button (the existing `reload` action becomes this; a hold of
  ~0.5 s, builder tunes).
- **Entry snapshot:** taken each time the player enters a room (crossing in, respawn, loading a
  save): the room's cells, every word and crate inside it (position, links, slot), every door
  and lift in it (position, motion), and the piece the player is carrying.
- **Restore** *(designer call on the edge cases)*:
  - cells written back; doors and lifts put back;
  - **words**: each snapshot word that is in the room now (or in the player's hands) goes back
    to its snapshot position; the carried-in piece returns to the player's hands if still in
    the room (GDD §6). A word that has left the room since (thrown out, or gone home elsewhere)
    stays where it is: restart never undoes a remote switch. A word that arrived after entry
    (homed in) stays where it is;
  - **crates**: every snapshot crate goes back to its snapshot position **wherever it is now**,
    even if pushed into a neighbouring room. Crates have no rules effect, so this is safe, and
    it means a stopper or crate shoved somewhere useless is always recoverable;
  - the player goes to the respawn point; rules re-parse. Rule changes made in other rooms stay.
- **Known gap** *(designer call)*: matter that flowed out into a neighbouring room isn't pulled
  back.

## Saves

- **When** *(designer call)*: on every room entry and on quit. One save slot, in `user://`.
- **What:**
  - **Room cells:** one compressed file per room. Only the current room's cells change (plus
    the border cells of rooms its matter flows into), so on leaving a room the game writes that
    room and its neighbours. The **current room is always saved as its entry snapshot**, not
    its live cells, so a quit mid-puzzle resumes exactly like a restart. Rooms never visited
    have no file and load from the level PNG.
  - **State file:** the current room's entry snapshot (its words, crates, doors, lifts and the
    carried piece as they were at entry), plus every word, crate, door and lift elsewhere at
    its live position, the current room and its respawn point. Each item is stored once: items
    in the entry snapshot aren't stored again live *(designer call)*.
- **Load:** build the world from the levels folder, overlay the saved room files, apply the
  state, re-parse rules, put the player at the saved room's entry point with its entry
  snapshot (= restart state) *(director: resume at the room entrance)*.
- A save from a different version of the levels folder is out of scope; the game may refuse it.

## Engine work (C++)

1. **Cell-exact active rectangle** for the simulator (today: whole chunks).
2. **Copy cells out of a rectangle and write them back** (`PackedByteArray`), for snapshots
   and saves. Writing back marks the chunks dirty for rendering, collision and light.
3. **Freeze a body** (no gravity, no motion, no contacts that move it) and unfreeze it.
4. **Static box colliders for bodies only**, with an optional one-way side, for grates.

Doors, lifts, springs, crushers, crate-to-matter conversion and homing are game scripts built
on existing engine calls (`fill_rect`, `set_cell`, `displace_cells`, `set_temperature_rect`,
`crumble`). If moving door and lift cells from GDScript is too slow at 60 fps, a C++ "move
this rectangle of cells by one" call is the fallback.

## Level format and editor

Additive, per step 1's rules:

| Change | Default |
|---|---|
| New `RoomCrusher` (`size`) | — |
| New `RoomGrate` (`size`, `drop: bool`) | `drop = false` |
| `RoomSpring.rate: float` (cells/s) | 60 |
| `RoomDoor.track: Vector2i` | `(0, 0)` = no track, slide until blocked |
| New materials `door`, `lift` in the material set | — (not paintable; objects make them) |

The loader validates the new kinds (inside the room, non-empty size), `check_levels` and the
mockup tool learn them, and the editor plugin places them like the existing objects.

## Play-test rooms

A `playtest/step4/` levels folder, like steps 2 and 3, with rooms that exercise: a door on a
track and a trackless door holding back water; a lift carrying the player and a crate under
`LIFT IS UP`/`DOWN`; a rock-crate stopper behind a step; a crusher home puzzle (die holding a
word, its sentence re-forms in the next room); a word sinking in deep water and homing; a
sand grate and a one-way drop grate; a trickle and a gushing spring with `SPRING IS LAVA`;
`CRATE IS WEAK` + `CRATE HAS SAND`; restart after flooding a room; quit and resume.

## Testing

Headless tests in `tests/` like the earlier steps, at least:

- door and lift: moves along its axis only, ignores the other axis, stops at net 0, stops at
  its track end and at a blocker, bolted never moves, eased (speed ramps up and down), carries
  a rider, crushing kills the player, a crate it would pin stops it;
- crate: pushed by the player, slows the player, obeys `CRATE IS dir`/`FLOAT`/`HOT`/`WEAK`/
  `HAS`/`IS <matter>`/`IS CRATE`, ignores `ROCK IS SAND`;
- spring: emits at its rate, `SPRING IS LAVA`, `SPRING IS SPRING`, waits when blocked;
- grammar: the inert object sentences don't glow;
- homing: lava, 2 s submerged, buried, out of world, death with a group, occupied home,
  rules re-form the same frame, homing into a paused room;
- death and restart: respawn point, snapshot round trip leaves the room identical, rule
  changes elsewhere survive a restart;
- room pause: cells, bodies, doors and springs outside the current room don't change; matter
  crossing the border stops and resumes;
- saves: save → load gives the same state; unvisited rooms load from PNG;
- engine: cell rect copy/restore round trip, cell-exact active rect, frozen body, one-way
  collider.

## Left to the builder

Exact speeds, easing curve, push slowdown, fade timings, restart hold time, spring default
look, the door/lift/crusher/grate art, save file format and compression, whether object rules
live in `MatterRules` or a new class, how riders are detected, and how the static collider is
exposed in C++.

## For the director: where this differs from the region docs

- **NW-10's stopper is "pushed up from below".** A rock crate falls, so it can't be pushed up.
  The room needs reshaping so the stopper is pushed sideways (or ridden up on a lift).
- **Every `CRATE` sentence now reaches every stopper.** While `CRATE IS WATER` stands, every
  stopper in each room you enter dissolves;
  `CRATE IS WEAK` + a thrown word breaks them; `CRATE IS LEFT` slides them. The region audits
  (02-world §8) need a stopper line.
- **Grates:** "viewing grate", "sand grate", "floor grate" and "crusher grate" are all the
  mesh grate; S's "grated stopper" is an ordinary rock crate *(designer call)*.
