# Making a level

One room at a time: sketch, roughen, fix, play, look. The region docs in `docs/design-docs/` say what a room must do; when a
room needs other sizes than its doc, change the doc in the same commit.

```
lv() { godot --headless --path . -s res://tools/level.gd -- "$@"; }
```

1. **Sketch.** `new <id> x y w h`, then `sketch <id> <material> blob|poly|rect …` for big simple shapes. The last shape drawn
   wins, so draw water first, then the air above its line, then the banks. `smooth` is bedrock whose edge stays exactly as drawn: use it for
   door frames, shafts and crawlways, and draw it after the rock around it (bedrock painted over it is rough again). Put many commands in a file and run `batch <file>`.
2. **Objects.** `add <id> word|slot|door|lift|spring|light|skylight|beacon|entrance …`. Name what routes will use: `--name Down`.
   Materials: `bedrock`, `rock`, `ice`, `wood`, `sand`, `water`, `lava` (`bedrock_loam` and `bedrock_gravel` come from roughening), and
   `rock_seal`, `ice_seal`, `wood_seal`. A seal looks like its matter bricked or barred and edged with bedrock, and only the sentences
   in the Centre doc's §0.6 open it. They are for `CORE-1`; a plug that `DIG`, heat or any dash may open is plain matter.
   `radiant` is the Apex's fluid: it falls the way `GRAVITY` goes, no other sentence and no other matter touches it, and it is
   heavier than all of them. `beacon` is a light that stays on for good (restarts, deaths and saves keep it) once `enough`
   cells of its `matter` have rested in one of its `bowls` for `rest_time`; its colours and radii are its own fields.
   `skylight` is Celeste's `LightBeam` from Golden Ridge a-01x: wide animated strips of pale light with bloom
   and drifting glow particles. `beam_width` is its width in cells (0 = half the room across, a-01x's proportion),
   `beam_length` is 0 to span the room and start above it like a-01x, `beam_rotation` is in degrees (0 down, 180 up)
   and `strength` scales its alpha.
3. **Roughen.** `roughen <id>` writes the rock and prints each `ISSUE` with a command to try. Redo one part with `--area x y w h
   --amount 0..1`; 0 is the sketch itself. If the shape is wrong, change the sketch instead.
4. **Play.** Routes are `levels/routes/<id>/<name>.txt` (`play help` lists the steps). Write one for each promise in the doc:
   - *through*: the way in to the way out;
   - *solve*: the puzzle as designed;
   - *gate*: every way you can think of to pass without solving it, with `never area` behind the gate;
   - *back out*: from each pit or dead end.

   `play <id>` or `play all`; `--trace` draws the path, `--shots <dir>` saves pictures.
5. **Look** at a picture of the finished room before calling it done.

A gate route only shows that *those* tries fail. Check that it really gets to the gate: end it with `expect near`.

## Openings between rooms

The Centre doc's table of shared openings (§1.1) has the cells and floor of every edge the player crosses. Build to it; a
new number goes into the table and into both rooms in one commit. Open both sides at once, never one: a test fails on an
opening that leads into rock or isn't in the table.

## Preview corners

The path crosses a corner of a room the player can't properly enter yet and comes out in the next room, or back in the
one it left. The camera shows the later room meanwhile.

1. Keep the player out of the rest of the room with the first of these that holds: distance (a drop, a gap, a height); a
   grate, which stops the player, `BLINK` and words but can be seen through; bedrock, as thin as will hold. Say in the
   report why bedrock was needed.
2. Where a loose word can be carried in, use a grate, not distance: a word thrown out of reach doesn't go home by
   itself, only when the player stands still and holds restart longer, which sends all the room's loose words home
   (this room's only, except for what gravity, the jump or the lifts are missing, which comes from any room and out of any
   sentence but not out of the hands: GDD §6).
3. The later room's main prize or lock is in plain view, with no rock in front of it.
4. Crossing at a run takes at least 1.5 seconds, about 190 cells of path.
5. No jump, word or rule is needed to cross, in either direction. Dropping in from above is fine only if the way back is
   open too. The exception is a corner that is part of a climb: a path that leaves and returns through the same edge doubles
   back over itself, so it needs one step up, at most 44 cells like the rest of the climb.
6. It has its own entrance marker, so dying there puts the player back in the corner.
7. The later room's loose words are more than 20 cells from the path: grabbing reaches through grates.
8. A gate route proves the attempts to leave it with every word available by then.
9. A corner reached only by a climb (a bolted `LIFT` or `DOOR` under a global `JUMP NEEDS LIFT`/`JUMP NEEDS DOOR`, as
   `CL-4c`'s column and the planned `C-08`/`C-10` peeks): grate the mouth at the climb's top, since a word carried up
   could be thrown into the room early and lost, and a grate also stops `BLINK`. The peeked room's visible corner must be
   at rest from its first loaded frame: entering the corner briefly wakes that room's simulation, so no draining liquid,
   falling sand, moving crusher or one-shot chemistry may sit in view that could fire or empty before the player truly
   enters. Keep the climb's top hollow free of words and objects.

A corner of a region that isn't built yet is not carved, for the room would show bare rock. Its ground, listed in the region
doc, holds no words or objects, and a climb's top hollow is kept free the same way.

## Words no built room holds

A route's setup can make one: `add <WORD> hands` or `add <WORD> <room>/<slot>`. It is named `<start room>/Added1`
(`Added2`, …) for later steps. Lost, or in hand when the player dies, it goes home to the free spot nearest the
start entrance.

To play such a room yourself, start the normal game from a route. Its setup is done, its steps are not played, and
the controls are yours. Your save is neither read nor written.

```
godot --path . -s res://tools/playtest.gd -- levels/routes/C-04/coyote-three.txt
```

A route made only for this needs no steps after `begin` but one check, such as `expect room C-04`.

## Objects

Every object is a scene: `game/objects/<kind>/<kind>.tscn`, `game/words/word/word.tscn`, `game/words/slot/slot.tscn`. Drag one
into a room (or use `add`); a node with only the script is an error. What you change on the placed node (size, matter, text, track)
is for that one; what you change in the scene is for all of them. The player is `game/player/player.tscn`; the world and the
systems are nodes of `game/main.tscn`, their numbers in the Inspector. Its World is saved disabled so it doesn't run in the editor.

## Sizes that matter

- A word is a 16×16 tile; words in a sentence sit 16 cells apart, across or down.
- A door or lift moves only while the player is in its room, so one that was switched elsewhere starts as they walk in. Don't stand
  it in the doorway, where they stop and are crushed: a Bottom-open gate `28c` tall goes 28 in from the edge (from 26 on it is a step
  too high to walk onto in time; `C-05`, and `C-11` at 48).
- All doors run at the same speed: never set `top_speed` or `accel` on one. To shut a doorway sooner, make it lower. A Top-open gate
  stops a walker once it is lower than the player (16), so its own height counts: in a doorway `17c` high, 12 in from the edge, that is
  from about `0.12 s` on, just before they get there (`C-02`; it is fully shut after about `0.5 s`); in one `18c` high it is a tick too late, and in one `52c` high they are crushed.
  Hang rock from the roof down to the doorway and put the gate's pocket in it. A player who dashes in, or ducks under it while it
  shuts, can still be crushed. A word in hand takes no room.
- Keep the entrance marker clear of a gate.
- All lifts run alike: never set `top_speed` or `accel` on one. If a lift comes down on a player too soon, change the room. Let it stop
  in the air, `17c` or more over the floor below it, and start the ledge beside it `7c` away: the player walks over the gap, and
  standing on the edge isn't under the lift. Nothing to stand on in between, not even a bump of rock (`C-07`).
- Grab reaches 20 cells from the player's centre to the word's. To take a word from below while standing, its bottom edge may be
  at most 20 cells above the floor, and needs 17 so the player fits under it. Ducking lowers the player out of that reach.
- Leave rock away from one side of a slot (best the side the player throws from): boxed in, a word snaps back only from the
  exact cell.
- Loose words never slide: any slope holds them. Where a word must sink or fall, give it a clear drop.
- A word let go where it doesn't fit starts in the nearest free spot, up to 32 cells off, that the player could have moved it
  to: never past a wall, floor, grate (one-way ones from below), door, lift or crate, however thin. With no such spot, as in a
  chimney narrower than a word, it stays in hand. Thrown down with less than a word's height under the feet, it goes beside
  the player. The player and a word they let go of pass through each other until it rests clear of them: it never pushes them,
  and their head or body doesn't hold it up at a slot. Thrown straight down it doesn't hop, and until it rests, or after 2 s,
  nobody can jump or dash off it, so a word in hand adds its 16 cells to a jump, no more. Grabbing still reaches through grates.
- A thin grate as a lid over a hollow lets a word be seen and grabbed without standing in the way (`C-16`'s `UP`). Set it one cell
  below the floor beside it: flush, the player's feet catch on its side. The word's middle must be within 20 of the player's.
- Give a sand spring `rate=60.0`: slower ones have stopped for good after a few seconds, a grain hanging in the source.
- `BLINK` goes 48 cells through at most 16 of matter and crates, on the line through the player's centre, and never lands in a
  crate. So a stopper that must hold against it is 20 thick, and leaves no gap over it that the centre fits through.
- A crate stops at a sill of 3 cells; the player walks over it. Put one behind a stopper that may be pushed one way only.
  Stand it 4 or more in from the room's edge: then nothing moves it from the next room, a thrown word neither.
- A crate can't push a word: one word in front of it stops it, and one under it keeps it 16 cells high. Stand a stopper at
  the very lip it falls from, and let it fall into the open, where lying on a word shuts nothing. A seat or a pit it must fit
  jams.
- Under an anchored word hung 19 above the floor, draw the floor `smooth`: a bump closes the way.
- A word goes home from water once 32 cells of water stand above its own box for 2 seconds. In a pile only the words that deep
  are lost: in a pool 58 deep that is the bottom one, about one every 2.1 seconds, so words thrown in faster pile up.
- A bank the player walks out of the water on must be 45° or flatter, from about 10 cells below the surface. Deeper than that
  2:1 is still walkable, drawn `smooth`. Use it where words are thrown in: a 45° bank catches them too shallow to go home.
- A player who falls into deep water at a run bobs up about 45 cells above it, without a jump.
- `COYOTE IS n` crosses a level gap of about `20n + 8` cells between sheer edges; a sloped far side catches the player sooner.
  A jump that wasn't used still goes off in the air: at the end of the air-walk it adds about 10 cells under a 17-high roof, and in the
  fall past the edge about 60. So lay a `drop` grate exactly 2 cells under the floor over the whole gap: the fall goes through, the
  jump stops at it. One cell under, the player can stand on it.
  Width alone doesn't hold: with 3, a word thrown back at the lip plus the late jump reaches 86, and ducking on the lip's last cells
  plus the late jump 98, while a plain run with 4 ends at 91. Take the jump away with the roof: teeth 4 wide every 16 cells, 16 over
  the floor, pockets 9 to 19 deep between them, the last tooth right before the far bank. A run passes under them, a jump goes up into a pocket.
  So built, gaps of 69, 90 and 109 let 3, 4 and 5 over (`CL-4a`, `CL-4b`; the `thrown-*` and `ducked-*` routes try one count less).
  The walls under the grate lean away, so that no word rests on them, and the pit is 145 deep or more against a pile of 8.
- A pushed crate slides on: give it a chute hardly wider than itself where it must land on a spot.
- A sideways throw carries a word about 125 cells.
- Words are 16-cell steps: solid, and the player can carry them in from other rooms. One cell on an edge holds a word, so it can
  hang 15 cells over it, and a stack can lean out 15 more per word. A height gate must hold for up to 8 words, at every place near
  the gap where a word can rest (launch floor, its edge, banks, ramps, the pool). Getting past it with 9 or more is an accepted
  sequence break, as long as it can't trap the player.
- `DOWN`, `LEFT` or `RIGHT` in a `JUMP IS _` slot takes the jump away, and no restart takes the word out from another room (but a `DOWN`
  goes home with an `UP` that the long restart takes out of another such slot, `C-07/up-in-jump`). So a
  room with such a slot (`C-09`, `C-12`, `C-16`, `C-17`) must not let a player whose jump is gone walk away from the slot to a place they
  can't walk back from. `C-09` has a step on the way out: too high to walk up, also off two words (40), an easy jump, and a
  ramp and a drop on the way back. Put the entrance for that side on the slot's side of the step.
  `C-12` has a pit instead: the slot over its floor, a lip of 40 on the W side, a horn of rock 68 up and the slab over the pit
  on the E side, the room's only entrance in it. `C-16` and `C-17` share one guard: the hole and ramp between them can't be climbed
  W without a jump, and `C-17`'s ramp ends in a basin with a lip of 40.
- A word that can bring a lost jump back has its home inside that guard too: the player can walk from the slot to it, and carry it
  back into the slot, without a jump. The slot's own `UP` is such a word: when a `DOWN` stands in another room, taking `UP` out is
  what takes the jump away, and the long restart sends a lost `UP` home (`C-16/up-lost`). Where the guard is a single room that
  can't be left without a jump (`C-09`, `C-12`), an ordinary restart puts the word back in the slot as well; where it spans two
  rooms, one walk over the edge makes the loss the new start.
- A lost number needs no such guard: while `JUMP` has none, the long restart sends `1*` home from anywhere but the hands, and the
  jump is back wherever the player stands (`C-02/jump-lost`). This goes for a loose word whose home is a slot of a live `JUMP`
  sentence, so not for `UP` or a `NEED` word that starts beside its slot. A `NEED` word, `DOWN` or `UP` that *starts in* a slot of a
  live `JUMP` sentence would come home from any room too. Before placing one, check what that gives away: the word can't be
  lost, but neither can it be left behind elsewhere as part of a solution, and its recall is a way to change a rule from afar.
- A place left only by a lift needs an entrance out of the lift's reach: while `LIFT` isn't above 0, the long restart sends home, from
  anywhere, what holds it down or would raise it at home, and the lift leaves a moment later (`C-07/up-dry-hurry`; only `JUMP IS 2` catches it there, just). A `LIFT`'s own `DOWN*`
  goes home out of another `LIFT IS _` too, and weighs `2` there: its home must be in reach of whoever needs the lift (`C-07/lift-down-own`).
- **Lifted through rock.** No longer: a jump under a low roof stops at the roof, off a word too, and a player whom solid matter
  covers (rock painted over them, water or sand turned solid) comes out only by a way that was open just before: at the place
  itself, a fraction of a cell beside it, else up to 64 cells up, else up to 32 to a side. With no such way they stay in it until the matter goes, or a restart.
  So a roof needs no extra thickness against it. `C-16` and `C-17` are still shaped around the old bug. One case still goes
  through: an entrance that is itself in solid matter puts a respawning player in the nearest free place up to 64 above it,
  whatever is between, so keep entrances out of water and sand that can turn solid under a thin roof.
- No rock may lie in a slot's own cells: nothing reports it, the word just never snaps.
- A slot in the air only snaps a word that passes close by: thrown sideways, from a few cells. Put its far side flush with a wall, and a
  word thrown at the wall stops in it from up to 45 cells away (`C-15`, thrown right).
- Hang a slot 18 above the floor: at 20, the farthest a player reaches, its word comes out only on a few cells.
- A slot between two anchored words is exactly a word wide. A word thrown from the hands right before it goes in from up to 3 cells off its middle
  (`WordSystem._into_slot`), so stand the player right under it, on level floor.
- A word on a door's track wedges the door: it stops there, and nobody has to hold it. A gate that must shut stands where no word fits:
  in a passage that runs down at 45°, 27 high measured upright (a word needs 32), the player walks and a word finds no place over the gate
  (`CL-5a`; four cells of door are enough there). Try it with words thrown in from both sides.
- A shaft the player leaves by must be sheer on the whole way, across the room's edge too: two words side by side caught on a
  bump of 3 cells and stopped it up. Put its one-way grate at the edge, in the lower room, not at the top of the shaft.
- What holds a gate: water at least 48 deep right up to a sheer edge, no bank (it takes a pile's bottom words, so it slows a pile
  and doesn't prevent one); a chimney 14 wide (the player fits, a word doesn't); a one-way `drop` grate across the gap or over a
  pit (words fall through and pile up under it, so for 8 words to stay below it, it must be more than 128 above the floor); and on
  the launch side a neck, 22 high and reaching 16 out past the edge (the player fits, but not on or over a word). Put the way out
  of the water far from the ledge. The Centre doc's §0.7 has the sizes of the step-gap pool.
- A jump that peeks over a room's top edge enters that room for a moment, and falling back enters the lower one again: a restart
  then uses the lower room's entrance nearest the crossing. So a room with a gated entrance near its top edge must not be open to
  a peek. Put no lava, crusher, or crushing door or lift just over an edge where a peek can reach it: a death there respawns in the
  upper room, past the gate.
- Play a gate with 8 words, also thrown in as fast as you can. Give mock-up words a home somewhere else: a word at its home is
  never lost.
- In a gate route, also press jump twice and jump late, in the fall past the edge: a jump not used on the edge still works in the
  air.
- A pool's bank must go at least 16 cells down before it may turn sheer, or a swimmer can't walk out.
