# 03 — Region Design: Centre (Stone) + Core + Apex (v2)

Gameplay design only (no worldbuilding, story, names, or tone). Follows [01-gdd.md](01-gdd.md) and [02-world.md](02-world.md).
Marking: **(decided)** = locked by earlier docs; **(proposal)** = designer call open to director revision.

**v2 Revision:** Replaced repetitive `[DOOR/LIFT/JUMP] [IS] _ + UP/DOWN` single-room sockets with **multi-room Animal-Well-style contraptions**: a shared master counterweight (`CL-1a`), cross-room transform vs. protection pairs (`C-05`/`C-06`, `C-09`/`C-14`), `JUMP NEEDS <OBJECT>` (climbing locked doors & pogoing lifts), Hera word-drop chutes (`C-10 → CL-3a`, `C-15 → C-16`), through-slit throws (`C-17`), and mid-flight transform swaps (`CL-2a`).

---

## 1. World Grid Anchor & Centre Footprint

World grid is **14×12 screens** (`x = 0..13` left→right, `y = 0..11` top→bottom). Each screen = **480×270 cells**. Adjacent cells on the grid share physical screen edges.

| Region | Grid Bounding Footprint (proposal) | Target Screens | Touches Centre At |
|---|---|---|---|
| **Apex** | `(6,0)–(6,1)` | 2 | `(6,1)` above `C-11 (6,2)` (skylight grate; entered sideways from NW `(5,1)` or NE `(7,1)`) |
| **Centre** | Main ring perimeter `x = 4..9, y = 2..6`; interior `x = 5..8, y = 3..5`; outer Trial Loop `(10,6),(11,6),(10,5)` | **31** (18 main + 11 side + 2 core) | Hub |
| **NW Water** | `x = 0..3, y = 0..5` + `(4,0)–(5,1)` | ~26 | `C-14 (4,3)` ↔ NW `(3,3)` (Hera drop); `(5,1)` → Apex `(6,1)` (finale) |
| **NE Sand** | `x = 10..13, y = 0..4` + `(8,0)–(9,1)` + `(7,1)` | ~26 | `C-07 (9,3)` ↔ NE `(10,3)` (Hera drop); `(7,1)` → Apex `(6,1)` (finale) |
| **S Fire** | `x = 3..10, y = 7..11` | ~26 | `C-02 (7,6)` → S `(7,7)` (Hera drop) |

### Centre + Core + Apex Screen-Grid Map

```
        x=4       x=5       x=6       x=7       x=8       x=9      x=10      x=11
y=0                       [APEX-2]
                             ▲ (GRAVITY IS UP)
y=1             (NW 5,1)─▶[APEX-1]◀─(NE 7,1)
                             ┆ skylight grate
y=2   [C-13]───[C-12]───[C-11★]──[C-10]───[C-09]───[C-08]
       │ ▼Hera   │         ┆  ▲      │▼chute          │ ▼Hera
y=3 ◀═[C-14]   (solid)  [CL-3b]──[CL-3a]  (solid)   [C-07]═▶(NE 10,3)
(NW)   │                   ┆grate  ┆grate             │
y=4   [C-15]   [CL-1b]══[CORE-1]─[CORE-2]──▶[CL-2b] [C-06]
       ▼1-way    │         ┆       │          │       │ (protects DOOR)
       ▼chute    │         ┆       │          │       │
y=5   [C-16]──▶[CL-1a★] [CL-5a]──[CL-5b]   [CL-2a]◀─[C-05]──◀[CL-4c]
       │         ▼1-way    ▲ROCK   ▼1-way     ▼1-way  ▲        ▲
y=6   [C-17]───[C-18]─▶[C-01]───[C-02]────[C-03]───[C-04]──▶[CL-4a]──[CL-4b]
                                   ▼Hera
y=7                             (S 7,7)
```

**Map key:**
- `C-01..C-18`: Main Loop (18 screens). Starts at `C-01 (6,6)`, runs counter-clockwise (`C-01 → C-02 → … → C-18 → C-01`).
- `C-11★`: Far-side loop switch (`[DOOR] [IS] DOWN` ×2 crossing).
- `CL-1a★`: **Master Counterweight Crossroads** (`[DOOR] [IS] UP*` × `[LIFT] [IS] UP*` — one word balancing both `C-02` and `C-04` since game start!).
- `▼chute`: Narrow 16-cell **word-drop chute** connecting two vertically stacked rooms (too narrow for the player; drops a word directly into a sentence slot one screen below).
- `┆`: Central vertical **skylight / viewing-grate shaft** at cell `x = 224..256` from `APEX-2 (6,0)` down to `C-01 (6,6)`.

---

## 2. Multi-Room Contraptions (How Centre Rooms Work Together)

Instead of isolated single-room switches, Centre is wired as **four overlapping multi-room machines**:

1. **The Hidden Master Counterweight (`C-02` + `C-04` + `CL-1a★` + `C-11★`)**:
   - At game start, `CL-1a★ (5,5)` holds a single loose **`UP*`** at the intersection of `[DOOR] [IS] UP*` and `[LIFT] [IS] UP*`.
   - That single word silently balances `[DOOR] [IS] DOWN*` (`C-02`) and `[LIFT] [IS] DOWN*` (`C-04`), keeping both net vectors at `0`!
   - Pulling `DOWN*` in `C-02` instantly activates `DOOR = +1`; pulling `DOWN*` in `C-04` instantly activates `LIFT = +1`. Later, when the player enters `CL-1a★`, they discover the hidden engine that has been powering the whole hub—and use it for **Home Puzzle #2**!
2. **Protection vs. Transformation Pairs (`C-05` ↔ `C-06` and `C-09` ↔ `C-14`)**:
   - In `C-05`, a **Baba Crossroads** (`[DOOR] [IS] _` × `_ [IS] [UP]` + loose `LIFT`) lets you build `DOOR IS LIFT` + `LIFT IS UP` to convert the blocking door into a rising lift—**but it fails at first** because `C-06` directly above holds standing `[DOOR] [IS] DOOR`! Breaking `C-06`'s protection unlocks `C-05` and opens Side Loop 2 (`CL-2a`).
   - Symmetrically, `C-14` holds `[LIFT] [IS] _` + `DOOR` to turn a wedged lift into a door—blocked by `C-09`'s `[LIFT] [IS] LIFT`, whose loose `LIFT` sits on a **`WOOD` bridge** (so you can break it manually, OR S Fire's `WOOD IS HOT` burns the bridge and breaks lift protection automatically!).
3. **`JUMP NEEDS <OBJECT>` & Word-Drop Chutes (`C-10 → CL-3a`, `C-18`)**:
   - In `C-10`, you drop a loose `LIFT` (or `DOOR`) down a 16-cell floor chute directly into `CL-3a`'s `[JUMP] [NEEDS] _` one screen below—turning every lift in the world into a mid-air jump-refill surface so you can pogo up `C-10`'s vertical shaft!
   - In `C-18`, you build **`JUMP NEEDS DOOR`** to **climb the vertical face of the locked door itself** and vault over it into `C-01`—turning a lock into a ladder without ever opening it!
4. **Chute-Fed & Through-Slit Execution (`C-15 → C-16`, `C-17`, `CL-2a`)**:
   - `C-15` drops `UP` down a chute into `C-16`'s sealed chamber (`[JUMP] [IS] _`) to enable straight-up chimney jumping, then knocks it loose through a side slit.
   - `C-17` puts `[LIFT] [IS] _` behind a 16-cell window slit (solve by aimed throw, or later smash the `ROCK` wall to walk in).
   - `CL-2a` requires riding a rising transformed lift and throwing `DOOR` into `[LIFT] [IS] _` **mid-flight** to freeze it back into a door-bridge!

---

## 3. Notation & Sentence Conventions

- **`[WORD]`**: Anchored in wall (cannot move; loose words snap to it).
- **`WORD*`**: Loose word whose **home** is *inside* that sentence slot (starts snapped at game start; if lost or carried on death, teleports back into this slot and re-forms the sentence).
- **`WORD`** (unmarked): Loose word on a pedestal/floor (home is that pedestal; starts unsnapped unless noted).
- **Standing** = active at game start. **Completable** = words present to form it, starts unsnapped.

---

## 4. Room-by-Room Specification (33 Screens)

### 4.1 Main Loop (`C-01` to `C-18`, 18 screens)

| ID | Grid | Role | Room Sentence(s) | Words & Homes | Matter & Objects | Exits | Rule States That Change It |
|---|---|---|---|---|---|---|---|
| **C-01** | `(6,6)` | **Start / Skylight** — teaches walk, jump, pull/snap (`JUMP IS 1`), carry-the-rule; previews Apex skylight | **Standing (crossing):** `[JUMP] [IS] 1*` × `[JUMP] [NEEDS] [GROUND]` | `1*` (home: `JUMP IS [1]` slot) | Bedrock; skylight beam at `x=240`; hidden **`ROCK`** ceiling plug (`x=220..260`) hiding `CL-5a` | **E**→`C-02`; **W**←`C-18` (1-way drop, 110c); **U**→`CL-5a` (sealed by `ROCK`) | `JUMP IS 2` (can jump back W to `C-18`); `ROCK IS WEAK`/`SAND` + upward reach (opens `CL-5a`); `GRAVITY IS UP` (fall into `CL-5a`) |
| **C-02** | `(7,6)` | **First Break & S-Crossing Window** — pulling `DOWN*` wakes the hidden `CL-1a★` counterweight; previews S Fire shaft | **Standing:** `[DOOR] [IS] DOWN*` | `DOWN*` (home: slot) | Bedrock; **ceiling-door** on E exit (starts closed); deep **water shaft** (`x=300..390`) dropping to S `(7,7)` with lava glow below | **W**→`C-01`; **E**→`C-03` (ceiling-door); **D**→S `(7,7)` (Hera drop, blocked by water buoyancy); **U**←`CL-5b` (1-way exit grate) | Pull `DOWN*` → `CL-1a★`'s `UP*` takes over (`DOOR = +1`), opening E ceiling-door; `WATER IS UP` (drains shaft → S Hera drop); `WATER IS SOLID`/`COLD` (walkable) |
| **C-03** | `(8,6)` | **Coyote Hall** — teaches `COYOTE` grace window and scarce-number tension | **Standing:** `[COYOTE] [IS] 1*` | `1*` (home: slot) | Bedrock; 3 narrow stepping pillars over safe dry trench | **W**→`C-02`; **E**→`C-04`; **U**←`CL-2a` (1-way drop from Side Loop 2) | `COYOTE IS 2`/`3` (air-walk gaps); `JUMP IS 2` (trivializes gaps) |
| **C-04** | `(9,6)` | **Lift Counterweight** — pulling `DOWN*` wakes `CL-1a★`'s `LIFT IS UP*`; Trial Loop entrance | **Standing:** `[LIFT] [IS] DOWN*` | `DOWN*` (home: slot — also used in **Home Puzzle #1**) | Bedrock; vertical **lift** on E side (starts resting at bottom) | **W**→`C-03`; **U**→`C-05` (via lift); **E**→`CL-4a` (96c chasm needing `COYOTE IS 2`) | Pull `DOWN*` → `LIFT = +1` (rises to `C-05`); `LIFT IS LEFT` (NW: slides to W wall); `COYOTE IS 2` (opens E to Trial Loop) |
| **C-05** | `(9,5)` | **Baba Crossroads (Machine 2)** — transforms blocking door into a rising lift once `C-06` protection is broken | **Completable (crossroads):** `[DOOR] [IS] _` × `_ [IS] [UP]` + `LIFT` | `LIFT` (home: floor) | Bedrock; tall **blocking `DOOR`** on W wall (no lift here until transformed!); high alcove above door | **D**→`C-04`; **U**→`C-06`; **W**→`CL-2a` (opens when `DOOR IS LIFT` converts blocking door into rising lift); **E**←`CL-4c` (1-way drop) | Snap `LIFT` → `DOOR IS LIFT` + `LIFT IS UP` (fails while `C-06` holds `DOOR IS DOOR`; succeeds once broken!). Or carry `C-06`'s `DOOR` here for `DOOR IS DOOR` + `DOOR IS UP` |
| **C-06** | `(9,4)` | **Door Shield & Sand Preview** — protects `DOOR` globally (blocks `C-05` until broken); previews NE Sand | **Standing:** `[DOOR] [IS] DOOR` | `DOOR` (home: snapped to `[DOOR] [IS]`) | Bedrock; thin decorative **sand** trickle from NE (drains out floor grate); stepped climb | **D**→`C-05`; **U**→`C-07` | Breaking `DOOR IS DOOR` enables `C-05`'s `DOOR IS LIFT`; `SAND IS SOLID` (freezes trickle into climbable pillar shortcut) |
| **C-07** | `(9,3)` | **Water Basin (NE Crossing & Home Puzzle #1 Payoff)** — NE doorway + crusher pocket to home `C-04`'s `DOWN*` | **Completable:** `[JUMP] [IS] _` + `UP` | `UP` (home: W ledge) | Bedrock; **water spring** filling 120c basin (fixed spillway waterline); isolated **NE Crossing Ledge** (`y=90`) with **stone stopper**; small **crusher pocket** (for **Home Puzzle #1**: carry `C-04`'s `DOWN*` here to stop lifts mid-shaft for a secret alcove, or die to home it!) | **D**→`C-06`; **U**→`C-08` (chimney); **E**→NE `(10,3)` (from isolated NE ledge) | `JUMP IS UP` (chimney climb); `WATER IS SOLID`/`COLD` (basin solidifies for NE Crossing); `SPRING IS LAVA` (basin fills with lava) |
| **C-08** | `(9,2)` | **NE Corner / Waterfall Overlook** — Hera drop perch for NE Crossing + **Word-as-Bridge** | **Completable:** `[JUMP] [NEEDS] _` + `DOOR` | `DOOR` (home: W ledge) | Bedrock; **waterfall** spout (`x=340`) pouring into `C-07`; **NE Hera Drop Gap** (`x=400..440`); vertical closed `DOOR` pillar near W exit | **D**→`C-07` (main shaft + Hera drop gap); **W**→`C-09` | `WATER IS SOLID` (frozen waterfall pillar lets you reach E balcony → drop `x=400..440` to NE ledge); `JUMP NEEDS DOOR` (alternate wall-climb up W door) |
| **C-09** | `(8,2)` | **Burning Shield (Machine 2)** — `LIFT IS LIFT` sits on a `WOOD` bridge; protects lifts until removed or burned by S Fire! | **Standing:** `[LIFT] [IS] LIFT` | `LIFT` (home: resting **on the `WOOD` bridge**, snapped to `[LIFT] [IS]` on bridge abutment) | Bedrock; **`WOOD` bridge** across upper span; safe lower bedrock stepping stones + **lift** below | **E**→`C-08`; **W**→`C-10` | Pulling `LIFT` (or S Fire's `WOOD IS HOT` burning the bridge!) breaks `LIFT IS LIFT`, unlocking `C-14`/`CL-2a`'s `LIFT IS DOOR`! Lower bedrock path stays 100% burn-safe |
| **C-10** | `(7,2)` | **Chute Gallery (Machine 3)** — drops a loose word down a 16c floor chute into `CL-3a`'s `[JUMP] [NEEDS] _` below! | **Completable:** `[DOOR] [IS] _` (high upper shelf, reached by pogoing lift once `CL-3a` has `JUMP NEEDS LIFT`) + loose `LIFT` on floor | `LIFT` (home: beside floor chute `x=180..210`) | Bedrock; **16c word-drop chute** (`x=180..210`) down to `CL-3a (7,3)`; vertical **lift** shaft with side overhang (can't stand on top; must pogo off its side!) | **E**→`C-09`; **W**→`C-11`; **D**→`CL-3a` (stairs + word chute) | Drop `LIFT` down chute → forms `JUMP NEEDS LIFT` in `CL-3a` → pogo off lift side in `C-10` to reach upper shelf shortcut |
| **C-11★** | `(6,2)` | **Centre Crown (Far-Side Loop Switch & Apex Skylight)** — flips the ring via vector addition; previews Apex overhead | **Completable (crossing):** `[DOOR] [IS] _` × `[DOOR] [IS] _` + `DOWN`, `DOWN` | `DOWN` ×2 (homes: E & W pedestals) | Bedrock; **skylight grate** in ceiling (`x=224..256`) and floor (to `CL-3b`); **floor-door** on W exit (closed while `DOOR = +1`) | **E**→`C-10`; **W**→`C-12` (floor-door); **D**←`CL-3b` (chimney up from Window Loop) | Snapping both `DOWN`s tips `DOOR` from `+1` to **`-1` (`DOWN`)**, opening W floor-door AND closing `C-02` behind you with zero backtracking |
| **C-12** | `(5,2)` | **NW Gallery** — two-tier room; upper tier leads to NW Hera drop perch | **Completable (crossing):** `[LIFT] [IS] _` × `[JUMP] [IS] _` + `UP` | `UP` (home: lower floor) | Bedrock; **140c sheer bedrock step** to upper gallery (requires `JUMP IS 2`; cannot be cheesed with `JUMP NEEDS DOOR`) | **E**→`C-11`; **W (lower)**→`C-13` main floor; **W (upper)**→`C-13` Hera drop perch | `JUMP IS 2` (reaches upper gallery for NW Hera drop); snapping `UP` at crossing gives `LIFT IS UP` + `JUMP IS UP` together; `GRAVITY IS UP` (walk ceiling into upper gallery) |
| **C-13** | `(4,2)` | **NW Drop Perch (Precision Slam)** — upper balcony holds NW Hera Drop Hole; teaches `JUMP IS DOWN` | **Completable:** `[JUMP] [IS] _` + `DOWN` | `DOWN` (home: lower floor) | Bedrock; upper balcony with **NW Hera Drop Hole** (`x=40..88`) and decoy hole (`x=140..190`); lower floor shaft to `C-14` | **E (lower/upper)**→`C-12`; **D**→`C-14` (main shaft + Hera drop hole) | `JUMP IS 2` enters upper balcony → drop `x=40..88`; `JUMP IS DOWN` gives precision downward slam (and later becomes ceiling-jump under `GRAVITY IS UP`!) |
| **C-14** | `(4,3)` | **West Wall (NW Crossing & Machine 2)** — visible-but-unreachable NW ledge + wedged lift needing `LIFT IS DOOR` | **Completable:** `[LIFT] [IS] _` + `DOOR` | `DOOR` (home: E ledge) | Bedrock; 160c divider wall; isolated **NW Crossing Ledge** (`x=20..110`) with **stone stopper**; **wedged `LIFT`** blocking lower shortcut alcove | **U**→`C-13`; **D**→`C-15`; **W**→NW `(3,3)` (from NW ledge) | Drop from `C-13` lands on NW ledge; pushing stopper opens permanent step. Breaking `C-09`'s `LIFT IS LIFT` lets `LIFT IS DOOR` slide the wedged lift out of the way! |
| **C-15** | `(4,4)` | **Chute Overlook (Machine 4)** — drops `UP` down a 16c word-chute into `C-16`'s sealed chamber below | **Completable:** `[DOOR] [IS] _` (optional) + loose `UP` beside **word-drop chute** | `UP` (home: W pedestal beside chute `x=300..340`) | Bedrock; **16c word-drop chute** (`x=300..340`) feeding directly into `C-16`'s sealed `[JUMP] [IS] _` chamber; **130c one-way drop** into `C-16` | **U**→`C-14`; **D**→`C-16` (1-way drop + word chute) | Drop `UP` down chute before jumping down so `JUMP IS UP` is waiting live inside `C-16`! |
| **C-16** | `(4,5)` | **West Well (Sealed Chamber & Slit)** — receives `UP` from `C-15`'s chute; teaches knocking a word loose through a slit | **Completable (sealed chamber):** `[JUMP] [IS] _` (fed by `C-15`'s chute!) | *(uses `UP` dropped from `C-15`)* | Bedrock; sealed glass/grate chamber holding `[JUMP] [IS] _` with a **16c throw-slit** on its side; narrow vertical **chimney** (needs `JUMP IS UP`) to upper **stone stopper** unlocking `CL-1a★`; exit pit with lift | **U**←`C-15` (1-way drop); **E**→`CL-1a★` (unlocked by upper stopper); **D**→`C-17` | `C-15`'s dropped `UP` activates `JUMP IS UP` → climb chimney → push stopper → throw a loose stone/word through the slit to knock `UP` loose if you want normal arc-jumping back |
| **C-17** | `(4,6)` | **Through-the-Slit Vault** — throw a word through a 16c window slit into a locked chamber (or smash `ROCK` wall later!) | **Completable (behind grate):** `[LIFT] [IS] _` behind grate + loose `DOWN` outside | `DOWN` (home: W corner) | Bedrock; **16c window slit** into sealed `[LIFT] [IS] _` chamber; **`WOOD` upper scaffold** (burn-safe); **`ROCK` wall** (destruction gate into chamber + fast tunnel to `C-18`) | **U**→`C-16`; **E**→`C-18` | Aimed throw of `DOWN` through slit toggles lift; later `ROCK IS WEAK`/`SAND` smashes wall open; `WOOD IS HOT` burns scaffold safely |
| **C-18** | `(5,6)` | **Climb the Locked Door (Machine 3)** — turn a locked door into a jump-refill ladder to vault back into Start! | **Completable:** `[JUMP] [NEEDS] _` + `DOOR` | `DOOR` (home: W floor) | Bedrock; tall **closed `DOOR`** (110c) blocking E exit + **110c one-way drop** east into `C-01` | **W**→`C-17`; **E**→`C-01` (vault over door → 1-way drop); **U**←`CL-1a★` (1-way drop) | Even if `DOOR` is stuck closed, snapping **`JUMP NEEDS DOOR`** lets you refill jump on the vertical door face and climb right over it into `C-01`! |

---

### 4.2 Side Loops (`CL-1` to `CL-5`, 11 screens)

| ID | Grid | Loop / Job | Room Sentence(s) | Words & Homes | Matter & Objects | Exits | Rule States That Change It |
|---|---|---|---|---|---|---|---|
| **CL-1a★** | `(5,5)` | **Loop 1: Master Counterweight Crossroads (Home Puzzle #2 Base)** | **Standing (crossroads):** `[DOOR] [IS] UP*` × `[LIFT] [IS] UP*` | **`UP*`** (home: shared intersection slot — balances `C-02` & `C-04` at start!) | Bedrock; **lift** rising to `CL-1b`; **floor-door** dropping to `C-18` | **W**←`C-16`; **U**→`CL-1b` (lift); **D**→`C-18` (1-way drop via floor-door) | Pulling `UP*` drops BOTH `DOOR` and `LIFT` by 1 at once! Homing `UP*` from `CL-1b` snaps both back up simultaneously |
| **CL-1b** | `(5,4)` | **Loop 1: The `2` Pedestal & Home Puzzle #2 Payoff** | **Standing:** `[JUMP] [IS] JUMP`; **Completable:** `[JUMP] [IS] _` (high chimney to `2` altar); holds **`2`** | **`2`** (home: N altar); `JUMP` (home: snapped to `[JUMP] [IS]`) | Bedrock; **`2` altar** up a narrow chimney; **crusher hazard** (Home Puzzle #2: bring `UP*` from `CL-1a★` to climb chimney, drop `2` to lower floor, then die holding `UP*` so `UP*` homes to `CL-1a★` and lifts you back out while carrying `2`!); **E doorway** showing `CORE-1`'s `ROCK` seal | **D**→`CL-1a★`; **E**→`CORE-1` (blocked by 3 seals) | Delivers **`2`** to `C-01` (`JUMP IS 2`) or `C-03` (`COYOTE IS 2`); `JUMP IS JUMP` protects `JUMP` until you choose to rebind it later |
| **CL-2a** | `(8,5)` | **Loop 2: Mid-Flight Transform Swap** | **Completable:** `[LIFT] [IS] _` + `DOOR` (throwable from rising lift!) | `DOOR` (home: launch ledge) | Bedrock; tall shaft with a rising `LIFT` (transformed from `DOOR` in `C-05`), mid-shaft side alcove to `CL-2b`, and 1-way drop to `C-03` | **E**←`C-05` (via transformed door); **U/mid**→`CL-2b`; **D**→`C-03` (1-way drop) | Ride lift up, **throw `DOOR` mid-flight** into `[LIFT] [IS] _` (with `C-09` broken) → lift converts back to stationary door-bridge at mid-height! |
| **CL-2b** | `(8,4)` | **Loop 2: Key Loop `IS` (Reward)** | **Standing:** `[LIFT] IS [LIFT]` | **`IS`** (home: between two anchored `[LIFT]`s — **unique portable `IS`!**) | Bedrock; W alcove receives **1-way Core exit** (stone stopper pushed from `CORE-2`) | **D**→`CL-2a`; **W**←`CORE-2` (1-way shortcut out of Core) | Pulling **`IS`** lets the player assemble completely free-standing sentences anywhere in the world |
| **CL-3a** | `(7,3)` | **Loop 3: Window Loop East (Chute Receiver, Machine 3)** | **Completable:** `[JUMP] [NEEDS] _` (positioned directly beneath `C-10`'s word chute!) | *(receives `LIFT` dropped from `C-10`)* | Bedrock; **floor viewing grate** looking straight down into `CORE-2 (7,4)` (`GRAVITY IS DOWN` visible glowing below!) | **U**→`C-10`; **W**→`CL-3b` | `C-10`'s dropped `LIFT` snaps into `[JUMP] [NEEDS] LIFT` here, rewiring lifts across Centre into pogo surfaces! |
| **CL-3b** | `(6,3)` | **Loop 3: Window Loop West (Core Status Board)** | **Completable:** `[JUMP] [IS] _` + `UP` (suspended over grate; usable as step or chimney launch) | `UP` (home: grate ledge) | Bedrock; **floor viewing grate** looking straight down into `CORE-1 (6,4)` (all 3 seals — Rock, Ice, Wood — visible side by side!); Apex skylight beam at `x=240`; narrow chimney up to `C-11★` | **E**→`CL-3a`; **U**→`C-11★` (chimney via `JUMP IS UP`) | Live visual status board for the 3 Core seals |
| **CL-4a** | `(10,6)` | **Loop 4: Trial Loop `COYOTE` (1/3)** | **Completable:** `[COYOTE] [IS] _` + `1` | `1` (home: mid-platform) | Bedrock; 4 tiny 16c pillars over reset-pit (spaced for `COYOTE IS 2`, stacks to `COYOTE = 3` here) | **W**→`C-04` (96c chasm); **E**→`CL-4b`; **U**←`CL-4c` (drop down) | `COYOTE IS 2` (entry) + local `+1` (`= 3`, 0.3s air-walk) |
| **CL-4b** | `(11,6)` | **Loop 4: Trial Loop `COYOTE` (2/3)** | **Completable:** `[LIFT] [IS] _` + `UP` (far-wall socket!) | `UP` (home: W launch ledge) | Bedrock; wide chasm where you air-walk off the ledge and **throw `UP` mid-air** into the far wall's `[LIFT] [IS] _` socket to catch the rising lift | **W**→`CL-4a`; **U**→`CL-4c` (via triggered lift) | `COYOTE = 2` or `3` + mid-air aimed throw |
| **CL-4c** | `(10,5)` | **Loop 4: Trial Loop `COYOTE` (3/3 Reward)** | **Completable:** `[LIFT] [IS] _` + `DOWN`; holds loose **`COYOTE`** | **`COYOTE`** (home: N pedestal); `DOWN` (home: E ledge) | Bedrock; viewing window E toward NE Sand; 1-way drop W into `C-05` | **D**→`CL-4b` / `CL-4a`; **W**→`C-05` (1-way drop) | Portable **`COYOTE`** lets you build `COYOTE IS 3` in NE/S without returning to `C-03` |
| **CL-5a** | `(6,5)` | **Loop 5: Secret Loop `NOT` (1/2, Layer 2)** | **Completable:** `[DOOR] [IS] _` + `DOWN` (ceiling-mounted for `GRAVITY IS UP`!) | `DOWN` (home: ceiling alcove) | Bedrock; entered from `C-01` ceiling (after clearing `ROCK` plug) under `GRAVITY IS UP` or `JUMP IS 2`+`DASH IS UP`; Apex skylight at `x=240` | **D**→`C-01` (through cleared `ROCK` plug); **E**→`CL-5b` | `GRAVITY IS UP` turns ceiling into walkable floor to reach `DOWN` and open inverted door |
| **CL-5b** | `(7,5)` | **Loop 5: Secret Loop `NOT` (2/2, Layer 2)** | **Completable:** `[DOOR] [IS] _` + `UP` + **`NOT`** | **`NOT`** (home: E altar); `UP` (home: floor) | Bedrock; vault door to 1-way exit grate down into `C-02 (7,6)` | **W**→`CL-5a`; **D**→`C-02` (1-way drop) | Teaches **`NOT`**; carrying `NOT` to `C-01` enables `JUMP NEEDS NOT GROUND` (**flight!**) |

---

### 4.3 Core & Apex (`CORE-1..2`, `APEX-1..2`, 4 screens)

| ID | Grid | Role | Room Sentence(s) | Words & Homes | Matter & Objects | Exits | Rule States That Change It |
|---|---|---|---|---|---|---|---|
| **CORE-1** | `(6,4)` | **Three-Seal Vault** — concentric order-independent physical seals | **Completable:** `[DOOR] [IS] _` + `UP` | `UP` (home: inner side of Wood seal) | Bedrock corridor + 3 seal plugs (32c thick each, 48c air gaps + drain/smoke flues): **1. `ROCK`** (W, `x=120`), **2. `ICE`** (mid, `x=200`), **3. `WOOD`** (E, `x=280`); skylight at `x=240` | **W**←`CL-1b`; **E**→`CORE-2` (behind all 3 seals) | **NE seal:** `ROCK IS WEAK` + thrown word (or `ROCK IS SAND`); **NW seal:** `ICE IS WATER` (drains via floor grate); **S seal:** `WOOD IS HOT` (burns, vents up flue) |
| **CORE-2** | `(7,4)` | **Gravity Heart** — holds the unique `GRAVITY` word | **Standing:** `GRAVITY* [IS] DOWN*` | **`GRAVITY*`** (home: W slot); **`DOWN*`** (home: E slot) | Bedrock; small **crusher hazard** (**Home Puzzle #3**); E exit with **stone stopper** (1-way shortcut into `CL-2b (8,4)`) | **W**→`CORE-1`; **E**→`CL-2b` (1-way shortcut) | Pulling `GRAVITY*` makes the **entire world weightless** while carried; dying while holding `GRAVITY*` snaps it home (`GRAVITY IS DOWN` restored everywhere) |
| **APEX-1** | `(6,1)` | **Apex Approach** — finale sideways-gravity landing & upward launch | **Completable:** carried snapped `GRAVITY IS L/R` + `UP` | **`UP`** (home: central pedestal) | Bedrock; **skylight grate** in floor (`x=224..256`, looking straight down 5 screens to Start!); open ceiling chimney (`x=224..256`) into `APEX-2` | **W**←NW `(5,1)` (sideways Hera drop under `GRAVITY IS RIGHT`); **E**←NE `(7,1)` (sideways Hera drop under `GRAVITY IS LEFT`); **U**→`APEX-2` (under `GRAVITY IS UP`) | Carry snapped `GRAVITY IS RIGHT` (from NW) or `GRAVITY IS LEFT` (from NE) into `APEX-1`, swap direction word for `UP` → `GRAVITY IS UP` → fall upward into `APEX-2` |
| **APEX-2** | `(6,0)` | **Apex Summit** — finale destination | **Completable:** `[DOOR] [IS] _` + `UP` | `UP` (home: summit pedestal) | Bedrock; open-sky balcony; floor chimney down to `APEX-1`; radiant skylight source | **D**→`APEX-1` | Snapping `DOOR IS UP` opens the final summit balcony under `GRAVITY IS UP` |

---

## 5. Loop Logic (How Going All the Way Around Works)

1. **Start at `C-01 (6,6)`**: West into `C-18` is a 110c one-way drop (too high for `JUMP IS 1`). East into `C-02` is open.
2. **Waking the Hidden Counterweight (`C-02` & `C-04`)**:
   - In `C-02`, pull `DOWN*` out of `[DOOR] [IS] DOWN*` → the hidden `[DOOR] [IS] UP*` in `CL-1a★` instantly takes over (**`DOOR = +1`**), raising the east ceiling-door!
   - In `C-04`, pull `DOWN*` out of `[LIFT] [IS] DOWN*` → the hidden `[LIFT] [IS] UP*` in `CL-1a★` instantly takes over (**`LIFT = +1`**), raising the lift to `C-05`!
3. **East & North Arcs (`C-05 → C-10`)**:
   - Pass `C-05`'s Baba Crossroads (blocked by `C-06`'s `DOOR IS DOOR`), break `C-06` to open Side Loop 2 (`CL-2a`/`CL-2b`), pass the NE Crossing (`C-07`/`C-08`), see `C-09`'s `LIFT IS LIFT` resting on a wooden bridge, and solve `C-10 → CL-3a`'s word-drop chute (`JUMP NEEDS LIFT`) while peeking into Core.
4. **Flipping the Ring on the Far Side (`C-11★`)**:
   - West exit is a **floor-door** (closed under `DOOR = +1`). Snapping both `DOWN`s into `C-11★`'s crossing `[DOOR] [IS] _` ×2 tips global `DOOR` to **`-1` (`DOWN`)** — opening `C-12` AND closing `C-02` behind you with zero backtracking!
5. **West Arc & Return (`C-12 → C-18 → C-01`)**:
   - See the NW Crossing ledge (`C-14`), drop `UP` down `C-15`'s chute into `C-16`'s sealed chamber (`JUMP IS UP`) to unlock `CL-1a★`, discover the **Master Counterweight `UP*`**, execute **Home Puzzle #2** in `CL-1b` to carry **`2`** out, build **`JUMP NEEDS DOOR`** in `C-18` to climb over the closed door back into `C-01`, and snap **`JUMP IS 2`**!

---

## 6. Hera Crossings (In & Out of Centre)

| Crossing | Visible-But-Unreachable Ledge | Required Rule Set | Exact Drop Spot | One-Way Shortcut Opened Afterwards |
|---|---|---|---|---|
| **Centre → NW Water** | Isolated W ledge in `C-14 (4,3)` (`x=20..110`), behind a 160c bedrock divider; water drips from open W doorway to NW `(3,3)` | **`JUMP IS 2`** (built in `C-01` using `2` from `CL-1b`) | Climb `C-12 (5,2)`'s 140c sheer bedrock step to upper gallery → walk W to `C-13 (4,2)` upper balcony → drop through **left hole `x=40..88`** (decoy `x=140..190` drops to `C-14` main floor; optional `JUMP IS DOWN` gives precision drop) | Push the **stone stopper** off E edge of `C-14`'s NW ledge; falls to base of 160c divider, forming a permanent stepping stone (passable with `JUMP IS 1`) |
| **Centre → NE Sand** | Isolated E ledge in `C-07 (9,3)` (`y=90`, `x=380..460`) above the deep water basin; sand trickles from open E doorway to NE `(10,3)` | **`WATER IS SOLID`** (built in NW Water) | In `C-08 (9,2)`, climb the **solidified waterfall pillar** (`x=340`) onto E balcony → drop through **gap `x=400..440`** onto `C-07`'s NE ledge | Push the **stone stopper** off W edge of `C-07`'s NE ledge into the basin edge, forming a permanent step (plus return chute from NE `(10,2)` into `C-08`) |
| **Centre → S Fire** | Safe stone ledge inside S `(7,7)` (`x=330..370`) visible down `C-02 (7,6)`'s deep water shaft, flanked by lava pools (`x=80..280` and `x=400..460`) | **`WATER IS UP`** (built in NW Water; + `GRAVITY IS DOWN` = weightless water) | Wait for water in `C-02`'s shaft to float upward into the ceiling pocket (player floats on water with no swim-down) → drop straight down at **`x=330..370`** onto S `(7,7)`'s safe ledge | On S `(7,7)`'s east wall, a permanent climb/lift shortcut opens back up to Centre (detailed in `03-region-s-fire.md`) |
| **Finale → Apex** | `APEX-1 (6,1)` & `APEX-2 (6,0)` above `C-11★`'s skylight grate (light visible from `C-01` on frame 1) | **`GRAVITY IS RIGHT`** (from NW `(5,1)`) or **`GRAVITY IS LEFT`** (from NE `(7,1)`), carried as a live snapped 3-word group, then **`GRAVITY IS UP`** in `APEX-1` | Carry snapped `GRAVITY IS RIGHT` in NW `(5,1)` and fall sideways east through `y=110..170` into `APEX-1 (6,1)` (or west from NE `(7,1)` with `GRAVITY IS LEFT`) → swap direction word for `UP` on `APEX-1`'s pedestal → fall straight up through `x=224..256` into `APEX-2 (6,0)` | `APEX-1` has an open drop back down to NW/NE ledges once `GRAVITY` is switched |

---

## 7. Home Puzzles, Destruction Gates & Switchboard Audit

### 7.1 Home Puzzles (3 in Centre)
1. **Home Puzzle #1 — Remote Lift Brake (`C-04 → C-07`, Optional Shortcut/Cache):**
   - Pull `DOWN*` from `[LIFT] [IS] DOWN*` in `C-04 (9,6)` so `CL-1a★`'s `LIFT IS UP*` carries you up through `C-05` → `C-07`. Keep carrying `C-04`'s `DOWN*`. Inside `C-07`, step into the **crusher pocket** while holding `DOWN*` → `DOWN*` teleports home to `C-04`, restoring `LIFT = 0` (freezing lifts mid-shaft so you can cross from mid-elevation perches).
2. **Home Puzzle #2 — Master Counterweight Restore (`CL-1a★ → CL-1b`, Critical Path for `2`):**
   - Pull `UP*` from `CL-1a★`'s crossroads (`[DOOR] [IS] UP*` × `[LIFT] [IS] UP*`) and carry it into `CL-1b (5,4)`. Snap `UP*` into `CL-1b`'s `[JUMP] [IS] _` to jump straight up the narrow chimney and knock **`2`** down to the lower floor. You can only carry ONE word out (`2` OR `UP*`), and the exit lift back up/out needs `LIFT = +1`. Pull `UP*` back out and **die in `CL-1b`'s crusher while holding `UP*`** → `UP*` teleports home to `CL-1a★`'s crossroads → `LIFT` pops back to `+1` (`UP`), while **`2`** remains sitting on the floor for you to carry straight out to `C-01`!
3. **Home Puzzle #3 — Weightless Crossing (`CORE-2 → Centre`, Finale):**
   - Pull `GRAVITY*` out of `GRAVITY* [IS] DOWN*` in `CORE-2 (7,4)` to float weightlessly across chasms; **die while holding `GRAVITY*`** to snap `GRAVITY IS DOWN` back everywhere at once.

### 7.2 Destruction Gates in Centre
| Room | Material | Process That Removes It | What It Opens | Safe If Triggered Globally? |
|---|---|---|---|---|
| `CORE-1 (6,4)` | `ROCK` (Layer 1) | `ROCK IS WEAK` + thrown word (or `ROCK IS SAND`) | Core Seal 1/3 | Yes (no structural floors use `ROCK`) |
| `CORE-1 (6,4)` | `ICE` (Layer 2) | `ICE IS WATER` (NW seal) | Core Seal 2/3 | Yes (drains via floor grate) |
| `CORE-1 (6,4)` | `WOOD` (Layer 3) | `WOOD IS HOT` (S seal) | Core Seal 3/3 | Yes (vents up 4c bedrock flue) |
| `C-17 (4,6)` | `ROCK` wall | `ROCK IS WEAK` + thrown word / `DIG` / `ROCK IS SAND` | Opens sealed `[LIFT] [IS] _` chamber + fast tunnel to `C-18` | Yes |
| `C-01 (6,6)` | `ROCK` ceiling plug | `ROCK IS WEAK` / `SAND` + upward reach | Entrance to **Secret Loop 5 (`CL-5a/5b`, `NOT`)** | Yes |
| `C-09 (8,2)` & `C-17 (4,6)` | `WOOD` bridge / scaffold | `WOOD IS HOT` (S seal side effect) | In `C-09`, drops `LIFT` off bridge and **auto-breaks `LIFT IS LIFT`**! | **Audited safe:** lower bedrock routes in both rooms are 100% passable with `JUMP IS 1` |

### 7.3 Switchboard Audit (Centre Nouns)

- **`JUMP`**:
  - Starting: `[JUMP] [IS] 1*` × `[JUMP] [NEEDS] [GROUND]` (`C-01`), `[JUMP] [IS] JUMP` (`CL-1b`).
  - Additional completable: `[JUMP] [IS] UP` (`C-07`, `C-12`, `C-16`, `CL-1b`, `CL-3b`), `[JUMP] [IS] DOWN` (`C-13`), `[JUMP] [NEEDS] LIFT/DOOR` (`C-08`, `C-18`, `CL-3a`).
  - **Audit:** Only **1** `JUMP IS <number>` slot exists (`C-01`), preventing premature double-jump. `C-12`'s 140c step is sheer bedrock (no door or lift beside it), so `JUMP NEEDS DOOR`/`LIFT` cannot sequence-break NW!
- **`COYOTE`**:
  - Starting: `[COYOTE] [IS] 1*` (`C-03`).
  - Additional: `[COYOTE] [IS] 1` (`CL-4a`, gated behind `COYOTE IS 2` chasm) + portable `COYOTE` reward (`CL-4c`).
  - **Audit:** Cannot stack `COYOTE = 2` before fetching `2` from `CL-1b`.
- **`DOOR`**:
  - Starting: `[DOOR] [IS] DOWN*` (`C-02`, `-1`) + `[DOOR] [IS] UP*` (`CL-1a★`, `+1`) = **net `0`**. Plus `[DOOR] [IS] DOOR` (`C-06`, protects `DOOR`).
  - Additional: `C-05` (`DOOR IS LIFT` crossroads), `C-10` (`DOOR IS _`), `C-11★` (`DOWN` ×2 crossing), `CL-5a` (`DOWN`), `CL-5b` (`UP` + `NOT`), `CORE-1` (`UP`), `APEX-2` (`UP`).
  - **Audit:** Pulling `C-02`'s `DOWN*` flips `0 → +1`; `C-11★` flips `+1 → -1`. If `DOOR IS LIFT` converts all doors into lifts, every door-gated room (`C-02`, `C-11★`, `C-18`) remains 100% passable (in `C-18`, you can either ride the converted lift or restore doors via `LIFT IS DOOR` in `C-14`/`CL-2a`!).
- **`LIFT`**:
  - Starting: `[LIFT] [IS] DOWN*` (`C-04`, `-1`) + `[LIFT] [IS] UP*` (`CL-1a★`, `+1`) = **net `0`**. Plus `[LIFT] [IS] LIFT` (`C-09`, protects `LIFT`).
  - Additional: `C-05` (`_ IS UP` crossroads), `C-12` (`UP` crossing), `C-14` (`LIFT IS DOOR`), `C-17` (`DOWN` behind slit), `CL-2a` (`LIFT IS DOOR`), `CL-2b` (`[LIFT] IS [LIFT]`), `CL-4b` (`UP`), `CL-4c` (`DOWN`).
  - **Audit:** Pulling `C-04`'s `DOWN*` flips `0 → +1`. If `LIFT IS DOOR` converts lifts into doors, `C-05`'s `DOOR IS LIFT` can always convert them back—and `C-04`/`C-05`/`C-16` stay navigable with `JUMP NEEDS DOOR` or `DOOR IS UP`!
- **`GRAVITY`**:
  - Starting: `GRAVITY* [IS] DOWN*` (`CORE-2`). Unique in the entire world.

---

## 8. Exact Word Copies & Homes (Centre + Core + Apex)

| Word | Anchored Copies | Loose Copies (and Homes) | Notes |
|---|---|---|---|
| `JUMP` | 9 (`C-01`, `C-07`, `C-08`, `C-12`, `C-13`, `C-16`, `C-18`, `CL-1b`×2, `CL-3a`, `CL-3b` → **11**) | 1 (`CL-1b` in `[JUMP] [IS] JUMP`) | Only `C-01` accepts a number before `2` is fetched |
| `COYOTE` | 2 (`C-03`, `CL-4a`) | 1 (`CL-4c` Trial reward) | Portable `COYOTE` |
| `DOOR` | 10 (`C-02`, `C-05`, `C-06`, `C-10`, `C-11★`, `C-15`, `CL-1a★`, `CL-5a`, `CL-5b`, `CORE-1`, `APEX-2` → **11**) | 5 (`C-06` shield, `C-08`, `C-14`, `C-18`, `CL-2a`) | Used for `DOOR IS DOOR`, `LIFT IS DOOR`, `JUMP NEEDS DOOR` |
| `LIFT` | 10 (`C-04`, `C-09`, `C-12`, `C-14`, `C-17`, `CL-1a★`, `CL-2a`, `CL-2b`×2, `CL-4b`, `CL-4c` → **11**) | 3 (`C-05`, `C-09` shield on wood, `C-10` chute) | Used for `DOOR IS LIFT`, `LIFT IS LIFT`, `JUMP NEEDS LIFT` |
| `GRAVITY` | 0 | **1** (`CORE-2`, `GRAVITY*`) | Unique in entire game |
| `IS` | 30 (incl. 2 in `C-05`, `C-11★`, `C-12`, `CL-1a★`) | **1** (`CL-2b`, Key Loop `IS` reward) | Unique portable `IS` in Centre |
| `NEEDS` | 4 (`C-01`, `C-08`, `C-18`, `CL-3a`) | 0 | Permanently anchored in Centre |
| `GROUND` | 1 (`C-01`) | 0 | Permanently anchored |
| `1` | 0 | **3** (`C-01` `1*`, `C-03` `1*`, `CL-4a` `1`) | `CL-4a` gated by `COYOTE IS 2` |
| `2` | 0 | **1** (`CL-1b`, Key Loop `2` reward) | Scarce number (`JUMP` vs `COYOTE`) |
| `UP` | 1 (`C-05` crossroads `[UP]`) | **9** (`C-07`, `C-12`, `C-15` chute, `CL-1a★` `UP*`, `CL-3b`, `CL-4b`, `CL-5b`, `CORE-1`, `APEX-1`, `APEX-2` → **10**) | Only `CL-1a★`'s `UP*` starts snapped! |
| `DOWN` | 0 | **9** (`C-02` `DOWN*`, `C-04` `DOWN*`, `C-11★`×2, `C-13`, `C-17`, `CL-4c`, `CL-5a`, `CORE-2` `DOWN*`) | Cut down from 13 to 9 (no redundant sockets) |
| `NOT` | 0 | **1** (`CL-5b`, Secret Loop reward) | Second layer; unique in Centre |
