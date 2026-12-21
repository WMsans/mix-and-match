# 02 — World: all regions in general

The world is one giant dungeon made of **four ring regions**: a centre ring touching three
outer rings (NW, NE, S). **Side loops** hang off each ring, inside and outside it, like Zelda
side rooms. Crossings between rings are **Hera drops**: eureka moments where the right rule
set plus a jump or fall from exactly the right spot lands you in the next ring.

Rules and terms: [01-gdd.md](01-gdd.md). Research behind the structure:
[00-research.md §3.2–3.2c](00-research.md). Region names are working labels for the writer
to replace.

Marking: **(decided)** = settled with the director; **(proposal)** = designer's call.

---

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
Schematic, not to scale. **(decided:** four rings, centre touching three, side loops inside
and outside**)**. Placement of NW/NE/S around the centre follows the director's sketch.

**Size (proposal):**
| Part | Main loop | Side loops | Total screens |
|---|---|---|---|
| Centre | 18 | 5 loops ≈ 11 | **33** (incl. Core + Apex) |
| NW Water | 16 | 4 loops ≈ 9 | **25** |
| NE Sand | 16 | 4 loops ≈ 10 | ≈ 26 |
| S Fire | 16 | 4 loops ≈ 10 | ≈ 26 |
| Apex | — | — | 2 |
| **World** | | | **≈ 110** in a ~14×12 grid |

Screen = 480×270 cells. Every screen is designed for several rule states (Hera's dense reuse).

## 2. Structural rules for every ring

**Rings and crossings**
1. **A ring is a loop you can go all the way around.** Its key sentence (or the place a key
   word must be delivered) sits on the far side from where you enter. Changing it closes the
   way you came and opens the other way around.
2. **The ring's interior is part of the puzzle**, not filler: a lake, a sand reservoir, a lava
   chamber, or the centre's sealed core. Inner side loops reach into it.
3. **Side loops** (2–4 screens each) are the Zelda side rooms. Each has one job: **key loop**
   (holds a word), **window loop** (shows something you can't reach yet), **trial loop**
   (optional hard execution), **secret loop** (second layer, §7).
4. **Crossings are Hera drops (decided).** Each crossing into a new ring is a ledge or opening
   **visible long before it is reachable**, reached by **setting a rule set, then jumping or
   falling from exactly the right spot**, and followed by a **one-way shortcut** from the far
   side so it becomes an ordinary route afterwards.
5. **Going down is often the way forward**, not only a shortcut (decided).

**Words (decided)**
6. **Every room has at least one complete sentence.** Standing, or completable from words in
   the room—including from a word carried or imported into the room from elsewhere
   **(proposal amendment)**. A room's puzzle is about its sentences, not only about matter.
7. **Light multiplication.** Each room's solution combines at least two systems (a word and
   matter, two words, a word and a home). Each region introduces a few new words and reuses
   every old one; a new word must create new solutions in rooms the player already knows.
8. **Object nouns carry the local sentences.** Room sentences are mostly about `DOOR`,
   `LIFT`, `CRATE`, `SPRING`, so a sentence's effect is visible wherever those objects
   are, and the same sentence quietly rewires every other room with that object
   (the crystal-switch web). Devices move only along their installed **track axis**
   (NW's horizontal gates ignore vertical components; Centre's doors and lifts are all
   vertical-track, so none responds to `LEFT`); **bolted** devices never move by direction sentences but keep their
   noun type (still count for `JUMP NEEDS DOOR/LIFT`). `DOOR IS LIFT` / `LIFT IS DOOR` are
   room-scoped reversible device switches that keep installed track/axis, have a home/rest
   position, and are driven by the target noun's net vector (at net 0 they rest at home).
9. **Home puzzles.** Every region has at least two puzzles solved by deliberately sending a
   word home (die, or throw it into lava) to re-form a sentence far away: a remote switch.
   Homing is instantaneous and global; a word resting submerged under deep water (**≥32c
   depth**) for a few seconds counts as lost/buried and fades home (missed water throws never
   lock); if a home slot is occupied by another loose word, the homing word takes the slot
   and the displaced word pops to the nearest free floor cell in that room; a carried snapped
   group homes word-by-word on death and sentences re-form **(proposal amendment)**.
10. **Cross-region carries: budget 3 plus the approved finale exception.** Approved carries:
    `DIG` NE→S, `HOT` S→NE, and the finale direction word (S's `RIGHT` or NE's `LEFT`,
    staged at `WL-3b`/`(7,1)`); **plus** the unique `GRAVITY* IS` finale carry Centre→NW
    (2-word rigid group carried weightless to `WL-3b`), explicitly classified as an
    approved exception to the cross-region carry budget. A few puzzles need a word carried
    from one region to an anchored sentence in another (§3). Otherwise words stay in their
    region. **Region keys use their own copies (proposal, R16):** NW's portable `JUMP` and
    `FLOAT` are not cross-region keys. NE's `DASH IS JUMP` lock uses NE's own `JUMP` copy,
    S's `WORD IS FLOAT` lock uses S's own `FLOAT` copy, and NE or S's `GLIDE` reuse uses its own
    copy (§4). **S constraint:** an early `WORD IS HOT`
    must not be able to melt NW's home-puzzle bergs (`NW-03`/`NW-04`, `WL-1b`) before their puzzles are
    solved; the S doc gates `WORD IS HOT` or the NW bergs are shielded from thrown fire.

**Matter**
11. **Destruction gates** replace Zelda's cracked walls (decided): every region has walls a
    simulation process removes (fire burns wood, heat melts ice, `WEAK` crumbles on impact,
    `DIG` bores, `ROCK IS SAND` collapses). The material always shows its weakness. `HAS`
    turns destruction into a source (`ICE HAS LAVA`).
12. **Bedrock** (proposal): the world's structural material has **no word**, so no rule can
    ever touch it. Puzzle rock (`ROCK`) is placed deliberately and looks different.
13. **Liquids and powders settle deterministically** (proposal): every liquid puzzle uses
    spillways/overflows so its resting level is fixed by geometry, not by timing. Sand puzzles
    freeze streams (steady) or settled piles, never shapes mid-fall. **Frozen water/ice counts
    as `GROUND`** for jump refills and `COYOTE` **(proposal amendment)**. `WATER IS COLD`
    freezes only water at rest in a fixed spillway basin: moving/falling sheets and spring
    columns do not solidify; one slab per basin per freeze; each room's liquid is held by that
    room's own fixed spillway and openings between rooms act as level-preserving weirs (the
    upper basin does not drain through a shared floor hole); fixed spillway/overflow levels
    are geometric, not sensors/timers. **Frozen water never encases:** cells occupied by the
    player or words stay unfrozen / push the body to the nearest free cell. While `ICE IS
    WATER` stands it converts ice while standing (converted ice stays converted) and `WATER IS
    COLD` fizzles/cannot form ice (altar glows / cold water fizzles). **`X IS X` scope:**
    blocks direct same-subject `X IS Y` transforms/rebinds on **matter, objects or buttons**
    and conversions they cause (`ICE IS ICE` blocks `ICE IS WATER`, incl. Core seal 2/3;
    `DOOR IS DOOR` blocks `DOOR IS LIFT`; `LIFT IS LIFT` blocks `LIFT IS DOOR`; `JUMP IS`
    `JUMP` blocks `JUMP` rebinds), not property/temperature sentences
    `SOLID/COLD/HOT/FLOAT/WEAK` nor HOT/COLD chemistry (`WATER IS COLD` still freezes water;
    `WORD IS HOT` still melts ice).
14. **No catch-up (decided).** Rooms away from the player pause **pixel/body simulation**.
    **Word homing and global rule-table re-evaluation are instantaneous and global**, so a
    homed word re-forms its sentence at once and rules are live everywhere; paused rooms
    resume from their saved state under the current rule table with no fast-forward when the
    player comes near. Dying respawns at a dedicated **safe entrance marker** (never inside
    a closed gate or hazard), evaluated after homing updates the rule table **(proposal
    amendment)**. Puzzles never rely on something happening in a room the player isn't near.
15. **Restart semantics (proposal amendment).** Room restart restores the current room to
    its entry state: matter, loose words in the room and the room's rule sentences. Room-native
    words return to their entry positions even if you are holding them; a word you carried in
    returns to your hands if it is still in the room (if it has left or gone home, it stays
    where it is); rule changes made elsewhere stay. Death respawn counts as a new entry and
    homes the carried word.
16. **Weightless player vs weightless water (proposal amendment).** When `GRAVITY` is
    suspended (no valid `GRAVITY IS …` sentence, e.g. `GRAVITY*` carried alone), the player
    and loose words float; the player can **drift freely in any direction at walk speed** (no
    falling, no jump needed). Weightless water (`WATER IS UP` + gravity) does **not** float
    the player: water has no buoyancy, the player still falls with gravity and sinks with
    drag.
17. **Core seal exclusivity (proposal amendment).** `CORE-1`'s three seals are bedrock-banded
    core plugs: `DIG`, `WEAK` (except `ROCK`'s own `ROCK IS WEAK`/`ROCK IS SAND`), and `HOT`
    (except `WOOD`'s own `WOOD IS HOT`) cannot breach them; only each seal's designated
    process applies (ROCK: `ROCK IS WEAK`/`SAND`; ICE: `ICE IS WATER`; WOOD: `WOOD IS HOT`).
    `ICE HAS LAVA` released by melting the ICE seal is contained in the keyway's drain/vent
    flue.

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
1. Centre opening loop: carry/throw/snap, number swapping, carry-the-rule, objects with
   directions along their track axes (`DOOR IS DOWN`/`UP` and `LIFT IS DOWN`/`UP` on Centre's
   vertical-track doors and lifts; `LIFT IS LEFT` on horizontal lifts comes in NW), the first
   home puzzle.
2. First eureka: `JUMP IS 2` + the right drop → NW.
3. NW: matter rules on water and ice. NW words open both other crossings from the centre.
4. NE and S in either order. Each stalls midway on an anchored sentence that needs a word
   from the other: **the cross-region carries (budget 3: `DIG` NE→S, `HOT` S→NE, finale
   direction word; plus the approved unique `GRAVITY* IS` finale carry Centre→NW — §2.10)**.
5. **Core seals are flipped from far away (the 箱庭 moment):** each ring has a place where
   building one sentence changes the whole world, including the core's plug. You build it in
   the ring; the core opens on the other side of the world. Each seal has a world-wide side
   effect the player must plan for.
6. Core: free `GRAVITY`. While carried, the whole world is weightless.
7. Finale: build `GRAVITY IS LEFT / RIGHT / UP` and cross between rings sideways and
   upward, re-reading every region one last time, to reach the Apex.

## 4. Vocabulary by region (proposal)

Each region **introduces** a few words and **reuses** all earlier ones. `IS` copies are
common everywhere. Exact copies and homes are set in the region docs.

| Region | New subjects | New values / operators | Signature combos |
|---|---|---|---|
| Centre | `JUMP`, `COYOTE`, `DOOR`, `LIFT`, `GRAVITY` (in the core) | `1`, `2`, `UP`, `DOWN`, `NEEDS` (anchored), `GROUND` | `JUMP IS 2`, `COYOTE IS 2`, `DOOR IS UP`, `LIFT IS DOWN`, `JUMP IS UP` |
| NW Water | `WATER`, `ICE` | `SOLID`, `COLD`, `FLOAT`, `LEFT`, `GLIDE`, loose `NEEDS` | `WATER IS SOLID`, `WATER IS UP` (weightless), `JUMP NEEDS WATER`, `ICE IS FLOAT`, `JUMP IS GLIDE`, `LIFT IS LEFT` |
| NE Sand | `SAND`, `ROCK`, `CRATE`, `DASH` | `3`, `WEAK`, `DIG`, `WALL`, `HAS` | `DASH IS 3`, `JUMP IS DIG`, `ROCK IS WEAK`, `ROCK IS SAND`, `SAND IS LEFT`, `CRATE HAS SAND`, `JUMP NEEDS WALL` |
| S Fire | `LAVA`, `WOOD`, `SPRING`, `WORD` | `HOT`, `CLIMB`, `RIGHT` | `WORD IS HOT`, `WOOD IS HOT`, `LAVA IS COLD`, `SPRING IS LAVA`, `DASH IS CLIMB`, `ICE HAS LAVA`, `WORD IS FLOAT` |
| Core / finale | — | `DOWN` (from `GRAVITY IS DOWN`) | `GRAVITY IS LEFT/RIGHT/UP`, combined with everything |
| Second layer | — | `NOT`, `BLINK` | `JUMP NEEDS NOT GROUND`, `ROCK IS NOT SOLID`, `JUMP IS BLINK` |

Anchored at start (centre): `JUMP IS [1]` crossing `JUMP NEEDS GROUND`, `COYOTE IS [1]`,
`GRAVITY IS DOWN` (in the core). Anchored in NE: `DASH IS _` crossing `DASH NEEDS GROUND`.
There is exactly one `GRAVITY` and one `GROUND`-for-`JUMP`. **`DASH IS JUMP` (defined):**
the dash button performs the JUMP action, using the JUMP button's charges/rules; same rule
rows as JUMP rebinds (e.g. `JUMP IS n`/`JUMP IS dir`/`JUMP NEEDS`). It is the NE lock, built from
NE's own `JUMP` copy (proposal, §2 rule 10; NW's portable `JUMP` stays in NW). **Jump stacking:** number words are `1`, `2`, `3`;
`JUMP IS n` (no direction) = n × 72c charges and numbers add (`JUMP IS 1` + `JUMP IS 2` = 3
charges; `JUMP IS 2` = 144c max). While the **net direction** of standing `JUMP IS
<direction>` sentences is non-zero, the jump is a single directed impulse of `108c` per
refill in that net direction and numbers do **not** add charges; if directional `JUMP`
sentences cancel to net `0` (e.g. `JUMP IS UP` + `JUMP IS DOWN`), normal numeric jump
charges apply; max verticals are 144c (`JUMP IS 2`, no net direction) or 108c (non-zero net
direction). **Cap (proposal):** the main game never stands more than 2 charges from anchored frames:
only `C-01`'s `JUMP IS _` slot takes numbers, and its glyph accepts only `1` and `2`, which
compete for it; other regions key their `JUMP` slots to directions/actions or force them
empty (NW-08's slot accepts only `GLIDE`). **NE constraint (R10):** NE's `3` bounces off `C-01`'s slot
and every Centre number slot (`JUMP` and `COYOTE`); it must never get a `[JUMP] [IS] _` or `[COYOTE] [IS] _` slot that takes it (NE keys its own `JUMP`/`DASH` value
slots accordingly) and keeps every anchored word **flush** (bedrock or an anchored word on both
sides across its reading axis, `03-region-centre.md` §0.9, R15), so the portable `IS` can never
hang a vertical `JUMP IS 3`/`COYOTE IS 3` off an anchored `[JUMP]`/`[COYOTE]`/`[DASH]`. Movement
maxima to check NE barriers against are in `03-region-centre.md` §0.11 (336c level air-walk;
528c open-air reach, 624c in the late 3-charge state). A *loose* `JUMP IS 3` (NW's portable `JUMP` + `CL-2b`'s portable `IS` +
NE's `3`) would add to `C-01`'s `JUMP IS 2` for 5 charges (360c): NE must either keep its `3`
anchored or design every barrier that must hold after the portable `IS` is free for that
state. The Centre/NW late maximum is 3 charges (216c).

**`GLIDE` reuse (I-2, option A):** NW has one `GLIDE` frame (`NW-08`) and accepts that single
use. Rule 7 still obliges later regions to reuse every old word, so **NE or S** reuses `GLIDE`
through its own copy (the R16 own-copy pattern, §2 rule 10) and must twist it with a second
system — e.g. a glide that `JUMP NEEDS <matter>` re-arms mid-air.

## 5. The regions

### 5.1 Centre ring: the hub (working label "Stone")

- **Role:** start, tutorial, hub. Touches all three outer rings; its sealed core holds
  `GRAVITY IS DOWN` and is the endgame.
- **Materials:** bedrock, puzzle rock, wood (bridges, scaffolds), one water basin/waterfall
  fed by NE runoff/overflow (not a `SPRING` object), one sand chute (small previews of NW
  and NE, the Hollow Knight foreshadowing trick).
- **Objects:** doors and lifts throughout; every room has at least one complete sentence,
  and many carry a `DOOR IS …` or `LIFT IS …` sentence (e.g. `C-02`, `C-04`, `C-05`, `C-06`,
  `C-09`, `C-10`, `C-11★`, `C-13`, `C-14`, `C-15`, `C-17`, `CL-1a★`, `CL-2a`, `CL-3b`).
- **Teaches:** carry, throw, snap; swapping numbers (`JUMP IS 2`; the cap is 2 charges
  because only `C-01`'s `JUMP IS _` slot takes numbers, via keyed slots, `03-region-centre.md`
  §0.9); carry-the-rule (pull `C-01`'s `1*` and you can't jump); scarce numbers (one `2`: on
  `JUMP` for the NW crossing or on `COYOTE` for the Trial Loop?); directions on objects
  qualified by **track axis**; protection (three `DOOR IS DOOR*` shields: teach, test, twist);
  and two **forced** home puzzles: `C-07` (send `C-04`'s `DOWN*` home by the crusher or the
  basin so net `LIFT 0` docks the caged car as the only bridge north) and `CL-1b` (pull the
  counterweight `UP*`, which opens the `2`'s pit; the pit has no hazard, so throw `UP*` into
  its deep cistern, hold the `2` on the lift, and the lift carries you both out when `UP*`
  homes).
- **Loop concept:** you start at the bottom of the ring. The opening loop is a tutorial
  circuit whose way back closes behind you because of a rule you chose. You finish the
  circuit at the NW crossing.
- **Side loops (5):** key loop (`2`), key loop (`IS`), window loop (looks into the core and
  at `GRAVITY IS DOWN`), trial loop (`COYOTE` air-walking), secret loop (`NOT`).
- **Crossings:** → NW (needs `JUMP IS 2` for `C-12`'s 132c step **and** `C-13`'s trapdoor
  open: the ring flip set `DOOR −1` and shut it, so the player snaps an `UP` into `C-13`'s
  switch for `DOOR 0`; after the drop, a stair tunnel inside `C-14`'s 170c bedrock mass opens
  the two-way **W↔NW `(3,3)`** route); → NE (needs NW's `SOLID`: frozen falling sheet + gap in
  `C-08`; the NE ledge is 176c above `C-07`'s waterline, so a frozen basin never reaches it; a
  stair tunnel in `C-07`'s E wall then opens a two-way route); → S (needs NW's `WATER IS UP`:
  weightless water, the player sinks with drag down `C-02`'s shaft).
- **Global footprint:** its wood burns when S's `WOOD IS HOT` is built (`C-09`'s bridge and
  `C-17`'s scaffold are decorative; `C-09`'s `LIFT IS LIFT*` shield stands on bedrock and is
  broken only by pulling it); the centre stays solvable after all its wood burns.
  **Slit chambers** (`C-16`, `CL-3a`) have side-wall return slits (no vertical word chutes).
  **Doors:** every door has a home (net `DOOR 0`) and stated travel (`03-region-centre.md`
  §7.3); `C-18`'s 170c door is bolted and the only one with headroom above it, so
  `JUMP NEEDS DOOR` climbs only it, from either side. `C-05`/`C-10` convert with
  `DOOR IS LIFT` only when all three door shields are broken; `C-14` converts with
  `LIFT IS DOOR` once `C-09`'s shield is broken. **Lift docks (net `LIFT 0`):** `C-04` bottom,
  `C-05` converted lift bottom, `C-07` caged car = bridge, `C-10` column bottom, `C-14`
  wedged in its alcove, `CL-1b` pit lift at the ledge, `CL-2a` mid-shaft; `NW-05` = E-end
  stop. Only three anchored `LIFT` direction sources exist in Centre (`C-04`, `CL-1a★`, `CL-2a`), so the
  `LIFT` net stays readable; loose `LIFT IS UP/DOWN` with the portable `IS` exists only after the
  `2` (`CL-2b` sits behind a 132c step).

### 5.2 NW ring: Water

- **Role:** first outer region. Introduces matter rules.
- **Materials:** water (springs, lakes, waterfalls), ice, bedrock, a little puzzle rock.
- **Objects:** one lift (`NW-05`, a horizontal trench crawlway), horizontal gates, drifting ice bergs.
- **Ring interior:** a lake shared by the whole ring. Its level is set by spillways at
  fixed heights (Water Temple T2, deterministic).
- **New words:** `WATER`, `ICE`, `SOLID`, `COLD`, `FLOAT`, `LEFT`, `GLIDE` (single NW frame in
  `NW-08`; NE or S reuses it through its own copy, §4), loose `NEEDS`, a second `JUMP`.
- **Mechanics:** `WATER IS SOLID` (walk on the lake; freeze a waterfall into a wall or bridge,
  T6 cutting or making a connection); `WATER IS COLD` (ice persists while `COLD` stands; removing/pulling `COLD` returns it to water; fizzles/cannot form ice
  while `ICE IS WATER` stands; freezes only water at rest in a fixed spillway basin—moving/
  falling sheets and spring columns do not solidify; one slab per freeze); `WATER IS UP` with
  `GRAVITY IS DOWN` = **weightless water** (does **not** lift lakes into blobs; buoyancy drops
  out, the player sinks with drag and walks the bed); `ICE IS FLOAT` (gravity-free but still
  obeys its own directions like `ICE IS LEFT*`; not a hovering platform; an accepted alternate in
  `WL-3a`'s Ice Lock); `JUMP NEEDS WATER` (charges
  refill on touching water: climb waterfalls jump by jump); `JUMP IS GLIDE` (the button glides
  along a fixed 3:1 line instead of jumping: `NW-08`'s glide drop); `WATER IS LEFT` (currents); `LIFT IS LEFT` (horizontal-track gates
  and lifts slide left, rewiring `NW-05`; vertical-track doors/lifts, including all of
  Centre's, ignore `LEFT`).
- **Loop concept:** the ring wraps around the lake. Freezing the lake or changing buoyancy makes
  one half of the ring walkable and the other half reachable. Going around means visiting the same
  screens above and below the waterline.
- **Side loops (4):** key loop (`WATER` + `JUMP`), key loop (`COLD` + `FLOAT`), window loop (`WL-3a` looks down
  through a grate into `C-13`'s drop perch and E to the Apex light, and holds the **Ice Lock**, NW's
  hard optional loop; `WL-3b` is the Apex perch and finale staging floor), trial loop (`JUMP NEEDS WATER` waterfall climb).
- **Seal sentence:** `ICE IS WATER`, built in NW. Melts the core's ice plug **and every
  piece of ice in the world**: the player must plan which frozen structures they still need.
- **Global footprint:** `WATER` rules act on every water cell (the centre's basin/waterfall,
  steam condensing in S). `NW-05`'s lift home dock is its **E-end stop** (cross-region
  `LIFT` net `0` rests it there; horizontal track ignores vertical components). `ICE IS WATER`
  while standing blocks `WATER IS COLD` ice formation (fizzle cue) and converts ice while
  standing; fixed spillway/overflow basins make one fixed slab per freeze.

### 5.3 NE ring: Sand

- **Role:** destruction and collapse; introduces the dash button and digging.
- **Materials:** sand (chutes, dunes, hourglass chambers), puzzle rock, sandstone,
  bedrock.
- **Objects:** crates (pixel rigid bodies: pushable, burnable, dissolvable).
- **Ring interior:** a sand reservoir fed from the top, drained at the bottom.
- **Anchored:** `DASH IS _` crossing `DASH NEEDS GROUND` (the NE lock `DASH IS JUMP` uses
  NE's own `JUMP` copy, proposal); `CRATE IS _` (the stall, needs `HOT` from S).
- **New words:** `SAND`, `ROCK`, `CRATE`, `DASH`, `3`, `WEAK`, `DIG`, `WALL`, `HAS`, plus NE's own
  `JUMP` copy for `DASH IS JUMP` (proposal, R16).
- **Mechanics:** `DASH IS 3` (long dash); `JUMP IS DIG` / `DASH IS DIG` (the button digs:
  through sand and `WEAK` rock, multiplying with every direction word: `DASH IS DOWN` +
  `DASH IS DIG` = drill straight down); `ROCK IS WEAK` (crumbles on hit); `ROCK IS SAND`
  (permanent collapse, Eagle's Tower moments); `SAND IS SOLID` (freeze a stream into a
  pillar); `SAND IS LEFT` (sand pours sideways, emptying the reservoir into side chambers,
  T3); `CRATE HAS SAND` / `ROCK HAS WATER` (destruction leaves matter); `JUMP NEEDS WALL`.
- **Loop concept:** the ring spirals around the reservoir. Collapsing rock on one side sends
  sand down that blocks the other side; the route around depends on where you send the sand.
- **Side loops (4):** key loop (`3`), key loop (`WALL`), window loop (sees into S from
  above), trial loop (dash-dig chains through crumbling rock).
- **Mid-region stall (cross-region carry):** an anchored `CRATE IS _` beside a wooden
  barricade. Carry `HOT` from S: `CRATE IS HOT`, push the burning crates into the
  barricade (local fire, without burning all the world's wood).
- **Seal sentence:** `ROCK IS WEAK`, built in NE, then hit the core's rock plug with a
  thrown word. While it stands, **all puzzle rock in the world crumbles on impact**.
- **Global footprint:** puzzle rock exists in every ring; each ring is audited against
  `ROCK IS WEAK`, `ROCK IS SAND` and `ROCK HAS …`.

### 5.4 S ring: Fire

- **Role:** heat and chemistry; the deepest ring (below the centre, so you arrive by falling).
- **Materials:** lava (vents, pools), wood (bridges, barricades), fire, steam (lava meets
  water), rock cooled from lava, bedrock.
- **Objects:** springs (lava vents and water springs), words as tools.
- **Ring interior:** a lava chamber fed by springs.
- **Anchored:** a second `DASH` in `DASH IS _` (the stall, needs `DIG` from NE).
- **New words:** `LAVA`, `WOOD`, `SPRING`, `WORD`, `HOT`, `CLIMB`, `RIGHT`, plus S's own `FLOAT`
  copy for `WORD IS FLOAT` (proposal, R16).
- **Mechanics:** `WORD IS HOT` (thrown words become fire bolts: burn wood, melt ordinary ice—not the bedrock-banded Core ICE seal, which only `ICE IS WATER` breaches);
  `WORD IS FLOAT` (words hang where thrown: build sentences in mid-air over lava);
  `LAVA IS COLD` (lava cools into rock bridges, permanent, renewable from springs);
  `SPRING IS LAVA` / `SPRING IS WATER` (every spring in the world switches what it pours);
  `ICE HAS LAVA` (melting ice releases lava, if `ICE` is carried in); `DASH IS CLIMB` /
  `JUMP IS CLIMB` (cling to walls above lava); `LAVA IS RIGHT` (lava rivers flow sideways).
- **Loop concept:** the ring circles the lava chamber. Cooling lava builds one side of the
  loop and seals the other; burning wood opens one side and drops what stood on it.
- **Side loops (4):** key loop (`RIGHT`), key loop (`CLIMB`), window loop (sees the core's
  underside), trial loop (outrun a burning bridge).
- **Mid-region stall (cross-region carry):** the anchored `DASH IS _`. Carry `DIG` from
  NE: `DASH IS DIG` bores through the cooled-rock wall that seals the lower half.
- **Seal sentence:** `WOOD IS HOT`, built in S: burns the core's wooden plug **and all wood
  in the world**, including the centre's bridges.
- **Global footprint:** lava exists only in S and around the core, so `LAVA` rules stay
  local (T1) until the finale; `SPRING IS …` reaches every spring in the world.
- **`SPRING IS LAVA` cross-region constraint (decided):** S's `SPRING IS LAVA` must be
  obtainable only together with a reversible `SPRING IS WATER`, **or** gated behind
  completion of NW's `FLOAT`/`WL-2`/`NW-06` (so NW's reservoir and `WL-2` loop cannot be
  permanently converted before `FLOAT` is obtained). This is a binding constraint on the
  future S region doc.

### 5.5 Centre core and Apex: the finale

- **Core:** opened by its three seals (any order), each flipped from its own ring. The three
  seals are bedrock-banded core plugs: `DIG`, `WEAK` (except `ROCK`'s own `ROCK IS
  WEAK`/`SAND`), and `HOT` (except `WOOD`'s own `WOOD IS HOT`) cannot breach them; only each
  seal's designated process applies (`ROCK`: `ROCK IS WEAK`/`SAND`; `ICE`: `ICE IS WATER`;
  `WOOD`: `WOOD IS HOT`). `ICE HAS LAVA` released by melting the ICE seal is contained in the
  keyway's drain/vent flue. Inside, `GRAVITY IS DOWN` with `GRAVITY` and `DOWN` loose. Pulling
  `GRAVITY` out makes the entire world weightless while you carry it: player, words, crates,
  sand, water, lava; **without a valid `GRAVITY IS …` sentence (e.g. `GRAVITY*` carried alone)
  the player and loose words float, and the player can drift freely in any direction at walk
  speed** (no falling, no jump needed; distinct from weightless water, where the player still
  falls with gravity and sinks with drag). The weightless carry route is `CL-2b → CL-2a`,
  then at `DOOR < 0` the north arc `C-05 → … → C-11★ → C-12 → C-13 → C-14`, or at
  `DOOR > 0` `C-03 → C-02 → C-01 → C-18 → … → C-14` (at `DOOR 0` both are shut: set it
  first), then `NW-01 → NW-02 → NW-03 → WL-3a → WL-3b` (drift through any opening). The
  grandest carry-the-rule moment, with homing as its safety net (die while carrying
  `GRAVITY` and gravity snaps back everywhere); the finale itself is a carry, not a homing
  puzzle.
- **Finale (proposal amendment — staging & carry list):** with `UP`, `DOWN`, `LEFT`, `RIGHT`
  build `GRAVITY IS …` sentences. Carry list: free `GRAVITY*` from `CORE-2` and `CL-2b`'s
  unique portable `IS` snapped as one 2-word rigid group (`GRAVITY* IS`), plus one direction
  word staged at `WL-3b` (approved cross-region carry exception per §2.10: finale
  direction word + unique `GRAVITY* IS` carry Centre→NW)—**stage S Fire's `RIGHT` on `WL-3b`'s staging pedestal
  (NW doc) first**, then bring `GRAVITY* IS`, snap `RIGHT` adjacent so `GRAVITY* IS RIGHT`
  goes live and player + group fall E into `APEX-1`; or NE's `LEFT` at `(7,1)` for the W
  crossing. In `APEX-1`, swap the direction word for `UP` → `GRAVITY* IS UP` → rise into
  `APEX-2` (arrival is safe; the summit ending triggers when the pool fills the E beacon bowl, below).
  `APEX-2` has a loose `DOWN` at the summit pedestal: swap `UP` for `DOWN` to form
  `GRAVITY* IS DOWN` and fall `D` back to `APEX-1` for a real escape (or drift out while
  weightless). **APEX-2 summit lock (proposal, v7: a matter lock):** weightless drift
  passes every opening, so the Apex rooms can be drifted into. The lock is therefore matter:
  `APEX-2`'s spring-fed pool must pour **E** into a beacon bowl in the E wall (mouth at
  mid-height). Only a pure-E pull does that: `GRAVITY* IS RIGHT`, or S's `WATER IS RIGHT` left
  standing while you are weightless. Under `DOWN`/`UP` the pool sits below/above the mouth;
  `LEFT` throws it at the plain W wall. Signposted route: in `APEX-1`, pull the direction word
  (you go weightless), leave it floating under the ceiling chimney and snap `UP`, so you and
  the word fall up into `APEX-2`; there swap `UP` for `RIGHT`: the pool pours into the bowl
  and you fall onto the E balcony with it: the ending. `RIGHT` exists only in S, so S's
  staged `RIGHT` is necessary. NE's `LEFT` at `(7,1)` only aids the E entry, because NW's own
  `LEFT`s lie two screens from the Apex. `APEX-1`'s doorways sit off the sideways fall lines
  (W `y=110..170`, E `y=180..240`); entries and returns may be weightless drifts. Every ring now reads
  differently:
  holes in walls become drops, ceilings become floors (Stone Tower T4, Great Bay T3). The
  final crossings drop the player sideways from ring to ring and finally **upward** into the
  Apex.
- **Apex:** two screens above the centre, between NW and NE. Visible as a light from the
  very first screen of the game (see-before-reach at the scale of the whole game); `C-01`'s
  `ROCK` ceiling plug sits at `x=260..290` off the `x=224..256` beam so the Apex light is
  visible from `C-01` on frame 1.

## 6. Hera crossings (summary; detailed in the region docs)

| Crossing | Rules needed | Drop |
|---|---|---|
| Centre → NW | `JUMP IS 2` + `DOOR ≥ 0` | climb `C-12`'s 132c step, drop through `C-13`'s trapdoor hole (open once an `UP` in `C-13`'s switch undoes half the ring flip) onto `C-14`'s ledge (170c above the main floor); a stair tunnel through the bedrock mass then makes **W↔NW `(3,3)`** two-way |
| Centre → NE | `WATER IS SOLID` | in `C-08`, climb the frozen waterfall pillar (fed by NE runoff/overflow) to the E balcony, then drop through gap `x=400..440` onto `C-07`'s NE ledge (`y=60`, 176c above the frozen waterline `y=236`, so freezing the basin cannot reach it); a stair tunnel in `C-07`'s E wall then opens a two-way route; return shortcut is `C-08` E←NE `(10,2)` chute |
| Centre → S | `WATER IS UP` | weightless water in `C-02`'s shaft drops buoyancy; sink straight down at the right column onto S's ledge (does not lift lakes into blobs; you walk the bed); S's permanent east-wall climb/lift shortcut returns to `C-02` |
| Finale crossings | `GRAVITY IS LEFT / RIGHT / UP` | carry 2-word `GRAVITY* IS` group (weightless drift through any opening along `CL-2b → CL-2a →` the north arc at `DOOR < 0` or `C-03 → C-02 → C-01 → C-18` at `DOOR > 0` `→ C-14 → NW-01 → NW-02 → NW-03 → WL-3a → WL-3b`); stage `RIGHT` on `WL-3b`'s staging pedestal (or `LEFT` at NE `(7,1)` for the E entry), snap live and fall sideways to `APEX-1` (or drift in); swap to `UP` (with the direction word left under the chimney) for `APEX-2`, then `GRAVITY* IS RIGHT` pours the summit pool into the E beacon bowl (ending); escape by swapping `UP` for `APEX-2`'s loose `DOWN` → `GRAVITY* IS DOWN`, fall back to `APEX-1`, or drift out weightless; `APEX-1` W/E returns and the U/D opening to `APEX-2` usable while weightless or under staged `LEFT`/`RIGHT` |

## 7. Second layer (proposal)

As in Animal Well, the same rooms hold a deeper layer: `NOT` (centre secret loop) opens
negation (`ROCK IS NOT SOLID`, `JUMP NEEDS NOT GROUND` for flight—`C-01`'s
`[JUMP] [NEEDS] [GROUND]` stands from frame 1; `GROUND` sits on a 16c spring rail behind a `NOT`-keyed seam, so only `NOT` can wedge in and form `JUMP NEEDS NOT GROUND`) and
`BLINK`; secret loops in every ring that only these reach. Optional; post-game.

## 8. Audit checklist

- **Per region × word:** for each word that can reach a region, what changes here, can it
  soft-lock, is the change visible from where the sentence is built, does the region still
  solve after every permanent transform (all ice melted, all wood burned, rock collapsed)?
- **Per noun (the switchboard):** list every sentence about that noun in the world
  (e.g. all `LIFT` sentences). Any combination that can stand at once must leave every
  room with that noun solvable. Opposite directions cancelling (`LIFT IS UP` in one room,
  `LIFT IS DOWN` in another) is a designed puzzle state, never an accident.
- **Per room:** at least one complete sentence; at least two systems in the solution.
