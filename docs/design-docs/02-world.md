# 02 — World: all regions in general

The world is one giant dungeon made of **four ring regions**: a centre ring touching three outer rings (NW, NE, S). **Side loops** hang off each ring, inside and outside it, like Zelda side rooms. Crossings between rings are **Hera drops**: eureka moments where the right rule set plus a jump or fall from exactly the right spot lands you in the next ring.

Rules and terms: [01-gdd.md](01-gdd.md). Research behind the structure: [00-research.md §3.2–3.2c](00-research.md). Region names are working labels for the writer to replace.

Marking: **(decided)** = settled with the director; **(proposal)** = designer's call.

## 1. Layout

```
            ╭─────╮       ✦ APEX ✦      ╭─────╮
       ◯───│  NW   │                    │  NE   │───◯
           │ WATER │◯                  ◯│ SAND  │
            ╰───┬╮ ╰─╮   ╭──────╮   ╭─╯ ╭┬───╯
             ◯   ╰───╳──│      │──╳───╯   ◯
                        │ CENTRE│
                    ◯──│  ╭──╮  │──◯
                        │  │##│  │   ## = sealed core
                        │  ╰──╯  │
                         ╰───╳──╯
                         ╭───┴───╮
                     ◯──│   S    │──◯
                        │  FIRE  │
                         ╰───┬──╯
                             ◯
   ╳ = Hera crossing between rings      ◯ = side loop (inside or outside a ring)
```

Schematic, not to scale. **(decided:** four rings, centre touching three, side loops inside and outside). Placement of NW/NE/S around the centre follows the director's sketch.

**Size (proposal):**

| Part | Main loop | Side loops | Total screens |
| --- | --- | --- | --- |
| Centre | 18 | 5 loops = 11 (+ 1 tutorial `C-07b`) | 32 (incl. 2 core + `C-07b`) |
| NW Water | 16 | 4 loops = 9 | 25 |
| NE Sand | 16 | 4 loops = 9 | 25 |
| S Fire | 16 (18 screens) | 4 loops = 9 (10 screens) (+ 6 Furnace) | 34 |
| Apex | — | — | 2 |
| **World** |  |  | **118** in a 15×12 grid |

Screen = 480×270 cells. Every screen is designed for several rule states (Hera's dense reuse).

## 2. Structural rules for every ring

**Rings and crossings**

1. **A ring is a loop you can go all the way around.** Its key sentence (or the place a key word must be delivered) sits on the far side from where you enter. Changing it closes the way you came and opens the other way around.
2. **The ring's interior is part of the puzzle**, not filler: a lake, a sand reservoir, a lava chamber, or the centre's sealed core. Inner side loops reach into it.
3. **Side loops** (2–4 screens each) are the Zelda side rooms. Each has one job: **key loop** (holds a word), **window loop** (shows something you can't reach yet), **trial loop** (optional hard execution), **secret loop** (second layer, §7).
4. **Crossings are Hera drops (decided).** Each crossing into a new ring is a ledge or opening **visible long before it is reachable**, reached by **setting a rule set, then jumping or falling from exactly the right spot**, and followed by a **one-way shortcut** from the far side so it becomes an ordinary route afterwards.
5. **Going down is often the way forward**, not only a shortcut (decided).

**Words (decided)** 6. **Every puzzle room has at least one complete sentence.** Standing, or completable from words in the room, except for a handful of pure connector/foreshadowing rooms (e.g. Centre's `C-08`, `C-10`, `C-13`, `CORE-1`, and `C-07`'s empty future frame). Their job is to show a lock (a bolted lift or door), hold ground for a future preview corner, or wait for a word from another region; they lean on a global rule instead of a local sentence. A room's puzzle is about its sentences, not only about matter. 7. **Light multiplication.** Each room's solution combines at least two systems (a word and matter, two words, a word and a home). Each region introduces a few new words and reuses every old one; a new word must create new solutions in rooms the player already knows. 8. **Object nouns carry the local sentences.** Room sentences are mostly about `DOOR`, `LIFT`, `CRATE`, `SPRING`, so a sentence's effect is visible wherever those objects are, and the same sentence quietly rewires every other room with that object (the crystal-switch web). All rules are global; locality comes from level design, never from rule scoping ([01-gdd.md §1](01-gdd.md)). **Track axes & bolted devices (proposal):** `DOOR` and `LIFT` move only along their installed track axis (vertical-track devices ignore `LEFT`/`RIGHT`; horizontal-track devices ignore `UP`/`DOWN`), and **bolted** devices never move by direction sentences while keeping their noun type (still counting for `JUMP NEEDS DOOR`/`LIFT`). 9. **Home puzzles.** Every region has at least two puzzles solved by deliberately sending a word home (die, throw it into lava, or sink/bury it) to re-form a sentence far away: a remote switch. Occupied-slot displacement and word-by-word group homing on death follow [01-gdd.md §3.1](01-gdd.md). 10. **Cross-region carries: one or two.** A few puzzles need a word carried from one region to an anchored sentence in another (§3). Otherwise words stay in their region.

**Matter** 11. **Destruction gates** replace Zelda's cracked walls (decided): every region has walls a simulation process removes (fire burns wood, heat melts ice, `WEAK` crumbles on impact— including `DOOR` and `CRATE`, `DIG` bores through powders, ice and `WEAK` matter, `ROCK IS SAND` collapses). The material always shows its weakness. `HAS` turns destruction into a source (`ICE HAS LAVA`). 12. **Bedrock** (proposal): the world's structural material has **no word**, so no rule can ever touch it. Puzzle rock (`ROCK`) is placed deliberately and looks different. 13. **Liquids, powders, ice and `X IS X`** (proposal): every liquid puzzle uses spillways/overflows so its resting level is fixed by geometry, not by timing. Sand puzzles freeze streams (steady) or settled piles, never shapes mid-fall. **Ice is a static cellular solid** (like `ROCK`, `WOOD`, and anything under `X IS SOLID`): it never moves, floats, or obeys direction sentences (`ICE IS FLOAT` / `ICE IS UP/LEFT` are inert); only movable matter (`WATER`, `SAND`) is steered. **Ice counts as `GROUND`** for jump refills and `COYOTE`. **Freezing never encases:** cells occupied by the player or words stay unfrozen or push the body to the nearest free cell. While `ICE IS WATER` stands, it converts ice and `WATER IS COLD` fizzles/cannot form new ice. **`X IS X` scope** ([01-gdd.md §3.4 & §3.6](01-gdd.md)): on matter and objects, `X IS X` blocks same-subject `X IS Y` transforms (not property/temperature switches or chemistry); on buttons, `JUMP IS JUMP` + `JUMP IS <action>` keeps both actions. 14. **No catch-up (decided).** Rooms away from the player pause simulation as they are; a rule changed far away takes effect in a paused room when the player comes back near it, with no fast-forward. Word homing and global rule-table updates are always instant and global, and death respawns at the current room's safe entrance marker after homing updates the rule table ([01-gdd.md §5–§6](01-gdd.md)). Puzzles never rely on simulation happening in a room the player isn't near. 15. **Core seal exclusivity (proposal).** The Centre Core's three seals are bedrock-banded core plugs: `DIG` (except through `ROCK` under its own `ROCK IS WEAK`, where it counts as an impact), `WEAK` (except `ROCK`'s own `ROCK IS WEAK`), and `HOT` (except `WOOD`'s own `WOOD IS HOT`) cannot breach them; only each seal's designated global process applies (`ICE`: `ICE IS WATER`; `ROCK`: `ROCK IS WEAK`/`SAND`; `WOOD`: `WOOD IS HOT`).

## 3. Progression

```
 CENTRE (opening loop)                      words: buttons, numbers, DOOR, LIFT, UP/DOWN
    │  crossing needs: JUMP IS 2
    ▼
   NW WATER                                 words: matter rules, SOLID, COLD, FLOAT, GLIDE
    │  NW words open the centre's NE and S crossings
    ▼
 ┌──────────────── either order ─────────────────┐
 │  NE SAND                              S FIRE   │
 │  DASH, DIG, WEAK, HAS, CRATE          HOT, CLIMB, WORD, SPRING
 │      ╲── carry DIG from NE to S's anchored DASH IS _ ──╱
 │      ╱── carry HOT from S to NE's anchored CRATE IS _ ─╲
 └─────────────────────────────────────────────────┘
    │ each ring builds one world-changing sentence that breaks one core seal
    ▼
 CENTRE CORE: three seals ── ICE IS WATER (built in NW) · ROCK IS WEAK (built in NE)
                            · WOOD IS HOT (built in S)
    │
    ▼
 GRAVITY freed ── finale: sideways/upward gravity drops across all rings ── APEX
```

**Critical path (proposal):**

1. Centre opening loop: carry/throw/snap, number swapping, carry-the-rule, objects with directions (`DOOR IS UP`, `LIFT IS DOWN`), the first home puzzle.
2. First eureka: `JUMP IS 2` + the right drop → NW.
3. NW: matter rules on water and ice. NW words open both other crossings from the centre.
4. NE and S in either order. Each stalls midway on an anchored sentence that needs a word from the other: **the two cross-region carries (decided: one or two)**.
5. **Core seals are flipped from far away (the 箱庭 moment):** each ring has a place where building one sentence changes the whole world, including the core's plug. You build it in the ring; the core opens on the other side of the world. Each seal has a world-wide side effect the player must plan for.
6. Core: free `GRAVITY`. While carried, the whole world is weightless.
7. Finale: build `GRAVITY IS LEFT / RIGHT / UP` and cross between rings sideways and upward, re-reading every region one last time, to reach the Apex.

## 4. Vocabulary by region (proposal)

Each region **introduces** a few words and **reuses** all earlier ones. `IS` copies are common everywhere. Exact copies and homes are set in the region docs.

| Region | New subjects | New values / operators | Signature combos |
| --- | --- | --- | --- |
| Centre | `JUMP`, `COYOTE`, `DOOR`, `LIFT`, `GRAVITY` (in the core) | `1`, `2`, `UP`, `DOWN`, `NEEDS` (anchored), `GROUND` | `JUMP IS 2`, `COYOTE IS 2`, `DOOR IS UP`, `LIFT IS DOWN`, `JUMP IS UP` |
| NW Water | `WATER`, `ICE` | `SOLID`, `COLD`, `FLOAT`, `LEFT`, `RIGHT` (anchored, non-portable), `GLIDE`, loose `NEEDS` | `WATER IS SOLID`, `WATER IS UP` (weightless), `JUMP NEEDS WATER`, `WATER IS FLOAT` + `WATER IS RIGHT` (hidden crossed engine, `WL-1a★`), `JUMP IS GLIDE`, `LIFT IS LEFT` |
| NE Sand | `SAND`, `ROCK`, `CRATE`, `DASH` | `3`, `WEAK`, `DIG`, `WALL`, `HAS` | `DASH IS 3`, `JUMP IS DIG`, `ROCK IS WEAK`, `ROCK IS SAND`, `SAND IS LEFT`, `CRATE HAS SAND`, `JUMP NEEDS WALL` |
| S Fire | `LAVA`, `WOOD`, `SPRING`, `WORD` | `HOT`, `CLIMB`, `RIGHT` | `WORD IS HOT`, `WOOD IS HOT`, `LAVA IS COLD`, `SPRING IS LAVA`, `DASH IS CLIMB`, `ICE HAS LAVA`, `WORD IS FLOAT` |
| Core / finale | — | `DOWN` (from `GRAVITY IS DOWN`) | `GRAVITY IS LEFT/RIGHT/UP`, combined with everything |
| Second layer | — | `NOT`, `BLINK` | `JUMP NEEDS NOT GROUND`, `ROCK IS NOT SOLID`, `JUMP IS BLINK` |

Anchored at start (centre): `JUMP IS 1*` crossing `JUMP NEEDS GROUND`, `COYOTE IS [1]`, `GRAVITY IS DOWN` (in the core). Anchored in NE: `DASH IS _` crossing `DASH NEEDS GROUND`. There is exactly one `GRAVITY` and one `GROUND`-for-`JUMP`.

## 5. The regions

### 5.1 Centre ring: the hub (working label "Stone")

- **Role:** start, tutorial, hub. Touches all three outer rings; its sealed core holds `GRAVITY IS DOWN` and is the endgame.
- **Materials:** bedrock, puzzle rock, wood (bridges, scaffolds), one water spring, one sand chute (small previews of NW and NE, the Hollow Knight foreshadowing trick).
- **Objects:** doors and lifts throughout; most opening-loop rooms have a `DOOR IS …` or `LIFT IS …` sentence, while a few pure connector/foreshadowing rooms (`C-08`, `C-10`, `C-13`, `CORE-1`) hold none. The bolted lifts in `C-08`, `C-10` and `CL-4c` are see-before-reach climbs: once `JUMP NEEDS LIFT` stands anywhere, their tops are future region peek corners (`NE-04`, `SL-3c`, `NE-16`), carved when NE is built.
- **Teaches:** carry, throw, snap; swapping numbers (`JUMP IS 2`); carry-the-rule (pull the `1` from `JUMP IS 1` and you can't jump while carrying it); scarce numbers (one `2`: on `JUMP` or on `COYOTE`?); directions on objects (`DOOR IS UP` opens every door, `LIFT IS DOWN` drops every lift); early home puzzles (sink `UP*` to ride `C-07`'s lift, and carry `UP*` out of `CL-1a★`'s `LIFT IS UP` crossing to use on `CL-1b`'s vault door before sending it home to bring the pit lift back up).
- **Loop concept:** you start at the bottom of the ring. The opening loop is a tutorial circuit whose way back closes behind you because of a rule you chose. You finish the circuit at the NW crossing.
- **Side loops (5):** key loop (`2`), key loop (`IS`), window loop (looks into the core and at `GRAVITY IS DOWN`), trial loop (`COYOTE` air-walking), secret loop (`NOT`).
- **Crossings:** → NW (needs `JUMP IS 2`, positional drop); → NE (needs NW's `SOLID`); → S (needs NW's `WATER IS UP`).
- **Global footprint:** its wood burns when S's seal sentence `WOOD IS HOT` is built; the centre must stay solvable after all its wood burns, and must show beforehand what will burn. Its water spring also responds globally to NW's `WATER` rules and S's `SPRING IS …`.

### 5.2 NW ring: Water

- **Role:** first outer region. Introduces matter rules.
- **Materials:** water (springs, lakes, waterfalls), ice, bedrock, a little puzzle rock.
- **Objects:** lifts on the lake (multiplying with `LEFT`), static ice plugs and glaciers.
- **Ring interior:** a lake shared by the whole ring. Its level is set by spillways at fixed heights (Water Temple T2, deterministic).
- **New words:** `WATER`, `ICE`, `SOLID`, `COLD`, `FLOAT`, `LEFT`, an anchored non-portable `RIGHT` (`WL-1a★`), `GLIDE`, loose `NEEDS`, a second `JUMP`.
- **Mechanics:** `WATER IS SOLID` (reversible switch: walk on the lake; freeze a waterfall into a wall or bridge, T6 cutting or making a connection); `WATER IS COLD` (permanent ice via temperature chemistry, [01-gdd.md §3.6](01-gdd.md)); `WATER IS UP` with `GRAVITY IS DOWN` = **weightless water** (lakes lift into floating blobs, revealing their beds); `WATER IS FLOAT` + `WATER IS RIGHT` (the crossed hidden engine at `WL-1a★`: `FLOAT` cancels gravity, `RIGHT` steers water; with `LEFT`/`UP`/`DOWN` it builds the whole direction table, and `WATER` steered then `SOLID` is the region's core puzzle shape); `ICE` is a **static solid**—it never moves, floats, or obeys direction sentences; `JUMP NEEDS WATER` (charges refill on touching water: climb waterfalls jump by jump); `JUMP IS GLIDE` (glide over the lake instead of jumping); `WATER IS LEFT` (currents); `LIFT IS LEFT` (slides horizontal-track lifts in NW left while Centre's vertical-track and bolted lifts ignore it, §2.8).
- **Loop concept:** the ring wraps around the lake. Freezing or lifting the lake makes one half of the ring walkable and the other half reachable. Going around means visiting the same screens above and below the waterline.
- **Side loops (4):** key loop (`JUMP`), key loop (`COLD`), window loop (looks down into Centre `C-13` and east toward Apex), trial loop (`JUMP NEEDS WATER` waterfall climb).
- **Seal sentence:** `ICE IS WATER`, built in NW. Melts the core's ice plug **and every piece of ice in the world**: the player must plan which frozen structures they still need.
- **Global footprint:** `WATER` rules act on every water cell (the centre's spring, steam condensing in S).

### 5.3 NE ring: Sand

- **Role:** destruction and collapse; introduces the dash button and digging.
- **Materials:** sand (chutes, dunes, hourglass chambers), puzzle rock, sandstone, bedrock.
- **Objects:** crates (pixel rigid bodies: pushable, burnable, dissolvable, breakable when `CRATE IS WEAK`).
- **Ring interior:** a sand reservoir fed from the top, drained at the bottom.
- **Anchored:** `DASH IS _` crossing `DASH NEEDS GROUND`; `CRATE IS _` (the stall, needs `HOT` from S).
- **New words:** `SAND`, `ROCK`, `CRATE`, `DASH`, `3`, `WEAK`, `DIG`, `WALL`, `HAS`.
- **Mechanics:** `DASH IS 3` (52-cell dash bursts, ~62c with carry, in 8 directions, with Celeste-style dash tech); `JUMP IS DIG` / `DASH IS DIG` (the button digs a 32-cell tunnel in 4 cardinal directions through sand/powders, ice and `WEAK` rock, multiplying with every direction word: `DASH IS DOWN` + `DASH IS DIG` = drill straight down); `ROCK IS WEAK` (crumbles on hit by a thrown word or dash; `WEAK` works on `DOOR` and `CRATE` too); `ROCK IS SAND` (permanent collapse, Eagle's Tower moments); `SAND IS SOLID` (freeze a stream into a pillar); `SAND IS LEFT` (sand pours sideways, emptying the reservoir into side chambers, T3); `CRATE HAS SAND` / `ROCK HAS SAND` (destruction leaves matter); `JUMP NEEDS WALL`.
- **Loop concept:** the ring spirals around the reservoir. Collapsing rock on one side sends sand down that blocks the other side; the route around depends on where you send the sand.
- **Side loops (4):** key loop (`3`), key loop (`WALL`), window loop (sees into Centre `C-09`), trial loop (dash-dig chains through crumbling rock).
- **Mid-region stall (cross-region carry):** an anchored `CRATE IS _` beside a wooden barricade. Carry `HOT` from S: `CRATE IS HOT`, push the burning crates into the barricade (local fire, without burning all the world's wood).
- **Seal sentence:** `ROCK IS SAND` (armed in `NE-14★` and unleashed globally once `SL-3a`'s `ROCK IS ROCK*` bulkhead is shattered via `ROCK IS WEAK`; `ROCK IS WEAK` + impact also opens `CORE-1`'s rock plug). While `ROCK IS SAND` stands, **all puzzle rock in loaded rooms dissolves into sand**.
- **Global footprint:** puzzle rock exists in every ring; each ring is audited against `ROCK IS WEAK`, `ROCK IS SAND`, `ROCK HAS …`, and `DIG` on powders, ice and `WEAK` matter.

### 5.4 S ring: Fire

- **Role:** heat and chemistry; the deepest ring (below the centre, so you arrive by falling).
- **Materials:** lava (vents, pools), wood (bridges, barricades), fire, steam (lava meets water), rock cooled from lava, bedrock.
- **Objects:** springs (lava vents and water springs), words as tools.
- **Ring interior:** a lava chamber fed by springs.
- **Anchored:** a second `DASH` in `DASH IS _` (the stall, needs `DIG` from NE).
- **New words:** `LAVA`, `WOOD`, `SPRING`, `WORD`, `HOT`, `CLIMB`, `RIGHT`.
- **Mechanics:** `WORD IS HOT` (thrown words become fire bolts: burn wood, melt ordinary ice—not the bedrock-banded Core ICE seal, §2.15); `WORD IS FLOAT` (words hang where thrown: build sentences in mid-air over lava); `LAVA IS COLD` (lava cools into rock bridges, permanent, renewable from springs); `SPRING IS LAVA` / `SPRING IS SPRING` (every spring in the world switches what it pours, protected/undone by `SPRING IS SPRING`); `ICE HAS LAVA` (melting ice releases lava, if `ICE` is carried in); `DASH IS CLIMB` / `JUMP IS CLIMB` (cling to and move along walls above lava for 1 s per charge); `LAVA IS RIGHT` (lava rivers flow sideways).
- **Loop concept:** the ring circles the lava chamber. Cooling lava builds one side of the loop and seals the other; burning wood opens one side and drops what stood on it.
- **Side loops (4):** key loop (`RIGHT`), key loop (`CLIMB`), window loop (sees into the Furnace), trial loop (outrun a burning bridge).
- **Mid-region stall (cross-region carry):** the anchored `DASH IS _`. Carry `DIG` from NE: `DASH IS DIG` bores through the packed sand drift that seals the lower half.
- **Seal sentence:** `WOOD IS HOT`, built in S: burns the core's wooden plug **and all wood in the world**, including the centre's bridges.
- **Global footprint:** lava exists only in S and around the core, so `LAVA` rules stay local (T1) until the finale; `SPRING IS …` reaches every spring in the world (so S keeps `SPRING IS SPRING` available as the undo/protection tool, per [01-gdd.md §5](01-gdd.md)), and `WORD IS HOT` must not soft-lock NW ice puzzles before they are solved.

### 5.5 Centre core and Apex: the finale

- **Core:** opened by its three bedrock-banded seals in any order (§2.15), each flipped from its own ring. Inside, `GRAVITY IS DOWN` with `GRAVITY` and `DOWN` loose. Pulling `GRAVITY` out makes the entire world weightless while you carry it: player, words, crates, sand, water and lava float in place, and gases stop rising ([01-gdd.md §3.3](01-gdd.md)). The grandest carry-the-rule moment, and the grandest home puzzle (die while carrying `GRAVITY` and gravity snaps back everywhere).
- **Finale:** with `UP`, `DOWN`, `LEFT`, `RIGHT` build `GRAVITY IS …` sentences. Every ring now reads differently: holes in walls become drops, ceilings become floors (Stone Tower T4, Great Bay T3). The final crossings drop the player sideways from ring to ring and finally **upward** into the Apex.
- **Apex:** two screens above the centre, between NW and NE. Visible as a light from the very first screen of the game (see-before-reach at the scale of the whole game).

## 6. Hera crossings (summary; detailed in the region docs)

| Crossing | Rules needed | Drop |
| --- | --- | --- |
| Centre → NW | `JUMP IS 2` | jump up, then drop through a gap onto NW's visible ledge |
| Centre → NE | `WATER IS SOLID` | stand on the solidified spring basin, jump to NE's ledge |
| Centre → S | `WATER IS UP` | lift the water out of the floor shaft; fall straight down at the right column onto S's ledge |
| Finale crossings | `GRAVITY IS LEFT / RIGHT / UP` | sideways and upward falls between rings |

## 7. Second layer (proposal)

As in Animal Well, the same rooms hold a deeper layer: `NOT` (centre secret loop) opens negation (`ROCK IS NOT SOLID`, `JUMP NEEDS NOT GROUND` for flight) and `BLINK` (48-cell teleport through up to 16 cells of anything except bedrock); secret loops in every ring that only these reach. Optional; post-game.

## 8. Audit checklist

- **Per region × word:** for each word that can reach a region, what changes here, can it soft-lock, is the change visible from where the sentence is built (or surfaced by the rules panel, [01-gdd.md §10](01-gdd.md)), and does the region still solve after every permanent transform or chemistry change (all ice melted, water frozen, all wood burned, rock collapsed, `WEAK` on `DOOR`/`CRATE`, `DIG` on powders/ice/`WEAK`, `HAS` overrides)?
- **Per noun (the switchboard):** list every sentence about that noun in the world (e.g. all `LIFT` sentences). Any combination that can stand at once must leave every room with that noun solvable. Opposite directions cancelling (`LIFT IS UP` in one room, `LIFT IS DOWN` in another) is a designed puzzle state, never an accident. Check `X IS X` protections on matter/objects and dual-action button rebinds (`JUMP IS JUMP` + `JUMP IS <action>`).
- **Per room:** at least one complete sentence, or an explicit pure connector/foreshadowing exemption (a bolted lock, a future preview corner, or an empty frame waiting for another region's word); at least two systems in the solution; a safe entrance marker valid after homing updates the rule table; clean room-restart restoration ([01-gdd.md §5–§6](01-gdd.md)).

## 9. Authoring reminders for `16×16` words

Words grew from `16×8` to `16×16`. The built rooms and the region plans (`NW-01`, `NW-04`, `CL-1b`, `FURNACE`, and all `≥48c` water-homing basins) are updated; keep these checks in mind when building remaining rooms:

- **Every place that homes a word in water:** `≥48c` deep (`Homing.drown_depth = 32` cells above the `16c` word top).
- **Every vertical sentence and crossing:** words are `16c` apart downwards, so a three-word column is `48c` tall. Keep the loose word's slot at the bottom (as in `C-01`) and its bottom edge 17 to 20 cells above the floor.
- **Every shaft, chute and drain that carries a word:** `≥16c` clear in both directions. A lip under water catches a word more easily (`C-02`).
