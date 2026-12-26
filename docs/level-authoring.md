# Making a level

One room at a time: sketch, roughen, fix, play, look. The region docs in `docs/design-docs/` say what a room must do; when a
room needs other sizes than its doc, change the doc in the same commit.

```
lv() { godot --headless --path . -s res://tools/level.gd -- "$@"; }
```

1. **Sketch.** `new <id> x y w h`, then `sketch <id> <material> blob|poly|rect …` for big simple shapes. The last shape drawn
   wins, so draw water first, then the air above its line, then the banks. `smooth` is bedrock whose edge stays exactly as drawn: use it for
   door frames, shafts and crawlways, and draw it after the rock around it (bedrock painted over it is rough again). Put many commands in a file and run `batch <file>`.
2. **Objects.** `add <id> word|slot|door|lift|spring|entrance …`. Name what routes will use: `--name Down`.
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
- Grab reaches 20 cells from the player's centre to the word's. To take a word from below while standing, its bottom edge may be
  at most 20 cells above the floor, and needs 17 so the player fits under it. Ducking lowers the player out of that reach.
- Leave rock away from one side of a slot (best the side the player throws from): boxed in, a word snaps back only from the
  exact cell.
- Loose words never slide: any slope holds them. Where a word must sink or fall, give it a clear drop.
- A word goes home from water once 32 cells of water stand above it for 2 seconds.
- A bank the player walks out of the water on must be 45° or flatter, from about 10 cells below the surface.
- A player who falls into deep water at a run bobs up about 45 cells above it, without a jump.
- `COYOTE IS n` crosses a level gap of about `20n + 8` cells between sheer edges; a sloped far side catches the player sooner.
- A pushed crate slides on: give it a chute hardly wider than itself where it must land on a spot.
- A sideways throw carries a word about 125 cells.
