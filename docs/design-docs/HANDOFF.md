# Handoff: detailed region designs + puzzle designs

For the agent picking up design work on *Mix and Match*. Read this, then the three docs in
order. Everything here is gameplay design: **no worldbuilding, story, names or tone** (a
professional writer owns that; region names are working labels).

## Where things stand

| File | State |
|---|---|
| `00-research.md` | Done. Metroidvania anatomy, camera, Zelda dungeon techniques T1–T11, **Tower of Hera case study (§3.2b)**, Animal Well layout (§3.2c), Baba vocabulary, Celeste feel, Godot/engine findings, design tensions with decisions marked |
| `01-gdd.md` | Done and approved. Rule system, vocabulary (~37 words), player, persistence, failure, camera, readability, engine requirements, decision log |
| `02-world.md` | Done and approved. Four rings + side loops, structural rules, progression, vocabulary by region, per-region general design, crossings, finale, second layer, audit checklist |

## Your tasks (in this order; the director set the order)

1. **Detailed region designs**, one file per region: `03-region-centre.md`,
   `03-region-nw-water.md`, `03-region-ne-sand.md`, `03-region-s-fire.md` (core + Apex can
   live in the centre doc or their own). For each region:
   - Screen-grid map of the main loop and every side loop (each screen = 480×270 cells).
   - Room-by-room list: purpose, its sentence(s) (**every room ≥ 1 complete sentence**),
     words present and their homes, matter, objects, exits, which rule states change it.
   - The loop logic: how going all the way around works, which sentence sits on the far side.
   - Crossings in/out as Hera drops: the visible-but-unreachable ledge, the rule set, the exact
     drop spot, the one-way shortcut opened afterwards.
   - The region's home puzzles (≥ 2), destruction gates, and its switchboard audit (every
     sentence about each noun that can stand at once).
   - Exact word copies and homes (the region docs settle what `02-world.md §4` left open).
2. **Visualize with local tools** (the director asked for drawings). Available on this
   machine: Python 3 with matplotlib 3.11, Pillow 13, pycairo; Graphviz `dot`; ImageMagick
   `magick`; Mermaid `mmdc`; Godot. Fonts include Noto Sans CJK and DejaVu. Not available:
   inkscape, aseprite, gnuplot, d2, plantuml. Suggested: matplotlib/PIL for screen-grid maps,
   `dot` or `mmdc` for the progression/dependency graph. Put images next to the docs (e.g.
   `docs/design-docs/img/`) and embed them.
3. **Iterations**: go back and forth with the director on the designs and repeat step 1 and 2 in the process.
4. **Puzzle designs** (`04-puzzles.md`): concrete puzzles per room, with the starting state,
   the intended solution, the eureka, what it teaches, and the alternate solutions you accept.
   Also include iteration.

## Decided (do not reopen)

- **Genre/feel:** side-view puzzle metroidvania that plays like one giant classic Zelda dungeon
  (箱庭). Pure puzzle-platforming: no enemies, no combat.
- **Rules are physical word blocks**; sentences snap together magnetically end-to-end
  (left→right or top→bottom); some words are anchored in walls by designers.
- **Shared contract values:** player `8×16`, word `16×8`, horizontal throw-slits `10–12c`,
  no vertical word-drop chutes; `JUMP IS n` = n × 72c charges, numbers add (`JUMP IS 1` +
  `JUMP IS 2` = 3 charges; `JUMP IS 2` = 144c max); while the **net direction** of standing
  `JUMP IS <direction>` sentences is non-zero, the jump is a single directed impulse of
  `108c` per refill in that net direction and numbers do not add charges; if directional
  sentences cancel to net 0 (e.g. `JUMP IS UP` + `JUMP IS DOWN`), normal numeric jump
  charges apply (max verticals: 144c with `JUMP IS 2`, or 108c with non-zero net direction);
  comfortable throw `~140c`; frozen water/ice counts as `GROUND`. **Weightless player** (no
  valid `GRAVITY IS …` sentence, e.g. `GRAVITY*` carried alone) floats and drifts freely in
  any direction at walk speed (no falling, no jump needed); distinct from weightless water
  (`WATER IS UP` + gravity: no buoyancy, player still falls and sinks with drag).
- **Object transforms:** matter transforms are permanent while-standing (`ICE IS WATER`
  converts ice while standing; while it stands `WATER IS COLD` fizzles/cannot form ice).
  `X IS X` blocks direct same-subject `X IS Y` transforms/rebinds on **matter, objects or
  buttons** and conversions they cause (`ICE IS ICE` blocks `ICE IS WATER`, incl. Core seal
  2/3; `DOOR IS DOOR` blocks `DOOR IS LIFT`; `LIFT IS LIFT` blocks `LIFT IS DOOR`; `JUMP IS
  JUMP` blocks `JUMP` rebinds), not property/temperature sentences
  `SOLID/COLD/HOT/FLOAT/WEAK` nor HOT/COLD chemistry (`WATER IS COLD` still freezes water;
  `WORD IS HOT` still melts ice). `WATER IS COLD`
  freezes only water at rest in a fixed spillway basin (moving/falling sheets and spring
  columns do not solidify; one slab per basin per freeze; each room's liquid is held by its
  own fixed spillway and inter-room openings act as level-preserving weirs so an upper basin
  does not drain through a shared floor hole); **frozen water never encases** (cells with
  player/words stay unfrozen or push the body to the nearest free cell). `DOOR IS LIFT` /
  `LIFT IS DOOR` are room-scoped reversible device switches that keep the device's installed
  track axis, have a home/rest position, and are driven by the target noun's net vector
  (net 0 rests at home); they never affect other rooms. Some installed devices are bolted to
  bedrock: direction sentences never move them, but they keep their noun type (still count for
  `JUMP NEEDS DOOR/LIFT`). Every lift has a fixed **home dock** (net `LIFT` vector `0` rests
  there); Centre docks are listed in `03-region-centre.md` §0 (NW-05 = E-end stop).
  **Core seal exclusivity:** `CORE-1`'s three seals are bedrock-banded core plugs; `DIG`,
  `WEAK` (except `ROCK`'s own `ROCK IS WEAK`/`SAND`) and `HOT` (except `WOOD`'s own
  `WOOD IS HOT`) cannot breach them; only each seal's designated process applies (ROCK:
  `ROCK IS WEAK`/`SAND`; ICE: `ICE IS WATER`; WOOD: `WOOD IS HOT`). `ICE HAS LAVA` melt is
  contained in the keyway drain/vent flue.
- **Every rule is global.** Local effect comes only from level design (Zelda T1–T7; T6
  "cut the connection" is the main tool).
- **The world persists** (no room reset). **No off-screen catch-up:** rooms away from the
  player pause pixel/body simulation; word homing and global rule-table re-evaluation are
  instantaneous and global, and safe entrance markers respawn after homing updates rules.
  A word resting submerged under deep water (`≥32c` depth) for a few seconds counts as
  lost/buried and fades home, so missed water throws never lock.
- **Missing rule = missing mechanic** (Baba-pure). Basics start anchored in the centre.
  `JUMP NEEDS GROUND` stays anchored all main game; flight only via `NOT` in the second layer.
- **Conflicts add** (numbers sum, directions add as vectors, `NEEDS` conditions are
  alternatives, `NOT` wins).
- **Directions apply to every subject.** **Rebinding:** `JUMP`/`DASH` are buttons;
  `JUMP IS DIG` etc. Object nouns `DOOR`, `LIFT`, `CRATE`, `SPRING`, `WORD`. `HAS` for
  destruction.
- **Progression = knowledge and world state only.** No inventory, no upgrades. **Words are
  the keys** (locks are anchored sentences missing a word).
- **Restart** (Celeste-style) restores the current room to its entry state: matter, its
  room sentences, and room-native words to their entry positions **even if held**; a
  carried-in word returns to your hands if it is still in the room (if it has left the room
  or gone home it stays where it is); changes elsewhere stay; you reappear where you entered.
  **Death:** respawn at the room's dedicated safe entrance marker (never inside a closed gate
  or hazard), world unchanged, a death respawn counts as a new entry, **carried word goes
  home** (a carried snapped group homes word-by-word so sentences re-form; a displaced word
  pops to the nearest free floor cell in that room); word homing and global rule-table re-evaluation are instantaneous and global
  even while off-screen bodies pause: deliberate homing is a core eureka tool (≥ 2 puzzles per
  region).
- **Difficulty:** light on the critical path, hard optional side loops.
- **No star tiles:** nothing changes because the player stepped somewhere. Never punish
  mis-walking.
- **Destruction puzzles** are Zelda cracked walls generalised to any sim process.
- **Going down at the right spot is progression**, not only a shortcut.
- **World:** four ring regions (centre touching NW, NE, S) with small side loops inside and
  outside each ring (Zelda side rooms). Crossings between rings are Tower of Hera drops.
  Screen counts: Centre 33 (18 main + 11 side + 4 Core/Apex), NW Water 25 (16 main + 9 side).
- **Every room has ≥ 1 complete sentence** (standing, or completable—including with a word
  carried/imported into the room); light multiplicative design (not a sandbox).
- **Cross-region carries:** budget **3** — `DIG` NE→S, `HOT` S→NE, and the finale direction word (S's `RIGHT` / NE's `LEFT` staged at `WL-3b`/`(7,1)`) — **plus** the approved exception of the unique `GRAVITY* IS` finale carry Centre→NW (see `02-world.md §2.10`).

Items marked **(proposal)** in the docs are designer calls you may refine; say so when you do.

## How this director works (important)

- **Research must be specific and deep.** The director called out thin research twice. When
  you rely on a reference game, name the dungeon/room and the exact mechanic (as the Tower of
  Hera study does). Classic Zelda (ALttP, Link's Awakening) is the gold standard; Animal Well
  for metroidvania structure; Baba Is You for rules; Noita for the sim.
- **Critique of an arrangement is not rejection of the concept.** "Your arrangement is bad"
  meant keep regions, fix the layout. Ask before discarding an idea.
- **Concrete over abstract.** Big-picture maps without room-level mechanics were rejected;
  dense, readable, re-used rooms (Hera) were embraced.
- **Gameplay only.** Never add lore or naming.
- Answers are terse (single letters for options). Offer 2–3 concrete options with a
  recommendation when a decision is genuinely theirs; otherwise make the call and mark it.

## Web research notes

amara.org (Boss Keys transcripts), zeldawiki.wiki, TV Tropes and the Baba fandom wiki refuse
automated fetches (403/402). Wikibooks, esolangs, babawritewiki (miraheze), zeldadungeon
walkthroughs via search, thonky, and gamefaqs snippets worked.

## Project state

No game code yet. The docs are tracked in the git repo under `docs/`. After the puzzle doc
is approved, the next step is an implementation plan.
