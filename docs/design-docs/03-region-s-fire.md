# 03 — Region Design: S Fire (v22)

Gameplay design only (no worldbuilding, story, names, or tone). Follows `01-gdd.md`, `02-world.md`, and the shared contract in `03-region-centre.md` v20 §0, with zero S-only rule exceptions. Marking: **(decided)** = locked by earlier docs; **(proposal)** = designer call open to director revision.

**What changed from v21 (empirical physics closure & Ferry/Arch/S-08 hardening):**

- **Envelope precision (§0.3):** Synced empirical `game/player/player.gd` figures: `JUMP IS 2` level reach = **`~153c`** (`152.7c` no coyote, `~173–174c` with `COYOTE 1`), `DASH IS 4` sheer vertical = **`~250c`** (`249.7c`), `JUMP IS 2 + DASH IS 4` = **`~353c`**, and `JUMP IS 2 + UP + DASH IS 4` sheer vertical = **`~452c`** (`452.2c`).
- **`FURNACE` `3×2` open volcanic cathedral (`1440×540`, zero crushers, §1, §2.1, §3.2):** Expanded Furnace one screen west into empty `x=3..4` space (`(4,8)–(6,9)`), flattened the W dock completely to **`Y=60`** (eliminating the `Y=156` apron and `8c` curb; `[WORD] [IS] _` sits at `Y=26..42` with `18c` walkable clearance below and a `stand_x ∈ [36..40]` `HOT` staging window), raised the Crucible to **`Y=62`** (`2c` lower with a `4c` chamfered west lip and a `16c` step-over curb at `X=1376`), and kept the honest lava lake at **`Y=526..534`**. The **`1272c` open chasm** (`X=56..1328`) under a `Y=20` ceiling and **`464c` drop** (`> 452.2c`) with a cantilevered jagged 45° basalt underside naturally seal `GLIDE + DASH IS 4` (even with `JUMP IS 2 + JUMP IS JUMP + JUMP IS UP + COYOTE 5` = `~1208c`), `LAVA IS SOLID + JUMP IS 2 + UP + DASH IS 4`, and `LAVA IS SOLID + CLIMB`—with zero crushers anywhere in the Furnace.
- **`S-15/S-16` Arch Hall (§2.8, §3.1):** Aligned W alcove (`32c` tall, `Y=218..250`) and 45° ceiling **`Y = min(218, max(0, 358 - X))`** cleanly at **`X=140`** (eliminating the `X=140`/`X=152` mismatch and enabling smooth two-way W↔E traversal); replaced the drainable lava trench with a recessed **`Y=256..266` magma-vent floor crusher strip over a `2c` magma channel (`Y=266..268`) on solid bedrock (`Y=268..270`)**, with the three nozzles in the channel at **`(146, 266)`**, **`(285, 266)`**, and **`(424, 266)`** (blocking floor recovery in every lava state and any Ferry-skip drop, with no opening into the Furnace for its `+1` lava to rise through).
- **`S-08` & `FL-4c` (§2.10, §3.1, §3.3):** Kept `S-08`'s generous `188c × 148c` Float Step pit (`E y=232`, `W y=84`, verified `0–50c` standing throw zone) while adding a `y=24` cavern ceiling (blocking `JUMP IS 2 + UP + GLIDE`) and a **jagged 1px-stepped 45° overhang underside `(172, 92) → (76, 188)`** down to a recessed `x=76` pit wall (detaching `CLIMB` on tick 0). Restored `FL-4c`'s chimney (`y=262` → `S-08 y=68` step) to **`464c` exact** (`> 452.2c`, cleared cleanly by `JUMP IS 2 + DASH IS CLIMB`).

## 0. Rules This Region Relies On

### 0.1 Shared contract (decided unless marked)

| Rule | Source | Used by |
| --- | --- | --- |
| **Global sentences.** Every snapped sentence is true everywhere. Locality comes only from level design. | `01-gdd.md §1`, `02-world.md §2.8` | all |
| **Directions add as vectors with gravity (`−1`).** `X IS dir` on matter, `CRATE` or `WORD` means "falls that way, added to gravity". `X IS FLOAT` drops the gravity term, so only X's own direction sentences apply. | `01-gdd.md §3.4, §3.6` | engine, Ferry, Elevator, arch |
| **Word bodies.** Words are `16×16`, upright, indestructible, and live anywhere (resting, carried, flying). A loose word touching lava, buried, or sunk `≥48c` (`Homing.drown_depth = 32` above the `16c` word top) for several seconds fades home. A carried word goes home on death. Words snapped to an anchored word cannot move. | `01-gdd.md §3.1` | all |
| **One carry.** The player holds one rigid piece at a time (one word or one grammatical snapped group per `Grammar.can_neighbour`). | `01-gdd.md §3.1` | all |
| **Restart** rewinds the current room's matter, words and sentences to how they were on entry. **Off-screen rooms pause** with no catch-up. Homing and rule-table updates are instant and global. | `01-gdd.md §5–§6` | all |
| **`X IS X`** blocks same-subject transforms (`SPRING IS SPRING` blocks `SPRING IS LAVA`). It does not block properties, temperature or chemistry. | `01-gdd.md §3.4`, `02-world.md §2.13` | `S-02` |
| **Chemistry.** `LAVA IS COLD` permanently cools lava in loaded rooms into real `ROCK` (subject to NE's `ROCK IS WEAK` / `ROCK IS SAND`). Water touching lava cools that lava into `ROCK`. `WOOD` burns on direct `HOT` contact or under global `WOOD IS HOT`. Ordinary `ICE` melts on `HOT` contact or under `ICE IS WATER`. | `01-gdd.md §3.6`, `02-world.md §5.4` | many |
| **Ride rule (proposal — engine prerequisite).** A moving body carries anything standing on it (the Celeste moving-platform carry). If a rider's head meets a solid, the body stops: riding never crushes. *(Not yet implemented in `physics.cpp`; required before building `FURNACE` / `FL-2`.)* | general physics | Ferry, Elevator |
| **Body speed cap (proposal — engine prerequisite).** Word and crate bodies cap at `125c/s` (the player's run speed) in any direction, so a word "falling" sideways under `WORD IS RIGHT` moves at a readable, rideable pace. *(Currently Box2D caps at `960 c/s` with `0` damping when directed; required before building `FURNACE` / `FL-2`.)* | general physics | Ferry, Elevator |
| **`WORD IS FLOAT` placement.** Under `WORD IS FLOAT`, gravity does not apply to words: setting a word down on a floor (`down + grab` or ducking) leaves it resting in place, and a standing straight-sideways throw coasts to a stop after `~130c` horizontal / `~84c` top rise (`~139c` diag; `THROW_SPEED / STILL_DAMPING = 460 / 3.3`) or on contact. A hanging word is a solid `16×16` surface and counts as `GROUND`. | `01-gdd.md §3.6` | `S-08`, Ferry, HP#1 |

**Lava stays local (`02-world.md §5.4`).** Lava exists only in S and around the Core, so S's `LAVA` engine never touches NW, NE or Centre geometry until the finale.

### 0.2 The Lava Engine (net vertical state)

`FL-1a★ [LAVA] [IS] UP*` (`+1`) + `S-04 [LAVA] [IS] DOWN*` (`−1`) + gravity (`−1`) = **`−1`** at start.

| Net `LAVA` | How you get it | Behaviour |
| --- | --- | --- |
| `−1` pooling | start; `DOWN*` home | Lava pools and falls. `S-04` ceiling curtain covers the `D` shaft. `FL-2b` W curtain pours. `FL-1b` channel full. `S-05` plug drains if `S-05` is loaded. |
| `0` weightless | pull `DOWN*` | Lava hangs where it is. Vents and spouts stop at their mouths. `S-04` `D` and `FL-2b` W open. `FL-1a★` W chute opens. `FL-1b` channel hangs. |
| `+1` rising | `DOWN*` out + `S-09★` `UP` (or `S-12`'s `UP`) | Lava rises into ceiling domes and flues. Floor trenches drain dry. `FL-1c` U steps open. `S-16` vent plume shoots up the W cliff. |
| `+2` | both loose `UP`s in, `DOWN*` out | Sign-quantised to `+1` (`MatterRules.net`). No S room behaves differently from `+1`. |

`LAVA IS RIGHT` adds `(+1, 0)`: at `+1` lava streams at 45° up-right, at `−1` it pours at 45° down-right, at `0` it flows flat right. **The Furnace lake and the Ferry are deliberately independent of the engine state** (§2.1), so the Hera moment never depends on remembering which way lava is falling.

### 0.3 Bypass Envelope (the single rule for every gate)

Every rule-gated gap in S is sized against the strongest **normal-play** baseline movement kit (`JUMP IS 2` + `DASH IS 4` + `COYOTE IS 1` + `CLIMB` + `GLIDE`, synced with `game/player/player.gd` and Centre v20). Additive cross-region number stacking (`JUMP IS 3+`) and Celeste dash tech (supers, hypers, wavedashes, ultras, wallbounces) are accepted as intentional emergent/speedrun skill expression.

| Kit piece | Source | Contribution |
| --- | --- | --- |
| `JUMP IS 2` | Centre `C-01` (`2` from `CL-1b`) | `~106c` max rise, **`~153c` level reach** (`152.7c` no coyote; `~173–174c` with `COYOTE 1`; `~53c` rise per charge) |
| `JUMP IS UP` | any loose Centre `UP` in any `[JUMP] [IS] _` | vertical charges, `100c` each, `≤24c` pre-apex drift (`200c` with `JUMP IS 2`) |
| `COYOTE IS 1` | Centre `C-03` (anchored) | `20c` level air-walk (`60c` at `COYOTE 3` if `2` is moved off `JUMP`, leaving `JUMP IS 1`; `16c` tunnel max `30/50/70/90/110c` for `COYOTE 1–5`) |
| `DASH IS 4` | NE `NE-01` `1` + `SL-1a★` `3` | four `52c` bursts + cooldown gaps + carry ≈ **`~249c` horizontal / `~250c` sheer vertical (`249.7c`)** (`JUMP IS 2 + DASH IS 4 ≈ ~353c`; `JUMP IS 2 + UP + DASH IS 4 ≈ ~452c` (`452.2c`); 4 up-side diagonals ≈ `~170c` rise × `~185c` run; 8 directions) |
| `DASH IS CLIMB` / `JUMP IS CLIMB` | S `FL-2a` (`CLIMB`) | cling to and move along any continuous solid surface for 1 s per charge (`400c` on `DASH IS 4`; `200c` on `JUMP IS 2`). Cannot cross open air or 1px-stepped 45° diagonal undersides; combined with `JUMP IS 2` (`106c`), reaches **`~506c`** along a connected wall (`~600c` with `JUMP IS 2 + UP`) |
| `JUMP IS GLIDE` | NW `NW-08` | glide at `3:1`; over deep pits can pair with `DASH IS 4` (`249.7c` up) and `JUMP IS 2 + JUMP IS JUMP` (`~1129c` with `COYOTE 1`, `~1208c` with `COYOTE 5` under a `40c`-headroom ceiling) |
| `JUMP NEEDS NOT GROUND`, `BLINK` | second layer | out of scope (post-game; second-layer breaks are intended) |

**Resulting gate sizes (proposal):**

| Gate type | Best baseline bypass | S gate size |
| --- | --- | --- |
| Level gap under a `16c` roof (`0c` headroom, no jump/glide) | `~278c` (`~357c` even with `COYOTE 5`) | **`≥360c`** |
| Open high-elevation volcanic hall (Ferry) | `JUMP IS GLIDE + DASH IS 4` (`~827c`), `JUMP IS 2 + JUMP IS JUMP + JUMP IS UP + GLIDE + DASH IS 4` (`~1129c` with `COYOTE 1`, `~1208c` with `COYOTE 5`), `CLIMB` (`400c` broken by vaulted roof & jagged 45° Crucible underside), and `LAVA IS SOLID + JUMP IS 2 + UP + DASH IS 4` (`452.2c < 464c`) | **`1272c` open span** (`X=56..1328`, `464c` drop to `Y=526` lake; zero crushers!) |
| Sheer rise (no climbable wall, or pre-`CLIMB`) | `200 + 250 = ~452c` (`452.2c`) | **`≥464c`** (shafts) |
| Climb-gated wall (`S-11`, `FL-4c`) | `~452c` (`452.2c`) without `CLIMB`; `~506c` with `JUMP IS 2 + DASH IS CLIMB` | **`464c`** (beats non-`CLIMB` rise; comfortably cleared by `JUMP IS 2 + DASH IS CLIMB` without needing `JUMP IS UP`) |
| Arch Hall | `520c × 220c` beats `COYOTE 1 + JUMP IS 2 + JUMP IS JUMP + UP + GLIDE + DASH IS 4`; 45° ceiling `Y = min(218, max(0, 358 - X))` detaches `CLIMB`; recessed `Y=256..266` magma-vent floor crusher over solid bedrock seals floor recovery in all lava states and blocks Ferry-skips | **`520c × 220c`** (`X=140..660`) bridged by three simultaneous 45° cast ramps |

`LAVA IS SOLID` is legal if a player imports NW's `SOLID` (S holds **no** `SOLID`). It turns every lava surface into floor. Ordinary gates (`S-07`, `S-10`) accept it as a fair multiplicative alternative. **The Ferry (`464c` high volcanic abyss + cantilevered jagged 45° Crucible underside) and Arch Hall (`520c × 220c` rise over the recessed magma-vent crusher strip) remain out of reach even under `LAVA IS SOLID` + `CLIMB`**, measured with this same envelope.

## 1. Grid Footprint & Screen-Grid Map

`x = 3..10, y = 7..11` (expanding one column west into empty `x=3, y=7..11` grid space with zero overlap against NW, NE, or Centre; `S-01 (7,7) ↔ C-02 (7,6)` unchanged). **34 screens across 25 rooms (26 IDs):** 15 main rooms (`18` screens: `S-14` and `S-09★` span `2×1`; `S-15`/`S-16` are one 2-screen room) + 9 side rooms (`10` screens: `FL-4b` spans `2×1`) + the **Furnace** (the ring interior, **`3×2` screens = `1440×540`**). The interior is playable because `02-world.md §2.2` asks for the interior to be part of the puzzle. Screen = **480×270 cells**.

```
           x=3         x=4         x=5         x=6          x=7         x=8         x=9         x=10
y=7        [S-14 (2×1) ──────────] [S-15 ═══ S-16]  ────── [S-01] ═══ [S-02] ──── [S-03]       (solid)
             │                       ┆ arch hall ┆▲stair    ▲ C-02                   ║boil
y=8        [S-13] ═══ ┌────── FURNACE (3×2) ──┬─CRUCIBLE┐ [FL-1b] ◀═▶ [FL-1a★]    [S-04] ◀── [FL-2a]
             │        │ W dock ▶▶▶▶▶▶▶▶▶▶▶▶▶▶▶│▶▶ ferry ▶│              ▼  ▲         ▲▼  ▲        ▲ride
y=9        [S-12]     │      lava lake (3×2)             │ [FL-3]  ── [FL-1c] ─── [S-05] ═══ [FL-2b]
             ║464c    └───────────────────────┴──────────┘   ║                        ║
y=10       [S-11] ═══ [S-10] ──── [S-09★ (2×1) ─────────] [S-08] ═══ [S-07] ═══ [S-06]       (solid)
                         ║                                   ▲
y=11       (solid)    [FL-4a] ═══ [FL-4b (2×1) ═════════] [FL-4c]
```

**Map key:** `─`/`│` two-way; `▶ ◀ ▲ ▼` one-way; `═`/`║` gated (opens once, then two-way); `┆` viewing grate; `▶▶▶` the Ferry row (`WORD IS FLOAT` + `WORD IS RIGHT`); `ride` the `FL-2` word elevator.

- **Centre link (decided, `03-region-centre.md §6`):** `C-02 (7,6)`'s `WATER IS UP` shaft drops onto `S-01`'s arrival ledge (`x=330..370`). `S-01`'s **east-wall stair** has a stopper at its top under `C-02`. You push it from below on arrival, opening the permanent return route.
- **One-way legs:** `FL-2a → S-04` (overhung drop onto `S-04`'s high E ledge); `S-04 → S-05` (`D`, open at `0`/`+1`); `FL-1a★ → FL-1b` (chute, open at `0`); `FL-1b → FL-1a★` (raised ledge); `FL-1a★ → FL-1c` (drop); `FL-1c → FL-1a★` (steps, open at `≥+1`); `FL-4c → S-08` (`464c` `CLIMB` chimney); the Ferry itself (W dock → Crucible).
- **Shortcuts opened from the far side:** Crucible stair up to `S-16`'s E landing (stopper pushed up from the Crucible); `S-08 (W ledge) ↔ FL-3` stair (stopper pushed up from `S-08`'s W ledge, propped by a recessed `WOOD` wedge behind a `4c` slit so `WOOD IS HOT` also drops it open); `S-07`'s rock bridge; `S-16`'s `ROCK` ramp.

## 2. Multi-Room Contraptions

### 2.1 The Ferry: S Fire's Hera moment (Furnace + `S-16` + `S-13`)

**References.**

- **ALttP Turtle Rock:** the Cane of Somaria makes a platform on a marked track, and Link rides it across pits that are otherwise impassable.
- **Animal Well:** the player throws the Disc, jumps onto it, and rides it across water into a new area of the map.
- **Tower of Hera:** the big chest sits on an island in plain view, and the solution is decided by *where you start the move*. In Hera that move is a fall; here it is a ride.

**Seen from the first minute.** From `S-16`'s E landing, one screen west of the arrival room, a grated light-well (`X_arch = 848..920`) looks straight down into the **Crucible**. It is a high cantilevered stone sanctuary suspended in the Furnace's upper-east vault, holding S's seal altar `[WOOD] [IS] _`, staring west across a vast **`1272c` open volcanic cathedral** high above the glowing lava lake. From `S-13`'s doorway, `FL-1b`'s W grate, and `FL-3`'s grate (Act III) you see the Crucible hanging `464c` above the lava lake with nothing connecting them across the chasm.

**Furnace geometry (local cells, `X 0..1440`, `Y 0..540`, `Y=0` at the top of row `y=8`; zero crushers anywhere):**

| Element | Where | Notes |
| --- | --- | --- |
| **Flat W dock** | `X 0..56`, **`Y=60`** | Unified flat bedrock launch floor at **`Y=60`** (zero apron, zero curb) under a `Y=20` cavern ceiling (`40c` headroom). Entering from `S-13` walks unobstructed under `[WORD] [IS]` (`18c` clearance, `Y=42..60`). Pressing `down + grab` (`_set_down()`) anywhere on the flat dock places `16×16` `HOT` flush at **`Y=44..60` (`Y_c=52`)**. |
| **Ferry frame** | W dock wall, `Y=26..42` | Anchored `[WORD]` (`X=0..16`), `[IS]` (`X=16..32`), and empty slot `_` (`X=32..48`, centre `(40, 34)`). Standing on `HOT` (`Y_top=44`, `position.y=36`) facing west and pressing `down + grab` (`_set_down()`) snaps `RIGHT` dead-center `(40, 34)` with `HOT` staged from `player.x ∈ [36..40]` (`HOT` centre `X=48..52`; further W, the anchored `[IS]` blocks the hop onto it) and the rider at `x ∈ [44..54]` (`|36 - 34| = 2.0 ≤ snap_skew = 3.0`, nudged flush against `[IS]` by `free_spot()`). `RIGHT` overlaps a rider standing W of `x=52` and shoves them E to `x≈51–52`, still on `HOT`; with `HOT` staged further W that shove drops them off it. |
| **Open volcanic gallery** | `X 56..1328`, **`Y 20..526`** | **`1272c` of open air** (`≈10.2 s` Ferry ride at `125c/s`) under a cavern ceiling at **`Y=20`** (`40c` headroom above `Y=60`): solid bedrock over `X=620..1140` (under Arch Hall), and two **lava domes** (`Y=0..18`) over `X=56..620` and `X=1140..1320` whose mouths are closed by `2c` `RoomGrate`s at `Y=18..20`, which let lava in, keep the player at `Y=20` and break `CLIMB`. A `6c` bedrock lip (`X=1320..1328, Y=20..26`, clear of the rider's `Y=28`) keeps ceiling lava out of the Crucible and its light-well. Exceeds every air-bypass combo in the game (`JUMP IS GLIDE + DASH IS 4` ≈ `827c`; `JUMP IS 2 + JUMP IS JUMP + JUMP IS UP + GLIDE + DASH IS 4` ≈ `1129c` with `COYOTE 1` / `1208c` with `COYOTE 5`). Zero crushers—tapping Jump or shifting on `HOT` during the climax ride never kills you! |
| **Crucible (high cantilevered sanctuary)** | **`X 1328..1440`**, **`Y 20..62`** (east end of `(6,8)`) | `112c` wide, hanging **`464c` above the lava lake** (`Y=526`) on a **cantilevered jagged 1px-stepped 45° basalt underside** recessed `64c` from the east cavern wall (detaching `CLIMB` and preventing any climb up from the lake). Arrival floor sits `2c` lower at **`Y=62`** with a **`4c` chamfered west lip (`X=1328..1332`)** so Box2D never snags `HOT`, and a **step-over `16c` curb (`X=1376..1384, Y=46..62`)** that catches `HOT` cleanly while letting the rider walk straight east off `HOT` to the `[WOOD] [IS] _` seal altar and stopper stair up to `S-16`'s E landing. |
| **Lava lake (honest, crusher-free)** | `Y 526..534` | `8c`-deep lava basin **`464c` below the Crucible** (even under imported `LAVA IS SOLID`, `JUMP IS 2 + UP + DASH IS 4` rises `452.2c < 464c`, and the cantilevered jagged 45° underside + `64c` east-wall gap blocks `DASH IS CLIMB`). A fixed fill with no `Spring` (`~11,000` cells): rests at `−1`; hangs at `0`; at `+1` rises through the grates into the two ceiling domes (`Y=0..18`, `~13,400` cells), clearing the Ferry rider's `Y=28..44` within `~5 s`. The Crucible's underside has a `16c` downstand on its W edge that traps the lava rising beneath it; without it that lava slides round the edge into the light-well. (With both, a flip to `+1` still splashes `~50` cells into the well once.) **The Ferry works in every engine state.** |

**The solve (Act IV):**

1. Carry **`RIGHT`** up `S-11` → `S-12` → `S-13`. Set `RIGHT` on `S-13`'s floor, snap `S-13`'s local **`HOT`** into `[WORD] [IS] _` (flush against the `WOOD` door, burning it open), pull `HOT`, and step east onto the flat `Y=60` W dock with **`WORD IS FLOAT`** standing (from `S-05`).
2. Stand on the flat **`Y=60` W dock (`player.x ∈ [36..40]`) facing east** and press `down + grab` (`_set_down()`): `16×16` `HOT` rests dead-flush on the dock at **`Y=44..60` (`Y_c=52`)**, aligned straight across the open volcanic hall! `HOT` is both your raft and your luggage.
3. Step west under `[WORD] [IS]` (`18c` clearance) to grab `RIGHT`, return to the dock, hop onto `HOT` (`Y_top=44`, `position.y = 36`), face west, and press `down + grab` to snap `RIGHT` dead-center into `[WORD] [IS] _` (`(40, 34)`): **`WORD IS RIGHT`**.
4. With `FLOAT` cancelling gravity, `HOT` glides east at the `125c/s` cap and carries you smoothly across the `1272c` open volcanic hall (`≈10.2 s`), clearing the `Y=62` Crucible's `4c` chamfered west lip cleanly and coming to rest against the `16c` step-over curb (`X=1376`).
5. Walk east off `HOT` over the `16c` curb onto the Crucible floor and lift `HOT`. Snap it into the altar: **`WOOD IS HOT`** burns the `CORE-1` seal and every `WOOD` in the world (§2.9).
6. Push the Crucible stopper and climb to `S-16`'s E landing. The cantilevered sanctuary you looked down on in Act I is now your front door (the one-way shortcut, `02-world.md §2.4`).

**Why each wrong idea fails, and what failure costs:**

| Attempt | Result |
| --- | --- |
| `WORD IS RIGHT` without `FLOAT` | `RIGHT + gravity` = 45° down-right: the raft slides off the dock into the lake and homes. |
| `RIGHT` snapped without riding (thrown into the frame) | Loose words on the dock fly east without you; riding is still required to cross `1272c`. |
| Jump / `DASH IS 4` / `GLIDE` / `CLIMB` from the dock | `1272c` open span under `Y=20` ceiling beats `JUMP IS GLIDE + DASH IS 4` (`~827c`), `JUMP IS 2 + JUMP IS JUMP + JUMP IS UP + GLIDE + DASH IS 4` (`~1129c` with `COYOTE 1`; `~1208c` even with `COYOTE 5`), and the grated domes break `CLIMB` (`400c < 1272c`). |
| `LAVA IS SOLID` + climb/dash from the lake (`Y=526`) | `464c` sheer drop beats `JUMP IS 2 + UP + DASH IS 4` (`452.2c`), and the cantilevered jagged 45° basalt underside + `64c` east-wall recess blocks `DASH IS CLIMB`. |

**What you leave behind.** `RIGHT` stays snapped in the W-dock frame, so **`WORD IS RIGHT` stands globally** until you return for it. This is the region's "which rules do I leave standing" thought (`00-research.md §3.2b`, lesson 3). On the walk back, every loose word in every loaded room slides east until it meets a wall. `RIGHT` is needed again for the Apex, so the walk back is required. Arch-first players walk `S-16 → S-15 → S-14 → S-13` (4 rooms). Ferry-first players walk `S-01 → S-05 → FL-1c → FL-3 → S-08 (W ledge) → S-09★ → S-10 → S-11 → S-12 → S-13` (zero word-stepping required, because `FL-3` lands on `S-08`'s west ledge and `WOOD IS HOT` guarantees the `FL-3` hatch is open). Both orders are valid (§4.2).

### 2.2 The Word Elevator: teaching the ride first (`S-05` + `FL-2b` + `FL-2a`)

The Ferry only lands if the player already knows *words carry you*. `FL-2` teaches that, vertically, in Act II.

- `S-05` holds **`FLOAT`** (`WORD IS FLOAT`, the hub frame).
- `FL-2b` holds **`UP`** beside `[WORD] [IS] _`. With `FLOAT` standing, `WORD IS UP` = `+1`: loose words rise. **Without `FLOAT`, `UP + gravity = 0`: words hang weightless.** That contrast teaches vector maths on `WORD` before the Ferry depends on it.
- The two-screen shaft `FL-2b` floor (`y=254`) → `FL-2a` top shelf (`y=60`) is **`464c`** (envelope `~452c` pre-`CLIMB`, and `CLIMB` is the reward at the top). Place any loose word on the floor, stand on it, snap `UP` by hand, and ride to the ceiling stop beside the top shelf (the ride rule: your head meets the ceiling, so the word stops; no crush).
- Claim **`CLIMB`** (unique). Push the **one-way stone stopper** west out of `FL-2a`'s ceiling-height `y=0..40` doorway (prevents Act I players in `S-04` from skipping the elevator!), toss `CLIMB` west onto `S-04`'s high E ledge (`y=40`, ceiling flush), then drop W carrying `DOWN*` onto `S-04`'s high E ledge (avoiding any 1-carry tug-of-war while `WORD IS UP` stands!). Walk `S-04 → S-05 → FL-2b` (2 rooms), set `DOWN*` inside the **low-ceiling alcove beside `FL-2b`'s `[WORD] [IS] _`** (so it doesn't shoot back up to `FL-2a`!), and pull `UP`. Words that rose in `S-04` while `WORD IS UP` stood collect on that same high E ledge, within reach.

`CLIMB` is earned pre-stall by any player. In S-before-NE play it binds to `JUMP` with `FL-2a`'s `[JUMP] [IS] _`. It is not needed until `S-11`, which is post-NE (`DASH IS CLIMB`).

### 2.3 Hidden Lava Engine (`FL-1a★` + `S-04` + `S-09★` + `S-12`)

Mirrors Centre's `C-02` → `CL-1a★` reveal. `S-02`'s floor grate shows `FL-1a★`'s `[LAVA] [IS] UP*` engine from Act I. Pulling `S-04`'s `DOWN*` pings `LAVA IS UP — ???` from the unvisited engine. `S-09★` is the far-side switch (`+1`). `S-12` holds a second loose `UP` and frame, so an Act IV player at `0` can re-arm `+1` on the west side instead of walking back to `S-09★`.

### 2.4 Home Puzzle #1: Hanging Magma (`S-04` → `S-05`)

1. Pull `DOWN*` in `S-04` (net `0`). `S-04`'s curtain hangs and `D` opens.
2. Drop into `S-05` carrying `DOWN*`. A lava plug hangs weightless in the drain throat. `S-05`'s dry stair back to `S-04` starts *below* the plug, so it opens only after the plug drains.
3. Because off-screen rooms pause (`01-gdd.md §5`), you cannot leave `S-05` to re-snap `DOWN*` in `S-04` (snapping `DOWN*` in `S-04` would close `S-04`'s `D` curtain while `S-05` is still paused and plugged). To restore `−1` while `S-05` is loaded, **throw `DOWN*` into the hanging plug** (or die carrying it).
4. `DOWN*` homes, net returns to `−1`, the plug falls down the flue, and both `S-06` and the dry stair back to `S-04` open.

### 2.5 Home Puzzle #2: Two-Noun Levitation (`FL-1c` → `FL-1a★` → `FL-1b`)

1. At `+1`, climb `FL-1c` to `FL-1a★` and pull `UP*` (net `0`; the W chute opens). Drop into `FL-1b` carrying `UP*`, with `WORD IS FLOAT` standing.
2. Snap `UP*` into `[WORD] [IS] _`: `WORD IS UP` lifts `RIGHT` out of its caged shaft.
3. Pull `UP*`. `RIGHT` keeps hovering (`FLOAT`), stopped by the W altar's ceiling (`40c` above the altar floor, within hand reach).
4. Throw `UP*` down into `FL-1b`'s hanging lava channel. It homes (`+1`) and the channel drains up its flue. Walk over and take `RIGHT`.

### 2.6 Mid-Region Stall (`S-06`, decided carry)

The anchored `[DASH] [IS] _` waits for `DIG` from NE (`02-world.md §3`).

- A **packed `SAND` drift** (powder) fills a boxed **`16c`-tall** corridor floor-to-ceiling, `64c` thick, resting on a bedrock shelf (`Y=134`) `48c` above a lava trough (so even a pre-stall NE player with `DASH IS 1` bores `32c` + `32c` cleanly without overhead sand collapsing).
- Because it fills the corridor against every wall, NE's `SAND IS UP` / `SAND IS LEFT` cannot open it.
- Carry `DIG` from NE and snap `DASH IS DIG` into `S-06`'s frame (an already-standing `DASH IS DIG` or `JUMP IS DIG` from NE also works—either way, `DIG` from NE is required).
- `DIG` removes powder cells regardless of `SAND IS SOLID` (implemented in `game/rules/matter_rules.gd`).

### 2.7 Spring Manifold & the Safe Ripple (`S-07`, `S-02`, `FL-1c`, Centre `C-07`)

1. `S-07`'s ceiling `SPRING` drains through a floor grate. Snap `SPRING IS LAVA`: the **`360c` roofed basin (`16c` roof clearance**, `0c` headroom; beats even `COYOTE 5 + DASH IS 4 ≈ 357c`) fills with lava to its spillway.
2. Snap `LAVA IS COLD`: a permanent `ROCK` bridge. Pull `COLD`.
3. Pull `LAVA` or leave it (note `SPRING IS LAVA` affects NW/NE springs until pulled or suppressed by `SPRING IS SPRING`).

**No later room depends on it:**

- **Visible:** `FL-1c`'s overflow pipe glows while `SPRING IS LAVA` stands.
- **Safe for Centre:** with `SPRING IS LAVA` standing, `C-07`'s basin fills with lava when you visit it. Restoring water (pull `LAVA`, or snap `SPRING IS SPRING`) pours water onto that lava, which cools into `ROCK` at the same spillway height (`y=150`). Centre's NE crossing therefore works on rock, water, or ice.
- **The undo tool is found first:** `S-02` (Act I) holds `[SPRING] [IS] _` + `SPRING`. Snapping it there forms `SPRING IS SPRING` (Centre's `C-14`/`C-15` protection lesson). While it stands, `SPRING IS LAVA`'s effect is suppressed globally (`ObjectRules`).

### 2.8 Two-Frame Triple-Vent Arch Cast (`S-15/S-16` Arch Hall, Act IV climax)

- **Take-off:** the W alcove is a **`32c`-tall corridor (`Y=218..250`)** whose floor AND `Y=218` ceiling both end cleanly at **`X=140`** (giving effortless two-way walk/hop transition onto Ramp 1's base at `(162, 250)` and back into the alcove without ceiling bonk or wedging—never dipping near `Y=258`). Its mouth starts **sealed by a stone stopper with a viewing grate**, pushed out only from inside. From the E landing you can see the frames, but no drop, jump or `GLIDE` can enter early.
- **Target, ceiling & floor:** the E landing is a **cantilevered bedrock pier** at **`Y=30, X≥660`** (`520c` east and `220c` higher than the alcove lip, cleanly west of the `X≥848` Crucible light-well and beating every mid-air baseline combo including `COYOTE 1 + JUMP IS 2 + JUMP IS JUMP + UP + GLIDE + DASH IS 4`). Above Ramp 1 sits a **45° sloped bedrock ceiling `Y = min(218, max(0, 358 - X))`** (exact `Y=218` at `X=140`, `54c` parallel clearance above Ramp 1 from `X=140..358`, flat `Y=0` east of `X=358`—1px-stepped diagonal detaches `CLIMB` immediately!), with **`16c` ceiling drain flues at `Y=0`** (`X=390`, `X=530`, `X=670`) so lava never pools along the ceiling. Beneath `X=140..660` sits a **recessed `Y=256..266` volcanic magma-vent `RoomCrusher` strip over a `2c` magma channel (`Y=266..268`) on solid bedrock (`Y=268..270`)**. Give the strip teeth that read as a crusher, distinct from the lava glow under it:
  - Because Arch Hall sits on row `y=7` directly above the Furnace's Ferry lane (`y=8`), the solid floor prevents any Act I or Act IV player from dropping through Arch Hall into the Furnace to glide onto the Crucible (zero Ferry-skip!), keeps `−1` vent lava off the Ferry lane, and gives the Furnace's `+1` lava no way up through the floor (the light-well is guarded by the Furnace's own lip, §2.1). No drain is needed: at `−1` the lava fills the channel and covers the nozzles, and a `Spring` whose cell isn't air stops emitting. The strip above holds what falls back when `+1` ends (measured pool top `Y=257`).
  - The recessed `Y=256..266` magma-vent strip (`6c` below the `Y=250` alcove lip) prevents floor recovery in **every** lava state (`−1`, `0`, `+1`, `LAVA IS COLD`, `LAVA IS SOLID`)—fixing the `LAVA = +1` dry-trench bypass cleanly without any walkable nozzle tops.
- **Triple recessed vents:** three renewable `RoomSpring` **multi-cell nozzles** in the magma channel at **`(146, 266)`**, **`(285, 266)`**, and **`(424, 266)`** (symmetric `139c` spacing; `0` and `−1` lava stays below `Y=256`, and `+1` plumes shoot straight up out of the vents).

1. Snap `RIGHT` into frame 1: `LAVA IS RIGHT` bends all three `+1` plumes simultaneously to `(+1, +1)`—three parallel 45° streams, crossing the strip at `Y=260`: **`(152, 260)→(382, 30)`**, **`(291, 260)→(521, 30)`**, and **`(430, 260)→(660, 30)`** meeting the E landing dead-flush (excess drains cleanly out the `Y=0` ceiling flues).
2. With `RIGHT` still in, snap `COLD` into frame 2: `LAVA IS COLD` freezes all three live streams simultaneously into permanent **triple 45° `ROCK` ramps**.
3. Pull both. Hop the `22c` of open strip from `(140, 250)` onto Ramp 1's base `(162, 250)` (the E→W return needs the same small hop back over `X=140..162`), walk up to `(336, 76)`, hop cleanly onto Ramp 2 (`JUMP IS 2`, easy two-way), walk up to `(475, 76)`, hop cleanly onto Ramp 3, and walk dead-flush onto the E landing (`X≥660, Y=30`), closing the loop `S-15 ↔ S-01`.

**Wrong order:** `COLD` (or imported `LAVA IS SOLID`) without `RIGHT` freezes Vent 1's vertical plume at `X=146` directly against the `Y=212` roof overhang, walling off the alcove mouth so you cannot step past it to climb its east face. **`COLD` at `−1` or `0`** freezes the channel over the nozzles, so nothing erupts at `+1`. For either, Restart before leaving the room: it rewinds the matter to how it was on entry. Later, NE's `ROCK IS WEAK` breaks the plume; `ROCK IS SAND` does not help, as its sand settles on the nozzles.

### 2.9 Regional stakes of `WOOD IS HOT` (built in the Crucible)

Burns:

- `CORE-1` seal 3, and every Centre bridge and scaffold.
- `NE-09`'s barricade (if still standing).
- In S: `S-01`'s bulkhead remnant, `S-02`'s bridge, `S-10`'s bulkhead, `S-13`'s door, `FL-4b`'s deck and gate, and **`FL-3`'s recessed hatch wedge** (guaranteeing the `FL-3 ↔ S-08 W` shortcut is open for Ferry-first return).

Every S room stays traversable: bedrock stairs or piers sit under each `WOOD` element (§5.2).

### 2.10 Trial Loop: Outrun a Burning Bridge (`FL-4a` → `FL-4b` → `FL-4c`)

- `FL-4a` is a staging room (re-arm `FLOAT`).
- `FL-4b` (`2×1` screens) holds both ignition and bridge in one room so Restart resets both (fire spread rate tuned to be outrunnable at `125c/s` walk speed).
- `FL-4c`'s chimney is **`464c` exact** (`FL-4c` floor `y=262` → `S-08`'s upper arrival step `y=68`, stepping `16c` down onto `S-08`'s `y=84` W ledge; requires `CLIMB`, beating `452.2c` `JUMP IS 2 + UP + DASH IS 4`), a permanent one-way shortcut up to `S-08`'s W ledge.

## 3. Room-by-Room Specification (34 Screens / 26 Rooms)

Notation as in Centre §3: `[WORD]` anchored; `WORD*` loose with a home slot (starts snapped); plain `WORD` loose on a ledge (home there); `_` empty anchored slot. **Key lock** marks a frame meant to take a key word carried from elsewhere (`01-gdd.md §3.1`). Every other room completes from its own words.

### 3.1 Main Loop (`S-01..S-16`)

| ID | Grid | Act · Role | Room Sentence(s) | Words & Homes | Matter & Objects | Exits | Rule States That Change It |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **S-01** | (7,7) | I · **Arrival & the Burning Sentence** | **Completable:** `[WORD] [IS] _`, anchored *inside* the `WOOD` bulkhead that fills the E doorway (`≥32c` tall so `[WORD] [IS]` leaves `≥16c` walkable clearance after burning; `_` touches `WOOD` directly) | `HOT` (W niche) | Bedrock; arrival ledge `x=330..370, y=90` under `C-02`'s shaft; **east-wall stair** (`≤44c` risers at **`x=400..448`**, emerging **west** of `C-02`'s `x=452` E gate) to `C-02`, sealed at the top by a stopper pushed up from this room; `≤44c` steps W up to `S-16`'s E landing | **U**↔`C-02` (shaft drop; stair once the stopper is pushed); **W**↔`S-16` E landing (always open); **E**↔`S-02` (after the bulkhead burns) | Snap `HOT` → **`WORD IS HOT`**: the loose `HOT` tile ignites the adjacent `WOOD`, burning the bulkhead away around the sentence. The anchored frame stays, hanging with `≥16c` clearance in the empty doorway. Pull `HOT` (available as a spare/NE carry). |
| **S-02** | (8,7) | I · **Engine Overlook & the Undo Tool** | **Completable:** `[SPRING] [IS] _` | `SPRING` (E ledge) | Bedrock; `160c` dry pit spanned by a `WOOD` bridge, with bedrock stairs in and out of the pit; **pit-floor grate** looking down on `FL-1a★`'s `[LAVA] [IS] UP*`; a small ceiling water `SPRING` (emits a **hovering bead of water** at its mouth on first arrival because `WATER IS UP` is still active from `C-02`, visibly dripping into the pit once `WATER IS UP` is pulled) | **W**↔`S-01`; **E**↔`S-03` | `SPRING IS SPRING` = protection (Centre `C-14`/`C-15` lesson): while it stands, `SPRING IS LAVA`'s effect is suppressed globally. It is the undo tool for §2.7's ripple. Hot words or `WOOD IS HOT` burn the bridge; the pit stairs remain. |
| **S-03** | (9,7) | I · **The Boiler** (`HOT` for NE) | **Completable:** `[WATER] [IS] _` (N ledge) and `[WORD] [IS] _` (anchored flush against the submerged `WOOD` bulkhead) | `HOT` (N pedestal; the S→NE carry) | Bedrock; closed water U-trap with a **walkable 45° W exit ramp** (prevents `SWIM_DEPTH = 0.25` trapping if stepping in before boiling!) and a **ceiling steam vent/flue** (lets boiled steam escape before re-condensing per `steam.tres`) sealing the `D` shaft around a **submerged `WOOD` bulkhead** at the bottom of the bend (`water_fire.tres` extinguishes fire while submerged, so arriving with `(0, 0)` weightless `WATER IS UP` cannot bypass the trap without boiling it!) | **W**↔`S-02`; **D**↔`S-04` (after the trap boils and bulkhead burns) | Trying `WORD IS HOT` on the submerged bulkhead first is extinguished by the water! Snap `HOT` into `[WATER] [IS] _` → **`WATER IS HOT`** boils the U-trap dry (steam escapes out ceiling flue; off-screen NW and Centre are paused), exposing the dry `WOOD` bulkhead → pull `HOT` and snap it into the bulkhead's `[WORD] [IS] _` to burn it right open (zero backtrack to `S-01`!) → pull `HOT` to carry into NE's `CRATE IS _`. If imported `WATER IS COLD` froze the trap: melt it (`ICE IS WATER`, a hot word, or `DIG`), then boil. |
| **S-04** | (9,8) | I · **Lava Counterweight** | **Standing:** `[LAVA] [IS] DOWN*` | `DOWN*` (slot) | Bedrock; ceiling lava curtain over the `D` shaft (closed at `−1`); **high E ledge** (`y=40`, aligned with ceiling) receiving `FL-2a`'s drop from `(10,8)`, where words that rose under `WORD IS UP` collect; one-way dry stair arriving from `S-05` | **U**↔`S-03`; **D**→`S-05` (open `0`/`+1`); **U**←`S-05` (stair); **←**`FL-2a` (drop onto the high E ledge) | Pull `DOWN*` → `0` (pings `LAVA IS UP — ???`). The curtain hangs and `D` opens. |
| **S-05** | (9,9) | II · **Hanging Magma (HP#1) & `FLOAT` Hub** | **Completable:** `[WORD] [IS] _` | `FLOAT` (W wall shelf) | Bedrock; plug hanging in the drain throat over an open flue; dry stair up to `S-04` that starts **below** the plug (opens once the plug drains); E doorway curtain-gated | **U**→`S-04` (after drain); **E**↔`FL-2b` (open `0`/`+1`); **W**↔`FL-1c`; **D**↔`S-06` (after drain) | HP#1 (§2.4). `WORD IS FLOAT` is the region's hub rule: leave it standing for `FL-2`, `S-08`, `FL-1b` and the Ferry. |
| **S-06** | (9,10) | II · **Mid-Region Stall** (decided carry) | **Key lock:** `[DASH] [IS] _` | — | Boxed **`16c`-tall** corridor completely filled by a `64c` packed `SAND` drift on a bedrock shelf (`y=134`) `48c` above a lava trough | **U**↔`S-05`; **W**↔`S-07` (after boring) | Carried `DIG` → `DASH IS DIG` (or standing `DASH IS DIG` / `JUMP IS DIG` from NE) bores W (§2.6). |
| **S-07** | (8,10) | III · **Spring Manifold** (`COLD` 1/2) | **Completable:** `[SPRING] [IS] _`; **Completable:** `[LAVA] [IS] _` | `LAVA` (E pedestal); `COLD` (E pedestal) | Bedrock; **`360c` basin under a `16c` roof** (`0c` headroom; beats even `COYOTE 5 + DASH IS 4 ≈ 357c`; frames stacked vertically on `60c` E ledge); ceiling `SPRING` draining through a floor grate | **E**↔`S-06`; **W**↔`S-08` (across the cooled bridge) | `SPRING IS LAVA` fills the basin, `LAVA IS COLD` casts a permanent `ROCK` bridge, then pull `COLD` (§2.7). Imported `LAVA IS SOLID` is an accepted alternative. Leaving `COLD` in freezes lava in every room you load (`S-08`'s gauge warns you one room later). |
| **S-08** | (7,10) | III · **Float Step & Ember Gauge** | **Completable:** `[WORD] [IS] _` | `FLOAT` (2nd copy, E shelf) | Bedrock; cavern ceiling at **`y=24`** (`60c` headroom above `y=84` W ledge, `44c` above `y=68` step; blocks `JUMP IS 2 + UP + GLIDE`); non-blocking lava **gauge** trough at the E entry (`y=232`, turns grey `ROCK` if `LAVA IS COLD` was left on); **`80c`-wide E staging floor (`x=360..440, y=232`, lip at `x=360`)**; W exit ledge at **`y=84`, `x=0..172`** (**`148c` up and `188c` across** a lava pit from the E lip `x=360, y=232`), with an `8c` lip (`y=84..92`) transitioning into a **jagged 1px-stepped 45° diagonal overhang underside `(172, 92) → (76, 188)`** down to a recessed `x=76` pit wall (detaches `CLIMB` on tick 0, blocking `JUMP IS 2 + GLIDE + DASH IS CLIMB` even with 4 climb charges); **`FL-3` stair landing on the W ledge** (stopper pushed up from here, or dropped by `WOOD IS HOT` burning its recessed wedge); arrival step (`y=68`, `16c` above `y=84`) of `FL-4c`'s `464c` chimney on the W ledge | **E**↔`S-07`; **W**↔`S-09★` (up via the `FLOAT` step; drop back down); **U**↔`FL-3` (from the **W ledge**, after stopper/burn); **←**`FL-4c` (one-way climb to `y=68` step) | With `FLOAT` standing, make a **standing straight-left throw** from **anywhere `0–50c` back from the `x=360` cliff edge** (coasts `~130c` horizontal / `~84c` top rise to `y_top≈148`; both Hop 1 and Hop 2 clear comfortably across the entire `0–50c` throw zone with `JUMP IS 2 + COYOTE 1`), double-jump onto it to refill `GROUND`, then double-jump onto the `y=84` W ledge (works even with `DASH IS DIG` or `DASH IS CLIMB` bound; raw `DASH IS 4` is also an accepted post-NE shortcut). Without `FLOAT`, the word arcs into the pit and homes. Landing `FL-3`'s stair on the W ledge ensures a Ferry-first player returning under `WORD IS RIGHT` walks `FL-3 → S-08 W ledge → S-09★` without needing the E→W jump. **No-horizontal-throw note:** horizontal throws were removed globally; when S Fire is built, adapt this step to jumping + releasing/down-diagonal placement within the same `0–50c` staging zone. |
| **S-09★** | (5,10)–(6,10) | III · **Far-Side Switch** (`+1`, `2×1`) | **Completable:** `[LAVA] [IS] _` | `UP` (E shelf) | Bedrock; wide **ceiling grate** into the Furnace's lower vault showing the lava lake (at `+1` the lake visibly drains upward out of view) | **E**↔`S-08`; **W**↔`S-10` | Snapping `UP` while `S-04`'s `DOWN*` is still home gives `0` (lava hangs, revealing `DOWN*` is still opposing `UP`). Pop up via `FL-3 → FL-1c → S-05 → S-04` to pull `DOWN*` → net **`+1`**: `FL-1c`'s steps open, `FL-1b`'s channel can drain, `S-10`'s trench drains, and `S-16`'s vent plumes rise. |
| **S-10** | (4,10) | III · **Drained Trench & Bulkhead** | **Completable:** **vertical** `[WORD]`/`[IS]`/`_` flush against the W `WOOD` bulkhead's E face (so `_` touches `WOOD` within `1c`!) | `HOT` (3rd copy, E ledge) | Bedrock; **`360c` lava trench under a `16c` roof** (`0c` headroom; beats even `COYOTE 5 + DASH IS 4 ≈ 357c`) that drains up a roof flue at `≥+1` (full at `−1`, hanging at `0`); `WOOD` bulkhead closing the W doorway and the `D` hatch on the far side | **E**↔`S-09★`; **W**↔`S-11` (after the bulkhead); **D**↔`FL-4a` (after the bulkhead) | At `+1` the trench is a dry passage. Snap `HOT` → `WORD IS HOT` into the vertical frame right against the bulkhead so it burns directly. Pull `HOT` (available for `FL-4b`). At `0`/`−1` the trench blocks. Imported `LAVA IS SOLID` is an accepted alternative. |
| **S-11** | (3,10) | III · **The `CLIMB` Wall** | **Key lock:** `[DASH] [IS] _` (wall foot) | — | Bedrock; **`464c` single-sided sheer wall** spanning `S-11` (`y=254`) → `S-12` (`y=60`) (no opposing wall within `80c`; beats `452.2c` non-`CLIMB` rise) | **E**↔`S-10`; **U**↔`S-12` (climb up, drop down) | `CLIMB` from `FL-2a` → `DASH IS CLIMB` (`DASH IS 4` = `400c` of climbing + `JUMP IS 2` = `~106c` → `~506c`, comfortably clearing `464c` without needing `JUMP IS UP`). *(Requires `SL-1a★`'s `3` from post-stall NE.)* |
| **S-12** | (3,9) | IV · **Wall Top & Lower Furnace Window** | **Completable:** `[LAVA] [IS] _` | `UP` (2nd copy, W shelf) | Bedrock; wall-top landing; **E grate** into the Furnace's SW lower chamber showing the open lava lake and the Crucible high above | **D**↔`S-11`; **U**↔`S-13` | West-side re-arm: `+1` for the arch if you arrive at `0`. With both `UP`s in, `+2` (quantises to `+1`). |
| **S-13** | (3,8) | IV · **Dock Door & Ferry Overlook** | **Completable:** `[WORD] [IS] _` (flush against the `WOOD` door) | **`HOT`** (4th copy, W shelf; Ferry raft & Core seal) | Bedrock; `WOOD` door sealing the E doorway onto the flat `Y=60` W dock (with viewing window into the Furnace's upper-west chamber showing the flat dock, ferry frame, and open volcanic hall) | **D**↔`S-12`; **U**↔`S-14`; **E**↔Furnace W dock (after the door burns) | Set carried `RIGHT` down, snap local `HOT` into `[WORD] [IS] _` flush against the `WOOD` door to burn it open, pull `HOT` onto the flat `Y=60` W dock, then step west under `[WORD] [IS]` for `RIGHT`. `WOOD IS HOT` also opens the door. |
| **S-14** | (3,7)–(4,7) | IV · **Corner Stair & Ember Ice (optional, `2×1`)** | **Completable:** `[ICE] [HAS] _` | `LAVA` (W shelf) | Bedrock; stair `D`↔`S-13`, doorway E to `S-15`; **optional:** an ordinary `ICE` ceiling plug over a shallow water pool, below a sealed alcove | **D**↔`S-13`; **E**↔`S-15` | Optional `ICE HAS LAVA`: melt the plug (hot word or `DIG`). The released lava lands in the pool and cools into a `ROCK` step up to the alcove, which holds a view across the Arch Hall to the frames. If `ICE IS WATER` (NW seal) already melted the plug, the alcove's view is simply skipped. Nothing required ever depends on `ICE` in S. |
| **S-15 / S-16** | (5,7)–(6,7) | IV · **Triple-Vent Arch Hall** (one 2-screen room; `COLD` 2/2) | **Completable:** `[LAVA] [IS] _` ×2 (W alcove, frames 1–2) | `COLD` (W alcove niche) | Bedrock. Hall-local: W alcove (`32c`-tall corridor `Y=218..250`, floor AND `Y=218` ceiling both end cleanly at **`X=140`** for effortless two-way W↔E ramp transition; mouth sealed by a grated stopper pushed out from inside); **recessed `Y=256..266` magma-vent floor crusher strip over a `2c` magma channel (`Y=266..268`) on solid bedrock** (blocks Ferry-skip drops and floor recovery in every lava state; no opening into the Furnace through the floor); three `RoomSpring` **multi-cell nozzles** in the channel at **`(146, 266)`**, **`(285, 266)`**, and **`(424, 266)`**; **45° sloped bedrock ceiling `Y = min(218, max(0, 358 - X))`** with **`16c` ceiling drain flues at `Y=0`** (`X=390`, `X=530`, `X=670`); cantilevered **E landing** at **`Y=30, X≥660`** (`520c × 220c`, sealing every mid-air baseline combo). A **grated light-well** (`X=848..920`) from the E landing looks straight down into the Crucible (`X_f=1328..1400`). The Crucible stopper stair arrives here. | **W**↔`S-14`; **E**↔`S-01` (from the E landing); **D**↔Crucible (stair, after the stopper) | **Triple-vent arch cast** (§2.8) at `+1`: `RIGHT` in frame 1, then `COLD` in frame 2 → three parallel permanent 45° `ROCK` ramps (`(152,260)→(382,30)`, `(291,260)→(521,30)`, `(430,260)→(660,30)` meeting the E landing dead-flush). From `S-01` the E landing is open from the first minute: you see the Crucible below and the frames across the hall. |

### 3.2 The Furnace (ring interior, 3×2 screens)

| ID | Grid | Role | Room Sentence(s) | Words & Homes | Matter & Objects | Exits | Rule States That Change It |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **FURNACE** (W dock · Ferry · Crucible) | (4,8)–(6,9) | IV · **The Ferry (Hera)** + **Seal Altar** | **Key lock:** `[WORD] [IS] _` (W dock wall, `Y=26..42`; `[WORD]` `X=0..16`, `[IS]` `X=16..32`, `_` `X=32..48`; takes `RIGHT`). **Key lock:** `[WOOD] [IS] _` (Crucible altar; takes `HOT`) | — | As §2.1 (zero crushers anywhere): flat W dock (`X=0..56, Y=60`, `18c` walkable clearance under `[WORD] [IS]`); **`1272c` open volcanic gallery (`X=56..1328`)** under a `Y=20` cavern ceiling (`40c` headroom; two grated lava domes over `X=56..620` and `X=1140..1320` break `CLIMB`, solid under Arch Hall); high cantilevered Crucible (`X=1328..1440, Y=20..62`, floor `Y=62` with `4c` chamfered west lip, `16c` step-over curb at `X=1376`, jagged 45° basalt underside recessed `64c` from E wall, altar, stopper stair); honest lava lake at `Y=526..534` (`464c` below Crucible; independent of the engine; two ceiling domes `Y=0..18` at `+1`) | **W**↔`S-13`; **E**: Crucible → **U**↔`S-16` E landing (stair, after the stopper) | **Ferry:** `WORD IS FLOAT` + stand on flat `Y=60` W dock (`player.x ∈ [36..40]`) facing E (`down + grab`) to place `16×16` `HOT` flush (`Y=44..60`) + hop onto `HOT` (`position.y=36`), face W, and press `down + grab` to snap `RIGHT` dead-center into `(40, 34)`. **Seal:** `WOOD IS HOT` (§2.9). With `WORD IS RIGHT` left standing, any loose word dropped on the dock flies east. |

### 3.3 Side Loops (`FL-1..FL-4`, 9 rooms / 10 screens)

| ID | Grid | Loop · Job | Room Sentence(s) | Words & Homes | Matter & Objects | Exits | Rule States That Change It |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **FL-1a★** | (8,8) | 1 · **Hidden Lava Engine** | **Standing:** `[LAVA] [IS] UP*` | `UP*` (slot; HP#2 key) | Bedrock; lava vault; **U grate** under `S-02`'s pit; W chute to `FL-1b` (open only at `0`: pooled lava blocks it at `−1`, the vent column at `+1`) | **W**→`FL-1b` (chute, `0`); **W**←`FL-1b` (ledge); **D**→`FL-1c`; **U**←`FL-1c` (steps, `≥+1`) | At `+1`, arrive from `FL-1c` and pull `UP*` → `0`. Drop into `FL-1b` carrying it (§2.5). |
| **FL-1b** | (7,8) | 1 · **Key loop `RIGHT` (HP#2)** | **Key lock:** `[WORD] [IS] _` (E ledge; takes `UP*`) | `RIGHT` (bottom of the W caged shaft; **unique**) | Bedrock; floor lava channel (full `−1`, hanging `0` — the `UP*` homing target — drains up at `≥+1`); W caged shaft (blocks the player, open at the top to the W altar); **altar ceiling `40c` above the altar floor** (within single-hop reach); **W-wall grate** looking straight into the Crucible | **E**→`FL-1a★` (raised ledge); **E**←`FL-1a★` (chute) | HP#2 (§2.5). The W grate is the third view of the Crucible (after `S-16` from above and `S-13`/`FL-3` from the sides): the word you are about to win is the Ferry's key. |
| **FL-1c** | (8,9) | 1 · **Sluice & Ripple Preview** | **Completable:** `[SPRING] [IS] _` | `LAVA` (E alcove) | Bedrock; dry walkway; floor lava sluice (visual engine-state indicator: full `−1`, hanging `0`, drained `+1`); background **overflow pipe** on the world's spring network; steps up to `FL-1a★` (open `≥+1`) | **E**↔`S-05`; **W**↔`FL-3`; **U**→`FL-1a★` (`≥+1`); **D**←`FL-1a★` | `SPRING IS LAVA` here turns the pipe into a glowing lava pour you can watch: the global ripple, previewed safely before `S-07` uses it for real. |
| **FL-2a** | (10,8) | 2 · **Key loop `CLIMB` (top)** | **Completable:** `[JUMP] [IS] _` | `CLIMB` (top shelf; **unique**) | Bedrock; top of the **`464c`** elevator shaft from `FL-2b` (`y=60`); ceiling stop beside the top shelf; **ceiling-height `y=0..40` doorway directly W** onto `S-04`'s high E ledge (`y=40`, ceiling flush), **sealed by a one-way stone stopper pushed W from inside `FL-2a`** (blocks Act I entry from `S-04`, while letting you toss `CLIMB` west before carrying `DOWN*` out cleanly in one elevator trip) | **D**↔`FL-2b` (ride up; drop down); **W**→`S-04` (after stopper) | `JUMP IS CLIMB` here gives S-before-NE players a climb (2 charges = 2 s) before `DASH` exists. Push stopper W, toss `CLIMB` W onto `S-04`'s high E ledge, and carry `DOWN*` out cleanly for HP#1, then bring `CLIMB` to `S-11` / `FL-4c` (`DASH IS CLIMB`). |
| **FL-2b** | (10,9) | 2 · **The Word Elevator** | **Completable:** `[WORD] [IS] _` (under a low-ceiling side alcove) | `UP` (3rd copy, by the frame) | Bedrock; W doorway curtain-gated (pours `−1`, open `0`/`+1`, hangs clear above doorway at `0`); floor of the `464c` shaft (`y=254`) beside a **low-ceiling alcove** over `[WORD] [IS] _` (so setting `DOWN*` down to pull `UP` doesn't send `DOWN*` shooting back up to `FL-2a`) | **W**↔`S-05` (`0`/`+1`); **U**↔`FL-2a` | With `FLOAT` standing: put a word on the floor (in Act II you are usually carrying `DOWN*`), stand on it, snap `UP` → ride to the top (§2.2). Without `FLOAT`, `UP` only makes words hang. Afterwards, set `DOWN*` under the low ceiling and pull `UP`. |
| **FL-3** | (7,9) | 3 · **Window Loop: the Furnace from below** | **Completable:** `[SPRING] [IS] _` | `SPRING` (2nd copy) | Bedrock; **W grate** into the Furnace's SE lower chamber looking up at the Crucible hanging `464c` above the open lava lake; **D stair** down to **`S-08`'s W ledge**, sealed by a stopper pushed up from `S-08` and propped by a recessed `WOOD` wedge behind a `4c` bedrock slit (untouchable by `16×16` hot words pre-stall, burned globally by `WOOD IS HOT`) | **E**↔`FL-1c`; **D**↔`S-08` W ledge (after stopper or `WOOD IS HOT`) | A pre-stall dead end that shows the Hera target. Post-stall it becomes the shortcut `S-08 (W ledge) ↔ FL-1c` — and stays guaranteed open on the Ferry-first return even if the player missed pushing the stopper in Act III. Its `SPRING IS SPRING` sits next to `FL-1c`'s `SPRING IS LAVA`: cause and undo side by side. |
| **FL-4a** | (4,11) | 4 · **Trial staging** | **Completable:** `[WORD] [IS] _` | `FLOAT` (3rd copy) | Bedrock; stair up to `S-10`; launch pier into `FL-4b` | **U**↔`S-10`; **E**↔`FL-4b` | Re-arm `FLOAT` for `FL-4b`'s post-burn pier crossing. |
| **FL-4b** | (5,11)–(6,11) | 4 · **Trial: Outrun a Burning Bridge (`2×1`)** | **Key lock:** `[WORD] [IS] _` (flush against the `WOOD` bridge's W end; takes `HOT`) | — | Bedrock piers over a flame trench, decked by a continuous `WOOD` bridge linked to a `WOOD` gate at `FL-4c`'s entrance (fire spread rate tuned for `125c/s` walk speed) | **W**↔`FL-4a`; **E**↔`FL-4c` | Snap `S-10`'s `HOT` right against the deck's W end to ignite it, outrun the fire, and arrive as it burns the gate. All in one room, so Restart resets both. Post-`WOOD IS HOT`: piers plus hanging `FLOAT` words. |
| **FL-4c** | (7,11) | 4 · **Trial reward: Chimney Shortcut** | **Key lock:** `[DASH] [IS] _` (takes `CLIMB`) | — | Bedrock; **`464c`** single-sided chimney (`FL-4c y=262` → `S-08 y=68` upper arrival step; beats `452.2c` non-`CLIMB` rise) up to `S-08`'s W ledge (`y=84`), with an overhang at the top that blocks descent | **W**↔`FL-4b`; **U**→`S-08` W ledge | Permanent one-way `CLIMB` shortcut from the trial back to the south arc (`JUMP IS 2 + DASH IS CLIMB ≈ 506c`). |

## 4. Loop Logic & Progression

### 4.1 Critical path

State in brackets: `[LAVA net · WORD rules standing]`.

1. **Act I: arrival (`S-01 → S-04`)** `[−1 · —]`.
   - Drop from `C-02` (`WATER IS UP` standing) and push the east-wall stopper (permanent stair home).
   - Walk W onto `S-16`'s E landing and **look down the light-well at the Crucible**, the cantilevered sanctuary you will ride to. Across the chasm sit the arch frames.
   - Back in `S-01`, snap `HOT`: the bulkhead burns around its own sentence. Pull `HOT`.
   - `S-02`: see the engine through the pit grate; see the hovering water bead at the ceiling spring; meet `SPRING IS SPRING`.
   - `S-03`: `WATER IS HOT` boils the trap, exposing the dry `WOOD` bulkhead to burn with `WORD IS HOT`. Pull `HOT` (for NE).
   - `S-04`: pull `DOWN*` → `0`.
2. **Act II: magma, elevator, stall (`S-05`, `FL-2`, `S-06`)** `[0 → −1 · FLOAT]`.
   - In `S-05`, snap `FLOAT`.
   - `FL-2b`: stand on `DOWN*`, snap `UP`, ride `464c` to `CLIMB`. Toss `CLIMB` W through `FL-2a`'s `y=0..40` doorway onto `S-04`'s high E ledge, drop W carrying `DOWN*`, return to `FL-2b` to pull `UP`.
   - **HP#1:** throw `DOWN*` into `S-05`'s hanging plug. It homes → `−1`, the plug drains, and both `S-06` and the dry stair back to `S-04` open.
   - `S-06` stalls on `DASH IS _`. With NE's `DIG`, bore W. (S-before-NE players stop here, carry `HOT` to NE, and come back.)
3. **Act III: the south arc (`S-07 → S-10`, `FL-1`, `FL-3`)** `[−1 → 0 → +1 · FLOAT]`.
   - `S-07`: `SPRING IS LAVA` + `LAVA IS COLD` → `ROCK` bridge. Pull `COLD`; pull `LAVA` or leave it.
   - `S-08`: `FLOAT` step (up-left) to the W ledge. Push the `FL-3` stopper open.
   - `S-09★`: snap `UP`. Because `DOWN*` homed during HP#1, net lava reaches `0` (lava hangs instead of rising, and `S-10`'s trench stays blocked). Checking the grate/rule book shows `S-04`'s `DOWN*` opposing `UP`.
   - Pop back via the newly opened shortcut **`FL-3 → FL-1c → S-05 → S-04`** (using `S-05`'s drained stair) and pull `DOWN*` → immediately **`+1`**.
   - Drop back through `S-05 → FL-1c` (steps now open at `+1`) → `FL-1a★`, pull `UP*` → `FL-1b` **HP#2** → **`RIGHT`**.
   - Return via `FL-3 → S-08 (W ledge) → S-09★` to `S-10`: the trench has drained at `+1`. Snap `HOT`, burn the bulkhead, pull `HOT`. Carry `RIGHT` west into `S-11`.
4. **Act IV: west wall, Ferry or Arch (`S-11 → Furnace` and `S-13 → Arch Hall`)** `[+1 · FLOAT]`.
   - `S-11`: `DASH IS CLIMB` (+ `JUMP IS 2`) up the `464c` wall → `S-12` → `S-13` (set `RIGHT` down, burn the dock door with `S-13`'s local `HOT`, stage `HOT` on the flat `Y=60` W dock).
   - Then, in **either order**:
      - **Arch first:** `S-14 → Arch Hall`. Cast the ramp (`RIGHT` + `COLD`), pull both; the ring is closed to `S-01`. Walk back W (`S-16 → S-15 → S-14 → S-13`) to the W dock.
      - **Ferry first:** straight from `S-13` into the W dock.
   - **The Ferry** (§2.1) → Crucible → **`WOOD IS HOT`** (Core seal 3) → push the Crucible stopper up to `S-16`'s E landing → `S-01`.
5. **Afterwards:** fetch `RIGHT` from the W dock (`WORD IS RIGHT` has been standing).
   - **Arch-first:** 4 rooms (`S-16 → S-15 → S-14 → S-13 → W dock`).
   - **Ferry-first:** `S-01 → S-02 → S-03 → S-04 → S-05 → FL-1c → FL-3 → S-08 (W ledge) → S-09★ → S-10 → S-11 → S-12 → S-13 → W dock` (no word-stepping needed; `FL-3` lands on `S-08`'s W ledge and `WOOD IS HOT` guarantees its hatch is open), then cast the arch on the way back.
   - Carry `RIGHT` home through `S-01`'s stair to `C-02` for the Apex.

### 4.2 Route choices (the anti-Turtle-Rock clause, `00-research.md §3.3`)

- **S before NE or after:** pre-stall S (Acts I–II, including `CLIMB` and `FLOAT`) needs no NE word. NE's stall needs `HOT`, which S hands over in Act I. *(Note: `S-11`'s `464c` wall requires `SL-1a★`'s `3` (`DASH IS 4`) from post-stall NE.)*
- **Ferry vs Arch:** either order works. The Arch closes the ring early and shortens the `RIGHT` retrieval. The Ferry reaches the seal sooner.
- **Engine state on arrival in Act IV:** `+1` is expected (the Arch needs it). Arriving at `0` is fixed on the spot with `S-12`'s `UP`.
- **Lava rules you leave standing:** `S-08`'s gauge flags a left-on `COLD`; `FL-1c`'s pipe flags a left-on `SPRING IS LAVA`; `S-04`'s high E ledge collects words risen by a left-on `WORD IS UP`.

### 4.3 Crossings & signature transitions

| Crossing | Visible-but-unreachable target | Rule set | Spatial mechanism | Shortcut afterwards |
| --- | --- | --- | --- | --- |
| **Centre → S** (decided) | `S-01` ledge `x=330..370` seen down `C-02`'s shaft | `WATER IS UP` (NW) | Fall straight down the emptied shaft | `S-01` east-wall stair to `C-02` |
| **Elevator** (`FL-2b → FL-2a`) | `CLIMB` on a shelf `464c` up | `WORD IS FLOAT` + `WORD IS UP` | Ride a word straight up | One-way drop to `S-04`'s high E ledge |
| **The Ferry (Hera)** | High cantilevered Crucible sanctuary, seen from `S-16` (Act I), `FL-3` (Act III), `FL-1b` (HP#2), `S-13` (Act IV) | `WORD IS FLOAT` + `WORD IS RIGHT` (`HOT` set down on flat `Y=60` dock, `RIGHT` snapped from on top of `HOT`) | Ride a word sideways `1272c` across the open volcanic hall into the high Crucible sanctuary | Crucible stair up to `S-16`'s E landing |
| **Arch** (`S-15 → S-16`) | Cantilevered E landing `220c` up, `520c` across from the alcove lip | `+1` + `LAVA IS RIGHT` + `LAVA IS COLD` together | Freeze three parallel 45° streams (`(152,260)→(382,30)`, `(291,260)→(521,30)`, `(430,260)→(660,30)`) under a 45° ceiling (`Y = min(218, max(0, 358 - X))`) into permanent `ROCK` ramps | The permanent triple-ramp arcade (`S-15 ↔ S-01`) |

## 5. Home Puzzles, Destruction Gates & Audits

### 5.1 Home puzzles (`02-world.md §2.9`: at least two)

1. **HP#1, Hanging Magma** (`S-04 → S-05`), §2.4: throw `DOWN*` into the hanging plug → it homes → `−1` drains the plug while `S-05` is loaded.
2. **HP#2, Two-Noun Levitation** (`FL-1a★ → FL-1b`), §2.5: one `UP*` moves `LAVA → WORD → LAVA`.

### 5.2 Destruction gates

| Room | Material | Process | Opens | Safe globally? |
| --- | --- | --- | --- | --- |
| `S-01` | `WOOD` bulkhead | `WORD IS HOT` (its own frame) | E to `S-02` | Yes; `WOOD IS HOT` also burns it |
| `S-02` | `WOOD` bridge | hot words / `WOOD IS HOT` | lower pit view | Yes; pit stairs |
| `S-03` | water U-trap + submerged `WOOD` bulkhead | `WATER IS HOT` + `WORD IS HOT` | `D` to `S-04` | Yes; NW/Centre paused. Submerged `WOOD` cannot ignite while wet, so arriving under `(0, 0)` `WATER IS UP` still requires boiling first |
| `S-06` | packed `SAND` drift | `DASH IS DIG` / `JUMP IS DIG` | W to `S-07` | Yes; fills the corridor, so sand directions cannot open it |
| `S-10` | `WOOD` bulkhead | `WORD IS HOT` / `WOOD IS HOT` | W to `S-11`, `D` to `FL-4a` | Yes |
| `S-13` | `WOOD` door | `WORD IS HOT` / `WOOD IS HOT` | E to the W dock | Yes |
| `S-14` (opt.) | `ICE` plug | hot word / `DIG` (+ `ICE HAS LAVA`) | optional alcove | Yes; optional, so `ICE IS WATER` costs nothing |
| `FL-3` | recessed `WOOD` wedge | stopper from `S-08` W / `WOOD IS HOT` | `FL-3 ↔ S-08 W` | Yes; `4c` slit blocks `WORD IS HOT` pre-stall |
| `FL-4b` | `WOOD` deck + gate | fire race / `WOOD IS HOT` | `FL-4c` | Yes; piers + `FLOAT` |
| Crucible | `CORE-1` seal 3 (remote) | `WOOD IS HOT` | Core | Yes; every S `WOOD` has bedrock under it |

### 5.3 Per-noun audit (`02-world.md §8`)

- **`LAVA`:** `+1` / `0` / `−1` / `+2` are all designed states (§0.2). The Ferry and Furnace are state-independent. `LAVA IS COLD` left on cools lava in every loaded room: S's own two `COLD`s lie past the stall (NW's `WL-2a` `COLD` can reach pre-stall S; `FL-2b`'s curtain hangs clear above the doorway at `0` so `S-05` stays escapable via `FL-2b → FL-2a → S-04` and recoverable via NE's `ROCK IS WEAK`), flagged by `S-08`'s gauge. Imported `LAVA IS SOLID` is accepted at `S-07`/`S-10` and cannot bypass the Ferry (`464c` drop + cantilevered jagged 45° Crucible underside) or the Triple-Vent Arch Hall (`520c × 220c` rise + 45° ceiling + recessed magma-vent crusher strip; vertical freeze at `X=146` walls off the alcove).
- **`WORD` (S's object noun):**
   - `FLOAT` and `UP` can both stand globally. Rising words collect on reachable ceilings or ledges in every S room with loose words (`S-04` by design). Restart returns room-native words.
   - **`WORD IS RIGHT` standing after the Ferry:** loose words slide east to the nearest wall.
      - Every S room's east wall at loose-word height is a reachable floor corner, never a grate pocket.
      - Words that reach a doorway stop at the door frame lip (`4c` sills on every S doorway).
      - Ferry-first return routes through `FL-3 → S-08 W ledge → S-09★ → S-10 → S-11 → S-13 → W dock`, requiring zero floating word steps.
      - Outside S, Restart in the current room returns its native words.
   - `WORD IS HOT` burns only on contact. No S `ICE` is required (`ICE IS WATER`-safe).
- **`SPRING`:**
   - `SPRING IS LAVA` (`FL-1c`, `S-07`) is the only transform. `SPRING IS SPRING` (`S-02`, `FL-3`) suppresses its effect globally (`ObjectRules`).
   - **No S room needs either state after `S-07`** (remember `SPRING IS LAVA` affects NW/NE springs until pulled or suppressed by `SPRING IS SPRING`).
   - Centre `C-07`: if visited while `SPRING IS LAVA` stands, the basin's new contents are lava. `LAVA IS COLD` cools it into `ROCK` at the spillway height (`y=150`), or restored water cools it the same way, so the NE crossing stays walkable at the same height.
- **`WOOD`:** the only `[WOOD] [IS] _` in the world is the Crucible altar, so the seal cannot be built early. `S-01`/`S-13` use `WORD IS HOT`, never a `WOOD` sentence.
- **`DASH`:** key locks at `S-06` (`DIG`), `S-11` and `FL-4c` (`CLIMB`).
- **`JUMP`:** one frame (`FL-2a`) for S-before-NE `JUMP IS CLIMB`. It also accepts an imported `UP` (`JUMP IS UP`), counted in §0.3.
- **NW imports:**
   - `WATER IS UP`: `S-03` is a closed bend; `S-02`'s spring visibly hovers at its mouth on first arrival.
   - `WATER IS SOLID`: `S-03`'s trap still boils (temperature chemistry ignores `SOLID`, proposal).
   - `WATER IS COLD`: melt, then boil.
   - `ICE IS WATER`: only the optional `S-14` plug is affected.
   - `JUMP IS GLIDE`: cannot gain height, so it meets no S gate.
- **NE imports:**
   - `ROCK IS WEAK` / `ROCK IS SAND`: affect cooled-lava `ROCK` (`S-07` bridge, `S-15/S-16` ramps). Walking never crumbles `WEAK` rock. Note that while `ROCK IS SAND` stands, cooled-lava rock dissolves into sand (draining through `S-07`'s grate; in `S-15/S-16` it settles on the vent strip and buries the nozzles, out of safe `DIG` reach: Restart, and pull `SAND` before casting)—pull `NE-14★`'s `SAND` or re-seat `SL-3a`'s `ROCK*` to re-cast either from the renewable vent/spring.
   - `SAND IS UP/LEFT/SOLID`: `S-06` stays sealed until dug.
   - `DASH IS 4` + `CLIMB`: counted in §0.3.
- **Centre imports:** `JUMP IS 2`, `JUMP IS UP`, `COYOTE` (counted in §0.3). Portable `IS` (`CL-2b`) adds no S subject that can soft-lock.
- **Per room:**
   - Every room has a sentence, standing or completable.
   - Key locks are marked, and each takes a word the region places on the critical path.
   - Safe entrance markers: the W dock's is on the flat `Y=60` launch floor; the Crucible's is on its `Y=62` floor, east of the `16c` step-over curb (`X=1376`).
   - Restart restores each room, including the Arch Hall's matter after a wrong-order `COLD`.

## 6. Exact Word Copies & Homes (S Fire — 34 Screens / 26 Rooms)

| Word | Anchored | Loose (home) | Notes |
| --- | --- | --- | --- |
| `LAVA` | **7** (`S-04`, `S-07`, `S-09★`, `S-12`, Arch Hall ×2, `FL-1a★`) | **3** (`S-07`, `FL-1c`, `S-14`) | The only `[LAVA]` frames reachable pre-stall are the engine's own two |
| `WORD` | **11** (`S-01`, `S-03`, `S-05`, `S-08`, `S-10`, `S-13`, Furnace, `FL-1b`, `FL-2b`, `FL-4a`, `FL-4b`) | **0** | S's object noun |
| `SPRING` | **4** (`S-02`, `S-07`, `FL-1c`, `FL-3`) | **2** (`S-02`, `FL-3`) | Undo tool beside each cause |
| `WATER` | **1** (`S-03`) | **0** | — |
| `WOOD` | **1** (Crucible) | **0** | The only `WOOD` sentence: the seal |
| `ICE` | **1** (`S-14`) | **0** | Optional |
| `DASH` | **3** (`S-06`, `S-11`, `FL-4c`) | **0** | Key locks |
| `JUMP` | **1** (`FL-2a`) | **0** | S-before-NE `CLIMB` |
| `IS` | **28** | **0** | One per `IS` sentence (`S-03`×2, `S-07`×2, Arch Hall ×2, Furnace ×2; `S-14` uses `HAS`) |
| `HAS` | **1** (`S-14`) | **0** | — |
| `HOT` | **0** | **4** (`S-01`, `S-03`, `S-10`, `S-13`) | `S-03` = Boiler + NE carry; `S-13` = Dock door, Ferry raft & Core seal |
| `COLD` | **0** | **2** (`S-07`, Arch Hall) | Scarce; both post-stall |
| `FLOAT` | **0** | **3** (`S-05`, `S-08`, `FL-4a`) | Hub + two re-arms |
| `UP` | **0** | **4** (`FL-1a★` `UP*`, `S-09★`, `S-12`, `FL-2b`) | Engine + elevator |
| `DOWN` | **0** | **1** (`S-04` `DOWN*`) | HP#1 |
| `RIGHT` | **0** | **1** (`FL-1b`) | Unique: Ferry, Arch, Apex |
| `CLIMB` | **0** | **1** (`FL-2a`) | Unique |
| **Total** | **58** | **21** | **79 tiles across 34 screens (25 rooms)** |
