# Step 5: Camera and map (design)

Part of building the Mix and Match engine described in
[01-gdd.md](../../design-docs/01-gdd.md), in five steps (see
[step 1](2026-12-23-step1-rooms-design.md)):

1. Room files, loader, walking around ✅
2. Words, snapping, rule parser, button rules ✅
3. Matter rules in C++ ✅
4. Objects, homing, death, restart, saves, room pause ✅ (plus the player controller rewrite and Celeste dash)
5. **Camera and map** ← this document

Marking: *(director)* = decided with the director in this conversation. *(designer call)* = my
call, open to change. Unmarked = follows from the GDD, earlier steps or a director decision.

## Intent

Finish the engine so the real regions can be built and played end to end. Two things are
missing:

- **The camera** just follows the player, clamped to the world (`main.gd` `build` sets
  `player.camera` limits to the world bounds). The GDD wants Zelda-style room-locked framing,
  so a one-screen puzzle is always fully on screen, plus a way to look ahead.
- **There is no map.** The 箱庭 eureka (GDD §1) needs the player to hold the whole world in
  their head: which rooms they've seen, how the matter lies in them, which sentences stand
  where. The map is the one place that helps with this, and with "rule soup" across 100+ live
  sentences.

The director wants a minimal GUI. Step 2 already ruled out any on-screen rules panel. Here
the director also dropped the separate rule book. **The map is the only rules GUI**, and it
shows sentences one room at a time.

## Goals

- **Room-locked camera** *(director: approach A)*: the camera's limits are the current room's
  bounds. One-screen rooms are fixed, bigger rooms scroll with a dead zone, and crossing into
  a new room glides to the new bounds.
- **Look** *(director)*: hold L or Shift. The camera pans toward the room edge in the held
  direction while the player stands still. On release it eases back.
- **Pause map** *(director)*: Tab or M opens it and pauses the game, and the same keys close it.
  - It shows **the real pixels** of every room you've visited *(director: approach B)*.
  - Your room is **highlighted** (filled bright) *(director)*.
  - The room under the mouse or keyboard selector is **outlined** and shows **the sentences
    you saw in it** in a small box *(director)*.
- **Panning, no zoom** *(director)*: drag with the mouse, or move the selector room to room with
  the arrow keys and the map follows it.
- The map's memory (what you've visited and what you saw) survives quitting.

## Non-goals

- **A rule book or any list of sentences across rooms** *(director)*. No subject filter, no
  word strip.
- **Home glyphs on the map** *(director)*. They stay in the world (step 4's `Homing` glyphs).
- **Legends, hint text and key prompts on the map** *(director)*.
- **Zoom** *(director)*.
- Ring tints on the map *(designer call)*: the real matter already tells the rings apart.
- Markers or notes the player places, fast travel, and a player dot inside the highlighted room.
- Gamepad bindings (none exist yet), title screen, settings menu.
- Room-transition freezes or fixed-length slides (camera approach B, not picked).
- Updating GDD §10 (listed at the end for the director).

## Anti-goals

- **A map that reveals what you haven't seen.** Unvisited rooms and unseen screens are black.
  Sentences you never had on screen don't appear.
- **A rules panel by the back door.** The map never lists sentences from more than one room at
  once.
- **Simulation leaking through pause.** While the map is open, no cell, body, homing timer
  or restart hold advances.
- **A camera that cuts a one-screen puzzle.** In a one-screen room the whole room is always
  in view, except while look is held (and even then the room limits still clamp the view).
- **A slide on respawn, restart or resume.** Gliding only happens when the player walks or
  falls into a new room. Spawning, resuming a save, death respawn and restart snap the camera.

## Constraints

- Godot 4.8. Viewport 480×270, window 1440×810, stretch mode `canvas_items`
  (`project.godot`). The map renders at window resolution so it can be sharper than the game.
- Rooms are whole screens (480×270 cells, level editor design), so a room is never smaller
  than the view and camera limits always fit.
- **The whole world's cells are always in memory** (step 1, "Keep the whole arena loaded").
  Rooms away from the player are only paused (step 4), so their cells are exactly as the
  player left them. The map reads them directly; it needs no snapshots of its own.
- Existing pieces to build on:
  - `RoomTracker.room_entered(id, crossing)`, `RoomTracker.current`;
  - `RoomMap` (`rect`, `room_at`, `ids`, `world_rect`, `neighbours`);
  - `PixelWorld.get_color_at(cell)` (RGBA of a cell's real colour, transparent for air);
  - `WordSystem.rules.sentences` (every parsed sentence, `live` flag, `tiles` indices into
    `WordSystem.tiles()`), `WordSystem` slots;
  - `ObjectSystem.sliders()` (doors and lifts);
  - `Life.state()` / `apply_state()` and `SaveGame` for persistence;
  - the headless test runner `tests/run_tests.gd`.
- Existing keys: WASD/arrows move, Space/Z jump, K/C dash, J/X grab, R/V restart. New InputMap
  actions: `map` (Tab, M) and `look` (L, Shift).

## Approaches considered

**Rules GUI**
| Approach | Verdict |
|---|---|
| A. One pause screen, the map, with sentences on it | **Picked** *(director)*, then cut down: no subject strip, no home glyphs, sentences only for the hovered room |
| B. Rule book list plus a separate map (GDD §10) | Rejected: more GUI, against "minimal" |
| C. Map only, no sentence help | Rejected: nothing against rule soup |

**Camera**
| Approach | Verdict |
|---|---|
| A. Godot `Camera2D`: limits = room rect, `limit_smoothed` + position smoothing for the glide, drag margins for the dead zone, `offset` for look | **Picked** *(director)*. About a dozen lines. The glide eases out and the player keeps moving during it |
| B. Hand-written camera with a fixed-length slide that freezes the player | Rejected: new script plus a freeze state in the freshly tuned controller |

**Map**
| Approach | Verdict |
|---|---|
| A. Flat boxes drawn from `RoomMap` rects | Rejected *(director)* |
| B. A miniature of each visited room's real cells | **Picked** *(director)*. No memory cost (the world is resident). It shows off the simulation |

**Map size:** fixed scale with panning *(director)* over whole-world-fit (too small to read)
and zoom (more to build).

## Design

### Camera

- On `room_entered`, set `player.camera` limits to `map.rect(id)`.
- **Glide:** `position_smoothing_enabled` and `limit_smoothed` on, so a limit change glides
  rather than cuts. Speed *(designer call)*: tune by feel; start near Godot's default 5.
- **Dead zone:** `drag_horizontal_enabled` / `drag_vertical_enabled` with modest margins
  (start at 0.2, tune by feel).
- **Snap, don't glide** on first spawn, resume from save, death respawn and restart: set
  limits, then `reset_smoothing()`. Death and restart don't fire `room_entered`. Hook
  `Player.respawn` for those.
- `main.gd` stops setting the camera limits to the world bounds.

### Look

- Hold `look` + a direction (8 directions from the move keys). The camera `offset` moves
  that way and stops once the view reaches the room edge, so offset is clamped to
  `room rect − view` and release has no dead travel. Release eases the offset back to zero.
  Pan speed *(designer call)*: about one screen per second, tuned by feel.
- **The player stands still while look is held** *(director)*: move, jump, dash and grab input
  are ignored. Look only starts while the player is on a refill surface in the `NORMAL`
  state (`GROUND` from `touching()`), and is ignored mid-air or mid-dash *(designer call: in the air "standing still" can't
  hold, and a frozen mid-air player would be a new mechanic)*. Gravity and pushes still apply.
  If the player is moved off the ground (lift, crusher, door), look ends.
- Restart (hold R/V) and the map key still work while looking.

### Map: opening and pausing

- `map` toggles it. Opening sets `get_tree().paused = true`, and the map node runs with
  `PROCESS_MODE_ALWAYS`. The builder must check (and test) that the native `PixelWorld`
  simulation, bodies, `Homing` fade timers and `Life`'s restart hold all stop under tree
  pause. If the native world keeps stepping, pause it explicitly (`simulating` property).
- It opens centred on your room, with the selector on your room. Its sentence box shows
  straight away.

### Map: what's drawn

- **Scale** *(designer call)*: one map pixel per 3 cells at window resolution (one constant).
  A screen is 160×90 map pixels, the window shows about 9×9 screens, and the world is
  2240×1080 map pixels, about 1.5 windows wide.
- **Unit of discovery = a screen** *(designer call; GDD §10 says "visited screens")*. A screen
  counts as seen once any part of it has been inside the camera view while the player was in
  its room. Unseen screens of a partly explored big room stay black.
- **Pixels:** for each seen screen, sample one cell per map pixel with
  `get_color_at` (centre of each 3×3 block) into an `Image`. Air draws as the world's backdrop
  colour, so seen-but-empty differs from unseen (black). Colours are unlit material colours
  *(designer call: the in-game darkness would hide most of the map)*.
- **Objects** *(designer call)*:
  - **Doors and lifts** need no overlay. They are cells (`ObjectSystem.add_slider` →
    `world.fill_rect`), so the sampled pixels already show them, crumbled or transformed parts
    included.
  - **Crates** are `PixelRigidBody`s. `PixelWorld::tick_world` stamps bodies into the grid and
    removes them within the same tick, so `get_color_at` never sees them. They are drawn over
    the picture as plain rects in their material's colour, at their current position. Crates
    in rooms you've left are paused, so this is also where you left them.
  - **Crushers and grates** are drawn `Node2D`s (`add_crusher` / `add_grate`), not cells.
    They are drawn over the picture as plain rects in their in-game colours. Crushers are
    lethal and grates gate routes, so both are route information.
  - **Words** are not drawn. Their sentences are in the hover box, and a 16×8 word would be
    a 5×3 speck.
- **When pictures update:** a room's picture is (re)rendered when the map opens if the room is
  the current one or was left since the last opening. All other pictures are cached. Paused
  rooms don't change, so a picture made later still shows the room as it was left. After
  loading a save, every visited room is rendered once.
  *ponytail:* GDScript sampling is about 14,400 calls per screen. If opening the map visibly
  hitches (over ~50 ms), add a C++ `PixelWorld.get_image(rect, step)` that does the same
  sampling natively (`cell_rgba` is already there).
- **Highlight:** your room is drawn brightened (a light overlay over its picture) *(director)*.
- **Outline:** the hovered or selected room gets a 2 px white outline *(director)*.
- Both the highlight and the outline cover **only the room's seen screens**, and the outline
  traces their shape *(designer call)*. Otherwise a partly explored room would give away its
  full size, against "unseen screens are black".
- Only visited rooms can be hovered or selected.

### Map: the sentence box

- A small box next to the selected room lists **the sentences you saw in that room, as you
  last saw them** *(director agreed)*:
  - a sentence **glows exactly when it glowed in the world** when last seen, i.e. it was in
    `RuleTable.active` (`glowing_tiles()`) *(designer call)*. Everything else complete is grey:
    inert sentences (GDD §3.3) and sentences cancelled by a `NOT` alike. Three looks, not
    four. Store the active flag per sentence, not the parser's `live`;
  - **incomplete** sentences are grey with `_` for each gap, shown in place *(designer
    call)*. One is a run of words in reading order that contains **at least one anchored word
    (`FixedWord`) and at least one empty slot (`WordSlot`) inside it or at its end**:
    `JUMP NEEDS _ GROUND` (empty NOT slot, C-01), `_ IS HOT`, `CRATE IS _`. This is the
    GDD §3.1 "locked door". Runs of loose words only (the player's own debris) never count.
    Empty slots aren't in the snap links, so the detector reads slot positions as well as the
    link graph. The builder adds it to what the rule parser reports, or derives it beside it.
- **As last seen:** the recorder keeps, per room, the list as it stood when the player last
  left the room. For the current room the box shows the current list. A sentence counts for
  a room if its first tile's position lies in a seen screen of that room.
- A room with no sentences shows no box.

### Map: panning and the selector

- **Mouse:** hover moves the selector to the visited room under the cursor. Dragging with
  the left button pans. Panning is clamped to the world rect.
- **Keys:** the arrow keys (and WASD, being the same actions) move the selector to the
  nearest visited room in that direction, judged by room centres. The map pans (eased) to keep
  the selected room fully in view.

### Map memory and saves

- A recorder node (name is the builder's call) listens to `room_entered` and the camera
  view. It keeps:
  - the set of seen screens (grid coordinates);
  - per room, the last-seen sentence list (text plus live/inert/incomplete).
- Pictures are not saved; they are rebuilt from the resident cells after a load.
- The recorder's data goes into the state `Life.state()` returns and `apply_state()` reads
  (or a sibling entry saved through `SaveGame.save_state`). An old save without it loads with
  an empty map.
- **Restart and death don't rewind the map memory** *(designer call)*: it is the player's
  knowledge, not world state.

## Testing

Headless tests in the existing runner, at least:

- camera limits equal the room rect after crossing; snap (no smoothing) on spawn, resume and
  respawn;
- look clamps at the room edge, freezes input, refuses mid-air;
- the map pause stops cells, bodies, homing and the restart hold;
- seen screens recorded from the camera view; unseen screens and unvisited rooms black;
- the sampled picture matches `get_color_at` at block centres;
- sentence box: live / inert / incomplete, last-seen kept after leaving, current room live;
- selector moves to the right neighbour by direction; hover selects; unvisited rooms are
  unselectable;
- map memory survives a save round-trip; an old save without it loads.

## Left to the builder

Smoothing speed, drag margins, look pan speed, box styling and font, outline and highlight
colours, the recorder's name and file layout, how the incomplete-sentence detection is
built, and whether pictures are one texture per room or one world texture.

## For the director: where this differs from GDD §10

- No rule book. The map's per-room sentence box replaces it.
- No home glyphs on the map (they stay in the world).
- The map shows real pixels, not schematic screens.
- "Live sentences glow" and the matter overlays are unchanged (already built).
