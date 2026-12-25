# Object scenes

Approved by Jeremy 2026-12-25.

**Why:** objects are scripts that build themselves at runtime, so a developer can't open and edit them in Godot.

**Goal:** every game object is a saved scene in its own folder, its parts are nodes, and its tunable numbers are
in the Inspector. The object placed in a room is the object that runs.

## Approaches
- **One scene (picked):** rooms hold the real objects. Touches the loader, level tools and saved rooms.
- **Two scenes:** stand-ins stay and the game swaps in a saved scene. Smaller, but it still spawns and
  leaves two things to edit per object.

## Design
- Folders: `game/objects/{crate,door,lift,spring,crusher,grate,light,entrance}/`, `game/words/{word,slot}/`,
  `game/player/`, each with scene and script.
- Sprites, shapes, lights and tunables live in the scene. Size, matter and word text are per-placement
  settings that update live in the editor.
- `main.tscn` holds the player, world, camera, fade, map screen and systems. Scripts only wire them and load rooms.
- Existing rooms, playtest ones included, are converted keeping names, positions and settings. The level tools
  place the same scenes.
- Runtime creation only for what can't exist beforehand: rooms, crates restored on restart, joints between
  snapped words, map list lines, home glyphs. Visible ones are instances of saved scenes.

## Constraints
- Doors and lifts remain cells of the simulated world: they can crumble and melt, so the slab is no sprite.
- Gameplay stays identical: the suite and recorded routes give the same results before and after.
- Jeremy's uncommitted edits are built on and stay uncommitted.
- Styling values keep their present numbers. No custom editor snapping or panels.

## Left to the builder
Script names, class merging, how a body with a centred origin sits in rooms that store top-left positions.
