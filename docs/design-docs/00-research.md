# 00 — Research: Metroidvania × Zelda dungeon × Noita sim × Baba rules

Phase 1 research for *Mix and Match* (working title). Everything after this file is design;
this one is reference: what the genres do, what our engine can and can't do today, and the
design tensions that fall out of combining them.

---

## 1. Metroidvania anatomy

**Structure.** One contiguous world cut into rooms on a grid. Progress is gated by *locks*
(a ledge too high, a gap too wide, a door of a color) opened by *keys* (abilities, items,
or knowledge). The player sees locks long before they hold the key, remembers them, and
comes back: the "aha, *that's* what that was for" is the genre's core payoff.

**Key types, in order of how "thinky" they are**
| Key | Example | Notes for us |
|---|---|---|
| Item/ability | Morph ball, double jump, dash | Classic. Our rule blocks *are* these, but removable and recombinable. |
| World state | Drain the water, raise a bridge | Zelda's dungeon tool. Our main gate type. |
| Knowledge | Outer Wilds, Tunic, Fez, Animal Well's secrets | "You could always do this, you just didn't know." Fits rule-combos perfectly. |
| Movement tech | Celeste/Hollow Knight skill gates | We want few of these: puzzle, not execution, is the bottleneck. |

**Map.** Super Metroid / SotN: strict grid, one cell per screen. Hollow Knight: a looser
grid that "cheats" (rooms stretched so neighbours don't overlap, "98% pure" per Ari Gibson)
and earned maps (buy the area map from Cornifer). Animal Well: a single fixed-size well, every
screen exactly one cell, which makes the map itself a puzzle-solving tool. **For a 箱庭
dungeon game a strict one-screen-per-cell map is the strongest choice**: the player must be
able to reason "the switch room is two screens above the locked door."

**Pacing tools.** Save rooms (also safe, rule-reset zones), shortcuts that loop back to a hub
(Hollow Knight's one-way doors opened from the far side), foreshadowing rooms that preview the
next area's look, and "visible but unreachable" items behind glass.

**No-combat metroidvanias to study:** *Animal Well* (Billy Basso; no combat, tools are toys
with several uses each, secrets layered three deep), *Toodee and Topdee*, *Fez*,
*Islands of Insight* (open-world puzzles), *Rain World* (sim-driven world, mostly avoidance).
Animal Well is the closest existing proof that a metroidvania with *only* puzzle-platforming
works and sells.

## 2. Camera

Itay Keren's *Scroll Back* (GDC 2015) is the reference taxonomy. The relevant techniques:

- **Position-locking** — camera centred on player. Bad for puzzles (screen never settles).
- **Camera-window / dead zone** — player moves freely inside a box; camera moves only when
  pushed. Standard for platformers.
- **Lerp smoothing** — camera eases toward its target instead of snapping.
- **Platform snapping** — vertical camera only re-anchors when the player lands.
- **Region anchors / room locking** — camera clamped to the current room's bounds;
  Hollow Knight, Celeste, Metroid. Zelda (ALttP/LA) uses full **screen transitions**: the
  camera scrolls one whole screen when you cross an edge and is fixed otherwise.
- **Manual peek** — hold a button to look ahead/down (Hollow Knight's look-down).

**Recommendation to carry into the GDD:** room-locked camera. Single-screen rooms are fixed
(Zelda feel: the whole puzzle is visible); larger rooms scroll with a dead zone + lerp, clamped
to room bounds; crossing a door does a short Zelda-style slide. Puzzle readability beats
cinematic motion. Godot's `Camera2D.limit_*`, `position_smoothing`, and drag margins cover
all of this natively; no addon needed.

Noita's own camera is free-follow with mild smoothing; fine for a roguelite, wrong for a
puzzle box.

## 3. Zelda dungeon design (the 箱庭 part)

Mark Brown's *Boss Keys* series is the reference analysis (one episode per Zelda game, with
dependency-graph diagrams of every dungeon). Brown's framing, carried through his Majora's Mask
and Twilight Princess episodes: dungeons as "massive interconnected pieces of architecture",
not strings of rooms. GMTK also names the **puzzle box dungeon** (a dungeon that physically
changes or morphs as you progress) and **hub and spoke** (a central room you revisit after
every change).

### 3.1 Core vocabulary
- **Dungeon item**: found mid-dungeon, re-contextualises rooms you already passed.
  Our equivalent: a new rule word.
- **Small keys / big key**: a dependency graph the player solves by exploring.
- **Map & compass**: give the player the shape of the problem.
- **Backtracking with shortcuts**: each solved section opens a fast way back to the hub.

### 3.2 The central problem: one global switch, different effects per room

The crystal-switch tradition is *global*: one hit, every peg block in the dungeon flips
(ALttP, LA, the Oracles; the wiring is always dungeon-wide). Zelda almost never scopes a
switch to a region. Instead it makes **one global state read differently in each room**.
The techniques, from simplest to most structural:

| # | Technique | Zelda example | How the global state becomes local | Our version |
|---|---|---|---|---|
| T1 | **Geometry filter** | Crystal switches (ALttP/LA/Oracles) | The flip is global, but only rooms *containing* pegs change. The designer places pegs where the flip should matter. | A rule only matters where its subject exists. `WATER IS LAVA` changes only rooms with water. |
| T2 | **Threshold / elevation band** | OoT Water Temple: three water heights set from three Triforce switches | One number, but each room sits at a different height, so each is flooded, half-flooded or dry. Same room, three shapes. | Liquid level, or a rule like `SAND IS FLOAT`: rooms above/below the line differ. |
| T3 | **Orientation filter** | MM Great Bay Temple: reversing the central waterwheel's flow (red/yellow switches) turns every tunnel into an inflow or an outflow; *flow direction decides which doorways are passable* | Global direction; each corridor's own orientation decides whether that's help or wall. | `GRAVITY IS LEFT`: left-facing shafts become drops, right-facing become climbs, horizontal corridors become wells. |
| T4 | **Inversion** | MM Stone Tower Temple: flip the *entire temple* upside down; ceilings become floors; a good run flips it only once | The whole dungeon has two readings, designed together. | `GRAVITY IS UP` for player and matter. Every room must be designed for both. |
| T5 | **Shared structure, cross-floor effect** | MM Snowhead Temple: a vast central pillar raised or lowered (Goron pound / punch) "simultaneously blocking and opening routes on higher floors" | One object spans every floor; its state is one variable, its effect differs per floor. | A central column of sand/water/rule-block that every floor touches. |
| T6 | **Sealing / disconnection** | Snowhead's pillar again; doors that seal with state | The global change matters locally because it **cuts a connection**: a region stops being reachable (or stops leaking) in one state. | Your suggestion: the rule cuts the link between a region and the rest. E.g. `ICE IS SOLID` freezes a waterfall that was the only way between two wings. |
| T7 | **Tilt / rotate the whole dungeon** | BotW Divine Beasts: map-controlled tilt/rotation; platforms and loose objects slide; "a wall becomes a floor". Critique: Medoh's limited 45° tilt made it predictable (good for reading, weak for surprise) | Global transform; only loose things and geometry with the right shape react. | Gravity rules on a sim world do this for free: every loose pixel slides. |
| T8 | **Permanent structural change by a carried object** | LA Eagle's Tower: carry an iron ball to smash four pillars on 2F; 4F collapses onto 3F ("The riddle is solved when the pillars fall!"). A ball dropped into a hole respawns on its pedestal | One-way, irreversible, but planned; the dungeon has a "before" and "after". The respawning ball is exactly our indestructible-block rule. | Thrown rule blocks as Eagle's Tower balls; sim-driven collapses (`ROCK IS SAND` drops a ceiling). |
| T9 | **Local field carried through the dungeon** | SS Lanayru Mining Facility: timeshift stones turn their surroundings to the past; early ones affect a room and stop at the door; later ones ride in mine carts and affect a small sphere that moves with the cart | The only common *regional* state in Zelda, and it's a moving bubble, not a zone. | A late-game twist word (`… IS HERE`) that scopes a rule to a carried block. Not the default. |
| T10 | **Multiple entrances through the overworld** | ALttP Skull Woods: figure out which overworld entrance leads where; Turtle Rock exits onto an empty-looking ledge that guards a heart piece | The dungeon is split into disconnected pieces; the *overworld* is the corridor between them. | Metroidvania-native: dungeon sections linked through the world map. |
| T11 | **Two-layer world** | ALttP Light/Dark World, Oracle of Ages past/present | Same geometry, two states, travel between them at fixed points. | A rule that is toggled by location instead of by sentence. |

### 3.2b Case study: Tower of Hera (ALttP, dungeon 3) — the reference dungeon

Sources: Wikibooks floor-by-floor guide, Pixel Guides, Insectoid's walkthrough, Zelda Dungeon
wiki (floor maps were images and not read; floor placement of two rooms differs between
guides).

**Shape.** Six stacked floors (1F–6F), *entered on 2F* (stairs left go down, stairs right go
up). Roughly 5–6 room-units in total against Ganon's Tower's ~23 (forum estimate): one of the
smallest dungeons in the game, and one of the best remembered.

| Floor | What's there |
|---|---|
| 6F | Moldorm on a perch ringed by pits; falling off drops you back down and resets the fight |
| 5F | Fire-bar room, **star tiles**, holes, stairs to 6F. Step a star to open a lone pit; **drop from its north edge** to land in front of the big chest on 4F. Top-left hole falls "a long way down" to a sealed fairy room with a warp back up |
| 4F | One room: compass chest, big chest (Moon Pearl) on an isolated ledge unreachable on foot; star tiles change which floor surrounds it |
| 3F | Three gimmick rooms: crystal switch + holes; star tile + blue/orange blocks + Big-Key door; crystal switch + fence |
| 2F | Entrance foyer with crystal switch, map, locked door, magic-tile room, worm room |
| 1F | Small key behind orange blocks; torch room: light four torches, big key chest appears |

**Route.** 2F → down to 1F for the key → back up, map → torch room on 1F/2F for the big key
→ up through 3F → 4F (compass; see the big chest, can't reach it) → 5F → star tile, drop
from the right edge → 4F big chest (Moon Pearl) → back up → 6F boss.

**Why it is classic — the lessons:**
1. **Tiny footprint, dense reuse.** Few rooms, each passed several times in different states.
   The dungeon's size is in its *states*, not its square metres.
2. **Two toggle devices, two scopes.** Crystal switches are *global* (every blue/orange block
   flips). Star tiles are *per floor* (they reshuffle that floor's holes). Global and local
   state are different objects with different looks.
3. **State carries between floors.** "Remember to hit the switch back to blue, or you won't be
   able to move freely through the 2nd floor." The player must plan *what state to leave
   behind* when changing floors: the 箱庭 thought in its purest form.
4. **Positional falling.** Holes (pitfalls debut here) drop you one floor down *at the same
   spot*. Where you step off decides where you land: from the north edge you reach the big
   chest; from the wrong side you land on live star tiles that reshuffle the holes and can
   strand you.
5. **Up is the puzzle, down is the shortcut.** You climb by solving; you descend by falling.
   Falls are the dungeon's fast travel and its secret routes ("others deliberately jump into the
   pits to land in places they could reach no other way").
6. **See it before you reach it.** The big chest sits on 4F in plain view on an island; the
   solution is on the floor above.
7. **Failure is a fall, not a death.** Falling off Moldorm's perch drops you a floor and
   resets the fight. Cheap, legible, and on-theme.

**What we take and what we don't (decided).** Take: dense reuse, global sentence as crystal
switch, state carried between rooms, positional falling, see-before-reach, falling as
progression (dropping in at the right spot is often the *forward* move, not only a shortcut).
Do **not** take star tiles: nothing toggles because the player stepped somewhere. Mis-walking
is never punished; every state change is a deliberate act (a sentence, a throw, a
destruction).

**Translation to a side-view platformer with rule words.** In side view, "floors" are
vertically stacked screens and a hole in the floor drops you to the screen below *at the same
x*: positional falling is native. With gravity words it generalises: under `GRAVITY IS LEFT`
a hole in a *wall* drops you into the screen to the left, at the same y. Crystal switch ≈ a
global sentence (one word swapped flips every room); star tile ≈ local matter changes in one
room (`ROCK IS SAND` opening holes where that rock is). "Hit the switch back to blue before
you go up" ≈ "which rules do I leave standing when I leave this room."

### 3.2c Animal Well's world arrangement

Official wiki: 16×16 screens, **edges wrap around** like Pac-Man. A central area (egg room,
beacon room, well shaft) from which "all other areas of the map can be accessed"; the map
divides roughly into four quadrants matching the four flames; filling all four beacons opens
the final area. Content is layered (flames → eggs/bunnies → community-scale secrets), each
layer re-reading the same rooms.

**Destruction as gating (our addition).** Zelda's cracked wall + bomb becomes any sim
process that removes matter: fire burns wood, acid eats rock, lava melts ice, water erodes
sand, a word turns rock into powder. The "crack" must be readable from its material.

### 3.3 Anti-patterns (what critics flag)
- **"Stick, not carrot"** (OoT Water Temple): the global change is a chore when the player
  must return to a fixed spot to change it and can't see what it did. Make the switch cheap to
  re-flip and the consequence visible from where you flip it.
- **Aimless searching** (Snowhead critique): when solving "feels as much about searching for
  the right path as figuring out an underlying logic," the state change is too hard to read.
- **The theme isn't the mechanic** (Water Temple): water was a gimmick outside the level
  switch. Our rules must touch every room's design, not a few setpieces.
- **Linear in disguise** (Turtle Rock criticism): "one straight line to the end." State
  changes should create real choices of route.

### 3.4 Pattern we want
A dungeon is a few loops around a hub (T5's pillar room is the model). Rules are global;
which rooms they *affect* is a level-design choice made through T1–T7, and the strongest tool
is T6: a rule that changes the dungeon's connectivity. The player maps the dungeon twice
(state A, state B) and the solution is a path that crosses between states. The current state
must be readable at a glance (crystal pegs are coloured for exactly this reason).

## 4. Rule-based puzzle design (Baba Is You and kin)

- **Baba Is You** (Arvi Teikari / Hempuli): rules are physical word tiles in the level;
  forming a sentence makes it true. Started as a Nordic Game Jam 2017 entry (theme "Not
  There"). Influences he cites: Snakebird, Braid, Stephen's Sausage Roll. 200+ puzzles.
  Key traits: grid-based, deterministic, **unlimited undo**, every level is a small closed box,
  each level teaches or twists *one* idea.
- **Patrick's Parabox**, **Stephen's Sausage Roll**: same "small rule set, deep consequences"
  school; also grid, deterministic, undo.
- **Outer Wilds / Tunic / Fez / Animal Well**: knowledge as key; the world never changes,
  you do.

**Baba's vocabulary (second pass; Baba wiki property list + esolangs):**
- *Nouns are objects* (BABA, ROCK, WALL, FLAG …) plus special nouns: `TEXT` (all words),
  `ALL`, `EMPTY` (every empty tile), `LEVEL`, `GROUP`.
- *`X IS property`* adds behaviour; *`X IS noun`* transforms every X into that noun
  (`ROCK IS FLAG`); transformed objects keep none of their old traits; `X IS X` protects X
  from transformation; `REVERT` undoes one.
- *Directions:* `UP/DOWN/LEFT/RIGHT` set an object's **facing**; `MOVE`, `AUTO`, `SHIFT`
  act along facing; `FALL`, `NUDGE`, `LOCKED` come in four directional forms (fall until
  blocked / move one tile / can't move that way). Directions apply to **every** object.
- *Movement:* `YOU` (control), `PUSH`, `PULL`, `STOP`, `STILL`, `MOVE`, `SHIFT`, `SWAP`,
  `TELE`, `FLOAT` (ignores and is ignored by non-floaters), `PHANTOM`.
- *Destruction:* `DEFEAT`, `HOT`/`MELT`, `OPEN`/`SHUT`, `SINK`, `WEAK`, `BOOM`, `SAFE`;
  `HAS` (destroyed X leaves Y), `MAKE` (X emits Y), `MORE` (copies itself).
- *Rule parsing:* left→right and top→bottom; one word can belong to a horizontal and a
  vertical sentence; the rule table is re-derived after every action.

**What we took (decided):** directions on every subject (folding facing + FALL into
`X IS dir`); noun transforms applied to the player's buttons as **rebinding**
(`JUMP IS DIG`); object nouns (`DOOR`, `LIFT`, `CRATE`, `SPRING`, `WORD`) so rooms carry
local sentences; `HAS` for destruction; `FLOAT`; `X IS X` protection; crossing sentences.
**Not taken (for now):** `YOU` (control transfer), `MAKE`, `MORE`, `TELE`, conditions
(`ON`, `NEAR`, `FACING`): powerful, but each multiplies the rule soup a global world
already risks. Candidates for the second layer.

**Echoes of Wisdom (multiplicative design):** reviews describe its puzzles as built from a
toolkit where the same echo behaves differently by where it's used, and rooms admit several
approaches. We want a *little* of this: a small vocabulary where every new word makes new
solutions in old rooms, not an open sandbox.

**What carries over:** words as objects, sentences as rules, one-idea-per-puzzle teaching
discipline, the "break the rules" aha.
**What does not:** grid, determinism, undo, closed levels. Our game drops all four. That is
the main design risk (§8).

## 5. Noita (visual and simulation reference)

Petri Purho / Nolla Games, GDC 2019 *Exploring the Tech and Design of Noita*:
every pixel is simulated; world split into 64×64 chunks each with a dirty rect so static areas
cost nothing; chunks updated in a checkerboard so four passes run in parallel; destructible
rigid bodies are made of pixels and re-stamped into the grid.

**Visual traits worth taking:** low internal resolution (our engine renders at 480×270,
stretched ×3), per-pixel material texture and shade jitter, emissive materials (lava, fire)
that light the world, bloom, darkness outside light. Fluids that read instantly by colour and
motion. The look *is* the simulation: the player reads the rules from how matter moves.

**What we drop:** procedural world, permadeath, wand-building, enemies, chaos as the default.

## 6. Movement feel (Celeste and friends)

Maddy Thorson's game-feel thread (2020) lists the forgiveness tricks; "I don't think we
invented any of these":
coyote time (~5 frames), jump buffering, halved gravity at the jump apex, corner correction
on ceilings, momentum carry from moving platforms, wall-jump detection ~2 px from the wall.

**This is directly our rule vocabulary.** Every one of these tuning numbers is a candidate
rule word: `COYOTE IS LONG`, `JUMP IS 3`, `JUMP NEEDS NOTHING` (= jump from mid-air),
`DASH IS FAR`, `GRAVITY IS LEFT`. The player edits what designers normally hide.

## 7. Godot techniques

- **KoBeWi's Metroidvania System (MetSys)**: map-first workflow (draw the cell grid, then make
  a scene per room), map viewer, per-pixel discovery, room instance borders in the editor.
  Godot 4.2+. Worth trying for the map/room bookkeeping; we may outgrow it if rooms are
  pixel-sim regions instead of scenes (see §8).
- **Camera2D** limits, drag margins and position smoothing cover the room-locked camera.
- **Rooms as PNGs**: the noita-engine already has `PixelRoom` (a PNG) + `PixelRoomPalette`
  (exact RGBA → material name, plus `@keep`, `@light`, `@body`). Painting levels in Aseprite
  and loading them as material maps is a working pipeline today.
- **Resources (`.tres`)** for rule definitions: same pattern the engine uses for materials
  and reactions.

## 8. noita-engine: what it gives us, what it lacks

Source: `AllKindsOfRendering/noita-engine/addons/noita_engine` (Godot 4.7 GDExtension, C++ core,
Box2D for bodies).

**Gives us**
- `PixelWorld` with an **arena mode** (fixed `Rect2i`, default 1024×512 cells) besides the
  streaming procedural generator. A hand-built dungeon fits arena mode.
- Materials as data (`PixelMaterial`: class Solid/Powder/Liquid/Gas, density, temperature,
  ignition, burn, phase changes, lifetime/decay, emission, collision) and reactions as data
  (`PixelReaction`: a + b → a_into + b_into, probability, temperature range).
- `PixelRigidBody`: pixel bodies stamped into the grid, collide with terrain, Box2D physics.
  Rule blocks can be these.
- `PixelCharacter` / `CharacterSystem` in **GDScript** on batched grid queries: floor, wall,
  ceiling, submerged fraction, which liquid. Player-movement rules (jumps, coyote, dash)
  are pure GDScript: cheap to make rule-driven.
- Lighting (radiance cascades, emission, bloom), particles, explosions, `raycast`,
  `fill_rect`/`fill_circle`/`set_cell` for scripted world edits.
- Perf headroom: M1 world bench at 8.4 ms/frame with ~96 bodies and 43 characters.

**Lacks (engine work needed if the design wants it)**
1. **Cell gravity is hard-coded down** (`movement.cpp`: powders/liquids step `+y`, gas `−y`).
   `GRAVITY IS LEFT` for sand and water needs a gravity vector in the mover, ideally per
   region.
2. **Material set, body gravity and arena are read once in `_ready`.** Live rules like
   `WATER IS HOT` or `SAND IS FLOAT` need a runtime table recompile (the compile path exists;
   swapping it live and re-mapping cells does not).
3. **No per-region rules.** Everything is global per `PixelWorld`. *Decided: rules are
   global (see §3.2), so this is not needed.*
4. **No save/restore of world state.** Backtracking through a persistent simulated dungeon
   needs room snapshots (cells + bodies), or rooms that reset on re-entry.

## 9. Design tensions this combination creates

These are the questions the GDD has to answer; each has precedent on both sides.

1. **Chaos vs. solvability.** *Decided: persistent world, see 6.* Zelda/Baba puzzles are deterministic; falling sand is not.
   A thrown rule block can sink in lava or get buried in sand; a flooded room can stay
   flooded. Options: room reset on exit/death, rule blocks that respawn at their pedestal,
   rewind (Braid), or embracing it with multiple valid solutions (BotW/TotK chemistry).
2. **What makes a sentence.** *Decided: words snap magnetically when they touch in a line; a
   snapped sentence is live anywhere; designers anchor some words in place.* Baba snaps words on a grid. Free-flying physics blocks need a
   rule for "these three blocks form a sentence": sockets/altars, magnetic snapping,
   or proximity chains.
3. **Scope of a rule.** *Decided: global.* Local effect comes from level design (§3.2).
4. **Who a rule applies to.** Player only (`JUMP IS 3`), matter (`WATER IS SAND`), or both
   (`GRAVITY IS LEFT` for everything). Player-only rules are cheap; matter rules need §8
   engine work.
5. **Action vs. thinking.** Throwing blocks mid-platforming is the hook, but if execution
   gates progress the puzzle audience bounces. Animal Well and Toodee/Topdee keep execution
   light; Celeste-tier execution belongs in optional rooms.
6. **Persistence across the dungeon.** *Decided: the world persists (no room reset).*
   Rule blocks are indestructible and respawn at their pedestal; puzzle resources come from
   renewable sources; anything the player can make permanent, the player can undo.
7. **Permanent progression.** *Decided: knowledge and world state only (Animal Well / Outer
   Wilds). No inventory, no player upgrades. Words live in the world; new words found,
   shortcuts opened and world changes made are the only progress.*
8. **World structure.** *Decided: the whole game is one giant interconnected dungeon (Animal
   Well model). Every rule ripples through the entire world.*

---

## Sources

- Noita GDC 2019, Petri Purho — https://gdcvault.com/play/1025695/Exploring-the-Tech-and-Design ;
  summary https://80.lv/articles/noita-a-game-based-on-falling-sand-simulation/ ;
  HN thread with timestamps https://news.ycombinator.com/item?id=31309616
- Itay Keren, *Scroll Back* — https://www.gamedeveloper.com/design/scroll-back-the-theory-and-practice-of-cameras-in-side-scrollers ;
  full doc https://docs.google.com/document/d/1iNSQIyNpVGHeak6isbP6AHdHD50gs8MNXF1GCf08efg/pub ;
  GMTK https://gmtk.substack.com/p/how-to-make-a-good-2d-camera
- Mark Brown, *Boss Keys* (ALttP, LA, ALBW episodes) — https://amara.org/v/C3BF5 ,
  https://kotaku.com/a-look-at-how-zelda-dungeons-are-designed-1787085981
- Hollow Knight world design — https://pcgamer.com/how-to-design-a-great-metroidvania-map ,
  https://gamedeveloper.com/design/how-the-i-hollow-knight-i-devs-mapped-out-their-metroidvania- ,
  https://gmtk.substack.com/p/the-world-design-of-hollow-knight
- Animal Well — https://thinkygames.com/features/interview-how-animal-well-is-using-secrets-and-mysteries-to-be-a-different-kind-of-metroidvania/ ,
  https://www.timeextension.com/features/best-of-2024-the-making-of-animal-well-2024s-most-unique-metroidvania
- Baba Is You — https://mcvuk.com/development-news/when-we-made-baba-is-you/ ,
  https://www.redbull.com/ph-en/baba-is-you-interview ,
  https://www.gamedeveloper.com/design/designing-i-baba-is-you-i-s-delightfully-innovative-rule-writing-system
- Baba vocabulary — https://babawritewiki.miraheze.org/wiki/Property_List ,
  https://esolangs.org/wiki/Baba_Is_You
- Echoes of Wisdom (reviews/guides, low authority) — https://androidexperto.com/?p=416379 ,
  https://geekchamp.com/?p=532333
- Celeste forgiveness — https://maddymakesgames.com/articles/celeste_and_forgiveness/ ,
  https://gigazine.net/gsc_news/en/20200317-celeste-action-feel-things
- MetSys — https://github.com/KoBeWi/Metroidvania-System
- Zelda dungeon mechanics (walkthrough/wiki level; the Boss Keys transcripts, TV Tropes and
  zeldawiki.wiki refused automated fetches):
  Great Bay Temple https://www.zeldadungeon.net/majoras-mask-walkthrough/great-bay-temple/ ,
  https://www.thonky.com/zelda-majoras-mask/great-bay-temple ;
  Stone Tower Temple https://zeldadungeon.net/wiki/Stone_Tower_Temple ,
  https://www.zeldadungeon.net/?p=25184 ;
  Snowhead Temple https://goombastomp.com/majoras-mask-dungeon-snowhead-temple/ ,
  https://roseredprince.wordpress.com/tag/snowhead-temple/ ;
  Water Temple https://www.zeldadungeon.net/?p=11084 , https://goombastomp.com/ocarina-time-dungeon-dungeon-water-temple/ ;
  puzzle-box / hub-and-spoke https://www.zeldadungeon.net/check-out-this-video-exploring-the-zelda-series-puzzle-box-dungeons/ ;
  Lanayru Mining Facility https://www.zeldadungeon.net/wiki/Lanayru_Mining_Facility ,
  https://zelda-archive.fandom.com/wiki/Lanayru_Mining_Facility ;
  Eagle's Tower https://www.zeldadungeon.net/links-awakening-walkthrough/eagles-tower/ ,
  https://zelda.fandom.com/wiki/Eagle's_Tower ;
  Divine Beasts https://www.zeldadungeon.net/breath-of-the-wild-walkthrough/vah-medoh-dungeon/ ,
  https://zeldacentral.com/games/breath-of-the-wild/divine-beasts/ ;
  Tower of Hera https://en.wikibooks.org/wiki/The_Legend_of_Zelda:_A_Link_to_the_Past/Death_Mountain ,
  https://pixelguides.org/a-link-to-the-past/tower-of-hera/ ,
  http://insectoid.budwin.net/nintendo/zelda/08-4-twrhera.html ,
  https://www.zeldadungeon.net/wiki/Tower_of_Hera_(A_Link_to_the_Past) ,
  https://www.zeldadungeon.net/forum/threads/dungeons-by-size.76454/ ;
  Skull Woods / Turtle Rock https://www.zeldadungeon.net/forum/threads/dungeon-ranking.80318/ ,
  https://zelda.fandom.com/wiki/Turtle_Rock
