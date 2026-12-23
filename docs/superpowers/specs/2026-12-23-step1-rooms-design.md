# Step 1 — Room files, loader, walking around (design)

Part of building the Mix and Match engine described in
[01-gdd.md](../../design-docs/01-gdd.md). The engine is built in five steps, one at a
time, each ending in something runnable (decided with the director, option A):

1. **Room files, loader, walking around a loaded world** ← this document
2. Words, snapping, rule parser, button rules
3. Matter rules in C++ (gravity vectors, live material switches, transforms, `HAS`, body gravity)
4. Objects, homing, restart, saves, off-screen pausing
5. Rules panel, rule book, map, camera

## Intent

Settle the level file format now and make the game load and play it, so the director can
start building a level editor in parallel. The editor is a separate **Godot program** (not
the Godot editor) that the director's agents drive from the command line and the director
uses by hand. Every later step is then tested in real rooms built from the region docs.

## Goals

- A room file format that covers **every** word and object kind in the GDD, so the editor
  never chases a moving format, even though most of them only load as placeholders in
  this step.
- A loader that assembles every room in a levels folder into one world.
- A headless check command that validates a levels folder and exits non-zero on errors,
  so agents get feedback without the game or the editor.
- A playable scene: the player spawns at the start entrance, walks and jumps through the
  assembled world, and the camera follows.
- The `noita_engine` addon copied into this repo, building and loading here.

## Non-goals (this step)

- Word snapping, rules, rebinding (step 2). Words appear as static labelled blocks.
- Door/lift/crate/spring behaviour (step 4). They appear as inert placeholders.
- Restart, death, homing, saves (step 4).
- Room-locked camera, rules panel, map (step 5).
- The level editor itself (the director's project).
- Exported-build packaging of the levels folder.

## Anti-goals

- A format that only the game can read. The files are plain text `.tres` plus plain PNG.
  A `.tres` refers to its classes' scripts by path, so any program that reads them needs
  the format folder (below) at the same path; that folder is self-contained so the editor
  can copy it or pull it in as a git submodule.
- Silent load failures. A bad colour, a wrong size or an unknown word must be reported
  with the room id and position, never guessed around.
- Editing the source addon in `AllKindsOfRendering/noita-engine`.

## Constraints

- Godot 4.8 on this machine; the addon targets 4.7 (`compatibility_minimum = "4.7"`).
- The editor is a running Godot program, so it cannot use the Godot editor's import
  pipeline. Room PNGs must be read raw (`Image.load_from_file`), never as imported
  `Texture2D`.
- World size from the GDD: 14×12 screens of 480×270 cells = 6720×3240 cells.
- Room ids and grid positions follow the region docs (`C-07` at screen `(9,3)`).

## Approaches considered

| Choice | Options | Picked |
|---|---|---|
| Build order | A: level format first, then rules, matter, objects, UI · B: all C++ engine work first | **A** (director): editor work can start after step 1; every later rule gets tested in real rooms |
| Room metadata format | JSON sidecar · Godot `.tres` resource | **`.tres`** (director): the editor is a Godot program, so it reads and writes typed resources natively |
| Matter layer | PNG, 1 pixel = 1 cell, exact colour → material | **PNG** (director: "probably based on png") |
| Placing entities | Coordinates in the resource · marker pixels in a second PNG | **Coordinates** (director edits only through their editor) |
| Loading the PNG | Imported `Texture2D` · raw file path + `Image.load_from_file` | **Raw path** (designer call): the editor can't run the import pipeline |
| Room unit | One file per screen · one per room · one whole-world image | **One per room** (designer call): matches the region docs' room ids, restart is per room, agents edit one room at a time |

## The level format

A **levels folder** (default `res://levels/`, any path accepted, including `user://` and
absolute paths) holds:

```
levels/
  .gdignore          the Godot editor leaves this folder alone (no imports)
  world.tres         WorldData: grid, palette, start
  rooms/
    C-07.tres        RoomData
    C-07.png         its matter
    ...
```

Every `.tres` in `rooms/` is a room; there is no room list to keep in sync. A room's
PNG sits next to it with the same name (`C-07.tres` ↔ `C-07.png`), so neither file
refers to the other by path.

### Resource classes (GDScript, `class_name`, all in `res://addons/mm_level/`)

The format classes and the loader live in their own folder, `addons/mm_level/`, that
depends on nothing else: no native addon, no game scripts, no material `.tres` (designer
call, from the builder check). The editor gets the same folder at the same path, whether it
lives in this repo or its own project, so every file one writes the other reads. The
scripts' `.uid` files are committed and never regenerated.

**`WorldData`**
| Field | Type | Meaning |
|---|---|---|
| `grid_size` | `Vector2i` | screens across and down (`14, 12`) |
| `screen_size` | `Vector2i` | cells per screen (`480, 270`) |
| `palette` | `Dictionary[Color, StringName]` | exact RGBA8 colour → material name |
| `start_room` | `StringName` | room id the game starts in |
| `start_entrance` | `StringName` | entrance id in that room |

**`RoomData`**
| Field | Type | Meaning |
|---|---|---|
| `id` | `StringName` | must equal the file name (`C-07`) |
| `screens` | `Rect2i` | grid position and size in screens (`(9,3,1,1)`) |
| `entrances` | `Array[RoomEntrance]` | safe entrance markers (≥ 1 required) |
| `words` | `Array[RoomWord]` | words placed in this room |
| `slots` | `Array[RoomSlot]` | empty anchored sentence slots (`_` in the region docs) |
| `objects` | `Array[RoomObject]` | doors, lifts, crates, springs, lights |

All positions are **room-local cells**, origin at the room's top-left, y down.

**`RoomEntrance`**: `id: StringName`, `pos: Vector2i` (the player's feet).

**`RoomWord`**: `text: StringName`, `pos: Vector2i` (top-left of the 16×8 block),
`anchored: bool`. The placed position is the word's **home** (GDD §3.1), so there is no
separate home field. `text` must be in the vocabulary (GDD §3.5).

**`RoomSlot`**: `pos: Vector2i` (top-left of a 16×8 cell). An empty anchored slot that
accepts any word (as `03-region-centre.md` defines `_`); it is how "locked doors are
anchored sentences missing a word" (GDD §3.1) is authored. Per-slot word filters are left
out (NE and S region docs are unfinished); adding one later is an additive field.

**`RoomObject`** subclasses (one small class each, so the editor's property lists are typed):
| Class | Fields | GDD |
|---|---|---|
| `RoomDoor` | `rect: Rect2i`, `axis: Axis` (H/V), `bolted: bool` | sliding gate on a track |
| `RoomLift` | `rect: Rect2i`, `axis: Axis`, `bolted: bool`, `track: Vector2i` (min, max offset along the axis) | moving platform; its placed position is its home dock |
| `RoomCrate` | `rect: Rect2i`, `material: StringName` | pushable pixel crate |
| `RoomSpring` | `pos: Vector2i`, `emits: StringName` | renewable matter source |
| `RoomLight` | `pos: Vector2i`, `color: Color`, `radius: float` | light (replaces the addon's `@light` marker) |

Door and lift travel limits beyond what's listed are left to step 4, which may add fields.
Object kinds that appear only in unfinished region docs (stoppers, grates, bridges,
latches) are not in the format; if they survive the region redesign, step 4 adds them as
new classes (director's call: additive, never breaking).
Adding a field with a default never breaks old files; renaming or removing one does, and
needs a migration. Defaults are frozen: Godot omits a value equal to its default when saving, so changing a
default silently changes every saved file. Never change a default; add a new field instead.

### The matter PNG

- Size must equal `screens.size × screen_size` exactly.
- Each pixel's RGBA8 colour is looked up in `WorldData.palette`; a colour not in the
  palette is an error.
- **Alpha 0 is air**, whatever its RGB (image tools rewrite the RGB of transparent pixels).
- The palette maps to material names in the game's `PixelMaterialSet`. Step 1 ships the
  materials the GDD names: `bedrock`, `rock`, `sand`, `water`, `ice`, `wood`, `lava`, plus
  the by-products `fire`, `steam`, `smoke` (copied and adjusted from the addon's demo set;
  `bedrock` and `ice` are new).

### World assembly

- The world is one `PixelWorld` in arena mode, sized `grid_size × screen_size`.
- Each room's PNG is stamped at `screens.position × screen_size`.
- Grid screens no room covers are **bedrock**.
- Rooms connect only through their matter: an opening is air touching air across a room
  edge. There is no door or exit metadata in this step.

## Engine changes (in the copied addon)

Verified in the source addon during the builder check: arena mode **evicts** chunks
outside `load_radius` around the follow target and regenerates them from the generator
on return (`PixelWorld::stream_chunks`). With an image-fill generator that would silently
reset every room the player leaves, breaking GDD §5 ("matter persists").

1. **Copy** `AllKindsOfRendering/noita-engine/addons/noita_engine` to
   `res://addons/noita_engine/` (source untouched), build it with its `build.sh` (which
   finds or fetches godot-cpp and box2d), and check it loads in Godot 4.8.
2. **Bulk arena fill from an image.** Stamping ~22M cells with `set_cell` from GDScript is
   too slow. Add one entry point: the arena is filled from a world-sized RGBA `Image` plus a
   colour → material map, through a chunk generator that reads the image (alongside the
   existing `BoxGenerator`). It reuses the existing `PaletteEntry` colour lookup. The exact
   API shape is the builder's call.
3. **Keep the whole arena loaded.** In arena mode, load every chunk at startup and never
   evict. About 5,300 chunks of 64×64: ~175 MB of cells (GDD §12 already budgets this).
   A chunk's texture is created the first time it comes near the camera and is updated only
   while near it, so unexplored and off-screen chunks cost memory but no rendering. Startup fills the whole world once.
4. **Sleep away from the player in arena mode.** The simulator already supports an active
   rectangle where everything outside sleeps and later resumes from where it stopped
   (`Simulator::set_active_rect`), but arena mode never sets one. Use the same active
   rectangle around the follow target in arena mode. This is the GDD §5 "pause, no
   catch-up" behaviour, and it keeps a 6720×3240 world affordable. Only cell simulation
   sleeps; bodies away from the player are left to step 4.

## Game side

- **Loader** (`addons/mm_level/level_loader.gd`): `load_levels(dir, material_names) -> Result` reads
  `world.tres` and every room, validates everything (below), and returns the world data, the
  rooms, the composed world `Image` and a list of errors. It never touches the scene tree,
  and it checks material names against the plain list it's given (the game passes its
  `PixelMaterialSet`'s names), so the editor can use it without the native addon.
- **World scene** (`game/main.tscn`): builds the `PixelWorld` from the loader's result,
  spawns placeholders for words (a labelled 16×8 block, static in this step) and objects
  (an outlined rectangle with its kind), and spawns the player at the start entrance.
- **Player:** the addon's `PixelCharacter` and `CharacterSystem`, used where they sit in
  our copy of the addon (copying them would declare their `class_name`s twice). Walk and a single hard-coded jump; step 2
  replaces the jump with rules. Hitbox 8×16, numbers from the region docs (run 480 c/s,
  gravity 6400 c/s², jump rise 72c).
- **Camera:** a plain `Camera2D` following the player, limits set to the world bounds. Room
  locking is step 5.
- **Command line:** `godot --path . -- --levels <dir>` runs the game on any levels folder,
  so the editor can launch a play-test of what it just saved.

## Validation and the check command

The room format and error list are superseded by [the level editor design](2026-12-23-level-editor-design.md).

`godot --headless --path . --script res://tools/check_levels.gd -- <dir>` runs the
loader and prints one line per problem, then exits `0` if clean and `1` otherwise.

Errors (each names the room id and, where it applies, the cell or field):
- `world.tres` missing or unreadable; a palette entry naming a material not in the set.
- Room file name ≠ `id`; room PNG missing or unreadable; PNG size ≠ room size.
- Pixel colour not in the palette (report the first few per room plus a count).
- Room outside the grid; two rooms overlapping.
- No entrance; entrance, word or object outside the room; entrance inside solid matter
  (its 8×16 box must be air).
- Slot outside the room.
- Empty (null) entry in a room's `entrances`, `words`, `slots` or `objects` (`<id>: empty entry
  in <list>`); unknown object kind (`<id>: unknown object kind`); door, lift or crate with zero
  or negative width or height (`<id>: <kind> at (x,y,w,h) has no size`).
- Word text not in the vocabulary; spring `emits` or crate `material` not a material.
- Start room or start entrance not found.

Warnings (printed, exit code unaffected): a room with no words (GDD pillar 5: every room
holds at least one sentence, but rooms will be built up gradually).

## Testing

- Loader tests on small fixture folders in `tests/levels/` (one good, several each broken
  in one way), run headless, each asserting the exact error.
- A fixture world of 2–3 screens the player can walk across, used for the manual
  play-test and as a smoke test (load, spawn, step the world a few hundred ticks, no errors).
- The addon's own C++ tests stay in the source repo; the copied addon only gets its build
  checked plus a GDScript test for the image-fill entry point.

## Left to the builder

The exact C++ API for the image fill, file layout under `game/`, the placeholder visuals,
how the vocabulary list is stored (a constant is fine), the active-rectangle size, the
fixture rooms' contents, and the colours in the starting palette.
