# Level editor: Godot editor plugin + agent command line (design)

Follows [step 1](2026-12-23-step1-rooms-design.md), which settled the level format and left
"the level editor" to the director. This document replaces step 1's plan for a separate
editor program: there is **no standalone editor** (director's call). The editor is a plugin
inside the Godot editor, plus a few GDScript command-line tools for agents.

## Intent

Turn the region docs into real rooms quickly, so steps 2–5 are tested in real rooms rather
than fixtures. Two users:

- **The director, by hand**, inside the Godot editor: drag and resize rooms on the world
  grid, paint materials, and place objects (crates, words, doors…) the native Godot way:
  Add Node, move it in the 2D view, edit it in the Inspector.
- **Agents, from the command line**, like an MCP-style helper: tools that let a model *see*
  a level as text (a character mock-up) and *change* it without touching pixels, because
  LLMs are bad at reading and writing PNGs.

## Goals

- Rooms become Godot scenes, so objects are nodes the director places natively.
- A **World** main-screen tab: the 14×12 grid with every room drawn on it; drag to move,
  drag edges/corners to resize, snapping to whole screens.
- A **material brush** in the normal 2D view when a room scene is open, painting only
  palette colours.
- Command-line tools that print a level as text (character mock-ups), paint matter by
  material name, edit nodes and rooms, and report the loader's errors after every change.
- The game and `check_levels` keep working on the new format.

## Non-goals

- Rebuilding anything the Godot editor already does (director's rule): snapping, running the
  game (F5, which saves first), deleting files (FileSystem dock), editing `world.tres`
  (Inspector), undo for node edits.

- A standalone editor program (dropped).
- Placing or editing nodes through the plugin: that is plain Godot.
- Undo inside the World tab (see "World tab").
- Route or jump checking: that is `designcheck`'s job (working from the region docs).
- Levels folders outside `res://` in the plugin (the command line and the game still
  accept any path).
- Object behaviour (step 4): nodes stay static outlines in the game for now.

## Anti-goals

- Painting a colour that isn't in the palette. The brush offers palette colours and air
  only.
- Losing matter or nodes silently. Shrinking a room that would cut away non-bedrock matter
  asks first (the command line needs `--force`); nodes left outside the room are reported
  as errors, never deleted.
- A command-line write that leaves a room half-changed. A failed command or batch writes
  nothing.
- Tool code that hard-codes room facts (the same rule as `designcheck`): tools read the
  files, nothing else.

## Constraints

- Godot 4.8; the plugin runs in the Godot editor in this repo, next to the `noita_engine`
  native addon, so it may use the game's material set.
- Room PNGs are still read raw with `Image.load_from_file`, never as imported textures.
- World 14×12 screens of 480×270 cells; rooms cover whole screens (director's call).
- Defaults are frozen (step 1): `.tscn` files, like `.tres`, omit values equal to the
  default, so changing an exported default silently changes saved rooms.

## Approaches considered

| Choice | Options | Picked |
|---|---|---|
| Where hand editing happens | Plugin in the Godot editor · separate editor program | **Plugin** (director). Node placement, undo, the Inspector and saving come from Godot |
| Standalone program at all | Keep as a second front end · drop | **Drop** (director) |
| Placing objects | Plugin tool · native Godot nodes | **Native nodes** (director): "placing nodes doesn't need a plugin" |
| Room file | `.tres` resource with arrays · `.tscn` scene with child nodes | **`.tscn`** (director asked for scenes; designer call on the exact shape) |
| Room size unit | Whole screens · any cell rectangle | **Whole screens** (director): keeps the format, the region docs' screen ids and step 5's camera |
| Agent interface | MCP server · headless GDScript tools | **GDScript tools** (director): "just ship a few gdscripts" |

## The format change: rooms are scenes

The levels folder becomes:

```
levels/
  world.tres          unchanged (WorldData)
  rooms/
    C-07.tscn         the room scene
    C-07.png          its matter, unchanged
```

`.gdignore` is removed so the Godot editor can open room scenes. The editor will import
the PNGs; that is harmless (the loader and the plugin read them raw). Setting their import
mode to "keep file" to avoid texture imports is the builder's call.

### Node classes (all in `addons/mm_level/`, replacing the resource classes)

| Class (`class_name`) | Extends | Fields (exported) | Position means |
|---|---|---|---|
| `Room` | `Node2D` | `screens: Rect2i` | scene root; its own position is ignored |
| `RoomEntrance` | `Node2D` | (name is the entrance id) | the player's feet |
| `RoomWord` | `Node2D` | `text: StringName`, `anchored: bool` | top-left of the 16×8 block (its home) |
| `RoomSlot` | `Node2D` | none | top-left of the 16×8 slot |
| `RoomDoor` | `RoomObject` | `size: Vector2i`, `axis`, `bolted` | top-left |
| `RoomLift` | `RoomObject` | `size: Vector2i`, `axis`, `bolted`, `track: Vector2i` | top-left (home dock) |
| `RoomCrate` | `RoomObject` | `size: Vector2i`, `matter: StringName` | top-left |
| `RoomSpring` | `RoomObject` | `emits: StringName` | the source cell |
| `RoomLight` | `RoomObject` | `color: Color`, `radius: float` | the light's centre |

`RoomObject` extends `Node2D` and keeps the `Axis` enum. Field meanings and defaults are
the step 1 ones (`axis = V`, `matter = wood`, `emits = water`, `color = WHITE`,
`radius = 96`), except `rect` becomes position + `size`, and the crate's `material` becomes
`matter` (designer call: `Node2D` already has a built-in `material` property, and GDScript
refuses to redefine it).

Rules (designer calls):

- **The room id is the file name** (`C-07.tscn` → `C-07`). The `id` field goes away, and
  with it the "id does not match the file name" error. The root node is named after the
  id when the tools create a room, but the name is not checked.
- **The entrance id is the node's name** (`w`, `e`), unique within the scene by Godot's
  own rules. `world.tres`'s `start_entrance` names it.
- Format nodes are **direct children** of the `Room` root. Nesting (grouping nodes under a
  folder node) can be allowed later without breaking files.
- A node's `position` is in room-local cells and must be **whole numbers**; rotation and
  scale must be default. Anything else is an error, never rounded. Nodes do **not** snap
  themselves: the director uses Godot's own 2D snapping (grid snap, step 1) when placing them
  (director's call).
- Any child that is not a format class is an error ("unknown node"), so every room stays
  fully readable by the loader.
- `RoomWord.text` is shown as a dropdown of the vocabulary in the Inspector
  (`LevelLoader.VOCABULARY`); the loader still validates it.
- Every format node is `@tool` and draws its own outline and label, in the editor and in
  the game (this replaces `game/placeholder.gd`). `Room` draws its PNG, screen boundaries
  and dimmed neighbours **only in the editor**.

### Loader changes (`addons/mm_level/level_loader.gd`)

- Reads `rooms/*.tscn` instead of `*.tres`; instantiates each scene and reads its nodes.
- Keeps every step 1 check, translated: "empty entry", "unknown object kind" and "id does
  not match" go away; the crate error reads `crate matter '<name>' unknown`; new errors: `<id>: root is not a Room`, `<id>: unknown node '<name>'`,
  `<id>: <name> not on a whole cell`, `<id>: <name> is rotated or scaled`. Object and word
  bounds checks use the node's name in place of its index where the old text had none.
- Still depends on nothing outside `addons/mm_level/` and still takes the material names
  as a plain list.
- Whether `Result` hands back the instantiated room nodes (and who frees them) or plain
  data is the builder's call; the game must end up with the room's nodes in the world
  (below).

### Game changes

- `game/main.gd` adds each room scene's nodes to the world at the room's origin instead of
  building placeholders; `RoomLight` nodes still get a `PixelLight` next to them (the format
  folder cannot use the native addon).
- `game/placeholder.gd` is deleted.
- The two rooms in `levels/rooms/` and the test fixtures (`tests/level_fixture.gd`) are
  converted to scenes; the tests keep asserting exact error texts, updated to the new list.

## The plugin (`addons/mm_level_editor/`)

An `EditorPlugin`, enabled in `project.godot`. It may depend on `addons/mm_level/` and on
the game's material set (`res://game/materials/material_set.tres`, one constant). The levels
folder is fixed at `res://levels`.

### World tab (main screen, next to 2D / 3D / Script)

```
 2D  3D  Script  [World]                                   [Check]
┌──┬──┬──┬──┬──┬──┬──┬──┬──┬──┬──┬──┬──┬──┐
│  │  │  │  │  │  │  │  │  │  │  │  │  │  │
├──┼──┼──┼──┼──┼──┼──┼──┼──┼──┼──┼──┼──┼──┤
│  │  │  │  │  │  │▓C-01▓▓│C-02│  │  │  │  │   ← each room shows its matter shrunk down
├──┼──┼──┼──┼──┼──┼──┼──┼──┼──┼──┼──┼──┼──┤
 ...
 Errors: C-02: entrance 'e' is not in air   ← click to open that room
```

- Rooms are drawn on the grid as thumbnails of their matter, labelled with their id; the
  start entrance is marked. Pan and zoom.
- **Move:** drag a room; it snaps to whole screens. A drop that overlaps another room or
  leaves the grid is refused (shown red while dragging).
- **Resize:** drag an edge or corner; snaps to whole screens. Matter and nodes stay where
  they are **in the world**: growing adds bedrock; growing or shrinking from the left/top
  shifts the PNG and every node's position so nothing moves in the world. Shrinking that
  would cut away non-bedrock matter asks for confirmation. Nodes left outside are kept and
  reported as errors.
- **New room:** click an empty screen, enter an id; creates `<id>.tscn` (a `Room` root
  covering that screen) and `<id>.png` (all bedrock).
- **Open:** double-click a room to open its scene in the 2D view.
- **Delete** is Godot's: delete `<id>.tscn` and `<id>.png` in the FileSystem dock.
- **Play** is Godot's Run (F5): it saves open scenes, then runs the main scene on
  `res://levels`.
- **Check** runs the loader and lists errors and warnings; clicking one opens its room.
  The list also refreshes after every World tab change.
- **Files and open scenes:** before a move or resize, the plugin saves open scenes;
  afterwards it reloads any open scene it changed. Moves write only the `.tscn`; resizes
  write both files.
- **Undo:** none in this tab (moves are reversed by dragging back; shrinking asks first).
  Adding it later through `EditorUndoRedoManager` is the builder's option, not a goal.

### Material brush (2D view, when the edited scene's root is a `Room`)

```
[Air][Rock][Sand][Water][Bedrock]…  |  Brush Rect Line Fill Pick  |  Size: 4
```

- Swatches come from `world.tres`'s palette, plus Air (alpha 0). Changing the palette is
  done by editing `world.tres` in the Inspector.
- Tools: square brush (size 1–64), filled rectangle, line (brush width), flood fill
  (4-connected, exact colour), picker. A modifier key (builder's choice) temporarily picks.
- While a paint tool is active, clicks paint instead of selecting nodes; with no paint tool
  active the 2D view behaves normally.
- Each stroke is one undo step (Ctrl+Z) through `EditorUndoRedoManager`, storing the changed
  rectangle before and after.
- The PNG is written when the scene is saved (`_save_external_data`), and the scene is
  marked unsaved after a stroke.
- The `Room` node draws its matter, screen boundaries inside multi-screen rooms, and the
  neighbouring rooms' matter dimmed past its edges (so openings line up, since rooms
  connect only through air touching air).

## Command-line tools for agents (`tools/`)

Run as `godot --headless --path . -s res://tools/<script>.gd -- <args>`, like
`check_levels.gd` today. The split into scripts is the builder's call; the commands are:

### Seeing a level (print text, change nothing)

- **`world`**: the grid as a character map (one character per screen, rooms by letter with
  a key), the palette with each material's letter, the start, and the current errors and
  warnings.
- **`room <id> [--scale N]`**: the room's screens, every node (name, class, position,
  fields), and a **character mock-up** of its matter at N×N cells per character (default
  8, so one screen is 60×34 characters). One letter per material (legend printed;
  `.` air), with node markers overlaid (`@` entrance, word blocks by their first letter,
  `#` objects, legend printed). How a block of mixed cells picks its character is the
  builder's call, but thin features (1-cell ledges, narrow openings) must be visible at
  the default scale or flagged; `cells` is the exact view.
- **`cells <id> <x> <y> <w> <h>`**: the same mock-up at one character per cell (refuses
  areas larger than about 200×200).
- **`render <id> <out.png> [--scale N]`**: a preview image (matter, node outlines, a light
  grid) that a model can look at. No text in the image (headless Godot cannot render
  fonts into an image); the legend is printed.

### Changing a level

All coordinates are room-local cells; materials are names from the palette, or `air`.

- **Matter:** `paint <id> <material> rect <x> <y> <w> <h>` · `line <x1> <y1> <x2> <y2> <width>`
  · `circle <x> <y> <r>` · `poly <x1> <y1> <x2> <y2> <x3> <y3> …` (ramps) · `fill <x> <y>`.
- **Stamp a mock-up:** `stamp <id> <x> <y> <file> [--scale N]` paints a character block from
  a file using the same letters as `room`'s legend; each character covers N×N cells; a
  space leaves cells unchanged. This is the write side of the mock-up.
- **Nodes:** `add <id> <class> <x> <y> [field=value …] [--name N]` · `set <id> <node> field=value …`
  · `move <id> <node> <x> <y>` · `remove <id> <node>`. Field values use Godot's text
  syntax for vectors and colours (`size=Vector2i(32,16)`).
- **Rooms:** `new <id> <sx> <sy> <sw> <sh>` (screens) · `move-room <id> <sx> <sy>` ·
  `resize <id> <sx> <sy> <sw> <sh> [--force]` (same in-place rule as the World tab; refuses
  to cut non-bedrock matter without `--force`) · `delete <id>` (to the trash).
- **`batch <file>`**: one command per line, applied in memory in order; if any command
  fails, nothing is written.

### Output contract

- Every write prints what changed, then the loader's errors and warnings for the whole
  levels folder, in `check_levels`' `ERROR `/`WARN `/`OK` line format.
- Exit codes: `0` written and clean, `1` command refused (nothing written), `2` written but
  the levels folder has errors.
- Takes the levels folder with `--levels <dir>` (default `res://levels`).
- Writes are not coordinated with an open Godot editor: if the director has unsaved paint in
  a room an agent also changes, the last save wins. Godot prompts to reload scenes changed on
  disk; `Room` reloads its PNG when its scene reloads.

## Testing

- Headless tests (existing runner `tests/run_tests.gd`) for: the loader on scene fixtures
  with every error text; each command-line command on a fixture folder (output and files);
  resize-in-place (PNG shift, node shift, bedrock fill, `--force`); `stamp` parsing; batch
  all-or-nothing.
- Existing game tests (`tests/test_main.gd`) keep passing on converted fixtures.
- The plugin's UI (World tab, brush) is checked by hand; its file operations share code
  with the command line so they are covered by those tests.

## Left to the builder

Script split under `tools/`; the loader's `Result` shape for nodes; the mock-up's
block-to-character rule (within the thin-feature requirement) and the material letters;
World tab and brush visuals; the pick modifier key; PNG import settings; how the plugin and
the tools share code; whether the World tab gains undo.
