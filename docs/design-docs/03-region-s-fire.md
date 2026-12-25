# 03 — Region Design: S Fire (v19)

Gameplay design only (no worldbuilding, story, names, or tone). Follows `01-gdd.md`, `02-world.md`, and the shared contract in `03-region-centre.md` v17 §0, with zero S-only rule exceptions. Marking: **(decided)** = locked by earlier docs; **(proposal)** = designer call open to director revision.

**What changed from v18 (adversarial subagent audit fixes):**

- **FURNACE ceiling & roof crushers + exact `_set_down()` placement:** Crusher-lined the `452c` hanging keyhole tunnel's ceiling (`Y=144..164`, `40c` bore `Y=164..204`) and roof top to seal `DASH IS CLIMB` ceiling-crawl and roof-walk; step 2 stands on the `Y=204` apron facing east (`down + grab`) so `HOT` lands flush on `Y=188..196` (`0c` `SNAP_SKEW` into `Y_c=180`).
- **Triple-Vent Arch Hall (`S-15/S-16`):** Widened span to **`520c × 220c` (`X=140..660`)** with three parallel 45° vents (`X=160, 300, 440` → `380, 520, 660`, ceiling drains `X=410, 550, 690`) flush in the `Y=254` crusher floor, sealing baseline `COYOTE 1 + JUMP IS 2 + DASH IS 4`.
- **`FL-2a`/`FL-2b` & `S-03` Boiler:** Added a one-way stone stopper pushed W from `FL-2a` sealing `FL-2a`'s `y=0..40` doorway against Act I skips, plus a low ceiling alcove over `FL-2b`'s `[WORD] [IS] _` for clean 1-carry `UP` pulls; added a W 45° exit ramp, ceiling steam vent, and local bulkhead `[WORD] [IS] _` in `S-03` (zero 4-room `S-01` backtrack, zero `SWIM_DEPTH` trap); vertical `[WORD] [IS] _` in `S-10` and `360c` roofed basins (`S-07`, `S-10`).

## 0. Rules This Region Relies On

### 0.1 Shared contract (decided unless marked)

| Rule | Source | Used by |
| --- | --- | --- |
| **Global sentences.** Every snapped sentence is true everywhere. Locality comes only from level design. | `01-gdd.md §1`, `02-world.md §2.8` | all |
| **Directions add as vectors with gravity (`−1`).** `X IS dir` on matter, `CRATE` or `WORD` means "falls that way, added to gravity". `X IS FLOAT` drops the gravity term, so only X's own direction sentences apply. | `01-gdd.md §3.4, §3.6` | engine, Ferry, Elevator, arch |
| **Word bodies.** Words are `16×16`, upright, indestructible, and live anywhere (resting, carried, flying). A loose word touching lava, buried, or sunk `≥48c` (`Homing.DEPTH = 32` above the `16c` word top) for several seconds fades home. A carried word goes home on death. Words snapped to an anchored word cannot move. | `01-gdd.md §3.1` | all |
| **One carry.** The player holds one rigid piece at a time (one word or one grammatical snapped group per `Grammar.can_neighbour`). | `01-gdd.md §3.1` | all |
| **Restart** rewinds the current room's matter, words and sentences to how they were on entry. **Off-screen rooms pause** with no catch-up. Homing and rule-table updates are instant and global. | `01-gdd.md §5–§6` | all |
| **`X IS X`** blocks same-subject transforms (`SPRING IS SPRING` blocks `SPRING IS LAVA`). It does not block properties, temperature or chemistry. | `01-gdd.md §3.4`, `02-world.md §2.13` | `S-02` |
| **Chemistry.** `LAVA IS COLD` permanently cools lava in loaded rooms into real `ROCK` (subject to NE's `ROCK IS WEAK` / `ROCK IS SAND`). Water touching lava cools that lava into `ROCK`. `WOOD` burns on direct `HOT` contact or under global `WOOD IS HOT`. Ordinary `ICE` melts on `HOT` contact or under `ICE IS WATER`. | `01-gdd.md §3.6`, `02-world.md §5.4` | many |
| **Ride rule (proposal).** A moving body carries anything standing on it (the Celeste moving-platform carry). If a rider's head meets a solid, the body stops: riding never crushes. | general physics | Ferry, Elevator |
| **Body speed cap (proposal).** Word and crate bodies cap at `200c/s` (the player's run speed) in any direction, so a word "falling" sideways under `WORD IS RIGHT` moves at a readable, rideable pace. | general physics | Ferry, Elevator |
| **`WORD IS FLOAT` placement.** Under `WORD IS FLOAT`, gravity does not apply to words: setting a word down on a floor (`down + grab` or ducking) leaves it resting in place, and a thrown word coasts to a stop after `~139c` (`THROW_SPEED / STILL_DAMPING = 460 / 3.3`) or on contact. A hanging word is a solid `16×8` surface and counts as `GROUND`. | `01-gdd.md §3.6` | `S-08`, Ferry, HP#1 |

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

Every rule-gated gap in S is sized against the strongest **normal-play** baseline movement kit (`JUMP IS 2` + `DASH IS 4` + `COYOTE IS 1` + `CLIMB` + `GLIDE`, synced with `game/player.gd` and Centre v17). Additive cross-region number stacking (`JUMP IS 3+`) and Celeste dash tech (supers, hypers, wavedashes, ultras, wallbounces) are accepted as intentional emergent/speedrun skill expression.

| Kit piece | Source | Contribution |
| --- | --- | --- |
| `JUMP IS 2` | Centre `C-01` (`2` from `CL-1b`) | `~109c` max rise, `~254c` level reach (`~53c`/`~127c` per charge) |
| `JUMP IS UP` | any loose Centre `UP` in any `[JUMP] [IS] _` | vertical charges, `100c` each, `≤24c` pre-apex drift (`200c` with `JUMP IS 2`) |
| `COYOTE IS 1` | Centre `C-03` (anchored) | `20c` level air-walk (`60c` at `COYOTE 3` if `2` is moved off `JUMP`, leaving `JUMP IS 1`) |
| `DASH IS 4` | NE `NE-01` `1` + `SL-1a★` `3` | four `52c` bursts + cooldown gaps + carry ≈ **`~260c` horizontal / `~245c` vertical** (4 up-side diagonals ≈ `~170c` rise × `~185c` run; 8 directions) |
| `DASH IS CLIMB` / `JUMP IS CLIMB` | S `FL-2a` (`CLIMB`) | cling to and move along any continuous solid surface for 1 s per charge (`400c` on `DASH IS 4`; `200c` on `JUMP IS 2`). Cannot cross open air; combined with `JUMP IS 2` (`109c`), reaches **`~509c`** along a connected wall (`~600c` with `JUMP IS 2 + UP`) |
| `JUMP IS GLIDE` | NW `NW-08` | glide at `3:1`; over deep pits can pair with `DASH IS 4` (`245c` up) unless vertical drop is capped by a low ceiling/tunnel |
| `JUMP NEEDS NOT GROUND`, `BLINK` | second layer | out of scope (post-game; second-layer breaks are intended) |

**Resulting gate sizes (proposal):**

| Gate type | Best baseline bypass | S gate size |
| --- | --- | --- |
| Level gap under a `16c` roof (`0c` headroom, no jump/glide) | `~280c` (`~357c` even with `COYOTE 5`) | **`≥360c`** |
| Enclosed hanging keyhole track (Ferry) | `≤16c` vertical room inside `40c` bore caps `GLIDE`; crusher-lined ceiling, roof top, and floor rail block `CLIMB`, roof-walk, and `DASH IS 4` | **`452c`-long tunnel** (`648c` total W dock → Crucible) |
| Sheer rise (no climbable wall, or pre-`CLIMB`) | `206 + 253 = ~459c` | **`≥464c`** (shafts) |
| Climb-gated wall (`S-11`, `FL-4c`) | `~459c` without `CLIMB`; `509c` with `JUMP IS 2 + DASH IS CLIMB` | **`464c`** (beats non-`CLIMB` rise; comfortably cleared by `JUMP IS 2 + DASH IS CLIMB` without needing `JUMP IS UP`) |
| Sloped ceiling Arch Hall | `36c` parallel sloped ceiling caps `GLIDE`; `520c × 220c` beats `COYOTE 1 + JUMP IS 2 + DASH IS 4` | **`520c × 220c`** (`X=140..660`) bridged by three simultaneous 45° cast ramps |

`LAVA IS SOLID` is legal if a player imports NW's `SOLID` (S holds **no** `SOLID`). It turns every lava surface into floor. Ordinary gates (`S-07`, `S-10`) accept it as a fair multiplicative alternative. **The Ferry (crusher-lined lake + hanging tunnel) and Arch Hall (crusher floor + sloped ceiling) remain out of reach even under `LAVA IS SOLID` + `CLIMB`**, measured with this same envelope.

## 1. Grid Footprint & Screen-Grid Map

`x = 4..10, y = 7..11`. **29 screens:** 16 main + 9 side + the **Furnace** (the ring interior, 2×2 screens). The interior is playable because `02-world.md §2.2` asks for the interior to be part of the puzzle. Screen = **480×270 cells**.

```
           x=4         x=5         x=6          x=7         x=8         x=9         x=10
y=7        [S-14] ──── [S-15 ═══ S-16]  ────── [S-01] ═══ [S-02] ──── [S-03]       (solid)
             │           ┆ arch hall ┆▲stair    ▲ C-02                   ║boil
y=8        [S-13] ═══ ┌──FURNACE──┬─CRUCIBLE┐ [FL-1b] ◀═▶ [FL-1a★]    [S-04] ◀── [FL-2a]
             │        │ W dock ▶▶▶│▶▶ ferry ▶│              ▼  ▲         ▲▼  ▲        ▲ride
y=9        [S-12]     │   lava lake (2×2)    │ [FL-3]  ── [FL-1c] ─── [S-05] ═══ [FL-2b]
             ║464c    └──────────┴──────────┘   ║                        ║
y=10       [S-11] ═══ [S-10] ──── [S-09★] ──── [S-08] ═══ [S-07] ═══ [S-06]       (solid)
                         ║                       ▲
y=11       (solid)    [FL-4a] ═══ [FL-4b] ═══ [FL-4c]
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

**Seen from the first minute.** From `S-16`'s E landing, one screen west of the arrival room, a grated light-well looks straight down into the **Crucible**. It is a floating bedrock island hanging in the Furnace's upper-east chamber, holding S's seal altar `[WOOD] [IS] _`. Its only opening is a `48c`-tall **keyhole tunnel** facing west across the Furnace's open lava lake. From `S-13`'s doorway, `FL-1b`'s W grate, and `FL-3`'s grate (Act III) you see the floating Crucible and the suspended **keyhole tunnel** with its glowing **crusher/lava rail** cutting dramatically across the middle of the Furnace. No walkway, ledge, or floor-to-ceiling column connects the lake to either the tunnel or the Crucible.

**Furnace geometry (local cells, `X 0..960`, `Y 0..540`, `Y=0` at the top of row `y=8`):**

| Element | Where | Notes |
| --- | --- | --- |
| **W dock** | `X 0..64` | Bedrock launch ledge at **`Y=204`** with a **`16c`-wide fixed staging lip at `X=48..64, Y=196`** (`HOT` rests on this lip at `Y=188..196`, `Y_c=192`, flush with the keyhole!). Entry crawlway from `S-13` (`24c` ceiling back inside doorway, opening to full height on the dock apron). |
| **Ferry frame** | W dock wall, `Y=176..184` | `[WORD] [IS] _` (`Y_c=180 = 188 - 8`) mounted flush with standing on `HOT` at `Y_top=188`—just above standing reach from the `Y=204` apron, immediately signaling that you must stand on `HOT` to snap `RIGHT` by hand. |
| **Open approach** | `X 64..260` | **`196c`** of open air leading into the keyhole tunnel mouth. |
| **Hanging keyhole tunnel** | `X 260..712`, **`Y 144..220`** | Continuous **`452c`-long** suspended bedrock tunnel fused directly to the Crucible (`X=712`)—`648c` total from W dock to Crucible! **Keyhole bore** `Y=164..204` (`40c` tall: rider `16c` + raft `8c` + `16c` clearance; `≤16c` vertical room gives `>90c` margin against `GLIDE + DASH IS 4`). Its **ceiling (`Y=144..164`), roof top, AND floor rail (`Y=204..220`) are all crusher-lined**—sealing `DASH IS CLIMB` ceiling-crawl, roof-walking, `LAVA IS SOLID`, and dashing up from below (on `HOT` at `Y_top=188`, the rider's head sits at `Y=172`, `8c` safely clear below `Y=164`). |
| **Crucible (floating island)** | **`X 712..960`**, **`Y 144..220`** (screen `(6,8)`) | `248c` wide, hanging **`288c` above the crusher-lined lake** (`Y=508`). Tunnel opens straight into the Crucible (`Y=164..204`, floor `Y=196`); a **solid east backstop wall (`X=760`)** catches `HOT` cleanly on arrival (no recessed floor slot needed). Holds the `[WOOD] [IS] _` seal altar and a stopper stair up to `S-16`'s E landing. |
| **Crusher-lined lava lake** | `Y 508..540` | `32c`-deep lava basin lined with floor/surface crushers (immune to `LAVA IS SOLID`). Spillway-fixed at `−1`; hangs at `0`; rises into a `32c` ceiling dome (`Y=0..32`) at `+1`, well above the `Y=144` tunnel roof. **The Ferry works in every engine state.** |

**The solve (Act IV):**

1. Carry **`RIGHT`** up `S-11` → `S-12` → `S-13`. Set `RIGHT` on `S-13`'s floor, snap `S-13`'s local **`HOT`** into `[WORD] [IS] _` (flush against the `WOOD` door, burning it open), pull `HOT`, and step `24c` east onto the W dock with **`WORD IS FLOAT`** standing (from `S-05`).
2. Stand on the **`Y=204` dock apron (`position.y = 196`) facing east** beside the `Y=196` staging lip and press `down + grab` (`_set_down()`): `HOT` rests flush on the lip at `Y=188..196` (`Y_c=192`), aligned straight down the `Y=164..204` keyhole tunnel! `HOT` is both your raft and your luggage.
3. Step `24c` west to grab `RIGHT`, return to the W dock, hop onto `HOT` (`Y_top=188`, `position.y = 180`), and snap `RIGHT` dead-center (`0c` skew) into `[WORD] [IS] _` (`Y=176..184`, `Y_c=180`) by hand: **`WORD IS RIGHT`**.
4. With `FLOAT` cancelling gravity, `HOT` glides east at the `200c/s` cap and carries you across the `196c` approach and straight through the `452c` hanging keyhole tunnel (`648c` total, ≈3.2 s), stopping cleanly against the Crucible's `X=760` backstop wall.
5. Step onto the Crucible floor and lift `HOT`. Snap it into the altar: **`WOOD IS HOT`** burns the `CORE-1` seal and every `WOOD` in the world (§2.9).
6. Push the Crucible stopper and climb to `S-16`'s E landing. The island you looked down on in Act I is now your front door (the one-way shortcut, `02-world.md §2.4`).

**Why each wrong idea fails, and what failure costs:**

| Attempt | Result |
| --- | --- |
| `WORD IS RIGHT` without `FLOAT` | `RIGHT + gravity` = 45° down-right: the raft slides off the dock into the lake and homes. |
| `RIGHT` snapped without riding (thrown into the frame) | Loose words on the dock fly east without you; riding is still required to cross `648c`. |
| Jump / `DASH IS 4` / `GLIDE` from the dock | `648c` total span with the `452c`-long `48c`-tall hanging tunnel caps vertical drop (`GLIDE ≤ 72c`) and blocks dashing up from below. |
| `LAVA IS SOLID` + `CLIMB` from the lake (`Y=508`) | The lava lake is crusher-lined (unstandable even under `LAVA IS SOLID`), and the tunnel's crusher floor rail blocks climbing into the Crucible from underneath. |

**What you leave behind.** `RIGHT` stays snapped in the W-dock frame, so **`WORD IS RIGHT` stands globally** until you return for it. This is the region's "which rules do I leave standing" thought (`00-research.md §3.2b`, lesson 3). On the walk back, every loose word in every loaded room slides east until it meets a wall. `RIGHT` is needed again for the Apex, so the walk back is required. Arch-first players walk `S-16 → S-15 → S-14 → S-13` (4 rooms). Ferry-first players walk `S-01 → S-05 → FL-1c → FL-3 → S-08 (W ledge) → S-09★ → S-10 → S-11 → S-12 → S-13` (zero word-stepping required, because `FL-3` lands on `S-08`'s west ledge and `WOOD IS HOT` guarantees the `FL-3` hatch is open). Both orders are valid (§4.2).

### 2.2 The Word Elevator: teaching the ride first (`S-05` + `FL-2b` + `FL-2a`)

The Ferry only lands if the player already knows *words carry you*. `FL-2` teaches that, vertically, in Act II.

- `S-05` holds **`FLOAT`** (`WORD IS FLOAT`, the hub frame).
- `FL-2b` holds **`UP`** beside `[WORD] [IS] _`. With `FLOAT` standing, `WORD IS UP` = `+1`: loose words rise. **Without `FLOAT`, `UP + gravity = 0`: words hang weightless.** That contrast teaches vector maths on `WORD` before the Ferry depends on it.
- The two-screen shaft `FL-2b` floor (`y=254`) → `FL-2a` top shelf (`y=60`) is **`464c`** (envelope `~459c` pre-`CLIMB`, and `CLIMB` is the reward at the top). Place any loose word on the floor, stand on it, snap `UP` by hand, and ride to the ceiling stop beside the top shelf (the ride rule: your head meets the ceiling, so the word stops; no crush).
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
- **Safe for Centre:** with `SPRING IS LAVA` standing, `C-07`'s basin fills with lava when you visit it. Restoring water (pull `LAVA`, or snap `SPRING IS SPRING`) pours water onto that lava, which cools into `ROCK` at the same spillway height (`y=144`). Centre's NE crossing therefore works on rock, water, or ice.
- **The undo tool is found first:** `S-02` (Act I) holds `[SPRING] [IS] _` + `SPRING`. Snapping it there forms `SPRING IS SPRING` (Centre's `C-14`/`C-15` protection lesson). While it stands, `SPRING IS LAVA`'s effect is suppressed globally (`ObjectRules`).

### 2.8 Two-Frame Triple-Vent Arch Cast (`S-15/S-16` Arch Hall, Act IV climax)

- **Take-off:** the W alcove is a `16c` crawlway (`Y=234..250`) whose floor ends at **`X=140`** with a **`20c` lip overhang to `X=160`** (comfortably crossed onto Ramp 1 and straight back west with `COYOTE 1` or a single hop—never dropping past `Y=254`). Its mouth starts **sealed by a stone stopper with a viewing grate**, pushed out only from inside. From the E landing you can see the frames, but no drop, jump or `GLIDE` can enter early.
- **Target & floor:** the E landing is a **cantilevered bedrock pier** at **`Y=30, X≥660`** (`520c` east and `220c` higher than the alcove lip, cleanly west of the `X≥712` Crucible light-well and beating baseline `COYOTE 1 + JUMP IS 2 + DASH IS 4`!). Beneath `X=140..660` sits a **solid `Y=254..270` crusher floor** separating Arch Hall completely from the Furnace ceiling below (only the grated light-well at `X≥712` looks into the Crucible). Above the ramps sits a **parallel `36c`-clearance sloped bedrock ceiling** (capping vertical drop to `≤20c` so `GLIDE + DASH IS 4` cannot oscillate across the span), with **`16c` ceiling drain flues at `Y=0`** (`X=410`, `X=550`, `X=690`) so lava never pools along the ceiling.
- **Triple recessed vents:** three renewable **`4c` recessed nozzles** flush in the `Y=254` crusher floor at **`(160, 254)`**, **`(300, 254)`**, and **`(440, 254)`** fire straight up at `+1`.

1. Snap `RIGHT` into frame 1: `LAVA IS RIGHT` bends all three `+1` plumes simultaneously to `(+1, +1)`—three parallel 45° streams: `(160, 254)→(384, 30)`, `(300, 254)→(524, 30)`, and `(440, 254)→(664, 30)` meeting the E landing flush (excess drains cleanly out the `Y=0` ceiling flues).
2. With `RIGHT` still in, snap `COLD` into frame 2: `LAVA IS COLD` freezes all three live streams simultaneously into permanent **triple 45° `ROCK` ramps**.
3. Pull both. Step across the `20c` lip onto Ramp 1's base, walk up to `(360, 54)`, hop cleanly onto Ramp 2 (`70c × 70c`, easy two-way `JUMP IS 2`), walk up to `(500, 54)`, hop cleanly onto Ramp 3 (`70c × 70c`), and walk up to the E landing (`X≥660, Y=30`), closing the loop `S-15 ↔ S-01`.

**Wrong order:** `COLD` (or imported `LAVA IS SOLID`) without `RIGHT` freezes Vent 1's vertical plume at `X=160` directly against the roof overhang, walling off the alcove mouth so you cannot step past it to climb its east face. Restart rewinds the room's matter; NE's `ROCK IS WEAK` / `SAND` also clears it.

### 2.9 Regional stakes of `WOOD IS HOT` (built in the Crucible)

Burns:

- `CORE-1` seal 3, and every Centre bridge and scaffold.
- `NE-09`'s barricade (if still standing).
- In S: `S-01`'s bulkhead remnant, `S-02`'s bridge, `S-10`'s bulkhead, `S-13`'s door, `FL-4b`'s deck and gate, and **`FL-3`'s recessed hatch wedge** (guaranteeing the `FL-3 ↔ S-08 W` shortcut is open for Ferry-first return).

Every S room stays traversable: bedrock stairs or piers sit under each `WOOD` element (§5.2).

### 2.10 Trial Loop: Outrun a Burning Bridge (`FL-4a` → `FL-4b` → `FL-4c`)

- `FL-4a` is a staging room (re-arm `FLOAT`).
- `FL-4b` holds both ignition and bridge in one room so Restart resets both.
- `FL-4c`'s chimney is `464c` (requires `CLIMB`; beats `445c` non-climb rise), a permanent one-way shortcut up to `S-08`'s upper arrival step (`y=60`, stepping `16c` down onto `S-08`'s `y=76` W ledge).

## 3. Room-by-Room Specification (29 Screens)

Notation as in Centre §3: `[WORD]` anchored; `WORD*` loose with a home slot (starts snapped); plain `WORD` loose on a ledge (home there); `_` empty anchored slot. **Key lock** marks a frame meant to take a key word carried from elsewhere (`01-gdd.md §3.1`). Every other room completes from its own words.

### 3.1 Main Loop (`S-01..S-16`)

| ID | Grid | Act · Role | Room Sentence(s) | Words & Homes | Matter & Objects | Exits | Rule States That Change It |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **S-01** | (7,7) | I · **Arrival & the Burning Sentence** | **Completable:** `[WORD] [IS] _`, anchored *inside* the `WOOD` bulkhead that fills the E doorway (`≥32c` tall so `[WORD] [IS]` leaves `≥16c` walkable clearance after burning; `_` touches `WOOD` directly) | `HOT` (W niche) | Bedrock; arrival ledge `x=330..370, y=90` under `C-02`'s shaft; **east-wall stair** (`≤44c` risers at **`x=400..448`**, emerging **west** of `C-02`'s `x=464` E gate) to `C-02`, sealed at the top by a stopper pushed up from this room; `≤44c` steps W up to `S-16`'s E landing | **U**↔`C-02` (shaft drop; stair once the stopper is pushed); **W**↔`S-16` E landing (always open); **E**↔`S-02` (after the bulkhead burns) | Snap `HOT` → **`WORD IS HOT`**: the loose `HOT` tile ignites the adjacent `WOOD`, burning the bulkhead away around the sentence. The anchored frame stays, hanging with `≥16c` clearance in the empty doorway. Pull `HOT` (available as a spare/NE carry). |
| **S-02** | (8,7) | I · **Engine Overlook & the Undo Tool** | **Completable:** `[SPRING] [IS] _` | `SPRING` (E ledge) | Bedrock; `160c` dry pit spanned by a `WOOD` bridge, with bedrock stairs in and out of the pit; **pit-floor grate** looking down on `FL-1a★`'s `[LAVA] [IS] UP*`; a small ceiling water `SPRING` (emits a **hovering bead of water** at its mouth on first arrival because `WATER IS UP` is still active from `C-02`, visibly dripping into the pit once `WATER IS UP` is pulled) | **W**↔`S-01`; **E**↔`S-03` | `SPRING IS SPRING` = protection (Centre `C-14`/`C-15` lesson): while it stands, `SPRING IS LAVA`'s effect is suppressed globally. It is the undo tool for §2.7's ripple. Hot words or `WOOD IS HOT` burn the bridge; the pit stairs remain. |
| **S-03** | (9,7) | I · **The Boiler** (`HOT` for NE) | **Completable:** `[WATER] [IS] _` (N ledge) and `[WORD] [IS] _` (anchored flush against the submerged `WOOD` bulkhead) | `HOT` (N pedestal; the S→NE carry) | Bedrock; closed water U-trap with a **walkable 45° W exit ramp** (prevents `SWIM_DEPTH = 0.25` trapping if stepping in before boiling!) and a **ceiling steam vent/flue** (lets boiled steam escape before re-condensing per `steam.tres`) sealing the `D` shaft around a **submerged `WOOD` bulkhead** at the bottom of the bend (`water_fire.tres` extinguishes fire while submerged, so arriving with `(0, 0)` weightless `WATER IS UP` cannot bypass the trap without boiling it!) | **W**↔`S-02`; **D**↔`S-04` (after the trap boils and bulkhead burns) | Trying `WORD IS HOT` on the submerged bulkhead first is extinguished by the water! Snap `HOT` into `[WATER] [IS] _` → **`WATER IS HOT`** boils the U-trap dry (steam escapes out ceiling flue; off-screen NW and Centre are paused), exposing the dry `WOOD` bulkhead → pull `HOT` and snap it into the bulkhead's `[WORD] [IS] _` to burn it right open (zero backtrack to `S-01`!) → pull `HOT` to carry into NE's `CRATE IS _`. If imported `WATER IS COLD` froze the trap: melt it (`ICE IS WATER`, a hot word, or `DIG`), then boil. |
| **S-04** | (9,8) | I · **Lava Counterweight** | **Standing:** `[LAVA] [IS] DOWN*` | `DOWN*` (slot) | Bedrock; ceiling lava curtain over the `D` shaft (closed at `−1`); **high E ledge** (`y=40`, aligned with ceiling) receiving `FL-2a`'s drop from `(10,8)`, where words that rose under `WORD IS UP` collect; one-way dry stair arriving from `S-05` | **U**↔`S-03`; **D**→`S-05` (open `0`/`+1`); **U**←`S-05` (stair); **←**`FL-2a` (drop onto the high E ledge) | Pull `DOWN*` → `0` (pings `LAVA IS UP — ???`). The curtain hangs and `D` opens. |
| **S-05** | (9,9) | II · **Hanging Magma (HP#1) & `FLOAT` Hub** | **Completable:** `[WORD] [IS] _` | `FLOAT` (W wall shelf) | Bedrock; plug hanging in the drain throat over an open flue; dry stair up to `S-04` that starts **below** the plug (opens once the plug drains); E doorway curtain-gated | **U**→`S-04` (after drain); **E**↔`FL-2b` (open `0`/`+1`); **W**↔`FL-1c`; **D**↔`S-06` (after drain) | HP#1 (§2.4). `WORD IS FLOAT` is the region's hub rule: leave it standing for `FL-2`, `S-08`, `FL-1b` and the Ferry. |
| **S-06** | (9,10) | II · **Mid-Region Stall** (decided carry) | **Key lock:** `[DASH] [IS] _` | — | Boxed **`16c`-tall** corridor completely filled by a `64c` packed `SAND` drift on a bedrock shelf (`y=134`) `48c` above a lava trough | **U**↔`S-05`; **W**↔`S-07` (after boring) | Carried `DIG` → `DASH IS DIG` (or standing `DASH IS DIG` / `JUMP IS DIG` from NE) bores W (§2.6). |
| **S-07** | (8,10) | III · **Spring Manifold** (`COLD` 1/2) | **Completable:** `[SPRING] [IS] _`; **Completable:** `[LAVA] [IS] _` | `LAVA` (E pedestal); `COLD` (E pedestal) | Bedrock; **`360c` basin under a `16c` roof** (`0c` headroom; beats even `COYOTE 5 + DASH IS 4 ≈ 357c`; frames stacked vertically on `60c` E ledge); ceiling `SPRING` draining through a floor grate | **E**↔`S-06`; **W**↔`S-08` (across the cooled bridge) | `SPRING IS LAVA` fills the basin, `LAVA IS COLD` casts a permanent `ROCK` bridge, then pull `COLD` (§2.7). Imported `LAVA IS SOLID` is an accepted alternative. Leaving `COLD` in freezes lava in every room you load (`S-08`'s gauge warns you one room later). |
| **S-08** | (7,10) | III · **Float Step & Ember Gauge** | **Completable:** `[WORD] [IS] _` | `FLOAT` (2nd copy, E shelf) | Bedrock; non-blocking lava **gauge** trough at the E entry (`y=240`, turns grey `ROCK` if `LAVA IS COLD` was left on); W exit ledge at **`y=76`** (**`164c` up and `290c` across** a lava pit from the E lip `x=420, y=240`, with a `48c` bedrock overhang on the W ledge lip preventing `CLIMB` from the pit); **`FL-3` stair landing on the W ledge** (stopper pushed up from here, or dropped by `WOOD IS HOT` burning its recessed wedge); arrival step (`y=60`, `16c` above `y=76`) of `FL-4c`'s `464c` chimney on the W ledge | **E**↔`S-07`; **W**↔`S-09★` (up via the `FLOAT` step; drop back down); **U**↔`FL-3` (from the **W ledge**, after stopper/burn); **←**`FL-4c` (one-way climb to `y=60` step) | With `FLOAT` standing, make a **standing straight-left throw** (`THROW_SIDE` coasts `~139c` under `STILL_DAMPING = 3.3` to `y_top = 164`, `76c` up from E lip), double-jump (`JUMP IS 2`, `~109c`) onto it to refill `GROUND`, then double-jump (`88c` up, `~160c` across) onto the `y=76` W ledge (works even with `DASH IS DIG` or `DASH IS CLIMB` bound; raw `DASH IS 4` is also an accepted post-NE shortcut). Without `FLOAT`, the word arcs into the pit and homes. Landing `FL-3`'s stair on the W ledge ensures a Ferry-first player returning under `WORD IS RIGHT` walks `FL-3 → S-08 W ledge → S-09★` without needing the E→W jump. |
| **S-09★** | (6,10) | III · **Far-Side Switch** (`+1`) | **Completable:** `[LAVA] [IS] _` | `UP` (E shelf) | Bedrock; **ceiling grate** into the Furnace's SE screen showing the crusher-lined lakebed (at `+1` the lake visibly drains upward out of view) | **E**↔`S-08`; **W**↔`S-10` | Snapping `UP` while `S-04`'s `DOWN*` is still home gives `0` (lava hangs, revealing `DOWN*` is still opposing `UP`). Pop up via `FL-3 → FL-1c → S-05 → S-04` to pull `DOWN*` → net **`+1`**: `FL-1c`'s steps open, `FL-1b`'s channel can drain, `S-10`'s trench drains, and `S-16`'s vent plumes rise. |
| **S-10** | (5,10) | III · **Drained Trench & Bulkhead** | **Completable:** **vertical** `[WORD]`/`[IS]`/`_` flush against the W `WOOD` bulkhead's E face (so `_` touches `WOOD` within `1c`!) | `HOT` (3rd copy, E ledge) | Bedrock; **`360c` lava trench under a `16c` roof** (`0c` headroom; beats even `COYOTE 5 + DASH IS 4 ≈ 357c`) that drains up a roof flue at `≥+1` (full at `−1`, hanging at `0`); `WOOD` bulkhead closing the W doorway and the `D` hatch on the far side | **E**↔`S-09★`; **W**↔`S-11` (after the bulkhead); **D**↔`FL-4a` (after the bulkhead) | At `+1` the trench is a dry passage. Snap `HOT` → `WORD IS HOT` into the vertical frame right against the bulkhead so it burns directly. Pull `HOT` (available for `FL-4b`). At `0`/`−1` the trench blocks. Imported `LAVA IS SOLID` is an accepted alternative. |
| **S-11** | (4,10) | III · **The `CLIMB` Wall** | **Key lock:** `[DASH] [IS] _` (wall foot) | — | Bedrock; **`464c` single-sided sheer wall** spanning `S-11` (`y=254`) → `S-12` (`y=60`) (no opposing wall within `80c`; beats `~459c` non-`CLIMB` rise) | **E**↔`S-10`; **U**↔`S-12` (climb up, drop down) | `CLIMB` from `FL-2a` → `DASH IS CLIMB` (`DASH IS 4` = `400c` of climbing + `JUMP IS 2` = `~109c` → `~509c`, comfortably clearing `464c` without needing `JUMP IS UP`). *(Requires `SL-1a★`'s `3` from post-stall NE.)* |
| **S-12** | (4,9) | IV · **Wall Top & Lower Furnace Window** | **Completable:** `[LAVA] [IS] _` | `UP` (2nd copy, W shelf) | Bedrock; wall-top landing; **E grate** into the Furnace's SW lower chamber showing the crusher-lined lava lake and the underside of the suspended keyhole track above | **D**↔`S-11`; **U**↔`S-13` | West-side re-arm: `+1` for the arch if you arrive at `0`. With both `UP`s in, `+2` (quantises to `+1`). |
| **S-13** | (4,8) | IV · **Dock Door & Ferry Overlook** | **Completable:** `[WORD] [IS] _` (flush against the `WOOD` door) | **`HOT`** (4th copy, W shelf; Ferry raft & Core seal) | Bedrock; `WOOD` door sealing the `24c` crawlway E to the W dock (with viewing window into the Furnace's upper-west chamber showing the W dock staging lip, ferry frame, and keyhole tunnel) | **D**↔`S-12`; **U**↔`S-14`; **E**↔Furnace W dock (after the door burns) | Set carried `RIGHT` down, snap local `HOT` into `[WORD] [IS] _` flush against the `WOOD` door to burn it open, pull `HOT` onto the W dock's `Y=196` staging lip, then step `24c` W for `RIGHT`. `WOOD IS HOT` also opens the door. |
| **S-14** | (4,7) | IV · **Corner Stair & Ember Ice (optional)** | **Completable:** `[ICE] [HAS] _` | `LAVA` (W shelf) | Bedrock; stair `D`↔`S-13`, doorway E; **optional:** an ordinary `ICE` ceiling plug over a shallow water pool, below a sealed alcove | **D**↔`S-13`; **E**↔`S-15` | Optional `ICE HAS LAVA`: melt the plug (hot word or `DIG`). The released lava lands in the pool and cools into a `ROCK` step up to the alcove, which holds a view across the Arch Hall to the frames. If `ICE IS WATER` (NW seal) already melted the plug, the alcove's view is simply skipped. Nothing required ever depends on `ICE` in S. |
| **S-15 / S-16** | (5,7)–(6,7) | IV · **Triple-Vent Arch Hall** (one 2-screen room; `COLD` 2/2) | **Completable:** `[LAVA] [IS] _` ×2 (W alcove, frames 1–2) | `COLD` (W alcove niche) | Bedrock. Hall-local: W alcove (`16c` crawlway `Y=234..250`, floor lip **`X=140`**, `20c` overhang to `X=160`; mouth sealed by a grated stopper pushed out from inside); **solid `Y=254..270` crusher floor** sealing Arch Hall from the Furnace below; three recessed **`4c` nozzles** flush in the `Y=254` crusher floor at **`(160, 254)`**, **`(300, 254)`**, and **`(440, 254)`**; **parallel `36c`-clearance sloped bedrock ceiling** with **`16c` ceiling drain flues at `Y=0`** (`X=410`, `X=550`, `X=690`); cantilevered **E landing** at **`Y=30, X≥660`** (`520c × 220c`, sealing baseline `COYOTE 1 + JUMP IS 2 + DASH IS 4`). A **grated light-well** (`X≥712`) from the E landing straight down into the Crucible. The Crucible stopper stair arrives here. | **W**↔`S-14`; **E**↔`S-01` (from the E landing); **D**↔Crucible (stair, after the stopper) | **Triple-vent arch cast** (§2.8) at `+1`: `RIGHT` in frame 1, then `COLD` in frame 2 → three parallel permanent 45° `ROCK` ramps (`(160,254)→(384,30)`, `(300,254)→(524,30)`, `(440,254)→(664,30)`). From `S-01` the E landing is open from the first minute: you see the Crucible below and the frames across the hall. |

### 3.2 The Furnace (ring interior, 2×2 screens)

| ID | Grid | Role | Room Sentence(s) | Words & Homes | Matter & Objects | Exits | Rule States That Change It |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **FURNACE** (W dock · Ferry · Crucible) | (5,8)–(6,9) | IV · **The Ferry (Hera)** + **Seal Altar** | **Key lock:** `[WORD] [IS] _` (W dock wall, `Y=176..184`; takes `RIGHT`). **Key lock:** `[WOOD] [IS] _` (Crucible altar; takes `HOT`) | — | As §2.1: W dock apron (`Y=204`) + fixed staging lip (`X=48..64, Y=196`); `196c` approach (`X=64..260`); continuous `452c`-long hanging keyhole tunnel (`X=260..712, Y=144..220`, bore `Y=164..204`, **crusher-lined ceiling `Y=144..164`, roof top, AND floor rail `Y=204..220`**); floating Crucible (`X=712..960, Y=144..220`, floor `Y=196`, east backstop wall `X=760`, altar, stopper stair); crusher-lined lava lake at `Y=508..540` (`288c` below tunnel; independent of the engine; ceiling dome `Y=0..32` at `+1`) | **W**↔`S-13` (crawlway); **E**: Crucible → **U**↔`S-16` E landing (stair, after the stopper) | **Ferry:** `WORD IS FLOAT` + stand on `Y=204` apron facing E (`down + grab`) to place `HOT` flush on `Y=196` lip + hop onto `HOT` (`position.y=180`) and snap `RIGHT` dead-center into `Y_c=180`. **Seal:** `WOOD IS HOT` (§2.9). With `WORD IS RIGHT` left standing, any loose word dropped on the dock flies east. |

### 3.3 Side Loops (`FL-1..FL-4`, 9 screens)

| ID | Grid | Loop · Job | Room Sentence(s) | Words & Homes | Matter & Objects | Exits | Rule States That Change It |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **FL-1a★** | (8,8) | 1 · **Hidden Lava Engine** | **Standing:** `[LAVA] [IS] UP*` | `UP*` (slot; HP#2 key) | Bedrock; lava vault; **U grate** under `S-02`'s pit; W chute to `FL-1b` (open only at `0`: pooled lava blocks it at `−1`, the vent column at `+1`) | **W**→`FL-1b` (chute, `0`); **W**←`FL-1b` (ledge); **D**→`FL-1c`; **U**←`FL-1c` (steps, `≥+1`) | At `+1`, arrive from `FL-1c` and pull `UP*` → `0`. Drop into `FL-1b` carrying it (§2.5). |
| **FL-1b** | (7,8) | 1 · **Key loop `RIGHT` (HP#2)** | **Key lock:** `[WORD] [IS] _` (E ledge; takes `UP*`) | `RIGHT` (bottom of the W caged shaft; **unique**) | Bedrock; floor lava channel (full `−1`, hanging `0` — the `UP*` homing target — drains up at `≥+1`); W caged shaft (blocks the player, open at the top to the W altar); **altar ceiling `40c` above the altar floor** (within single-hop reach); **W-wall grate** looking straight into the Crucible | **E**→`FL-1a★` (raised ledge); **E**←`FL-1a★` (chute) | HP#2 (§2.5). The W grate is the third view of the Crucible (after `S-16` from above and `S-13`/`FL-3` from the sides): the word you are about to win is the Ferry's key. |
| **FL-1c** | (8,9) | 1 · **Sluice & Ripple Preview** | **Completable:** `[SPRING] [IS] _` | `LAVA` (E alcove) | Bedrock; dry walkway; floor lava sluice (visual engine-state indicator: full `−1`, hanging `0`, drained `+1`); background **overflow pipe** on the world's spring network; steps up to `FL-1a★` (open `≥+1`) | **E**↔`S-05`; **W**↔`FL-3`; **U**→`FL-1a★` (`≥+1`); **D**←`FL-1a★` | `SPRING IS LAVA` here turns the pipe into a glowing lava pour you can watch: the global ripple, previewed safely before `S-07` uses it for real. |
| **FL-2a** | (10,8) | 2 · **Key loop `CLIMB` (top)** | **Completable:** `[JUMP] [IS] _` | `CLIMB` (top shelf; **unique**) | Bedrock; top of the **`464c`** elevator shaft from `FL-2b` (`y=60`); ceiling stop beside the top shelf; **ceiling-height `y=0..40` doorway directly W** onto `S-04`'s high E ledge (`y=40`, ceiling flush), **sealed by a one-way stone stopper pushed W from inside `FL-2a`** (blocks Act I entry from `S-04`, while letting you toss `CLIMB` west before carrying `DOWN*` out cleanly in one elevator trip) | **D**↔`FL-2b` (ride up; drop down); **W**→`S-04` (after stopper) | `JUMP IS CLIMB` here gives S-before-NE players a climb (2 charges = 2 s) before `DASH` exists. Push stopper W, toss `CLIMB` W onto `S-04`'s high E ledge, and carry `DOWN*` out cleanly for HP#1, then bring `CLIMB` to `S-11` / `FL-4c` (`DASH IS CLIMB`). |
| **FL-2b** | (10,9) | 2 · **The Word Elevator** | **Completable:** `[WORD] [IS] _` (under a low-ceiling side alcove) | `UP` (3rd copy, by the frame) | Bedrock; W doorway curtain-gated (pours `−1`, open `0`/`+1`, hangs clear above doorway at `0`); floor of the `464c` shaft (`y=254`) beside a **low-ceiling alcove** over `[WORD] [IS] _` (so setting `DOWN*` down to pull `UP` doesn't send `DOWN*` shooting back up to `FL-2a`) | **W**↔`S-05` (`0`/`+1`); **U**↔`FL-2a` | With `FLOAT` standing: put a word on the floor (in Act II you are usually carrying `DOWN*`), stand on it, snap `UP` → ride to the top (§2.2). Without `FLOAT`, `UP` only makes words hang. Afterwards, set `DOWN*` under the low ceiling and pull `UP`. |
| **FL-3** | (7,9) | 3 · **Window Loop: the Furnace from below** | **Completable:** `[SPRING] [IS] _` | `SPRING` (2nd copy) | Bedrock; **W grate** into the Furnace's SE lower chamber looking up at the underside of the suspended keyhole tunnel and Crucible above the crusher-lined lake; **D stair** down to **`S-08`'s W ledge**, sealed by a stopper pushed up from `S-08` and propped by a recessed `WOOD` wedge behind a `4c` bedrock slit (untouchable by `16×16` hot words pre-stall, burned globally by `WOOD IS HOT`) | **E**↔`FL-1c`; **D**↔`S-08` W ledge (after stopper or `WOOD IS HOT`) | A pre-stall dead end that shows the Hera target. Post-stall it becomes the shortcut `S-08 (W ledge) ↔ FL-1c` — and stays guaranteed open on the Ferry-first return even if the player missed pushing the stopper in Act III. Its `SPRING IS SPRING` sits next to `FL-1c`'s `SPRING IS LAVA`: cause and undo side by side. |
| **FL-4a** | (5,11) | 4 · **Trial staging** | **Completable:** `[WORD] [IS] _` | `FLOAT` (3rd copy) | Bedrock; stair up to `S-10`; launch pier into `FL-4b` | **U**↔`S-10`; **E**↔`FL-4b` | Re-arm `FLOAT` for `FL-4b`'s post-burn pier crossing. |
| **FL-4b** | (6,11) | 4 · **Trial: Outrun a Burning Bridge** | **Key lock:** `[WORD] [IS] _` (flush against the `WOOD` bridge's W end; takes `HOT`) | — | Bedrock piers over a flame trench, decked by a continuous `WOOD` bridge linked to a `WOOD` gate at `FL-4c`'s entrance | **W**↔`FL-4a`; **E**↔`FL-4c` | Snap `S-10`'s `HOT` right against the deck's W end to ignite it, outrun the fire, and arrive as it burns the gate. All in one room, so Restart resets both. Post-`WOOD IS HOT`: piers plus hanging `FLOAT` words. |
| **FL-4c** | (7,11) | 4 · **Trial reward: Chimney Shortcut** | **Key lock:** `[DASH] [IS] _` (takes `CLIMB`) | — | Bedrock; **`464c`** single-sided chimney (`FL-4c y=254` → `S-08 y=60` upper arrival step; beats `~459c` non-`CLIMB` rise) up to `S-08`'s W ledge (`y=76`), with an overhang at the top that blocks descent | **W**↔`FL-4b`; **U**→`S-08` W ledge | Permanent one-way `CLIMB` shortcut from the trial back to the south arc (`JUMP IS 2 + DASH IS CLIMB ≈ 509c`). |

## 4. Loop Logic & Progression

### 4.1 Critical path

State in brackets: `[LAVA net · WORD rules standing]`.

1. **Act I: arrival (`S-01 → S-04`)** `[−1 · —]`.
   - Drop from `C-02` (`WATER IS UP` standing) and push the east-wall stopper (permanent stair home).
   - Walk W onto `S-16`'s E landing and **look down the light-well at the Crucible**, the floating island you will ride to. Across the chasm sit the arch frames.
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
   - `S-11`: `DASH IS CLIMB` (+ `JUMP IS 2`) up the `464c` wall → `S-12` → `S-13` (set `RIGHT` down, burn the dock door with `S-13`'s local `HOT`, stage `HOT` on the W dock's `Y=196` lip).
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
| **The Ferry (Hera)** | Floating Crucible altar, seen from `S-16` (Act I), `FL-3` (Act III), `FL-1b` (HP#2), `S-13` (Act IV) | `WORD IS FLOAT` + `WORD IS RIGHT` + **staging lip** (`HOT` set down on `Y=196` lip, `RIGHT` snapped by hand) | Ride a word sideways `648c` through the `452c` hanging keyhole tunnel onto a floating island | Crucible stair up to `S-16`'s E landing |
| **Arch** (`S-15 → S-16`) | Cantilevered E landing `220c` up, `520c` across from the alcove lip | `+1` + `LAVA IS RIGHT` + `LAVA IS COLD` together | Freeze three parallel 45° streams (`(160,254)→(384,30)`, `(300,254)→(524,30)`, `(440,254)→(664,30)`) under a `36c` sloped ceiling into permanent `ROCK` ramps | The permanent triple-ramp arcade (`S-15 ↔ S-01`) |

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

- **`LAVA`:** `+1` / `0` / `−1` / `+2` are all designed states (§0.2). The Ferry and Furnace are state-independent. `LAVA IS COLD` left on cools lava in every loaded room: S's own two `COLD`s lie past the stall (NW's `WL-2a` `COLD` can reach pre-stall S; `FL-2b`'s curtain hangs clear above the doorway at `0` so `S-05` stays escapable via `FL-2b → FL-2a → S-04` and recoverable via NE's `ROCK IS WEAK`), flagged by `S-08`'s gauge. Imported `LAVA IS SOLID` is accepted at `S-07`/`S-10` and cannot bypass the Ferry (crusher-lined lava lake + `452c` hanging keyhole tunnel with crusher rail) or the Twin-Vent Arch Hall (`Y=254` crusher floor + `36c` sloped ceiling; vertical freeze at `X=160` walls off the alcove).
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
   - Centre `C-07`: if visited while `SPRING IS LAVA` stands, the basin's new contents are lava. `LAVA IS COLD` cools it into `ROCK` at the spillway height (`y=144`), or restored water cools it the same way, so the NE crossing stays walkable at the same height.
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
   - `ROCK IS WEAK` / `ROCK IS SAND`: affect cooled-lava `ROCK` (`S-07` bridge, `S-15/S-16` ramps). Walking never crumbles `WEAK` rock. Note that while `ROCK IS SAND` stands, cooled-lava rock dissolves into sand (draining through `S-07`'s grate or off `S-15/S-16`'s ramps)—pull `NE-14★`'s `SAND` or re-seat `SL-3a`'s `ROCK*` to re-cast either from the renewable vent/spring.
   - `SAND IS UP/LEFT/SOLID`: `S-06` stays sealed until dug.
   - `DASH IS 4` + `CLIMB`: counted in §0.3.
- **Centre imports:** `JUMP IS 2`, `JUMP IS UP`, `COYOTE` (counted in §0.3). Portable `IS` (`CL-2b`) adds no S subject that can soft-lock.
- **Per room:**
   - Every room has a sentence, standing or completable.
   - Key locks are marked, and each takes a word the region places on the critical path.
   - Safe entrance markers: the W dock's is on the `Y=204` apron; the Crucible's is on its `Y=196` floor, beside the `X=760` backstop.
   - Restart restores each room, including the Arch Hall's matter after a wrong-order `COLD`.

## 6. Exact Word Copies & Homes (S Fire — 29 Screens)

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
| **Total** | **58** | **21** | **79 tiles across 29 screens** |
