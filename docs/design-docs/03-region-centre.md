# 03 — Region Design: Centre (Stone) + Core + Apex (v9)

Gameplay design only (no worldbuilding, story, names, or tone). Follows [01-gdd.md](https://www.google.com/search?q=01-gdd.md) and [02-world.md](https://www.google.com/search?q=02-world.md). Marking: **(decided)** = locked by earlier docs; **(proposal)** = designer call open to director revision.

## 0. Rules & Geometry Constants (Shared Contract)

1. **Vector Math:** directions add linearly with gravity (`GRAVITY IS DOWN` = `−1` vertical): `X IS UP` + gravity = weightless (hovers); `X IS UP` ×2 + gravity = rises; `X IS LEFT` + gravity = 45° down-left; `X IS UP` + `X IS DOWN` = net `0`. With no valid `GRAVITY IS …` sentence (e.g. `GRAVITY*` carried alone), the player and loose words float and the player drifts freely in any direction at walk speed. Weightless water (`WATER IS UP` + gravity) is distinct: water loses buoyancy, so the player sinks with drag and walks the bed.
2. **Water, Ice & Protection (`X IS X`):**
   - Normal water floats the player; weightless water does not.
   - `WATER IS SOLID` turns water solid (walkable/climbable; stays `WATER`).
   - `WATER IS COLD` freezes still water into `ICE` (moving water—falls, springs, currents—does not freeze). Frozen water counts as `GROUND` and pushes bodies out rather than encasing them.
   - `ICE IS WATER` melts `ICE` into `WATER` while it stands (so `WATER IS COLD` cannot hold ice while `ICE IS WATER` is active).
   - `X IS X` blocks direct same-subject `X IS Y` transforms/rebinds on matter, objects, or buttons (`ICE IS ICE` blocks `ICE IS WATER`; `DOOR IS DOOR` blocks `DOOR IS LIFT`; `LIFT IS LIFT` blocks `LIFT IS DOOR`; `JUMP IS JUMP` blocks `JUMP` rebinds). It does not block properties (`SOLID`, `COLD`, `HOT`, `FLOAT`, `WEAK`) or heat/cold chemistry. Centre holds no `JUMP IS JUMP`.
3. **Doors & Lifts:**
   - Doors and lifts move only along their installed track axis (vertical tracks ignore `LEFT`/`RIGHT`; horizontal tracks ignore `UP`/`DOWN`). Every Centre door and lift is vertical-track, so `LIFT IS LEFT` moves nothing in Centre. `DOOR` and `LIFT` never become matter.
   - Every door and lift has a home position where it rests at net `0`. Doors slide along their doorway stroke; lifts travel their full shaft. A fixed door with no track (`C-18`) never moves but still counts as `DOOR`.
   - `DOOR IS LIFT` / `LIFT IS DOOR` are room-scoped reversible switches: they convert that room's device while the sentence stands, driven by the target noun's net vector (converted doors ride the full lift shaft; converted lifts use the doorway stroke).
   - **Lift home docks (net `LIFT 0`):** `C-04` bottom; `C-05` converted lift bottom (top stop = W exit); `C-07` caged car = bridge across the crawl gap; `C-10` pogo column bottom; `C-14` alcove lift at home; `CL-1b` pit lift flush with the entrance ledge (`−1` → pit floor); `CL-2a` mid-shaft alcove (top stop = `C-05` W-exit ledge). (`NW-05` rests at its E-end stop.)
4. **Snapping & Grammar:** Any word snaps into any open slot. Sentences whose value does not fit their subject (`LIFT IS 2`, `DOOR IS COYOTE`, `COYOTE IS UP`, `GRAVITY IS LIFT`) are inert: they do not glow and do nothing. Loose conversions (`DOOR IS LIFT` / `LIFT IS DOOR` with portable `IS`) act on the room where they lie; loose directions add to the global net.
5. **Homing & Restart:**
   - Word homing and rule re-evaluation are instant and global even while off-screen rooms pause simulation. Lost words (in lava, buried, or sunk under ≥32c of water) fade home; words snapped into a sentence or resting at their own home do not count as lost. A homing word takes its home slot (displacing any occupying word to the nearest free floor cell); a carried group homes word by word on death. Death respawns at the room's safe entrance marker after homing updates the rules.
   - **Restart:** rewinds the current room's matter, room words, and room sentences to how they were on entry, and returns you to your entry point. Words you carried into the room stay in your hands if they are still in the room. Changes elsewhere persist; death respawn counts as a new entry.
6. **Core Seal Exclusivity (`CORE-1`):** The three core seals are bedrock-banded plugs that yield only to their designated processes: `ROCK IS WEAK`/`ROCK IS SAND` (seal 1), `ICE IS WATER` (seal 2; melt/lava drains in the keyway flue), and `WOOD IS HOT` (seal 3).
7. **Movement & Geometry Constants:**
   - Hitbox `8×16`; word `16×8` (upright); horizontal throw-slits `10–12c`; comfortable throw `~140c` (up to `70c` straight up from hand height `~12c`). Run speed `480c/s` (full air control); gravity `6400c/s²`. 45° ramps are walkable; steeper is a wall. No jump fires inside a `16c` crawlway.
   - **Jump (`JUMP IS n` / `JUMP IS dir`):** `n` = `n × 72c` charges per refill (first from ground or coyote, remaining charges mid-air; numbers add). A non-zero net `JUMP IS <dir>` turns the jump into a single `108c` impulse in that direction per refill; if directions cancel to net `0`, normal numeric charges apply. `JUMP IS DOWN` alone gives no height.
   - **Coyote (`COYOTE IS n`):** `0.1 s` (`48c`) of level air-walk per count after leaving a refill surface; jumping ends the grace, and charges refill at most once per grace. `C-03`'s `[COYOTE] [IS] [1]` stands all game (`48c` baseline).
   - **Glide (`JUMP IS GLIDE`):** rebinds the jump button to a steady 3:1 downward glide whenever held in the air (no charges; ignores `JUMP` numbers and directions).

| Movement state | Max rise | Max level reach | Notes |
| --- | --- | --- | --- |
| `JUMP IS 1` | 72c | 144c | Steps ≤56c |
| `JUMP IS 2` | 144c | 288c | Mid-air charge at apex = 144c |
| Directed `JUMP IS UP` | 108c per refill | 176c | Refills on any refill surface |
| Directed `JUMP IS DOWN` | 0 | 0 | Walk and ramps only |
| Directed `JUMP IS LEFT/RIGHT` | 0 | 108c level + fall | Late loose only in Centre |
| `COYOTE IS n` air-walk | 0 | 48c × n | Followed by jump (ends grace) or fall |
| `GLIDE` (NW) | 0 | 3c per 1c of fall | Ignores `JUMP` numbers/directions |
| Weightless drift | unlimited | unlimited | Passes every opening; door/matter locks hold |

## 1. World Grid Anchor & Centre Footprint

World grid is **14×12 screens** (`x = 0..13` left→right, `y = 0..11` top→bottom). Each screen = **480×270 cells**.

| Region | Grid Bounding Footprint (proposal) | Target Screens | Touches Centre At |
| --- | --- | --- | --- |
| **Apex** | `(6,0)–(6,1)` | 2 | `(6,1)` above `C-11★ (6,2)` (skylight grate; entered sideways from NW `(5,1)` or NE `(7,1)`) |
| **Centre** | Main ring perimeter `x = 4..9, y = 2..6`; interior `x = 5..8, y = 3..5`; outer Trial Loop `(10,6),(11,6),(10,5)` | **33** (18 main + 11 side + 4 Core/Apex) | Hub |
| **NW Water** | `x = 0..3, y = 0..5` + `(4,1)–(5,1)` | 25 | `C-14 (4,3)` ↔ NW `(3,3)` (Hera drop); `C-13 (4,2)` ┆grate under NW `WL-3a (4,1)`; `(5,1)` → Apex `(6,1)` (finale) |
| **NE Sand** | `x = 10..13, y = 0..4` + `(8,0)–(9,1)` + `(7,1)` | ~26 | `C-07 (9,3)` ↔ NE `(10,3)` (Hera drop); `(7,1)` → Apex `(6,1)` (finale) |
| **S Fire** | `x = 3..10, y = 7..11` | ~26 | `C-02 (7,6)` → S `(7,7)` (Hera drop) |

### Centre + Core + Apex Screen-Grid Map

```
        x=4      x=5      x=6      x=7      x=8      x=9      x=10     x=11
y=0                     [APEX-2]
                           ▲▼ GRAVITY IS UP/DOWN (or weightless drift)
y=1  (NW WL-3a) (5,1)◀▶ [APEX-1]◀▶(NE 7,1)
         ┆grate            ┆ skylight grate
y=2   [C-13]───[C-12]◀▶ [C-11★]──[C-10]───[C-09]───[C-08]◀NE(10,2)
       │ ▼Hera           │stair   │stairs           │chimney ▼Hera
y=3◀═▶[C-14]   (solid)  [CL-3b]──[CL-3a]   (solid) [C-07]◀═▶(NE 10,3)
(NW)   │                 ┆grate   ┆grate            │
y=4   [C-15]   [CL-1b]◀▶[CORE-1]─[CORE-2]▶[CL-2b]  [C-06]
       ▼132c    │stair                     │        │
y=5   [C-16]◀─▶[CL-1a★] [CL-5a]──[CL-5b]  [CL-2a]──[C-05]◀──[CL-4c]
       │ramp    ▼door    ▲R ▼door ▼1-way   ▼1-way   │lift    ▲
y=6   [C-17]───[C-18]◀─▶[C-01]───[C-02]◀▶ [C-03]───[C-04]◀▶ [CL-4a]──[CL-4b]
                door-ladder       ▼Hera                      ▲(upper ledge, from CL-4b)
y=7                            (S 7,7)
```

**Map key:**

- `C-01..C-18`: main loop (18 screens), starting at `C-01 (6,6)` counter-clockwise. `CL-1..CL-5`: side loops. `─`/`│` two-way; `▶◀▲▼` one-way; `◀▶` conditional two-way; `◀─▶` two-way with a one-way leg; `◀═▶` gated two-way (opens after a stopper or crossing).
- **Far-side flip:** `CL-3b`'s socket + `C-11★`'s two sockets (net `DOOR −1`). **Crossing switch:** `C-13`'s `[DOOR] [IS] _` (net `DOOR 0` opens its trapdoor).
- `CL-1a★`: **Master Counterweight** `[DOOR] [IS] UP*` × `[LIFT] [IS] UP*`. Floor-door down to `C-18` is home-open (`DOOR > 0` closes); W drop to `C-16`'s floor is a second no-jump exit.
- `CL-1b`: the `2` pit (Home Puzzle #2), reached by a bedrock stair from `CL-1a★`; pit's only exit is its lift. `CL-1b ◀▶ CORE-1` is the two-way W entry corridor.
- `C-16 ◀─▶ CL-1a★`: in from the chimney top after `C-16`'s stopper; out is a drop. `C-16 │ramp C-17`: walkable 45° ramp.
- `C-15 ▼132c`: one-way with `JUMP IS 1`/`UP`, climbable with `JUMP IS 2`.
- `C-18 ◀─▶ C-01`: over the fixed 170c door with `JUMP NEEDS DOOR` (both directions).
- `C-14 ◀═▶ NW`, `C-07 ◀═▶ NE`: two-way once the stair-tunnel stopper is pushed out.
- `C-07 │chimney`: shelf → `C-08` (96c, `JUMP IS UP` once; then permanent stopper step).
- `C-11★ │stair CL-3b`, `C-10 │stairs CL-3a`: two-way bedrock stairs.
- `C-02 ◀▶ C-03`: E ceiling-door (`DOOR > 0` opens). `C-12 ◀▶ C-11★`: W floor-door (`DOOR < 0` opens).
- `C-04 │lift C-05`: up on `C-04`'s lift (`LIFT +1`), down by dropping the lift shaft.
- `C-04 ◀▶ CL-4a`: 120c crawlway chasm (`COYOTE 3` both ways).
- `CL-2a │ CL-2b`: up is a 132c step (`JUMP IS 2`), down is a drop. `CL-2a ── C-05`: two-way on `C-05`'s converted lift.
- `┆`: skylight/viewing grate shaft `x=224..256` from `APEX-2` down to `C-01`; `C-01`'s `ROCK` plug (`x=260..290`, `▲R`) is the one-way entry up to `CL-5a`; `CL-5a`'s `▼door` (`DOOR < 0` opens) is a separate opening. `┆grate` above `C-13`: viewing grate to NW `WL-3a`.

## 2. Multi-Room Contraptions

1. **The Hidden Master Counterweight (`C-02` + `C-04` + `CL-1a★` + `C-07` + `CL-1b`):** One `UP*` at `CL-1a★`'s crossroads balances `C-02`'s `DOOR IS DOWN*` and `C-04`'s `LIFT IS DOWN*` from frame 1. Pulling `C-02`'s word opens the way E (`DOOR +1`); pulling `C-04`'s lifts you to `C-05` (`LIFT +1`). **Home Puzzle #1** (`C-07`) sends `C-04`'s `DOWN*` home so the caged car docks as the bridge north. **Home Puzzle #2** (`CL-1b`) pulls `UP*` itself: the `2`'s pit opens while `UP*` is out; throw `UP*` into the cistern, hold the `2` on the lift, and the lift carries you both out when `UP*` homes.
2. **The Split Crown & the Shut Drop (`CL-3b` + `C-11★` + `C-13`):** The far-side flip is split over two rooms (`CL-3b` + `C-11★`) and drives net `DOOR` to `−1`: the way W opens, `C-02` shuts, and `C-13`'s trapdoor slides shut over the NW drop hole. On the far side you undo half of it with a carried `UP` in `C-13`'s switch (`DOOR 0`).
3. **Three Shields and Two Conversions (`C-06`, `C-15`, `C-17` → `C-05`, `C-10`; `C-09` → `C-14`):** `DOOR IS LIFT` in `C-05`/`C-10` works only when all three `DOOR IS DOOR*` values are out (`C-06` teach, `C-15` test, `C-17` twist—where the shield's value is also `C-18`'s ladder key). `C-05` opens Side Loop 2 for `CL-2b`'s portable `IS`, which also completes `C-10`'s verb-gap `[DOOR] _ [LIFT]`. `C-09`'s `LIFT IS LIFT*` unlocks `C-14`'s `LIFT IS DOOR`, an optional alternate source of an `UP` for `C-13`.
4. **`JUMP NEEDS <OBJECT>` (`C-18`, `CL-3a` → `C-10`):** `C-18` turns its fixed 170c door into a ladder (key = `C-17`'s `DOOR*`). `CL-3a` wires `JUMP NEEDS LIFT` through an interior slit, making `C-10`'s 180c column climbable.

## 3. Notation & Sentence Conventions

- **`[WORD]`**: anchored in a wall (cannot move; loose words snap to it).
- **`WORD*`**: loose word whose **home** is inside that sentence slot (starts snapped).
- **`WORD`** (unmarked): loose word on a pedestal, floor, or recess (starts unsnapped).
- **`_`**: an empty anchored slot (accepts any word; invalid grammar is inert).
- **Standing** = active at game start. **Completable** = words present (or carried/imported) to form it; starts unsnapped.

## 4. Room-by-Room Specification (33 Screens)

### 4.1 Main Loop (`C-01` to `C-18`, 18 screens)

| ID | Grid | Role | Room Sentence(s) | Words & Homes | Matter & Objects | Exits | Rule States That Change It |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **C-01** | `(6,6)` | **Start / Skylight** — walk, jump, pull/snap, carry-the-rule; Apex light on frame 1 | **Standing (two separate sentences):** `[JUMP] [IS] 1*` above `[JUMP] [NEEDS] [GROUND]` (`GROUND` sits on a 16c spring rail so a word can wedge between `NEEDS` and `GROUND`) | `1*` (home: slot) | Bedrock; skylight beam `x=224..256`; `ROCK` ceiling plug at `x=260..290` hiding `CL-5a`; W bedrock steps (≤56c) up to the E foot of `C-18`'s door | **E**→`C-02`; **W**↔`C-18` over the door (`JUMP NEEDS DOOR`, both ways); **U**→`CL-5a` (`ROCK` plug, one-way); **U**↔`CL-5a` (floor-door, `DOOR < 0` opens) | Pull `1*` → no jump. Swap in `2` → `JUMP IS 2`. Wedge `NOT` into the rail gap → `JUMP NEEDS NOT GROUND` (flight, second layer; any non-`NOT` word wedged there is inert). `ROCK IS WEAK`/`SAND` opens the plug |
| **C-02** | `(7,6)` | **First Break & S-Crossing Window** | **Standing:** `[DOOR] [IS] DOWN*` | `DOWN*` (home: slot) | Bedrock; vertical-track E **ceiling-door** (home closed; `DOOR > 0` opens); deep water shaft (`x=300..390`) to S `(7,7)` | **W**↔`C-01`; **E**↔`C-03` (ceiling-door); **D**↔S `(7,7)` (Hera drop); **U**←`CL-5b` (one-way grate) | Pull `DOWN*` → `CL-1a★`'s `UP*` takes over (`DOOR +1`) → E door opens. Far-side flip shuts it. `WATER IS UP` → sink to S's ledge (`x=330..370`); `WATER IS SOLID`/`COLD` → walkable |
| **C-03** | `(8,6)` | **Coyote Hall** — `COYOTE` grace and scarce-number dilemma | **Standing:** `[COYOTE] [IS] [1]`; **Completable:** `[COYOTE] [IS] _` | *(all anchored)* | Bedrock; three narrow pillars over a dry trench | **W**↔`C-02`; **E**↔`C-04`; **U**←`CL-2a` (one-way drop) | `1*` in the second slot → `COYOTE 2` (96c air-walk) but no jump. `2` there → `COYOTE 3` (144c: opens Trial Loop) while `JUMP` keeps `1*`. Late, `C-10`'s spare `1` plus `1*` give `COYOTE 3` alongside `JUMP IS 2`. After the flip, reach `C-03` via the north arc or by undoing the flip |
| **C-04** | `(9,6)` | **Lift Counterweight** & Trial Loop entrance | **Standing:** `[LIFT] [IS] DOWN*` | `DOWN*` (home: slot; HP#1 key) | Bedrock; vertical-track **lift** (home = bottom); four ≤56c steps up E to a **16c crawlway** (`y=90`) with an **E chasm 120c wide** over a **reset pit** (`y=260`, 170c below the crawlway, low doorway W back to the steps) | **W**↔`C-03`; **U**→`C-05` (lift, `LIFT +1`); **E**↔`CL-4a` (chasm) | Pull `DOWN*` while standing on the lift → `LIFT +1` → rises to `C-05`. Chasm: `COYOTE 3` (144c) crosses; `COYOTE 2` (96c) misses |
| **C-05** | `(9,5)` | **Baba Crossroads (Machine 2)** | **Completable:** `[DOOR] [IS] _` + `LIFT` | `LIFT` (home: floor) | Bedrock; vertical-track **blocking door** at the foot of a **170c shaft** (W exit to `CL-2a` at top). As a `DOOR` it stays closed in its doorway stroke; converted to a `LIFT` it rides the full 170c lift shaft to the W exit | **D**→`C-04`; **U**↔`C-06`; **W**↔`CL-2a` (converted lift); **E**←`CL-4c` (one-way drop) | `DOOR IS LIFT` works once all three `DOOR IS DOOR*` shields are broken (`C-06`, `C-15`, `C-17`). Standing on the door, `LIFT +1` carries you to `CL-2a`. Late alternate: `JUMP NEEDS LIFT` pogo |
| **C-06** | `(9,4)` | **Shield 1 (teach)** | **Standing:** `[DOOR] [IS] DOOR*` | `DOOR*` (home: slot) | Bedrock; thin sand trickle from NE; stepped climb | **D**↔`C-05`; **U**↔`C-07` | Pull `DOOR*` to break shield 1 of 3. `SAND IS SOLID` → climbable pillar shortcut |
| **C-07** | `(9,3)` | **Water Basin — Home Puzzle #1 & NE crossing** | **Completable:** `[JUMP] [IS] _` (chimney foot on cache shelf) + `UP`. **Later:** `[JUMP] [NEEDS] _` on the stair tunnel's mid landing | `UP` (home: cache shelf) | Bedrock; basin (spillway waterline `y=236`, bottom `y=268`, 32c deep) fed by NE runoff; rim `y=230`; **NE ledge** `x=380..460`, `y=60` (176c above waterline, 170c above rim) with a stoppered E **stair tunnel**; **W gallery** (walled off from the ledge column by `x=300..320` down to `y=200`): stair `x=20..60` to `y=150`, **170c gap in a 16c crawlway** (`x=60..230`) bridged by the **caged shaft lift** at its dock, cache shelf `x=230..290`, 96c chimney to `y=54` capped by a stone stopper, then ≤56c step to `C-08`; floor crusher pocket beside cage | **D**↔`C-06`; **shelf**→floor (drop); **U**↔`C-08` (chimney; two-way after stopper); **E**↔NE `(10,3)` (from NE ledge) | `LIFT 0` docks the car (bridge); `+1`/`−1` park it inside the cage (gap open). HP#1 (§7.1): home `C-04`'s `DOWN*` via the crusher or basin. Snap `UP` → `JUMP IS UP` (108c) → climb chimney → push stopper: it drops onto the frame, knocks `UP` out, and stays as a 48c step (retiring the frame). `WATER IS SOLID`/`COLD`: frozen basin stays 176c below the ledge. Tunnel frame opens after the NE crossing |
| **C-08** | `(9,2)` | **NE Corner / Waterfall Overlook** | **Completable:** `[JUMP] [NEEDS] _` (E balcony, reachable after sheet freezes) | *(none)* | Bedrock; falling sheet from fixed spout (`x=340`, NE runoff) into `C-07`; E balcony 170c above floor with **NE drop gap** `x=400..440`; chimney top from `C-07` | **D**↔`C-07` (chimney; Hera gap to NE ledge); **W**↔`C-09`; **E**←NE `(10,2)` (return chute) | `WATER IS SOLID` freezes the sheet into a climbable pillar → E balcony → drop onto `C-07`'s NE ledge |
| **C-09** | `(8,2)` | **Lift Shield** | **Standing:** `[LIFT] [IS] LIFT*` (on bedrock end pier) | `LIFT*` (home: slot) | Bedrock; decorative `WOOD` bridge (burn-safe); lower bedrock path | **E**↔`C-08`; **W**↔`C-10` | Pull `LIFT*` to break `LIFT IS LIFT` (allows `C-14`'s `LIFT IS DOOR`). `WOOD IS HOT` burns the bridge without disturbing the shield |
| **C-10** | `(7,2)` | **Lift-Pogo Gallery** — start of hard optional loop | **Completable:** verb-gap `[DOOR] _ [LIFT]` (high shelf; takes `CL-2b`'s portable `IS`) | `LIFT` (beside stairs; `CL-3a` slit key); spare **`1`** (shelf alcove) | Bedrock; stairs to `CL-3a`; **pogo column lift** (home = bottom, top 180c above floor, 40c below shelf; `LIFT +1` → flush with shelf, 220c); **shelf door** (home closed; converted to `LIFT`, rises clear at `LIFT +1`); one-way drop from alcove to `C-09` | **E**↔`C-09`; **W**↔`C-11★`; **D**↔`CL-3a` (stairs); alcove → `C-09` (one-way) | **Hard optional loop:** wire `JUMP NEEDS LIFT` (`CL-3a` slit) to pogo the 180c column; break all 3 door shields; bring `CL-2b`'s `IS` to form `DOOR IS LIFT`; hold `LIFT +1` (`C-04`'s `DOWN*` pulled, arriving via NE's return chute or the west arc). Converted door rises clear → take spare `1` → drop to `C-09` |
| **C-11★** | `(6,2)` | **Centre Crown — far-side flip (part 2)** | **Completable:** two perpendicular `[DOOR] [IS] _` sockets + `DOWN` | `DOWN` (E pedestal); second key = `CL-3b`'s `DOWN` | Bedrock; skylight grate (`x=224..256`); stair to `CL-3b`; vertical-track **W floor-door** (home closed; `DOOR < 0` opens) | **E**↔`C-10`; **W**↔`C-12` (floor-door); **D**↔`CL-3b` (stair) | `DOOR −1` (with `CL-3b`'s `DOWN` in either room) → W floor-door opens, `C-02` shuts, `C-13`'s trapdoor shuts |
| **C-12** | `(5,2)` | **NW Gallery** — `JUMP IS 2` gate | **Completable:** `[COYOTE] [IS] _` (lower floor) | *(none)* | Bedrock; **132c sheer step** to upper gallery (`JUMP IS 2` = 144c; `JUMP IS UP` 108c misses) | **E**↔`C-11★`; **W (lower)**↔`C-13` lower; **W (upper)**↔`C-13` balcony | Spend `2` here on `COYOTE` and the step stays out of reach. `GRAVITY IS UP` (finale) walks the ceiling |
| **C-13** | `(4,2)` | **NW Drop Perch & Crossing Switch** | **Completable:** `[DOOR] [IS] _` (lower floor) | *(takes carried `UP`: `C-16`'s, `C-14`'s, or `C-07`'s)* | Bedrock; ceiling grate to NW `WL-3a`; upper balcony (132c up) with **correct hole** `x=40..88` under a vertical-track **trapdoor** (home **open**; `DOOR < 0` shuts it) and **decoy hole** `x=140..190`; lower-floor enclosed stairwell to `C-14`'s main floor | **E**↔`C-12` (lower/upper); **D**↔`C-14` (stairwell; correct hole → NW ledge; decoy → main floor) | After the flip (`DOOR −1`) the trapdoor is shut. Snap an `UP` here → `DOOR 0` → trapdoor retracts (`C-11★` shuts). Pull `UP` later to reopen `C-11★` |
| **C-14** | `(4,3)` | **West Wall — NW crossing ledge & Machine 2b** | **Completable:** `[LIFT] [IS] _` + `DOOR` | `DOOR` (E ledge); `UP` (lower alcove behind lift) | Bedrock; **NW ledge** `x=20..110`, `y=90`; **170c bedrock mass** `x=110..170` with stoppered **stair tunnel** inside; low **alcove lift** sealing the lower alcove | **U**↔`C-13` (stairwell); **D**↔`C-15`; **W**↔NW `(3,3)` (from ledge; two-way after tunnel stopper) | With `C-09`'s shield broken, `LIFT IS DOOR` converts the alcove lift: `DOOR < 0` slides it into a floor recess → take alcove `UP` (optional alternate key for `C-13`) |
| **C-15** | `(4,4)` | **Shield 2 (test) & West Well drop** | **Standing:** `[DOOR] [IS] DOOR*` | `DOOR*` (home: slot) | Bedrock; **132c drop** into `C-16` (`JUMP IS 1`/`UP` can't climb back; `JUMP IS 2` climbs it) | **U**↔`C-14`; **D**↔`C-16` (132c) | Pull `DOOR*` to break shield 2 of 3. The 132c return reveals any `JUMP IS UP` left in `C-16` |
| **C-16** | `(4,5)` | **West Well — sealed chamber & chimney** | **Completable (sealed chamber):** `[JUMP] [IS] _` (behind a 10–12c horizontal throw-slit) + `UP` | `UP` (floor; throw mark 24c from slit) | Bedrock; sealed chamber with throw-slit + 10–12c side-wall return slit; **96c chimney** to a stone stopper sealing E into `CL-1a★` | **U**↔`C-15` (132c); **E**→`CL-1a★` (chimney top, after stopper); **D**↔`C-17` (walkable 45° ramp) | Throw `UP` in → `JUMP IS UP` → climb → push stopper E. `JUMP IS UP` stays standing and breaks your `C-15` return until you knock `UP` out through the slit with another word (`1*` or `DOOR*`) and carry `UP` up `C-15` for `C-13` |
| **C-17** | `(4,6)` | **Shield 3 (twist)** | **Standing:** `[DOOR] [IS] DOOR*` | `DOOR*` (home: slot) | Bedrock; `ROCK` wall hiding a ramp to `C-16`'s chimney top; decorative `WOOD` scaffold | **U**↔`C-16` (45° ramp); **E**↔`C-18` | Pull `DOOR*` → shield 3 breaks → carry it to `C-18` as the `JUMP NEEDS DOOR` key. `ROCK IS WEAK`/`SAND`/`DIG` opens the ramp |
| **C-18** | `(5,6)` | **Climb the Locked Door (Machine 3)** | **Completable:** `[JUMP] [NEEDS] _` | *(none; key = `C-17`'s `DOOR*`)* | Bedrock; **fixed 170c door** (no track, open headroom above) on the E lip | **W**↔`C-17`; **E**↔`C-01` (over door with `JUMP NEEDS DOOR`, both ways); **U**←`CL-1a★` (floor-door drop) | `JUMP NEEDS DOOR` → refill on the door face, climb over into `C-01` (and back west) |

### 4.2 Side Loops (`CL-1` to `CL-5`, 11 screens)

| ID | Grid | Loop / Job | Room Sentence(s) | Words & Homes | Matter & Objects | Exits | Rule States That Change It |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **CL-1a★** | `(5,5)` | **Loop 1: Master Counterweight Crossroads** | **Standing (crossroads):** `[DOOR] [IS] UP*` × `[LIFT] [IS] UP*` | **`UP*`** (shared slot) | Bedrock; arrival ledge at `C-16`'s chimney top; stair up to `CL-1b`; **floor-door** down to `C-18` (home open; `DOOR > 0` closes) | **W**↔`C-16` (in from chimney; out is drop); **U**↔`CL-1b` (stair); **D**→`C-18` (floor-door drop) | Pulling `UP*` drops both `DOOR` and `LIFT` by 1, opening `CL-1b`'s pit. Homing `UP*` restores both |
| **CL-1b** | `(5,4)` | **Loop 1: The `2` Pit (Home Puzzle #2)** | **Completable:** `[JUMP] [NEEDS] _` (entrance ledge) | **`2`** (pit chamber floor recess, outside lift deck; visible through grate) | Bedrock; entrance ledge under roof (24c headroom); **bottle pit** with 170c neck matching the **pit lift** deck (home = flush with ledge; `LIFT < 0` → chamber floor); chamber holds `2` and a **cistern** (≥32c deep); no hazard; E doorway to `CORE-1` | **D**↔`CL-1a★` (stair); **E**↔`CORE-1` (W corridor); pit: drop down neck, exit only on pit lift | Pull `UP*` (`CL-1a★`) → `LIFT −1`, deck sinks, neck opens. Drop in with `UP*`, throw `UP*` into cistern, pick up `2`, stand on deck → `UP*` homes → `LIFT 0` → deck lifts you and `2` out |
| **CL-2a** | `(8,5)` | **Loop 2: Lift Return Machine** | **Completable:** `[LIFT] [IS] _` (**mounted on lift platform**) + `DOWN` | `DOWN` (launch ledge by top stop) | Bedrock; tall shaft; lift home = mid-shaft alcove (`LIFT 0`), top stop = `C-05`'s W-exit ledge (`LIFT +1`); **132c sheer step** from alcove far end up to `CL-2b` (`JUMP IS 2`); one-way drop to `C-03` | **E**↔`C-05`; **U/mid**↔`CL-2b` (132c step up / drop down); **D**→`C-03` (one-way) | Arrive at `LIFT +1`. Throw `DOWN` into platform frame → `LIFT 0` → ride to mid alcove → climb 132c step to `CL-2b`. Pull `DOWN` → `+1` → ride back up |
| **CL-2b** | `(8,4)` | **Loop 2: Key Loop `IS`** | **Completable:** `[LIFT] _ [LIFT]` + loose `IS` | **`IS`** (pedestal offset below the gap) | Bedrock; W alcove receives one-way Core exit | **D**↔`CL-2a` (132c step in / drop out); **W**←`CORE-2` (one-way) | Unique portable `IS`: builds `GRAVITY* IS` for the finale and completes `C-10`'s verb gap |
| **CL-3a** | `(7,3)` | **Loop 3: Window Loop East** | **Completable:** `[JUMP] [NEEDS] _` (sealed alcove behind 10–12c throw-slit) | *(takes `LIFT` from `C-10`)* | Bedrock; throw-slit + 10–12c return slit; **floor grate** into `CORE-2` (`GRAVITY* IS DOWN*` glowing below) | **U**↔`C-10` (stairs); **W**↔`CL-3b` | Throw `LIFT` through slit → `JUMP NEEDS LIFT` (used by `C-10`'s pogo column) |
| **CL-3b** | `(6,3)` | **Loop 3: Window Loop West** | **Completable:** `[DOOR] [IS] _` + `DOWN` | `DOWN` (grate ledge) | Bedrock; **floor grate** into `CORE-1` (all three seals); Apex beam `x=240`; stair to `C-11★` | **E**↔`CL-3a`; **U**↔`C-11★` (stair) | Snap `DOWN` here (or carry up to `C-11★`) as half of the far-side flip |
| **CL-4a** | `(10,6)` | **Loop 4: Trial Loop `COYOTE` (1/3)** | **Completable:** `[COYOTE] [IS] _` + `1` | `1` (W-end pedestal) | Bedrock; **16c crawlway** (`y=90`) with two 168c gaps over a **reset pit** (`y=260`, enclosed stair back to W); sealed upper ledge (`y=60`) reached from `CL-4b`'s return bridge | **W**↔`C-04` (120c chasm); **E**↔`CL-4b` (lower crawlway / upper return bridge); **U**→`CL-4c` (from upper ledge) | Arrive with `COYOTE 3` (144c); snap `1` → `COYOTE 4` (192c) clears the 168c gaps |
| **CL-4b** | `(11,6)` | **Loop 4: Trial Loop `COYOTE` (2/3)** | **Completable:** far-wall `[COYOTE] [IS] _` + `1` | `1` (W launch ledge) | Bedrock; 216c chasm in a **16c crawlway** (`y=90`) over a **reset pit** (enclosed stair back); steps to upper return bridge (`y=60`) W to `CL-4a` | **W**↔`CL-4a` (lower entry / upper return bridge) | Air-walk off with `COYOTE 4` (192c) and throw `1` mid-air into the far socket → `COYOTE 5` (240c) |
| **CL-4c** | `(10,5)` | **Loop 4: Trial Loop `COYOTE` (3/3)** | **Completable:** `[COYOTE] [IS] _` | *(none)* | Bedrock; window toward NE; one-way drop W into `C-05` | **D**→`CL-4a` (upper ledge); **W**→`C-05` (one-way) | Reward = `LIFT`-independent route into `C-05` when `C-04`'s lift is docked at `LIFT 0` |
| **CL-5a** | `(6,5)` | **Loop 5: Secret Loop `NOT` (1/2)** | **Completable:** `[DOOR] [IS] _` + `DOWN` | `DOWN` (W ledge) | Bedrock; entered one-way up from `C-01`'s `ROCK` plug (NE dash + `JUMP IS 2`, or weightless drift); exit = floor-door to `C-01` (home closed, `DOOR < 0` opens); Apex beam `x=240` | **D**↔`C-01` (floor-door, `DOOR < 0` opens); **E**→`CL-5b` | Snapping `DOWN` opens the exit from any base `≤ 0` |
| **CL-5b** | `(7,5)` | **Loop 5: Secret Loop `NOT` (2/2)** | **Completable:** two perpendicular `[DOOR] [IS] _` frames sharing one `UP` (`+2`) | **`NOT`** (E altar); `UP` (floor) | Bedrock; vault door (home closed, `DOOR > 0` opens) guarding `NOT`; one-way grate into `C-02` | **W**→`CL-5a`; **D**→`C-02` (one-way) | `+2` opens the vault from base `−1` or `0`. Carry `NOT` to `C-01` → `JUMP NEEDS NOT GROUND` (flight) |

### 4.3 Core & Apex (`CORE-1..2`, `APEX-1..2`, 4 screens)

| ID | Grid | Role | Room Sentence(s) | Words & Homes | Matter & Objects | Exits | Rule States That Change It |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **CORE-1** | `(6,4)` | **Three-Seal Vault** | **Completable:** `[DOOR] [IS] _` (W entry corridor) | *(none; takes carried `UP`)* | Bedrock W corridor + inner corridor with three bedrock-banded 32c plugs: **`ROCK`** (`x=80`), **`ICE`** (`x=160`, drain/vent flue), **`WOOD`** (`x=280`); skylight beam `x=224..256` clear of all plugs | **W**↔`CL-1b`; **E**→`CORE-2` (behind seals) | Seal 1: `ROCK IS WEAK` + throw, or `ROCK IS SAND`; seal 2: `ICE IS WATER` (blocked by `ICE IS ICE`); seal 3: `WOOD IS HOT`. Slot is an optional duplicate of `C-13`'s switch |
| **CORE-2** | `(7,4)` | **Gravity Heart** | **Standing:** `GRAVITY* [IS] DOWN*` | **`GRAVITY*`** (W slot); **`DOWN*`** (E slot) | Bedrock; small crusher (homes `GRAVITY*` on death); stoppered E exit (one-way into `CL-2b`) | **W**→`CORE-1`; **E**→`CL-2b` (one-way) | Pulling `GRAVITY*` makes the world weightless while carried |
| **APEX-1** | `(6,1)` | **Apex Approach** | **Completable (imported):** carried `GRAVITY* IS RIGHT/LEFT`, swap direction for `UP` | **`UP`** (central floor recess under ceiling chimney) | Bedrock; floor grate and ceiling chimney (`x=224..256`) to `APEX-2`; W doorway (`y=110..170`) with solid E landing band; E doorway (`y=180..240`) with solid W landing band | **W**↔`WL-3b` (drift or `GRAVITY* IS RIGHT`); **E**↔NE `(7,1)` (drift or `GRAVITY* IS LEFT`); **U/D**↔`APEX-2` | Enter from `WL-3b` under `RIGHT`, pull `RIGHT` (weightless), leave `RIGHT` floating under the chimney, snap `UP` → `GRAVITY* IS UP` → you and `RIGHT` fall up into `APEX-2`. Returns by weightless drift |
| **APEX-2** | `(6,0)` | **Apex Summit** — finale ending | **Completable (imported):** carried `GRAVITY* IS` + `RIGHT` | `DOWN` (floor recess) | Bedrock; **summit pool** (spring-fed); **E beacon bowl** (`y=100..150`) opening onto the E balcony; plain W wall; floor chimney to `APEX-1`; radiant skylight | **D**↔`APEX-1` | **Final lock (matter lock):** the ending fires when the pool fills the E bowl, which requires a pure-E pull (`GRAVITY* IS RIGHT`, or S's `WATER IS RIGHT` while weightless). Swap `UP` for `RIGHT` → pool pours E into the bowl and you fall onto the E balcony → **ending**. Escape: swap in `DOWN` or drift out |

## 5. Loop Logic (Critical Path)

State in brackets: `[JUMP · DOOR · LIFT]` (`↑` = directed `JUMP IS UP`).

1. **Start `C-01`** `[1 · 0 · 0]`. Pull `1*` (no jump), re-snap. Go E.
2. **`C-02`:** pull `DOWN*` → `DOOR +1`, E door opens `[1 · +1 · 0]`. **`C-03`:** `COYOTE` intro. **`C-04`:** pull `DOWN*` while on the lift → `LIFT +1` → ride to `C-05` `[1 · +1 · +1]`.
3. **`C-05`** → **`C-06`** (shield 1) → **`C-07` (Home Puzzle #1):** home `C-04`'s `DOWN*` (crusher or basin) → `LIFT 0` → car docks → crawl to shelf `[1 · +1 · 0]`. Snap `UP` → `JUMP IS UP` `[↑ · +1 · 0]` → climb 96c chimney → push stopper (knocks `UP` out and retires frame as a permanent step `[1 · +1 · 0]`).
4. **North arc:** `C-08` → `C-09` → `C-10` → `CL-3a` (optional `LIFT` slit) → `CL-3b` (snap `DOWN` → `DOOR 0`, `C-02` shuts) → **`C-11★`** (snap `DOWN` → `DOOR −1`, W door opens, `C-13` trapdoor shuts `[1 · −1 · 0]`).
5. **West arc:** `C-12` (132c step) → `C-13` (shut trapdoor visible) → `C-14` → `C-15` (shield 2) → 132c drop → **`C-16`**: throw `UP` through slit → `JUMP IS UP` `[↑ · −1 · 0]` → climb chimney → push stopper E → **`CL-1a★`** (`UP*` revealed).
6. **`CL-1b` (Home Puzzle #2):** pull `UP*` `[↑ · −2 · −1]` → carry up stair, drop down neck → throw `UP*` in cistern, grab `2`, stand on deck → `UP*` homes `[↑ · −1 · 0]` → ride up. Drop through `CL-1a★` floor-door to **`C-18`**. Fetch `C-17`'s `DOOR*` (shield 3 broken), snap `JUMP NEEDS DOOR`, climb door with `2` into `C-01`.
7. **`C-01`:** swap `2` for `1*` (`JUMP IS 2` stands, still overridden by `C-16`'s `JUMP IS UP` `[↑ · −1 · 0]`); carry `1*` back over `C-18` → `C-17` → `C-16`.
8. **Return to NW crossing:** in `C-16`, throw `1*` through the slit to knock `UP` out `[2 · −1 · 0]`. Carry `UP` up `C-15` (132c) → `C-14` → **`C-13`**: snap `UP` → `DOOR 0`, trapdoor opens `[2 · 0 · 0]` → `C-12` (132c step) → `C-13` balcony → drop through open hole → **`C-14` NW ledge** → push tunnel stopper out → W into NW `(3,3)`.
9. **After NW:** pull `C-13`'s `UP` (`DOOR −1`) to reopen `C-11★` for NE at `C-08`; reach S at `C-02` via `C-18` → `C-01`.

## 6. Hera Crossings (In & Out of Centre)

| Crossing | Visible-But-Unreachable Ledge | Required Rule Set | Exact Drop Spot | One-Way Shortcut Opened Afterwards |
| --- | --- | --- | --- | --- |
| **Centre → NW Water** | `C-14` W ledge (`y=90`) behind 170c bedrock mass | `JUMP IS 2` + `DOOR ≥ 0` (`C-13` trapdoor open) | `C-13` balcony hole `x=40..88` (decoy `x=140..190`) | Push stopper out of `C-14`'s stair tunnel (two-way `C-14` ↔ NW) |
| **Centre → NE Sand** | `C-07` NE ledge (`y=60`, 176c above waterline) | `WATER IS SOLID` (NW) | `C-08` frozen waterfall → E balcony → gap `x=400..440` | Push stopper out of `C-07`'s E stair tunnel; return chute `C-08` E←NE `(10,2)` |
| **Centre → S Fire** | Stone ledge in S `(7,7)` (`x=330..370`) | `WATER IS UP` (NW) | Sink down `C-02` shaft at `x=330..370` | S's east-wall return into `C-02` |
| **Finale → Apex** | `APEX-1`/`APEX-2` above `C-11★`'s skylight | Carried `GRAVITY* IS` + S's staged `RIGHT` | `WL-3b` → `APEX-1` (`RIGHT`) → `APEX-2` (`UP`) → `GRAVITY* IS RIGHT` fills E beacon bowl | — (finale) |

## 7. Home Puzzles, Destruction Gates & Switchboard Audit

### 7.1 Home Puzzles & Finale Carry

1. **Home Puzzle #1 (`C-04 → C-07`, critical path):** You arrive in `C-07` with `C-04`'s `DOWN*` pulled (`LIFT +1`), parking the caged bridge car away from the 170c crawlway gap. Home `DOWN*` via the crusher or basin → `LIFT 0` → car docks → cross to shelf.
2. **Home Puzzle #2 (`CL-1a★ → CL-1b`, critical path for `2`):** Pull `UP*` in `CL-1a★` (`LIFT −1`) so `CL-1b`'s pit deck drops and opens the 170c neck. Drop in with `UP*`, throw `UP*` into the cistern, pick up `2`, stand on the deck → `UP*` homes (`LIFT 0`) → ride out with `2`.
3. **Finale Carry (`CORE-2 → CL-2b → WL-3b → Apex`):** Leave `DOOR ≠ 0` (so either `C-11★` or `C-02` is open) and net vertical `WATER` at `0`. Pull `GRAVITY*`, exit E to `CL-2b`, snap `GRAVITY* IS`, drift via the open arc to `C-14 → NW-01 → NW-02 → NW-03 → WL-3a → WL-3b`, snap S's staged `RIGHT`, and complete `APEX-1` → `APEX-2`.

### 7.2 Destruction Gates in Centre

| Room | Material | Process That Removes It | What It Opens | Safe If Triggered Globally? |
| --- | --- | --- | --- | --- |
| `CORE-1` | `ROCK` (seal 1) | `ROCK IS WEAK` + throw, or `ROCK IS SAND` | Core seal 1/3 | Yes |
| `CORE-1` | `ICE` (seal 2) | `ICE IS WATER` (blocked by `ICE IS ICE`) | Core seal 2/3 | Yes (drains in keyway flue) |
| `CORE-1` | `WOOD` (seal 3) | `WOOD IS HOT` | Core seal 3/3 | Yes (vents up flue) |
| `C-17` | `ROCK` wall | `ROCK IS WEAK`/`SAND`/`DIG` | Ramp to `C-16`'s chimney top | Yes |
| `C-01` | `ROCK` ceiling plug | `ROCK IS WEAK`/`SAND` | Secret Loop 5 entrance | Yes |
| `C-09`, `C-17` | `WOOD` bridge / scaffold | `WOOD IS HOT` | Decorative (burn-safe) | Yes (bedrock paths passable) |

### 7.3 Switchboard Audit (Centre Nouns)

- **`JUMP`:** Starting `[JUMP] [IS] 1*` and `[JUMP] [NEEDS] [GROUND]` (`C-01`). No `JUMP IS JUMP` in Centre. `C-07`'s frame is retired by its stopper; `C-16`'s `JUMP IS UP` is always knockable from `C-16`'s floor.
- **`COYOTE`:** Starting `[COYOTE] [IS] [1]` (`C-03`), plus frames in `C-03`, `C-12`, `CL-4a`, `CL-4b`, `CL-4c`.
- **`DOOR`:** Starting `C-02` `DOWN*` (`−1`) + `CL-1a★` `UP*` (`+1`) = `0`; shields in `C-06`, `C-15`, `C-17`.
   - **Door homes & travel (net 0 = home):** `C-02` E ceiling-door (home closed; `>0` opens); `C-05` blocking door (closed; converts to 170c lift); `C-10` shelf door (closed; converts to lift, `LIFT > 0` opens); `C-11★` W floor-door (closed; `<0` opens); `C-13` trapdoor (home **open**; `<0` shuts); `C-14` converted alcove lift (closed; `<0` opens); `C-18` fixed 170c door (never moves); `CL-1a★` floor-door (home **open**; `>0` shuts); `CL-5a` floor-door (closed; `<0` opens); `CL-5b` vault door (closed; `>0` opens).
- **`LIFT`:** Starting `C-04` `DOWN*` (`−1`) + `CL-1a★` `UP*` (`+1`) = `0`; shield in `C-09`; additional frame in `CL-2a` (platform `DOWN`).
- **`GRAVITY`:** `GRAVITY* [IS] DOWN*` (`CORE-2`); homing on death restores `GRAVITY IS DOWN`.
- **Matter in Centre:** `WATER` (`C-08` sheet freezes under `SOLID`; `C-07` basin, `C-02` shaft, `CL-1b` cistern freeze under `COLD`; rising water pools in sealed ceiling pockets above `C-07`/`C-02`); `ICE` (`CORE-1` seal 2); `SAND` (`C-06` trickle); `WOOD` (`CORE-1` seal 3, `C-09`, `C-17`); `ROCK` (`CORE-1` seal 1, `C-17`, `C-01`).

## 8. Exact Word Copies & Homes (Centre + Core + Apex — 33 Screens)

| Word | Anchored Copies | Loose Copies (and Homes) | Notes |
| --- | --- | --- | --- |
| `JUMP` | **9** (`C-01`×2, `C-07`×2, `C-08`, `C-16`, `C-18`, `CL-1b`, `CL-3a`) | **0** | No `JUMP IS JUMP` anywhere in Centre |
| `COYOTE` | **6** (`C-03`×2, `C-12`, `CL-4a`, `CL-4b`, `CL-4c`) | **0** | — |
| `DOOR` | **15** (`C-02`, `C-05`, `C-06`, `C-10`, `C-11★`×2, `C-13`, `C-15`, `C-17`, `CL-1a★`, `CL-3b`, `CL-5a`, `CL-5b`×2, `CORE-1`) | **4** (`C-06` `DOOR*`, `C-14` E ledge, `C-15` `DOOR*`, `C-17` `DOOR*`) | Three `DOOR IS DOOR*` shields; `C-17`'s `DOOR*` is `C-18`'s ladder key |
| `LIFT` | **8** (`C-04`, `C-09`, `C-10`, `C-14`, `CL-1a★`, `CL-2a`, `CL-2b`×2) | **3** (`C-05` floor, `C-09` `LIFT*`, `C-10` beside stairs) | — |
| `GRAVITY` | **0** | **1** (`CORE-2` `GRAVITY*`) | Unique in the game |
| `IS` | **29** (×2 in `C-03`, `C-11★`, `CL-1a★`, `CL-5b`; ×1 in `C-01`, `C-02`, `C-04`, `C-05`, `C-06`, `C-07`, `C-09`, `C-12`, `C-13`, `C-14`, `C-15`, `C-16`, `C-17`, `CL-2a`, `CL-3b`, `CL-4a`, `CL-4b`, `CL-4c`, `CL-5a`, `CORE-1`, `CORE-2`) | **1** (`CL-2b`, offset pedestal) | Unique portable `IS` |
| `NEEDS` | **6** (`C-01`, `C-07`, `C-08`, `C-18`, `CL-1b`, `CL-3a`) | **0** | — |
| `GROUND` | **1** (`C-01`, on 16c spring rail) | **0** | Only `GROUND`-for-`JUMP` |
| `1` | **1** (`C-03` in `[COYOTE] [IS] [1]`) | **4** (`C-01` `1*`, `CL-4a`, `CL-4b`, `C-10` alcove) | — |
| `2` | **0** | **1** (`CL-1b` pit recess) | Scarce number (`JUMP` vs `COYOTE`) |
| `UP` | **0** | **6** (`C-07` shelf, `C-14` alcove, `C-16` floor, `CL-1a★` `UP*`, `CL-5b` floor, `APEX-1` recess) | — |
| `DOWN` | **0** | **8** (`C-02` `DOWN*`, `C-04` `DOWN*`, `C-11★` pedestal, `CL-2a` ledge, `CL-3b` ledge, `CL-5a` ledge, `APEX-2` recess, `CORE-2` `DOWN*`) | — |
| `NOT` | **0** | **1** (`CL-5b`, Secret Loop reward) | Second layer |
| **Total** | **75** | **29** | **104 word tiles across 33 screens** |
