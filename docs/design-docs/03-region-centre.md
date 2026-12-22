# 03 — Region Design: Centre (Stone) + Core + Apex (v10)

Gameplay design only (no worldbuilding, story, names, or tone). Faithfully follows `01-gdd.md` and `02-world.md` with zero local rule exceptions. Marking: **(decided)** = locked by earlier docs; **(proposal)** = designer call open to director revision.

## 0. Rules & Geometry Constants (Shared Contract)

1. **Global Rules & Vector Math (decided):** Every snapped sentence anywhere in the world is true everywhere; locality comes strictly from level design (`01-gdd.md §1`, `02-world.md §2.8`). Directions add linearly with gravity (`GRAVITY IS DOWN` = `−1` vertical):
   - `UP` (`+1`) + `DOWN` (`−1`) = net `0` → **stationary where it is** (no spring-loaded auto-return).
   - `WATER IS UP` + `GRAVITY IS DOWN` = **weightless water**: water lifts into floating blobs, revealing beds and shafts (`02-world.md §5.2`, `§6`).
   - **No `GRAVITY IS …` sentence** (e.g. `GRAVITY*` pulled in `CORE-2`): everything floats in place—player, words, crates, powders, and liquids stop falling, and gases stop rising (`01-gdd.md §3.3`). There is no free 360° air-swimming; moving through zero-G requires pushing off a surface (`JUMP`, `DASH`, or `CLIMB`) or snapping a new `GRAVITY IS LEFT/RIGHT/UP` sentence.
2. **Water, Ice & Protection (`X IS X`):**
   - `WATER IS SOLID` turns water solid (walkable/climbable; counts as a solid floor for `GROUND` refills; stays `WATER`).
   - `WATER IS COLD` freezes still water into `ICE` (counts as `GROUND`; never encases the player or words, pushing bodies to the nearest free cell).
   - `ICE IS WATER` converts `ICE` to `WATER` while it stands (`WATER IS COLD` cannot form new ice while active).
   - `X IS X` blocks direct same-subject `X IS Y` transforms on matter and objects (`DOOR IS DOOR`, `LIFT IS LIFT`, `ICE IS ICE`), and on buttons keeps the original action alongside a rebind (`JUMP IS JUMP` + `JUMP IS DIG`). It does not block properties (`SOLID`, `WEAK`, `HOT`, `COLD`, `FLOAT`) or temperature chemistry (`01-gdd.md §3.4`, `02-world.md §2.13`).
3. **Doors & Lifts (Track Axes & Global Switches):**
   - `DOOR` and `LIFT` slide along their installed track axis until blocked, then stop (`01-gdd.md §3.6`). Vertical-track devices ignore `LEFT`/`RIGHT`; horizontal-track devices ignore `UP`/`DOWN`; **bolted** devices never move by direction sentences while keeping their noun type (`02-world.md §2.8`). Every Centre door and lift is vertical-track or bolted, so NW's `LIFT IS LEFT` moves nothing in Centre.
   - **Global crystal-switch pairing:** At net `0`, doors and lifts remain at their current stop.
      - **Top-open doors** slide `UP` (`DOOR > 0`) to open into a ceiling pocket, and slide `DOWN` (`DOOR < 0`) to close.
      - **Bottom-open doors** slide `DOWN` (`DOOR < 0`) to open into a floor pocket, and slide `UP` (`DOOR > 0`) to close.
      - Flipping net `DOOR` between `+1` and `−1` simultaneously opens one set and closes the other.
   - **No room-scoped conversions:** Centre uses zero `DOOR IS LIFT` or `LIFT IS DOOR` switches.
4. **Snapping, Crossing & Grammar:**
   - Words snap magnetically end-to-end in world-axis reading order (left→right or top→bottom). A word at the intersection of a horizontal and a vertical sentence belongs to **both** sentences (e.g. one `UP` in a crossing `[DOOR] [IS] _` × `[DOOR] [IS] _` adds `+2` to `DOOR`).
   - Invalid subject–value pairs do not glow and do nothing (`01-gdd.md §3.3`).
   - `NOT` wins over a matching positive sentence (`01-gdd.md §3.4`).
5. **Homing & Restart:**
   - Lost words (in lava, buried, or sunk under `≥32c` of water for several seconds) fade and reappear at their **home** slot/pedestal; carried words go home at once on death (`01-gdd.md §3.1`). Word homing and global rule updates are always instant and global even while off-screen rooms pause simulation (`01-gdd.md §5`).
   - **Restart** rewinds the current room's matter, room words, and room sentences to how they were on entry; changes in other rooms persist (`01-gdd.md §6`).
6. **Core Seal Exclusivity (`CORE-1`):** The three Core seals are bedrock-banded plugs that yield only to their designated global processes (`02-world.md §2.15`): `ROCK` (`ROCK IS WEAK` + impact, or `ROCK IS SAND`), `ICE` (`ICE IS WATER`), and `WOOD` (`WOOD IS HOT`).
7. **Movement & Geometry Constants (proposal):**
   - Hitbox `8×16`; word `16×8` (upright); comfortable throw `~140c`; run speed `480c/s`; gravity `6400c/s²`. 45° ramps are walkable; no jump fires inside a `16c` crawlway.
   - **Buttons combine counts, needs, and direction (`01-gdd.md §3.6`):**
      - `JUMP IS n`: `n` charges per refill (numbers add). Standard jump = `72c` rise, `144c` level reach per charge.
      - `JUMP IS UP`: directs every charge straight upward (`108c` vertical rise per charge; counts and needs still apply, so `JUMP IS 2` + `JUMP IS UP` gives two `108c` vertical boosts).
      - `JUMP IS GLIDE`: rebinds the jump button to a steady glide while held; counts, needs, and direction still apply.
      - `COYOTE IS n`: `0.1 s` (`48c`) of level air-walk per count after leaving a refill surface; jumping ends the grace. `C-03`'s `[COYOTE] [IS] [1]` (`48c`) stands all game.

| Movement State | Max Rise | Max Level Reach | Notes |
| --- | --- | --- | --- |
| `JUMP IS 1` | 72c | 144c | Standard steps `≤56c` |
| `JUMP IS 2` | 144c | 288c | Clears `132c` sheer steps (`C-12`, `C-15`, `CL-2a`) |
| `JUMP IS 1` + `JUMP IS UP` | 108c | — | Clears `96c` vertical chimneys (`C-09`, `C-16`); still misses `132c` |
| `JUMP IS 2` + `JUMP IS UP` | 216c | — | Combines both charges with upward boost |
| `COYOTE IS n` air-walk | 0 | `48c × n` | `COYOTE 3` = `144c`; `COYOTE 4` = `192c`; `COYOTE 5` = `240c` |

## 1. World Grid Anchor & Centre Footprint

World grid is **14×12 screens** (`x = 0..13` left→right, `y = 0..11` top→bottom). Each screen = **480×270 cells**. External border touchpoints to NW, NE, S, and Apex are preserved.

| Region | Grid Bounding Footprint (proposal) | Target Screens | Touches Centre At |
| --- | --- | --- | --- |
| **Apex** | `(6,0)–(6,1)` | 2 | `(6,1)` above `C-11★ (6,2)` (skylight grate; entered sideways from NW `(5,1)` or NE `(7,1)`) |
| **Centre** | Main ring `x = 4..9, y = 2..6`; interior `x = 5..8, y = 3..5`; outer Trial Loop `(10,6),(11,6),(10,5)` | **33** (18 main + 11 side + 2 Core + 2 Apex) | Hub |
| **NW Water** | `x = 0..3, y = 0..5` + `(4,1)–(5,1)` | ~26 | `C-14 (4,3)` ↔ NW `(3,3)` (Hera drop); `C-13 (4,2)` ┆grate under NW `(4,1)`; `(5,1)` ↔ `APEX-1 (6,1)` |
| **NE Sand** | `x = 10..13, y = 0..4` + `(8,0)–(9,1)` + `(7,1)` | ~26 | `C-07 (9,3)` ↔ NE `(10,3)` (Hera drop); `C-08 (9,2)` ← NE `(10,2)` (return chute); `(7,1)` ↔ `APEX-1 (6,1)` |
| **S Fire** | `x = 3..10, y = 7..11` | ~26 | `C-02 (7,6)` ↔ S `(7,7)` (Hera drop + return shortcut) |

### Centre + Core + Apex Screen-Grid Map

```
        x=4      x=5      x=6      x=7      x=8      x=9      x=10     x=11
y=0                     [APEX-2]
                           ▲▼ GRAVITY IS UP/DOWN
y=1  (NW 4,1) (NW 5,1)◀▶[APEX-1]◀▶(NE 7,1)
       ┆grate              ┆ skylight grate
y=2   [C-13]───[C-12]◀▶ [C-11★]──[C-10]───[C-09]───[C-08]◀──(NE 10,2)
       │ ▼Hera           │stair   │stairs           │lift
y=3◀═▶[C-14]   (solid)  [CL-3b]──[CL-3a]   (solid) [C-07]◀═▶(NE 10,3)
(NW)   │                 ┆grate   ┆grate            │
y=4   [C-15]   [CL-1b]◀▶[CORE-1]─[CORE-2]▶[CL-2b]  [C-06]
       ▼132c    │stair                     │132c    │
y=5   [C-16]◀─▶[CL-1a★] [CL-5a]──[CL-5b]  [CL-2a]◀▶[C-05]◀──[CL-4c]
       │ramp    ▼door    ▲R ▼door ▼1-way   ▼1-way   │lift    ▲
y=6   [C-17]───[C-18]◀─▶[C-01]───[C-02]◀▶ [C-03]───[C-04]◀▶ [CL-4a]──[CL-4b]
               door-climb        ▼Hera                       ▲(upper bridge)
y=7                            (S 7,7)
```

**Map key:** `C-01..C-18` = main loop (18 screens, starting at `C-01 (6,6)` counter-clockwise); `CL-1..CL-5` = side loops (11 screens); `─`/`│` two-way; `▶◀▲▼` one-way; `◀▶` conditional two-way; `◀─▶` two-way with a one-way leg; `◀═▶` two-way after pushing a crossing stopper; `┆` viewing grate / Apex skylight shaft (`x=224..256`).

## 2. Five Pure-Rule Eureka Contraptions

1. **Crossing Grammar on Frame 1 (`C-01`):** `[JUMP] [IS] 1*` (horizontal) crosses `[JUMP] [NEEDS] [GROUND]` (vertical) on a shared `[JUMP]`. Pulling `1*` kills your jump immediately; later, `NOT` snaps into the open horizontal `[JUMP] [NEEDS] _ [GROUND]` sharing that same `[GROUND]`.
2. **Hidden Counterweights & Crossing ×2 (`C-02` + `C-04` + `C-06` + `CL-1a★` + `C-11★`):** Pulling `C-02`'s `DOWN*` unexpectedly opens the E gate (`DOOR IS UP — ???` pings from `CL-1a★`); pulling `C-04`'s `DOWN*` raises the lift (`LIFT IS UP — ???` pings from `C-06` and `CL-1a★`). On the far side, snapping one `DOWN` into `C-11★`'s crossing adds `−2` (`DOOR` flips `+1 → −1`), shutting `C-02` behind you while opening `C-11★` W and `C-05` W.
3. **Home Puzzle #1 — Sinking a Word to Ride Up (`C-06` → `C-07`):** `C-07`'s lift to `C-08` sits at the top (`LIFT = +1`). Pulling `UP*` from `C-06`'s `LIFT` crossing drops net `LIFT` by 2 (`+1 → −1`), bringing the lift down. Carrying `UP*` into `C-07`, tossing it into the deep spring basin (`≥32c`), and stepping onto the lift lets `UP*` fade home to `C-06` (`LIFT` jumps back to `+1`) and lift you to `C-08`.
4. **Home Puzzle #2 — The Signature `LIFT`→`DOOR`→Home Loop (`CL-1a★` → `CL-1b`):** Pulling `UP*` out of `CL-1a★`'s `LIFT` crossing drops `CL-1b`'s pit lift (`LIFT = −1`). Carrying that same `UP*` up to `CL-1b`'s `DOOR` crossing flips `DOOR` (`−1 → +1`), opening the vault to the `2` pit. Grabbing `UP*` from the inside lip (vault shuts behind you), dropping into the pit, tossing `UP*` into the cistern, and grabbing `2` on the lift sends `UP*` home to `CL-1a★` (`LIFT = +1`)—lifting you and `2` up to the exit ledge.
5. **Climb the Locked Door & the Hera Drop (`C-18` → `C-01` → `C-12` → `C-13` → `C-14`):** `C-18`'s bolted 170c `DOOR` can never open; snapping `JUMP NEEDS DOOR` turns its face into a climbable ladder back to `C-01`. Swapping `2` into `C-01` (`JUMP IS 2`) lets you scale `C-12`'s `132c` step, snap `UP` into `C-13`'s balcony crossing (`DOOR` flips `−1 → +1`, sliding the trapdoor open right beside you), and drop through the exact hole onto `C-14`'s NW ledge.

## 3. Notation & Sentence Conventions

- **`[WORD]`**: anchored in a wall (cannot move; loose words snap to it).
- **`WORD*`**: loose word whose **home** is that sentence slot (starts snapped).
- **`WORD`** (unmarked): loose word resting on a floor/pedestal (starts unsnapped).
- **`_`**: empty anchored slot (accepts any word; invalid grammar is inert).
- **Every room** holds at least one complete sentence, either **Standing** at start or **Completable** from words inside that room (`01-gdd.md §1`, `02-world.md §2.6`).

## 4. Room-by-Room Specification (33 Screens)

### 4.1 Main Loop (`C-01` to `C-18`, 18 screens)

| ID | Grid | Role | Room Sentence(s) | Words & Homes | Matter & Objects | Exits | Rule States That Change It |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **C-01** | `(6,6)` | **Start / Skylight** — crossing grammar, carry-the-rule, Apex preview | **Standing (crossing):** `[JUMP] [IS] 1*` (horiz.) × `[JUMP] [NEEDS] [GROUND]` (vert.), sharing `[JUMP]`. Open 2nd-layer slot `[JUMP] [NEEDS] _ [GROUND]` sharing `[GROUND]` | `1*` (home: slot) | Bedrock; Apex skylight beam `x=224..256`; `ROCK` ceiling plug `x=260..290` hiding `CL-5a`; W bedrock steps (`≤56c`) to `C-18`'s bolted door | **E**↔`C-02`; **W**↔`C-18` (over door with `JUMP NEEDS DOOR`); **U**→`CL-5a` (`ROCK` plug); **U**↔`CL-5a` (Bottom-open floor-door) | Pull `1*` → no jump. Swap in `2` → `JUMP IS 2`. Snap `NOT` into `_` → `JUMP NEEDS NOT GROUND` (flight, 2nd layer). `ROCK IS WEAK`/`SAND` opens plug |
| **C-02** | `(7,6)` | **First Break & S-Crossing** | **Standing:** `[DOOR] [IS] DOWN*` (`−1`) | `DOWN*` (home: slot) | Bedrock; **Top-open E gate** (starts DOWN/closed; `DOOR > 0` opens); deep water floor shaft `x=300..390` fed by `C-07`'s spring overflow, above S `(7,7)`'s ledge `x=330..370` | **W**↔`C-01`; **E**↔`C-03` (Top-open gate); **D**↔S `(7,7)` (Hera drop); **U**←`CL-5b` (one-way grate) | Pull `DOWN*` → `CL-1a★`'s `UP*` wins (`DOOR +1`) → E gate opens. `C-11★` flip (`DOOR −1`) shuts it. `WATER IS UP` lifts water out of shaft → fall at `x=330..370` onto S's ledge. `WATER IS SOLID`/`COLD` turns shaft into a floor |
| **C-03** | `(8,6)` | **Coyote Hall** — `COYOTE` & wood preview | **Standing:** `[COYOTE] [IS] [1]`; **Completable:** `[COYOTE] [IS] _` | *(all anchored)* | Bedrock; three narrow pillars over a dry trench; burnable `WOOD` catwalk across trench with lower bedrock stepping stones (burn-safe) | **W**↔`C-02`; **E**↔`C-04`; **U**←`CL-2a` (one-way drop) | `1*` here → `COYOTE 2` (`96c`) but no jump. `2` here → `COYOTE 3` (`144c`: opens Trial Loop) while `JUMP` keeps `1*`. `WOOD IS HOT` burns catwalk; bedrock path remains |
| **C-04** | `(9,6)` | **Lift Counterweight & Trial Gate** | **Standing:** `[LIFT] [IS] DOWN*` (`−1`) | `DOWN*` (home: slot) | Bedrock; vertical-track **lift** (starts at bottom; `LIFT > 0` rises to `C-05`); E `16c` crawlway (`y=90`) with `120c` chasm over a safe reset pit | **W**↔`C-03`; **U**↔`C-05` (lift shaft); **E**↔`CL-4a` (120c chasm) | Pull `DOWN*` on lift → `LIFT +1` → rises to `C-05`. Chasm needs `COYOTE 3` (`144c`) |
| **C-05** | `(9,5)` | **Downward Anchor & Loop 2 Gate** | **Standing:** `[LIFT] [IS] [DOWN]` (`−1`, anchored) | *(all anchored)* | Bedrock; **Bottom-open W gate** (starts UP/closed; `DOOR < 0` opens into `CL-2a`); stepped shaft to `C-06` | **D**↔`C-04`; **U**↔`C-06`; **W**↔`CL-2a` (Bottom-open gate); **E**←`CL-4c` (one-way drop) | `C-11★` flip (`DOOR −1`) opens W gate to Side Loop 2 (`IS`) |
| **C-06** | `(9,4)` | **Lift Counterweight #1 & Sand Preview** | **Standing (crossing):** `[LIFT] [IS] UP*` × `[LIFT] [IS] UP*` (`+2`) | `UP*` (shared slot; HP#1 key) | Bedrock; thin **sand chute** from NE (foreshadowing); stepped climb to `C-07` | **D**↔`C-05`; **U**↔`C-07` | Pull `UP*` → `LIFT` drops by 2 (`+1 → −1`), lowering `C-07`'s lift. `SAND IS SOLID` makes chute a fast climbable pillar |
| **C-07** | `(9,3)` | **Spring Basin — Home Puzzle #1 & NE Crossing** | **Completable:** `[JUMP] [IS] _` + `UP` (upper W landing) | `UP` (upper W landing) | Bedrock; **Centre's water `SPRING`** filling a wide basin (spillway waterline `y=196`, floor `y=268`, `72c` deep; overflow pipes to `C-02`); **NE ledge** `x=380..460, y=68` (`128c` above waterline) with stoppered E **stair tunnel**; W vertical **lift shaft** to `C-08` (starts at TOP) | **D**↔`C-06`; **U**↔`C-08` (lift shaft); **E**↔NE `(10,3)` (from NE ledge; two-way after stopper) | **HP#1:** Pull `C-06`'s `UP*` (`LIFT −1`, lift drops), carry into `C-07`, toss into deep basin (`≥32c`), step on lift → `UP*` homes (`LIFT +1`) → ride to `C-08`. **NE crossing:** `WATER IS SOLID` makes basin a solid floor → `JUMP IS 2` (`144c`) reaches NE ledge → push stopper out (stays dry/open even if `SPRING IS LAVA`) |
| **C-08** | `(9,2)` | **NE Corner & Basin Overlook** | **Completable:** `[JUMP] [NEEDS] _` + `LIFT` | `LIFT` (floor pedestal) | Bedrock; overlook window down onto `C-07`'s spring basin and NE ledge; E return chute from NE `(10,2)` | **D**↔`C-07`; **W**↔`C-09`; **E**←NE `(10,2)` (one-way return) | Teaches `JUMP NEEDS LIFT` right beside the lift top; previews NE ledge |
| **C-09** | `(8,2)` | **Wood Span & `JUMP IS UP` Intro** | **Completable:** `[JUMP] [IS] _` + `UP` | `UP` (E ledge) | Bedrock; burnable `WOOD` bridge over a dip with bedrock stepping ledges below (burn-safe); `96c` high overlook shelf | **E**↔`C-08`; **W**↔`C-10` | `JUMP IS UP` (`108c` vertical boost per charge) clears the `96c` shelf. `WOOD IS HOT` burns bridge; bedrock route stays passable |
| **C-10** | `(7,2)` | **Bolted Lift Gallery** | **Completable:** `[JUMP] [NEEDS] _` + `LIFT` | `LIFT` (beside stairs) | Bedrock; **bolted 160c vertical `LIFT` column** (never moves, still counts as `LIFT`) leading to a scenic upper ledge; stairs down to `CL-3a` | **E**↔`C-09`; **W**↔`C-11★`; **D**↔`CL-3a` (stairs) | `JUMP NEEDS LIFT` refills on the bolted lift face to climb the column |
| **C-11★** | `(6,2)` | **Centre Crown — Far-Side Flip** | **Completable (crossing):** `[DOOR] [IS] _` × `[DOOR] [IS] _` + `DOWN` | `DOWN` (E pedestal) | Bedrock; Apex skylight grate `x=224..256`; stair to `CL-3b`; **Bottom-open W gate** (starts UP/closed; `DOOR < 0` opens) | **E**↔`C-10`; **W**↔`C-12` (Bottom-open gate); **D**↔`CL-3b` (stair) | Snap `DOWN` into crossing (`−2` delta) → `DOOR` flips `+1 → −1`: opens `C-11★` W and `C-05` W, shuts `C-02` E and `C-13`'s trapdoor |
| **C-12** | `(5,2)` | **NW Gallery (`JUMP IS 2` Gate)** | **Completable:** `[JUMP] [IS] _` + `UP` (lower floor) | `UP` (lower pedestal) | Bedrock; **`132c` sheer step** to upper gallery (`JUMP IS 1` = `72c` and `JUMP IS 1 + UP` = `108c` both miss; `JUMP IS 2` = `144c` clears) | **E**↔`C-11★`; **W (lower)**↔`C-13` lower; **W (upper)**↔`C-13` balcony | `JUMP IS 2` unlocks upper gallery to `C-13` balcony. Finale `GRAVITY IS UP` walks the ceiling |
| **C-13** | `(4,2)` | **NW Drop Perch & Crossing Switch** | **Completable (crossing, balcony):** `[DOOR] [IS] _` × `[DOOR] [IS] _` + `UP` | `UP` (balcony pedestal) | Bedrock; ceiling grate to NW `(4,1)`; upper balcony (`132c` up) with **correct hole** `x=40..88` under a **Top-open trapdoor** (`DOOR > 0` opens; shut while `DOOR = −1`) and **decoy hole** `x=140..190`; lower-floor stairwell to `C-14` | **E**↔`C-12` (lower/upper); **D**↔`C-14` (stairwell; correct hole → NW ledge; decoy → main floor) | Return with `JUMP IS 2` → snap `UP` into balcony crossing (`+2` delta flips `DOOR` `−1 → +1`) → trapdoor slides UP open (and `C-02` reopens!) → drop through `x=40..88` onto `C-14`'s NW ledge |
| **C-14** | `(4,3)` | **West Wall — NW Crossing Ledge** | **Standing:** `[DOOR] [IS] DOOR*` | `DOOR*` (home: slot) | Bedrock; **NW ledge** `x=20..110, y=90` behind a `170c` bedrock wall with stoppered **stair tunnel** inside | **U**↔`C-13`; **D**↔`C-15`; **W**↔NW `(3,3)` (from ledge; two-way after stopper) | Introduces `X IS X` protection. Push stopper out from NW ledge after Hera drop to open permanent two-way route to NW |
| **C-15** | `(4,4)` | **West Well Drop** | **Standing:** `[LIFT] [IS] LIFT*` | `LIFT*` (home: slot) | Bedrock; **`132c` drop** into `C-16` (one-way with `JUMP IS 1`; climbable with `JUMP IS 2`) | **U**↔`C-14`; **D**↔`C-16` (132c) | Introduces `LIFT IS LIFT` protection. `JUMP IS 2` makes the shaft two-way |
| **C-16** | `(4,5)` | **West Well Chimney** | **Completable:** `[JUMP] [IS] _` + `UP` | `UP` (floor) | Bedrock; **`96c` vertical chimney** to a stone stopper sealing E into `CL-1a★`; walkable 45° ramp down to `C-17` | **U**↔`C-15` (132c); **E**→`CL-1a★` (chimney top, after stopper); **D**↔`C-17` (45° ramp) | Snap `UP` → `JUMP IS UP` (`108c` boost) → climb `96c` chimney → push stopper E into `CL-1a★` (leaves a permanent `48c` step). `JUMP IS UP` combines cleanly with `JUMP IS 2` later |
| **C-17** | `(4,6)` | **West Foundry** | **Standing:** `[DOOR] [IS] DOOR*` | `DOOR*` (home: slot) | Bedrock; `ROCK` wall hiding a ramp shortcut up to `C-16`'s chimney top; burnable `WOOD` scaffold (bedrock floor below stays passable) | **U**↔`C-16` (45° ramp); **E**↔`C-18` | `ROCK IS WEAK`/`SAND`/`DIG` opens ramp shortcut; `WOOD IS HOT` burns scaffold safely |
| **C-18** | `(5,6)` | **Climb the Locked Door** | **Completable:** `[JUMP] [NEEDS] _` + `DOOR` | `DOOR` (W ledge) | Bedrock; **bolted `170c` `DOOR`** on E lip (no track—never moves; open headroom above) | **W**↔`C-17`; **E**↔`C-01` (over bolted door with `JUMP NEEDS DOOR`); **U**←`CL-1a★` (floor-door drop) | Snap `DOOR` → `JUMP NEEDS DOOR` → refill charges on the door face and climb right over into `C-01` (works both ways) |

### 4.2 Side Loops (`CL-1` to `CL-5`, 11 screens)

| ID | Grid | Loop / Job | Room Sentence(s) | Words & Homes | Matter & Objects | Exits | Rule States That Change It |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **CL-1a★** | `(5,5)` | **Loop 1: Hidden Counterweights** | **Standing (two):** `[DOOR] [IS] UP*` (`+1` DOOR); `[LIFT] [IS] UP*` × `[LIFT] [IS] UP*` (`+2` LIFT) | `UP*` (`DOOR` slot); `UP*` (`LIFT` crossing; HP#2 key) | Bedrock; arrival ledge from `C-16`; stair up to `CL-1b`; **Bottom-open floor-door** down to `C-18` (`DOOR < 0` opens) | **W**↔`C-16` (in from chimney; out is drop); **U**↔`CL-1b` (stair); **D**→`C-18` (Bottom-open floor-door) | Reveals the hidden `DOOR IS UP*` from screen 2. Pulling the `LIFT` crossing `UP*` drops `LIFT` by 2 (`+1 → −1`) for Home Puzzle #2 |
| **CL-1b** | `(5,4)` | **Loop 1: The `2` Pit (Home Puzzle #2)** | **Standing (anchored crossing):** `[LIFT] [IS] [DOWN]` × `[LIFT] [IS] [DOWN]` (`−2`, shared `[DOWN]`). **Completable (crossing, vault threshold):** `[DOOR] [IS] _` × `[DOOR] [IS] _` | **`2`** (pit floor recess, visible through grate) | Bedrock; **Top-open vault door** (`DOOR > 0` opens) guarding a **`170c` bottle pit**; vertical **pit lift** (starts at TOP sealing pit while `LIFT = +1`; drops to floor at `LIFT = −1`); **deep water cistern** (`≥32c`); high exit ledge above vault door (one-way drop to `CL-1a★`); E corridor to `CORE-1` | **D**↔`CL-1a★` (stair); **E**↔`CORE-1` (W corridor) | **HP#2 (exact GDD signature):** Pull `UP*` from `CL-1a★`'s `LIFT` crossing (`LIFT −1`, pit lift drops) → snap into `CL-1b`'s `DOOR` crossing (`DOOR +1`, vault opens) → step inside, pull `UP*` from the inside lip (vault shuts), drop into pit → toss `UP*` into cistern, grab `2`, stand on lift → `UP*` homes (`LIFT +1`) → ride up to exit ledge |
| **CL-2a** | `(8,5)` | **Loop 2: Lift Shaft (`IS` Approach)** | **Completable (crossing):** `[LIFT] [IS] _` × `[LIFT] [IS] _` + `DOWN` | `DOWN` (upper ledge) | Bedrock; entered from `C-05` when `DOOR < 0`; tall vertical lift shaft down to lower alcove; **`132c` sheer step** from alcove up to `CL-2b` (`JUMP IS 2`); one-way drop to `C-03` | **E**↔`C-05`; **U/mid**↔`CL-2b` (132c step up / drop down); **D**→`C-03` (one-way) | Snap `DOWN` into crossing (`LIFT` `+1 → −1`) → ride lift down to alcove → climb `132c` step with `JUMP IS 2` into `CL-2b` |
| **CL-2b** | `(8,4)` | **Loop 2: Key Loop `IS`** | **Completable:** `[LIFT] _ [LIFT]` + **`IS`** | **`IS`** (pedestal) | Bedrock; W one-way arrival corridor from `CORE-2` | **D**↔`CL-2a` (132c step in / drop out); **W**←`CORE-2` (one-way) | Unique portable `IS` in Centre; builds `GRAVITY* IS` for the finale |
| **CL-3a** | `(7,3)` | **Loop 3: Window Loop East** | **Completable:** `[LIFT] [IS] _` + `UP` | `UP` (ledge) | Bedrock; **floor grate** looking down into `CORE-2` (`GRAVITY* [IS] DOWN*` glowing below) | **U**↔`C-10` (stairs); **W**↔`CL-3b` | Foreshadows `GRAVITY IS DOWN`; also offers an emergency `+1` lift nudge from the north arc |
| **CL-3b** | `(6,3)` | **Loop 3: Window Loop West** | **Completable:** `[DOOR] [IS] _` + `DOWN` | `DOWN` (grate ledge) | Bedrock; **floor grate** looking down into `CORE-1` (all three seals visible); Apex beam `x=240` | **E**↔`CL-3a`; **U**↔`C-11★` (stair) | Foreshadows the three Core seals; extra `DOWN` toggle |
| **CL-4a** | `(10,6)` | **Loop 4: Trial Loop `COYOTE` (1/3)** | **Completable:** `[COYOTE] [IS] _` + `1` | `1` (W pedestal) | Bedrock; `16c` crawlway (`y=90`) with two `168c` chasms over a safe reset pit (return stair); upper return ledge (`y=60`) | **W**↔`C-04` (120c chasm); **E**↔`CL-4b` (lower / upper bridge); **U**→`CL-4c` (from upper ledge) | Arrive with `COYOTE 3` (`144c`); snap `1` → `COYOTE 4` (`192c`) clears the `168c` chasms |
| **CL-4b** | `(11,6)` | **Loop 4: Trial Loop `COYOTE` (2/3)** | **Completable:** far-wall `[COYOTE] [IS] _` + `1` | `1` (W launch ledge) | Bedrock; `216c` chasm in a `16c` crawlway (`y=90`) over a reset pit; steps to upper return bridge (`y=60`) W to `CL-4a` | **W**↔`CL-4a` (lower entry / upper bridge) | Air-walk off with `COYOTE 4` (`192c`) and throw `1` mid-air into far socket → `COYOTE 5` (`240c`) |
| **CL-4c** | `(10,5)` | **Loop 4: Trial Loop `COYOTE` (3/3)** | **Completable:** `[JUMP] [IS] _` + `UP` | `UP` (floor) | Bedrock; window toward NE Sand; one-way drop W into `C-05` | **D**→`CL-4a` (upper ledge); **W**→`C-05` (one-way) | Reward = `LIFT`-independent entry into `C-05` |
| **CL-5a** | `(6,5)` | **Loop 5: Secret Loop `NOT` (1/2)** | **Completable:** `[DOOR] [IS] _` + `DOWN` | `DOWN` (W ledge) | Bedrock; entered one-way up from `C-01`'s `ROCK` ceiling plug (NE `ROCK IS WEAK`/`SAND` + `JUMP IS 2`/dash); exit = **Bottom-open floor-door** to `C-01` (`DOOR < 0` opens); Apex beam `x=240` | **D**↔`C-01` (Bottom-open floor-door); **E**↔`CL-5b` | Snapping `DOWN` opens exit from base `0` (or base `−1` already open) |
| **CL-5b** | `(7,5)` | **Loop 5: Secret Loop `NOT` (2/2)** | **Completable (crossing):** `[DOOR] [IS] _` × `[DOOR] [IS] _` + `UP` | **`NOT`** (E altar); `UP` (floor) | Bedrock; **Top-open vault gate** (`DOOR > 0` opens) guarding `NOT`; one-way grate down to `C-02` | **W**↔`CL-5a`; **D**→`C-02` (one-way grate) | `+2` opens vault from base `−1`. Carry `NOT` to `C-01` → `JUMP NEEDS NOT GROUND` (flight) |

### 4.3 Core & Apex (`CORE-1..2`, `APEX-1..2`, 4 screens)

| ID | Grid | Role | Room Sentence(s) | Words & Homes | Matter & Objects | Exits | Rule States That Change It |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **CORE-1** | `(6,4)` | **Three-Seal Vault** | **Completable:** `[DOOR] [IS] _` + `UP` (W corridor) | `UP` (W corridor recess) | Bedrock W corridor + inner vault with three bedrock-banded `32c` plugs: **`ROCK`** (`x=80`), **`ICE`** (`x=160`, drain flue), **`WOOD`** (`x=280`, vent flue); skylight beam `x=224..256` clear of all plugs | **W**↔`CL-1b`; **E**↔`CORE-2` (behind seals) | Exclusive processes (`02-world.md §2.15`): `ROCK IS WEAK`+impact or `ROCK IS SAND`; `ICE IS WATER`; `WOOD IS HOT` |
| **CORE-2** | `(7,4)` | **Gravity Heart** | **Standing:** `GRAVITY* [IS] DOWN*` | **`GRAVITY*`** (W slot); **`DOWN*`** (E slot) | Bedrock; deep water sump (`≥32c`, homes `GRAVITY*` if desired); stoppered E corridor (one-way into `CL-2b`, with low ceiling/floor surfaces to push off or `CLIMB` in zero-G) | **W**↔`CORE-1`; **E**→`CL-2b` (one-way) | Pulling `GRAVITY*` freezes the world in **true zero-G** (no free drift). Push off / `DASH` / `CLIMB` east into `CL-2b`, snap `GRAVITY* IS` with portable `IS`, and attach `LEFT`/`RIGHT`/`UP` |
| **APEX-1** | `(6,1)` | **Apex Approach** | **Completable:** `[JUMP] [IS] _` + **`UP`** (recess under chimney) | **`UP`** (central recess) | Bedrock; floor skylight grate `x=224..256` above `C-11★`; ceiling chimney `x=224..256` to `APEX-2`; W doorway from NW `(5,1)`; E doorway from NE `(7,1)` | **W**↔NW `(5,1)` (`GRAVITY* IS RIGHT`/`LEFT`); **E**↔NE `(7,1)` (`GRAVITY* IS LEFT`/`RIGHT`); **U/D**↔`APEX-2` (`GRAVITY* IS UP`/`DOWN`) | Arrive sideways from NW (`GRAVITY* IS RIGHT`) or NE (`GRAVITY* IS LEFT`), stage `RIGHT` under the chimney, swap in `UP` → **`GRAVITY* IS UP`** → you and `RIGHT` fall straight upward into `APEX-2` |
| **APEX-2** | `(6,0)` | **Apex Summit (Finale)** | **Completable:** `[JUMP] [IS] _` + **`DOWN`** (return key) | **`DOWN`** (ceiling/floor recess) | Bedrock; spring-fed **summit pool**; **E beacon bowl** (`y=100..150`) opening onto E summit balcony; floor chimney to `APEX-1`; radiant skylight | **D**↔`APEX-1` (`GRAVITY* IS DOWN`/`UP`) | **Final lock:** Swap `UP` for your staged `RIGHT` → **`GRAVITY* IS RIGHT`** → summit pool pours E into the beacon bowl while you fall onto the E balcony → **Ending!** Swap in `DOWN` to drop back to `APEX-1` |

## 5. Critical Path Walkthrough

State in brackets: `[JUMP · DOOR · LIFT]`.

1. **`C-01`** `[1 · 0 · 0]`: See Apex light; pull `1*` (no jump), re-snap. Go E.
2. **`C-02`**: Pull `DOWN*` → `CL-1a★`'s hidden `UP*` takes over (`DOOR +1`, E gate opens) `[1 · +1 · 0]`. **`C-03`**: `COYOTE` & wood preview. **`C-04`**: Pull `DOWN*` while on lift → `LIFT +1` → ride to `C-05` `[1 · +1 · +1]`.
3. **`C-05`** (Bottom-open W gate to Loop 2 closed) → **`C-06`** (find `LIFT` crossing `UP*` `+2`) → **`C-07` (Home Puzzle #1)**: pull `C-06`'s `UP*` (`LIFT −1`, lift drops), carry into `C-07`, toss into deep spring basin, step on lift → `UP*` homes (`LIFT +1`) → ride to `C-08` `[1 · +1 · +1]`.
4. **North arc:** `C-08` → `C-09` (`JUMP IS UP` intro) → `C-10` → `CL-3a` / `CL-3b` (peek at Core seals & `GRAVITY IS DOWN`) → **`C-11★` (Far-Side Flip)**: snap `DOWN` into crossing (`−2`) → `DOOR` flips `+1 → −1` (`C-11★` W and `C-05` W open; `C-02` E and `C-13` trapdoor shut) `[1 · −1 · +1]`.
5. **West arc:** `C-12` (`132c` step too high) → `C-13` (see shut trapdoor above) → `C-14` (see NW ledge) → `C-15` (`132c` drop) → **`C-16`**: snap `UP` → `JUMP IS UP` (`108c`) → climb `96c` chimney → push stopper E → **`CL-1a★`** (hidden `DOOR IS UP*` revealed!).
6. **`CL-1b` (Home Puzzle #2):** Pull `UP*` from `CL-1a★`'s `LIFT` crossing (`LIFT −1`, pit lift drops) → snap into `CL-1b`'s `DOOR` crossing (`DOOR +1`, vault opens) → step inside, pull `UP*` off inside lip (vault shuts), drop into pit → toss `UP*` into cistern, pick up **`2`**, stand on lift → `UP*` homes (`LIFT +1`) → ride to exit ledge → drop to `CL-1a★` → drop through Bottom-open floor-door to **`C-18`** `[1 · −1 · +1]`.
7. **Circuit closed:** In `C-18`, snap `JUMP NEEDS DOOR` → climb bolted `170c` door into `C-01` → swap **`2`** for `1*` (`JUMP IS 2`) `[2 · −1 · +1]`.
8. **Hera drop to NW:** Climb back over `C-18` → `C-17` → `C-16` → up `C-15` (`132c`, now climbable!) → `C-14` → `C-13` → `C-12` (climb `132c` step!) → **`C-13` balcony**: snap `UP` into balcony crossing (`+2` flips `DOOR` `−1 → +1`, opening trapdoor and reopening `C-02`!) `[2 · +1 · +1]` → drop through left hole (`x=40..88`) onto `C-14`'s NW ledge → push tunnel stopper out → enter **NW Water `(3,3)`**.
9. **After NW:** Return through `C-14` → `C-15` → `C-18` → `C-01`:
   - **To S Fire:** with NW's `WATER IS UP`, drop down `C-02`'s dried shaft at `x=330..370` onto S `(7,7)`'s ledge.
   - **To NE Sand:** with NW's `WATER IS SOLID`, go via `C-02` (open at `DOOR +1`) → `C-04` → `C-07`, stand on solidified spring basin, jump (`JUMP IS 2`) to NE ledge, push stopper out → enter **NE Sand `(10,3)`**.

## 6. Hera Crossings Summary

| Crossing | Visible-But-Unreachable Ledge | Required Rule Set | Exact Drop / Launch Spot | One-Way Shortcut Opened Afterwards |
| --- | --- | --- | --- | --- |
| **Centre → NW Water** | `C-14` W ledge (`y=90`) behind `170c` bedrock wall | `JUMP IS 2` + `DOOR > 0` (`C-13` balcony crossing) | `C-13` balcony hole `x=40..88` (decoy `x=140..190`) | Push stopper out of `C-14`'s stair tunnel (`C-14` ↔ NW) |
| **Centre → NE Sand** | `C-07` NE ledge (`y=68`, `128c` above waterline) | `WATER IS SOLID` (NW) + `JUMP IS 2` | Stand on `C-07`'s solidified spring basin, jump E to NE ledge | Push stopper out of `C-07`'s E stair tunnel (`C-07` ↔ NE); return chute `C-08` ← NE `(10,2)` |
| **Centre → S Fire** | Stone ledge in S `(7,7)` (`x=330..370`) | `WATER IS UP` (NW) | Water lifts out of `C-02`'s shaft; fall straight down at `x=330..370` | S's east-wall return shortcut into `C-02` |
| **Finale → Apex** | `APEX-1` / `APEX-2` above `C-11★`'s skylight | Carried `GRAVITY* IS` + `RIGHT`/`LEFT` + `UP` | Sideways fall into `APEX-1` → `GRAVITY* IS UP` up into `APEX-2` → `GRAVITY* IS RIGHT` fills E beacon bowl | — (finale; `DOWN` in `APEX-2` returns) |

## 7. Destruction Gates & Switchboard Audit

### 7.1 Destruction Gates in Centre

| Room | Material | Process That Removes It | What It Opens | Safe If Triggered Globally? |
| --- | --- | --- | --- | --- |
| `CORE-1` | `ROCK` (seal 1) | `ROCK IS WEAK` + impact, or `ROCK IS SAND` | Core seal 1/3 | Yes |
| `CORE-1` | `ICE` (seal 2) | `ICE IS WATER` (blocked by `ICE IS ICE`) | Core seal 2/3 | Yes (drains in flue) |
| `CORE-1` | `WOOD` (seal 3) | `WOOD IS HOT` | Core seal 3/3 | Yes (vents up flue) |
| `C-17` | `ROCK` wall | `ROCK IS WEAK` / `SAND` / `DIG` | Ramp shortcut to `C-16`'s chimney top | Yes |
| `C-01` | `ROCK` ceiling plug | `ROCK IS WEAK` / `SAND` | Secret Loop 5 (`NOT`) entrance | Yes |
| `C-03`, `C-09`, `C-17` | `WOOD` catwalk / bridge / scaffold | `WOOD IS HOT` | Early shortcuts burn away visibly | Yes (bedrock paths keep every room solvable) |

### 7.2 Switchboard Audit (Centre Nouns)

- **`JUMP`:** Starting crossing `[JUMP] [IS] 1*` × `[JUMP] [NEEDS] [GROUND]` (`C-01`), plus `JUMP IS UP` frames (`C-07`, `C-09`, `C-12`, `C-16`, `CL-4c`, `APEX-1`, `APEX-2`) and `JUMP NEEDS` frames (`C-08`, `C-10`, `C-18`). Counts, needs, and directions combine cleanly; no `JUMP IS JUMP` in Centre.
- **`COYOTE`:** Starting `[COYOTE] [IS] [1]` (`C-03`), plus frames in `C-03`, `CL-4a`, `CL-4b`. Max stack in Centre = `COYOTE 5` (`240c`) with `2` + both Trial `1`s.
- **`DOOR`:** Starting `C-02` `DOWN*` (`−1`) + `CL-1a★` `UP*` (`+1`) = `0`. Protections in `C-14` and `C-17`.
   - **Top-open (`>0` opens, `<0` closes):** `C-02` E gate (starts closed), `C-13` trapdoor (starts open; shuts on `C-11★` flip, reopens on `C-13` crossing), `CL-1b` vault door (starts closed), `CL-5b` vault gate (starts closed).
   - **Bottom-open (`<0` opens, `>0` closes):** `C-05` W gate (starts closed), `C-11★` W gate (starts closed), `CL-1a★` floor-door (starts open), `CL-5a` floor-door (starts closed).
   - **Bolted (never moves):** `C-18` `170c` door (ladder via `JUMP NEEDS DOOR`).
- **`LIFT`:** Starting `C-04` `DOWN*` (`−1`) + `C-05` `[DOWN]` (`−1`) + `C-06` `UP*` crossing (`+2`) + `CL-1a★` `UP*` crossing (`+2`) + `CL-1b` `[DOWN]` crossing (`−2`) = `0`. Protection in `C-15`. Pulling `C-04`'s `DOWN*` sets baseline `LIFT = +1`; pulling either `+2` `UP*` crossing or snapping `CL-2a`'s `−2` `DOWN` crossing flips `LIFT` cleanly to `−1` and back to `+1`.
- **`GRAVITY`:** `GRAVITY* [IS] DOWN*` (`CORE-2`); homing restores `GRAVITY IS DOWN`.
- **Matter & `SPRING`:** Centre's single water `SPRING` (`C-07`) feeds `C-07`'s basin and `C-02`'s shaft; once NE and S crossing stoppers/shortcuts are opened, switching `SPRING IS LAVA` in S cannot soft-lock Centre.

## 8. Exact Word Copies & Homes (Centre + Core + Apex — 33 Screens)

| Word | Anchored Copies | Loose Copies (and Homes) | Notes |
| --- | --- | --- | --- |
| `JUMP` | **12** (`C-01`×2, `C-07`, `C-08`, `C-09`, `C-10`, `C-12`, `C-16`, `C-18`, `CL-4c`, `APEX-1`, `APEX-2`) | **0** | `C-01`'s crossing shares 1 `[JUMP]` + 1 `[JUMP]` for the 2nd-layer slot |
| `COYOTE` | **4** (`C-03`×2, `CL-4a`, `CL-4b`) | **0** | — |
| `DOOR` | **15** (`C-02`, `C-11★`×2, `C-13`×2, `C-14`, `C-17`, `CL-1a★`, `CL-1b`×2, `CL-3b`, `CL-5a`, `CL-5b`×2, `CORE-1`) | **3** (`C-14` `DOOR*`, `C-17` `DOOR*`, `C-18` W ledge) | `C-18` holds its own `DOOR` for `JUMP NEEDS DOOR` |
| `LIFT` | **14** (`C-04`, `C-05`, `C-06`×2, `C-15`, `CL-1a★`×2, `CL-1b`×2, `CL-2a`×2, `CL-2b`×2, `CL-3a`) | **3** (`C-08` pedestal, `C-10` stairs, `C-15` `LIFT*`) | — |
| `GRAVITY` | **0** | **1** (`CORE-2` `GRAVITY*`) | Unique in the game |
| `IS` | **40** (×4 `CL-1b`; ×3 `CL-1a★`; ×2 `C-03`, `C-06`, `C-11★`, `C-13`, `CL-2a`, `CL-5b`; ×1 in 21 other rooms) | **1** (`CL-2b` pedestal) | Unique portable `IS` in Centre |
| `NEEDS` | **5** (`C-01`×2, `C-08`, `C-10`, `C-18`) | **0** | — |
| `GROUND` | **1** (`C-01`, shared by vertical & 2nd-layer horizontal) | **0** | Only `GROUND`-for-`JUMP` |
| `1` | **1** (`C-03` in `[COYOTE] [IS] [1]`) | **3** (`C-01` `1*`, `CL-4a`, `CL-4b`) | Keeps numbers scarce |
| `2` | **0** | **1** (`CL-1b` pit recess) | Scarce number (`JUMP` vs `COYOTE`) |
| `UP` | **0** | **13** (`C-06` `UP*`, `C-07`, `C-09`, `C-12`, `C-13`, `C-16`, `CL-1a★` `UP*`×2, `CL-3a`, `CL-4c`, `CL-5b`, `CORE-1`, `APEX-1`) | — |
| `DOWN` | **2** (`C-05`, `CL-1b` shared crossing `[DOWN]`) | **8** (`C-02` `DOWN*`, `C-04` `DOWN*`, `C-11★`, `CL-2a`, `CL-3b`, `CL-5a`, `CORE-2` `DOWN*`, `APEX-2`) | — |
| `NOT` | **0** | **1** (`CL-5b` altar) | Second layer |
| **Total** | **94** | **34** | **128 word tiles across 33 screens** |
