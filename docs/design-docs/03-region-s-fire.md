# 03 — Region Design: S Fire (v15)

Gameplay design only (no worldbuilding, story, names, or tone). Follows `01-gdd.md`, `02-world.md`, and the shared contract in `03-region-centre.md` §0, with zero S-only rule exceptions. Marking: **(decided)** = locked by earlier docs; **(proposal)** = designer call open to director revision.

**What changed from v14:**

- **Bypass envelope (§0.3):** Added `CLIMB` (`DASH IS CLIMB` = `400c`, `JUMP IS CLIMB` = `200c`) to the envelope.
- **The Ferry (§2.1):** Removed the bespoke `120c` `FLOAT`-throw stop math (replaced by pure `FLOAT` mid-air release at jump height into a generous `48c` keyhole). Suspended both the baffle and the `280c`-wide Crucible `340c` above the lake and removed the return-tube roof, closing the `CLIMB` and `LAVA IS SOLID` bypasses without ad-hoc surface exceptions.
- **Ferry-first softlock (`S-08` / `FL-3`):** Placed `FL-3`'s stair landing on `S-08`'s west ledge and backed its stopper with a recessed `WOOD` wedge behind a `4c` slit—untouchable by `WORD IS HOT` pre-stall, but burned globally by `WOOD IS HOT` so Ferry-first players can always return even if they skipped pushing the stopper in Act III. Fixed `S-08`'s throw direction (`up-left`).
- **Arch Hall (§2.8 / §3.1):** Unified coordinates (`alcove lip X=390`, `56c` overhang to `X=446`, recessed vent nozzle at `X=446, Y=250`, cantilevered E landing at `X≥666, Y=30` — exact 45° hit) and opened the chasm beneath the span so `LAVA IS SOLID` + `CLIMB` cannot bypass it.
- **Logic & spec cleanup:** Removed HP#1's impossible off-screen-pause "long alternative" (§2.4) and Act II's premature `DOWN*` pull (§4.1); corrected `S-06`'s `JUMP IS DIG` note (§2.6); fixed `FL-1c`'s leftover homing-target text (§3.3); removed `S-11`'s non-functional `WORD IS UP` claim (§3.1); noted that `S-02`'s ceiling spring hovers on first arrival under `WATER IS UP`.

## 0. Rules This Region Relies On

### 0.1 Shared contract (decided unless marked)

| Rule | Source | Used by |
| --- | --- | --- |
| **Global sentences.** Every snapped sentence is true everywhere. Locality comes only from level design. | `01-gdd.md §1`, `02-world.md §2.8` | all |
| **Directions add as vectors with gravity (`−1`).** `X IS dir` on matter, `CRATE` or `WORD` means "falls that way, added to gravity". `X IS FLOAT` drops the gravity term, so only X's own direction sentences apply. | `01-gdd.md §3.4, §3.6` | engine, Ferry, Elevator, arch |
| **Word bodies.** Words are `16×8`, upright, indestructible, and live anywhere (resting, carried, flying). A loose word touching lava, buried, or sunk `≥32c` for several seconds fades home. A carried word goes home on death. Words snapped to an anchored word cannot move. | `01-gdd.md §3.1` | all |
| **One carry, but groups count as one.** The player holds one rigid piece. Two loose words touching end-to-end snap into a group (inert unless it reads as a sentence) and can be carried as that one piece. | `01-gdd.md §3.1` | Ferry luggage |
| **Restart** rewinds the current room's matter, words and sentences to how they were on entry. **Off-screen rooms pause** with no catch-up. Homing and rule-table updates are instant and global. | `01-gdd.md §5–§6` | all |
| **`X IS X`** blocks same-subject transforms (`SPRING IS SPRING` blocks `SPRING IS LAVA`). It does not block properties, temperature or chemistry. | `01-gdd.md §3.4`, `02-world.md §2.13` | `S-02` |
| **Chemistry.** `LAVA IS COLD` permanently cools lava in loaded rooms into real `ROCK` (subject to NE's `ROCK IS WEAK` / `ROCK IS SAND`). Water touching lava cools that lava into `ROCK`. `WOOD` burns on direct `HOT` contact or under global `WOOD IS HOT`. Ordinary `ICE` melts on `HOT` contact or under `ICE IS WATER`. | `01-gdd.md §3.6`, `02-world.md §5.4` | many |
| **Ride rule (proposal).** A moving body carries anything standing on it (the Celeste moving-platform carry). If a rider's head meets a solid, the body stops: riding never crushes. | general physics | Ferry, Elevator |
| **Body speed cap (proposal).** Word and crate bodies cap at `480c/s` (the player's run speed) in any direction, so a word "falling" sideways under `WORD IS RIGHT` moves at a readable, rideable pace. | general physics | Ferry, Elevator |
| **`WORD IS FLOAT` placement.** Under `WORD IS FLOAT`, gravity does not apply to words: releasing/dropping a word mid-air leaves it hanging right where released, and a thrown word slows to a stop after a short readable toss (or on contact). A hanging word is a solid `16×8` surface and counts as `GROUND`. | `01-gdd.md §3.6` | `S-08`, Ferry, HP#1 |

**Lava stays local (`02-world.md §5.4`).** Lava exists only in S and around the Core, so S's `LAVA` engine never touches NW, NE or Centre geometry until the finale.

### 0.2 The Lava Engine (net vertical state)

`FL-1a★ [LAVA] [IS] UP*` (`+1`) + `S-04 [LAVA] [IS] DOWN*` (`−1`) + gravity (`−1`) = **`−1`** at start.

| Net `LAVA` | How you get it | Behaviour |
| --- | --- | --- |
| `−1` pooling | start; `DOWN*` home | Lava pools and falls. `S-04` ceiling curtain covers the `D` shaft. `FL-2b` W curtain pours. `FL-1b` channel full. `S-05` plug drains if `S-05` is loaded. |
| `0` weightless | pull `DOWN*` | Lava hangs where it is. Vents and spouts stop at their mouths. `S-04` `D` and `FL-2b` W open. `FL-1a★` W chute opens. `FL-1b` channel hangs. |
| `+1` rising | `DOWN*` out + `S-09★` `UP` (or `S-12`'s `UP`) | Lava rises into ceiling domes and flues. Floor trenches drain dry. `FL-1c` U steps open. `S-16` vent plume shoots up the W cliff. |
| `+2` | both loose `UP`s in, `DOWN*` out | Same as `+1`, faster. No S room behaves differently from `+1`. |

`LAVA IS RIGHT` adds `(+1, 0)`: at `+1` lava streams at 45° up-right, at `−1` it pours at 45° down-right, at `0` it flows flat right. **The Furnace lake and the Ferry are deliberately independent of the engine state** (§2.1), so the Hera moment never depends on remembering which way lava is falling.

### 0.3 Bypass Envelope (the single rule for every gate)

Every rule-gated gap in S is sized against the strongest movement kit that can stand **at once** when the player is in S. A gap that only beats `JUMP IS 1` is not a gate.

| Kit piece | Source | Contribution |
| --- | --- | --- |
| `JUMP IS 2` | Centre `C-01` (`2` from `CL-1b`) | `144c` rise, `288c` level reach (`72c`/`144c` per charge) |
| `JUMP IS UP` | any loose Centre `UP` in any `[JUMP] [IS] _` | vertical charges, `100c` each, `≤24c` drift (`200c` with `JUMP IS 2`) |
| `COYOTE IS 1` | Centre `C-03` (anchored) | `48c` level air-walk (`144c` at `COYOTE 3` if `2` is moved off `JUMP`, leaving `JUMP IS 1`) |
| `DASH IS 4` | NE `NE-01` `1` + `SL-1a★` `3` | one `128c` dash per refill, any of 8 directions (diagonal = `90c × 90c`) |
| `DASH IS CLIMB` / `JUMP IS CLIMB` | S `FL-2a` (`CLIMB`) | cling to and move along any continuous solid surface for 1 s per charge (`400c` on `DASH IS 4`; `200c` on `JUMP IS 2`). Cannot cross open air; combined with `JUMP IS UP` (`200c`), reaches up to `600c` along a connected wall |
| `JUMP IS GLIDE` | NW `NW-08` | glide at `3:1`; cannot gain height |
| `JUMP NEEDS NOT GROUND`, `BLINK` | second layer | out of scope (post-game; second-layer breaks are intended) |

**Resulting gate sizes (proposal):**

| Gate type | Best bypass | S gate size |
| --- | --- | --- |
| Level gap, open air | `288 + 128 + 48 = 464c` | **`≥496c`**, or never level |
| Level gap under a `≤24c` roof (no jump) | `48 + 128 = 176c` | **`≥208c`** |
| Sheer rise (no climbable wall, or pre-`CLIMB`) | `200 + 128 = 328c` | **`≥340c`** (open air) / **`≥360c`** (shafts) |
| Climb-gated wall (`S-11`, `FL-4c`) | `328c` without `CLIMB` | `360c`–`400c` (designed to require `CLIMB`) |
| Non-climbable high target (Ferry, Arch) | `JUMP IS UP (200c)` + `CLIMB (400c)` along any connected wall | **No wall connecting floor/lava to the target** (suspended islands / cantilevered landings with `≥340c` open air beneath, and any outer-wall route `>400c` of continuous climb) |
| Diagonal target (rise ≈ run) | jump apex + diagonal dash ≈ `234c × 234c` | take-off from a `16c` crawlway whose roof overhangs the lip by **`56c`**, so coyote time runs out under the roof before a jump can fire (the `NW-08` trick). Best bypass is one mid-air charge plus a dash ≈ `162c` rise. |
| Pre-NE rooms (no `DASH` yet) | `336c` level, `200c` rise | post-NE sizes are used anyway, so the room stays sound once NE is done |

`LAVA IS SOLID` is legal if a player imports NW's `SOLID` (S holds **no** `SOLID`). It turns every lava surface into floor. Ordinary gates (`S-07`, `S-10`) accept it as a fair multiplicative alternative. **The Ferry, the Arch and the key loops remain out of reach even under `LAVA IS SOLID` + `CLIMB`**, measured with this same envelope.

## 1. Grid Footprint & Screen-Grid Map

`x = 4..10, y = 7..11`. **28 screens:** 16 main + 8 side + the **Furnace** (the ring interior, 2×2 screens). That is two more than `02-world.md §1`'s ≈26 proposal. The interior is playable because `02-world.md §2.2` asks for the interior to be part of the puzzle. Screen = **480×270 cells**.

```
           x=4         x=5         x=6          x=7         x=8         x=9         x=10
y=7        [S-14] ──── [S-15 ═══ S-16]  ────── [S-01] ═══ [S-02] ──── [S-03]       (solid)
             │           ┆ arch hall ┆▲stair    ▲ C-02                   ║boil
y=8        [S-13] ═══ ┌──FURNACE──┬─CRUCIBLE┐ [FL-1b] ◀═▶ [FL-1a★]    [S-04] ◀── [FL-2a]
             │        │ W dock ▶▶▶│▶▶ ferry ▶│              ▼  ▲         ▲▼  ▲        ▲ride
y=9        [S-12]     │   lava lake (2×2)    │ [FL-3]  ── [FL-1c] ─── [S-05] ═══ [FL-2b]
             ║400c    └──────────┴──────────┘   ║                        ║
y=10       [S-11] ═══ [S-10] ──── [S-09★] ──── [S-08] ═══ [S-07] ═══ [S-06]       (solid)
                         ║                       ▲
y=11       (solid)    [FL-4a] ═══ [FL-4b] ═══ [FL-4c]
```

**Map key:** `─`/`│` two-way; `▶ ◀ ▲ ▼` one-way; `═`/`║` gated (opens once, then two-way); `┆` viewing grate; `▶▶▶` the Ferry row (`WORD IS FLOAT` + `WORD IS RIGHT`); `ride` the `FL-2` word elevator.

- **Centre link (decided, `03-region-centre.md §6`):** `C-02 (7,6)`'s `WATER IS UP` shaft drops onto `S-01`'s arrival ledge (`x=330..370`). `S-01`'s **east-wall stair** has a stopper at its top under `C-02`. You push it from below on arrival, opening the permanent return route.
- **One-way legs:** `FL-2a → S-04` (overhung drop onto `S-04`'s high W ledge); `S-04 → S-05` (`D`, open at `0`/`+1`); `FL-1a★ → FL-1b` (chute, open at `0`); `FL-1b → FL-1a★` (raised ledge); `FL-1a★ → FL-1c` (drop); `FL-1c → FL-1a★` (steps, open at `≥+1`); `FL-4c → S-08` (`360c` `CLIMB` chimney); the Ferry itself (W dock → Crucible).
- **Shortcuts opened from the far side:** Crucible stair up to `S-16`'s E landing (stopper pushed up from the Crucible); `S-08 (W ledge) ↔ FL-3` stair (stopper pushed up from `S-08`'s W ledge, propped by a recessed `WOOD` wedge behind a `4c` slit so `WOOD IS HOT` also drops it open); `S-07`'s rock bridge; `S-16`'s `ROCK` ramp.

## 2. Multi-Room Contraptions

### 2.1 The Ferry: S Fire's Hera moment (Furnace + `S-16` + `S-13`)

**References.**

- **ALttP Turtle Rock:** the Cane of Somaria makes a platform on a marked track, and Link rides it across pits that are otherwise impassable.
- **Animal Well:** the player throws the Disc, jumps onto it, and rides it across water into a new area of the map.
- **Tower of Hera:** the big chest sits on an island in plain view, and the solution is decided by *where you start the move*. In Hera that move is a fall; here it is a ride.

**Seen from the first minute.** From `S-16`'s E landing, one screen west of the arrival room, a grated light-well looks straight down into the **Crucible**. It is a floating bedrock island hanging in the Furnace's upper-east chamber, holding S's seal altar `[WOOD] [IS] _`. Its only opening is a `48c`-tall **dock mouth** facing west across the Furnace's open lava lake. From `S-12`'s window and `FL-3`'s grate (Act III) you see the same floating island and the suspended mid-lake **baffle** with its glowing **lava rail** through the keyhole. No walkway, ledge, or floor-to-ceiling column connects the lake to either the baffle or the Crucible.

**Furnace geometry (local cells, `X 0..960`, `Y 0..540`, `Y=0` at the top of row `y=8`):**

| Element | Where | Notes |
| --- | --- | --- |
| **W dock** | `X 0..80` | Bedrock launch ledge at **`Y=192`** (entry crawlway from `S-13`, `24c` ceiling back inside the doorway, opening to full height on the dock apron `X 32..80`). A lower staging step sits at `Y=248`. |
| **Ferry frame** | W dock wall, `Y=116..124` | `[WORD] [IS] _` mounted flush with the keyhole row—just above standing reach from the `Y=192` apron, immediately signaling that you need to stand in mid-air at the keyhole row to snap it. |
| **Open gap** | `X 80..576` | **`496c`** of open air over the lake (envelope `464c`). |
| **Suspended baffle + keyhole** | `X 576..640`, **`Y 0..160`** | Hangs from the ceiling with **`340c` of open air** between its flat bottom (`Y=160`) and the lake (`Y=500`) — exceeding the `328c` sheer-rise envelope. **Keyhole** `Y=96..144` (`48c` tall: rider `16c` + raft `8c` + `24c` generous vertical tolerance). Its floor (`Y=144`) carries the glowing lava rail (`4c` trough fed by a sill spout; at `≥+1` it rises through a roof flue into the ceiling band, so the keyhole is clear in every state). |
| **Crucible (floating island)** | **`X 680..960`**, **`Y 0..160`** (screen `(6,8)`) | `280c` wide, hanging **`340c` above the lake** (`Y=500`). Dock mouth `Y=96..144` (`40c` east of the baffle). An `8c` **dock slot** under the floor lip (`Y=144`) catches the raft flush. Holds the `[WOOD] [IS] _` seal altar and a stopper stair up to `S-16`'s E landing. |
| **Lava lake** | `Y 500..540` | Spillway-fixed at `−1`. At `0` it hangs. At `+1` it rises into a `40c` ceiling band (`Y 0..40`), `56c` above the keyhole top. **The Ferry works in every engine state.** |

**The solve (Act IV):**

1. Arrive on the W dock apron (`Y=192`) from `S-13` with **`WORD IS FLOAT`** standing (from `S-05`), carrying **`RIGHT`** and **`HOT`** as one snapped pair (`01-gdd.md §3.1`; one rigid piece).
2. Split the pair. Carrying **`HOT`**, jump up beside the ferry frame (`72c` jump from `Y=192` reaches `Y=120`) and **release `HOT` in mid-air** at the rail's height (`Y=116..140` — any point in this `24c` window clears the `48c` keyhole). Under `WORD IS FLOAT`, `HOT` hangs right where you let go. `HOT` is both your raft and your luggage.
3. Land, pick up `RIGHT`, and jump onto the hanging `HOT` (`≤72c` rise, a single jump). You are now level with the ferry frame. Snap `RIGHT` in by hand: **`WORD IS RIGHT`**.
4. With `FLOAT` cancelling gravity, `HOT` "falls" east at the `480c/s` cap and carries you across `496c` of open air, through the keyhole along the rail, and into the Crucible's dock slot (≈1.5 s).
5. Step onto the Crucible floor and lift `HOT` out of the dock slot. Snap it into the altar: **`WOOD IS HOT`** burns the `CORE-1` seal and every `WOOD` in the world (§2.8).
6. Push the Crucible stopper and climb to `S-16`'s E landing. The island you looked down on in Act I is now your front door (the one-way shortcut, `02-world.md §2.4`).

**Why each wrong idea fails, and what failure costs:**

| Attempt | Result |
| --- | --- |
| Raft released too high (`Y<96`) or too low (`Y>144`) | Hits the baffle's upper face or sails under the baffle (`Y>160`) into the open drop. Hold Restart (Celeste-style, instant reset on the W dock apron with `HOT` and `RIGHT` in hand). |
| `WORD IS RIGHT` without `FLOAT` | `RIGHT + gravity` = 45° down-right: the raft slides off the dock into the lake and homes. |
| `RIGHT` snapped without riding (thrown into the frame) | Loose words on the dock fly east without you; riding is still required to cross `496c`. |
| Jump/dash/glide from the dock | `496c > 464c` envelope; glide cannot gain height. |
| `LAVA IS SOLID` + `CLIMB` from the lake (`Y=500`) | Neither the baffle nor the Crucible touches the lake (`340c > 328c` sheer-rise envelope to grab the bottom). Climbing the Furnace's east outer wall (`X=960`) plus the Crucible's `280c` underside requires at least `140c + 280c = 420c` of continuous climbing even after a `200c` `JUMP IS UP`—exceeding `DASH IS CLIMB`'s `400c` limit. |

**What you leave behind.** `RIGHT` stays snapped in the W-dock frame, so **`WORD IS RIGHT` stands globally** until you return for it. This is the region's "which rules do I leave standing" thought (`00-research.md §3.2b`, lesson 3). On the walk back, every loose word in every loaded room slides east until it meets a wall. `RIGHT` is needed again for the Apex, so the walk back is required. Arch-first players walk `S-16 → S-15 → S-14 → S-13` (4 rooms). Ferry-first players walk `S-01 → S-05 → FL-1c → FL-3 → S-08 (W ledge) → S-09★ → S-10 → S-11 → S-12 → S-13` (zero word-stepping required, because `FL-3` lands on `S-08`'s west ledge and `WOOD IS HOT` guarantees the `FL-3` hatch is open). Both orders are valid (§4.2).

### 2.2 The Word Elevator: teaching the ride first (`S-05` + `FL-2b` + `FL-2a`)

The Ferry only lands if the player already knows *words carry you*. `FL-2` teaches that, vertically, in Act II.

- `S-05` holds **`FLOAT`** (`WORD IS FLOAT`, the hub frame).
- `FL-2b` holds **`UP`** beside `[WORD] [IS] _`. With `FLOAT` standing, `WORD IS UP` = `+1`: loose words rise. **Without `FLOAT`, `UP + gravity = 0`: words hang weightless.** That contrast teaches vector maths on `WORD` before the Ferry depends on it.
- The two-screen shaft `FL-2b` floor → `FL-2a` top shelf is **`400c`** (envelope `328c` pre-`CLIMB`, and `CLIMB` is the reward at the top). Place any loose word on the floor, stand on it, snap `UP` by hand, and ride to the ceiling stop beside the top shelf (the ride rule: your head meets the ceiling, so the word stops; no crush).
- Claim **`CLIMB`** (unique). Drop W onto `S-04`'s high ledge. Walk `S-04 → S-05 → FL-2b` (2 rooms) to pull `UP`. Words that rose in `S-04` while `WORD IS UP` stood collect on that same high ledge, within reach.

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

- A **packed `SAND` drift** (powder) fills a boxed corridor floor-to-ceiling, `64c` thick, resting on a bedrock shelf (`Y=134`) `48c` above a lava trough.
- Because it fills the corridor against every wall, NE's `SAND IS UP` / `SAND IS LEFT` cannot open it.
- Carry `DIG` from NE and snap `DASH IS DIG` into `S-06`'s frame (an already-standing `DASH IS DIG` or `JUMP IS DIG` from NE also works—either way, `DIG` from NE is required).
- `DIG` removes powder cells regardless of `SAND IS SOLID` (proposal).

### 2.7 Spring Manifold & the Safe Ripple (`S-07`, `S-02`, `FL-1c`, Centre `C-07`)

1. `S-07`'s ceiling `SPRING` drains through a floor grate. Snap `SPRING IS LAVA`: the `208c` roofed basin (`24c` roof clearance; envelope `176c`) fills with lava to its spillway.
2. Snap `LAVA IS COLD`: a permanent `ROCK` bridge. Pull `COLD`.
3. Pull `LAVA` or leave it.

**No later room depends on it:**

- **Visible:** `FL-1c`'s overflow pipe glows while `SPRING IS LAVA` stands.
- **Safe for Centre:** with `SPRING IS LAVA` standing, `C-07`'s basin fills with lava when you visit it. Restoring water (pull `LAVA`, or snap `SPRING IS SPRING`) pours water onto that lava, which cools into `ROCK` at the same spillway height (`y=172`). Centre's NE crossing therefore works on rock, water, or ice.
- **The undo tool is found first:** `S-02` (Act I) holds `[SPRING] [IS] _` + `SPRING`. Snapping it there forms `SPRING IS SPRING` (Centre's `C-14`/`C-15` protection lesson). If it is still standing when the player reaches `S-07`, `SPRING IS LAVA` does not glow and the rules panel shows why.

### 2.8 Two-Frame Arch Cast (`S-15/S-16` Arch Hall, Act IV climax)

- **Take-off:** the W alcove is a `16c` crawlway (`Y=234..250`) whose floor ends at `X=390` and whose roof overhangs `56c` past the lip to **`X=446`**. Its mouth starts **sealed by a stone stopper with a viewing grate**, pushed out into the chasm only from inside. From the E landing you can see the frames, but no drop, jump or `GLIDE` can enter early.
- **Target:** the E landing is a **cantilevered bedrock pier** at **`Y=30, X≥666`** (`220c` higher and `276c` east of the alcove floor lip; best bypass past the `56c` roof overhang ≈ `162c` rise). Beneath `X=390..666` and under the cantilevered pier is an **open chasm** dropping into the Furnace's upper void—no walkable lava floor at `Y=250` and no east wall beneath the pier, so `LAVA IS SOLID` + `CLIMB` cannot reach the landing.
- **Vent:** a renewable **recessed vent nozzle** at **`X=446, Y=250`** (flush with the roof-overhang lip, over open chasm) fires straight up at `+1`.

1. Snap `RIGHT` into frame 1: `LAVA IS RIGHT` bends the `+1` plume to `(+1, +1)`, a 45° stream from `(446, 250)` straight to **`(666, 30)`** — flush with the E landing.
2. With `RIGHT` still in, snap `COLD` into frame 2: `LAVA IS COLD` freezes the live stream into a permanent 45° `ROCK` ramp.
3. Pull both. Hop across the `56c` lip onto the ramp base (easy with `COYOTE` or a single hop); the ramp is walkable both ways and closes the loop `S-15 ↔ S-01`.

**Wrong order:** `COLD` (or imported `LAVA IS SOLID`) without `RIGHT` freezes the vertical plume at `X=446` directly against the roof overhang, walling off the alcove mouth so you cannot step past it to climb its east face. Restart rewinds the room's matter; NE's `ROCK IS WEAK` / `SAND` also clears it.

### 2.9 Regional stakes of `WOOD IS HOT` (built in the Crucible)

Burns:

- `CORE-1` seal 3, and every Centre bridge and scaffold.
- `NE-09`'s barricade (if still standing).
- In S: `S-01`'s bulkhead remnant, `S-02`'s bridge, `S-10`'s bulkhead, `S-13`'s door, `FL-4b`'s deck and gate, and **`FL-3`'s recessed hatch wedge** (guaranteeing the `FL-3 ↔ S-08 W` shortcut is open for Ferry-first return).

Every S room stays traversable: bedrock stairs or piers sit under each `WOOD` element (§5.2).

### 2.10 Trial Loop: Outrun a Burning Bridge (`FL-4a` → `FL-4b` → `FL-4c`)

- `FL-4a` is a staging room (re-arm `FLOAT`).
- `FL-4b` holds both ignition and bridge in one room so Restart resets both.
- `FL-4c`'s chimney is `360c` (requires `CLIMB`), a permanent one-way shortcut up to `S-08`'s W ledge.

## 3. Room-by-Room Specification (28 Screens)

Notation as in Centre §3: `[WORD]` anchored; `WORD*` loose with a home slot (starts snapped); plain `WORD` loose on a ledge (home there); `_` empty anchored slot. **Key lock** marks a frame meant to take a key word carried from elsewhere (`01-gdd.md §3.1`). Every other room completes from its own words.

### 3.1 Main Loop (`S-01..S-16`)

| ID | Grid | Act · Role | Room Sentence(s) | Words & Homes | Matter & Objects | Exits | Rule States That Change It |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **S-01** | (7,7) | I · **Arrival & the Burning Sentence** | **Completable:** `[WORD] [IS] _`, anchored *inside* the `WOOD` bulkhead that fills the E doorway | `HOT` (W niche) | Bedrock; arrival ledge `x=330..370, y=90` under `C-02`'s shaft; **east-wall stair** to `C-02`, sealed at the top by a stopper pushed up from this room; `≤56c` steps W up to `S-16`'s E landing | **U**↔`C-02` (shaft drop; stair once the stopper is pushed); **W**↔`S-16` E landing (always open); **E**↔`S-02` (after the bulkhead burns) | Snap `HOT` → **`WORD IS HOT`**: the sentence's own words are now hot, so the bulkhead burns away around them. The anchored frame stays, hanging in the empty doorway. Pull `HOT` and carry it on (`S-03`, or NE). |
| **S-02** | (8,7) | I · **Engine Overlook & the Undo Tool** | **Completable:** `[SPRING] [IS] _` | `SPRING` (E ledge) | Bedrock; `160c` dry pit spanned by a `WOOD` bridge, with bedrock stairs in and out of the pit; **pit-floor grate** looking down on `FL-1a★`'s `[LAVA] [IS] UP*`; a small ceiling water `SPRING` (emits a **hovering bead of water** at its mouth on first arrival because `WATER IS UP` is still active from `C-02`, visibly dripping into the pit once `WATER IS UP` is pulled) | **W**↔`S-01`; **E**↔`S-03` | `SPRING IS SPRING` = protection (Centre `C-14`/`C-15` lesson): while it stands, `SPRING IS LAVA` anywhere does not glow. It is the undo tool for §2.7's ripple. Hot words or `WOOD IS HOT` burn the bridge; the pit stairs remain. |
| **S-03** | (9,7) | I · **The Boiler** (`HOT` for NE) | **Completable:** `[WATER] [IS] _` | `HOT` (N pedestal; the S→NE carry) | Bedrock; water U-trap sealing the `D` shaft | **W**↔`S-02`; **D**↔`S-04` (after the trap boils) | `WATER IS HOT` boils the trap dry, permanently. Off-screen NW and Centre are paused, so nothing else boils. Pull `HOT` for NE's `CRATE IS _`. If imported `WATER IS COLD` froze the trap: melt it (`ICE IS WATER`, a hot word, or `DIG`), then boil. |
| **S-04** | (9,8) | I · **Lava Counterweight** | **Standing:** `[LAVA] [IS] DOWN*` | `DOWN*` (slot) | Bedrock; ceiling lava curtain over the `D` shaft (closed at `−1`); **high W ledge** (`y=40`) receiving `FL-2a`'s drop, where words that rose under `WORD IS UP` collect; one-way dry stair arriving from `S-05` | **U**↔`S-03`; **D**→`S-05` (open `0`/`+1`); **U**←`S-05` (stair); **←**`FL-2a` (drop onto the high ledge) | Pull `DOWN*` → `0` (pings `LAVA IS UP — ???`). The curtain hangs and `D` opens. |
| **S-05** | (9,9) | II · **Hanging Magma (HP#1) & `FLOAT` Hub** | **Completable:** `[WORD] [IS] _` | `FLOAT` (W wall shelf) | Bedrock; plug hanging in the drain throat over an open flue; dry stair up to `S-04` that starts **below** the plug (opens once the plug drains); E doorway curtain-gated | **U**→`S-04` (after drain); **E**↔`FL-2b` (open `0`/`+1`); **W**↔`FL-1c`; **D**↔`S-06` (after drain) | HP#1 (§2.4). `WORD IS FLOAT` is the region's hub rule: leave it standing for `FL-2`, `S-08`, `FL-1b` and the Ferry. |
| **S-06** | (9,10) | II · **Mid-Region Stall** (decided carry) | **Key lock:** `[DASH] [IS] _` | — | Boxed corridor completely filled by a `64c` packed `SAND` drift on a bedrock shelf (`y=134`) `48c` above a lava trough | **U**↔`S-05`; **W**↔`S-07` (after boring) | Carried `DIG` → `DASH IS DIG` (or standing `DASH IS DIG` / `JUMP IS DIG` from NE) bores W (§2.6). |
| **S-07** | (8,10) | III · **Spring Manifold** (`COLD` 1/2) | **Completable:** `[SPRING] [IS] _`; **Completable:** `[LAVA] [IS] _` | `LAVA` (E pedestal); `COLD` (E pedestal) | Bedrock; **`208c` basin under a `24c` roof**; ceiling `SPRING` draining through a floor grate | **E**↔`S-06`; **W**↔`S-08` (across the cooled bridge) | `SPRING IS LAVA` fills the basin, `LAVA IS COLD` casts a permanent `ROCK` bridge, then pull `COLD` (§2.7). Imported `LAVA IS SOLID` is an accepted alternative. Leaving `COLD` in freezes lava in every room you load (`S-08`'s gauge warns you one room later). |
| **S-08** | (7,10) | III · **Float Step & Ember Gauge** | **Completable:** `[WORD] [IS] _` | `FLOAT` (2nd copy, E shelf) | Bedrock; non-blocking lava **gauge** trough at the E entry (turns grey `ROCK` if `LAVA IS COLD` was left on); W exit ledge **`200c` up and `300c` across** a lava pit with a `48c` bedrock overhang on the W ledge lip (prevents `CLIMB` from the pit); **`FL-3` stair landing on the W ledge** (stopper pushed up from here, or dropped by `WOOD IS HOT` burning its recessed wedge); arrival point of `FL-4c`'s chimney on the W ledge | **E**↔`S-07`; **W**↔`S-09★` (up via the `FLOAT` step; drop back down); **U**↔`FL-3` (from the **W ledge**, after stopper/burn); **←**`FL-4c` (one-way climb to W ledge) | With `FLOAT` standing, toss or release any word **up-left** over the pit (`(−85, −85)` from the E lip), jump onto it, then jump and dash to the W ledge. Without `FLOAT`, the word arcs into the pit and homes. Landing `FL-3`'s stair on the W ledge ensures a Ferry-first player returning under `WORD IS RIGHT` walks `FL-3 → S-08 W ledge → S-09★` without needing the E→W jump. |
| **S-09★** | (6,10) | III · **Far-Side Switch** (`+1`) | **Completable:** `[LAVA] [IS] _` | `UP` (E shelf) | Bedrock; **ceiling grate** into the Furnace's SE screen showing the lake, the suspended baffle and the floating Crucible (at `+1` the whole lake visibly hangs from the ceiling) | **E**↔`S-08`; **W**↔`S-10` | Snapping `UP` while `S-04`'s `DOWN*` is still home gives `0` (lava hangs, revealing `DOWN*` is still opposing `UP`). Pop up via `FL-3 → FL-1c → S-05 → S-04` to pull `DOWN*` → net **`+1`**: `FL-1c`'s steps open, `FL-1b`'s channel can drain, `S-10`'s trench drains, and `S-16`'s vent plume rises. |
| **S-10** | (5,10) | III · **Drained Trench & Bulkhead** | **Completable:** `[WORD] [IS] _` | `HOT` (3rd copy, E ledge) | Bedrock; **`208c` lava trench under a `24c` roof** that drains up a roof flue at `≥+1` (full at `−1`, hanging at `0`); `WOOD` bulkhead closing the W doorway and the `D` hatch on the far side | **E**↔`S-09★`; **W**↔`S-11` (after the bulkhead); **D**↔`FL-4a` (after the bulkhead) | At `+1` the trench is a dry passage. Snap `HOT` → `WORD IS HOT`, touch the bulkhead with any word, and it burns. Pull `HOT` and pair it with `RIGHT` for the Ferry. At `0`/`−1` the trench blocks. Imported `LAVA IS SOLID` is an accepted alternative. |
| **S-11** | (4,10) | III · **The `CLIMB` Wall** | **Key lock:** `[DASH] [IS] _` (wall foot) | — | Bedrock; **`400c` single-sided sheer wall** spanning `S-11 → S-12` (no opposing wall within `80c`) | **E**↔`S-10`; **U**↔`S-12` (climb up, drop down) | `CLIMB` from `FL-2a` → `DASH IS CLIMB` (`DASH IS 4` = 4 s = `400c` of climbing), or `JUMP IS CLIMB` paired with `JUMP IS UP`. |
| **S-12** | (4,9) | IV · **Wall Top & West Window** | **Completable:** `[LAVA] [IS] _` | `UP` (2nd copy, W shelf) | Bedrock; wall-top landing; **E grate** into the Furnace's SW screen: the lake, the W dock apron, the elevated ferry frame, and the floating baffle/Crucible | **D**↔`S-11`; **U**↔`S-13` | West-side re-arm: `+1` for the arch if you arrive at `0`. With both `UP`s in, `+2` (behaves like `+1`). |
| **S-13** | (4,8) | IV · **Dock Door** | **Key lock:** `[WORD] [IS] _` (takes `HOT`) | — | Bedrock; `WOOD` door sealing the `24c` crawlway E to the W dock | **D**↔`S-12`; **U**↔`S-14`; **E**↔Furnace W dock (after the door burns) | Snap the carried `HOT` → `WORD IS HOT`, touch the door with `RIGHT`, and it burns. Pull `HOT` and re-pair. `WOOD IS HOT` (built after the Ferry) also opens it. |
| **S-14** | (4,7) | IV · **Corner Stair & Ember Ice (optional)** | **Completable:** `[ICE] [HAS] _` | `LAVA` (W shelf) | Bedrock; stair `D`↔`S-13`, doorway E; **optional:** an ordinary `ICE` ceiling plug over a shallow water pool, below a sealed alcove | **D**↔`S-13`; **E**↔`S-15` | Optional `ICE HAS LAVA`: melt the plug (hot word or `DIG`). The released lava lands in the pool and cools into a `ROCK` step up to the alcove, which holds a view across the Arch Hall to the frames. If `ICE IS WATER` (NW seal) already melted the plug, the alcove's view is simply skipped. Nothing required ever depends on `ICE` in S. |
| **S-15 / S-16** | (5,7)–(6,7) | IV · **Arch Hall** (one 2-screen room; `COLD` 2/2) | **Completable:** `[LAVA] [IS] _` ×2 (W alcove, frames 1–2) | `COLD` (W alcove niche) | Bedrock. Hall-local: W alcove (`16c` crawlway `Y=234..250`, floor lip `X=390`, roof overhang `56c` to `X=446`; mouth sealed by a grated stopper pushed out from inside); recessed **vent nozzle** at **`X=446, Y=250`** over an open chasm dropping toward the Furnace; cantilevered **E landing** at **`Y=30, X≥666`** (no wall beneath it). A **grated light-well** from the E landing straight down into the Crucible. The Crucible stopper stair arrives here. | **W**↔`S-14`; **E**↔`S-01` (from the E landing); **D**↔Crucible (stair, after the stopper) | **Arch cast** (§2.8) at `+1`: `RIGHT` in frame 1, then `COLD` in frame 2 → permanent 45° `ROCK` ramp from `(446, 250)` to `(666, 30)`. From `S-01` the E landing is open from the first minute: you see the Crucible below and the frames across the chasm. |

### 3.2 The Furnace (ring interior, 2×2 screens)

| ID | Grid | Role | Room Sentence(s) | Words & Homes | Matter & Objects | Exits | Rule States That Change It |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **FURNACE** (W dock · Ferry · Crucible) | (5,8)–(6,9) | IV · **The Ferry (Hera)** + **Seal Altar** | **Key lock:** `[WORD] [IS] _` (W dock wall, `Y=116..124`; takes `RIGHT`). **Key lock:** `[WOOD] [IS] _` (Crucible altar; takes `HOT`) | — | As §2.1: W dock apron (`Y=192`); `496c` open-air gap; suspended baffle (`X=576..640, Y=0..160`, `48c` keyhole `Y=96..144` with glowing lava rail); floating Crucible (`X=680..960, Y=0..160`, dock slot, altar, stopper stair); lava lake at `Y=500` (`340c` below both baffle and Crucible; independent of the engine; ceiling band at `+1`) | **W**↔`S-13` (crawlway); **E**: Crucible → **U**↔`S-16` E landing (stair, after the stopper) | **Ferry:** `WORD IS FLOAT` + release `HOT` mid-jump at the keyhole rail height + jump onto `HOT` and snap `RIGHT` by hand. **Seal:** `WOOD IS HOT` (§2.9). With `WORD IS RIGHT` left standing, any loose word dropped on the dock flies east. |

### 3.3 Side Loops (`FL-1..FL-4`, 8 screens)

| ID | Grid | Loop · Job | Room Sentence(s) | Words & Homes | Matter & Objects | Exits | Rule States That Change It |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **FL-1a★** | (8,8) | 1 · **Hidden Lava Engine** | **Standing:** `[LAVA] [IS] UP*` | `UP*` (slot; HP#2 key) | Bedrock; lava vault; **U grate** under `S-02`'s pit; W chute to `FL-1b` (open only at `0`: pooled lava blocks it at `−1`, the vent column at `+1`) | **W**→`FL-1b` (chute, `0`); **W**←`FL-1b` (ledge); **D**→`FL-1c`; **U**←`FL-1c` (steps, `≥+1`) | At `+1`, arrive from `FL-1c` and pull `UP*` → `0`. Drop into `FL-1b` carrying it (§2.5). |
| **FL-1b** | (7,8) | 1 · **Key loop `RIGHT` (HP#2)** | **Key lock:** `[WORD] [IS] _` (E ledge; takes `UP*`) | `RIGHT` (bottom of the W caged shaft; **unique**) | Bedrock; floor lava channel (full `−1`, hanging `0` — the `UP*` homing target — drains up at `≥+1`); W caged shaft (blocks the player, open at the top to the W altar); **altar ceiling `40c` above the altar floor**; **W-wall grate** looking straight into the Crucible | **E**→`FL-1a★` (raised ledge); **E**←`FL-1a★` (chute) | HP#2 (§2.5). The W grate is the third view of the Crucible (after `S-16` from above and `S-09★`/`FL-3` from below): the word you are about to win is the Ferry's key. |
| **FL-1c** | (8,9) | 1 · **Sluice & Ripple Preview** | **Completable:** `[SPRING] [IS] _` | `LAVA` (E alcove) | Bedrock; dry walkway; floor lava sluice (visual engine-state indicator: full `−1`, hanging `0`, drained `+1`); background **overflow pipe** on the world's spring network; steps up to `FL-1a★` (open `≥+1`) | **E**↔`S-05`; **W**↔`FL-3`; **U**→`FL-1a★` (`≥+1`); **D**←`FL-1a★` | `SPRING IS LAVA` here turns the pipe into a glowing lava pour you can watch: the global ripple, previewed safely before `S-07` uses it for real. |
| **FL-2a** | (10,8) | 2 · **Key loop `CLIMB` (top)** | **Completable:** `[JUMP] [IS] _` | `CLIMB` (top shelf; **unique**) | Bedrock; top of the **`400c`** elevator shaft from `FL-2b`; ceiling stop beside the top shelf; overhung one-way drop W onto `S-04`'s high ledge | **D**↔`FL-2b` (ride up; drop down); **W**→`S-04` | `JUMP IS CLIMB` here gives S-before-NE players a climb (2 charges = 2 s) before `DASH` exists. Carry `CLIMB` out for `S-11` / `FL-4c` (`DASH IS CLIMB`). |
| **FL-2b** | (10,9) | 2 · **The Word Elevator** | **Completable:** `[WORD] [IS] _` | `UP` (3rd copy, by the frame) | Bedrock; W doorway curtain-gated (pours `−1`, open `0`/`+1`); floor of the `400c` shaft | **W**↔`S-05` (`0`/`+1`); **U**↔`FL-2a` | With `FLOAT` standing: put a word on the floor (in Act II you are usually carrying `DOWN*`), stand on it, snap `UP` → ride to the top (§2.2). Without `FLOAT`, `UP` only makes words hang. Afterwards, pull `UP` here. |
| **FL-3** | (7,9) | 3 · **Window Loop: the Furnace from below** | **Completable:** `[SPRING] [IS] _` | `SPRING` (2nd copy) | Bedrock; **W grate** into the Furnace's SE screen: the lake, the suspended baffle's glowing rail, and the floating Crucible's dock mouth from below; **D stair** down to **`S-08`'s W ledge**, sealed by a stopper pushed up from `S-08` and propped by a recessed `WOOD` wedge behind a `4c` bedrock slit (untouchable by `16×8` hot words pre-stall, burned globally by `WOOD IS HOT`) | **E**↔`FL-1c`; **D**↔`S-08` W ledge (after stopper or `WOOD IS HOT`) | A pre-stall dead end that shows the Hera target. Post-stall it becomes the shortcut `S-08 (W ledge) ↔ FL-1c` — and stays guaranteed open on the Ferry-first return even if the player missed pushing the stopper in Act III. Its `SPRING IS SPRING` sits next to `FL-1c`'s `SPRING IS LAVA`: cause and undo side by side. *(`02-world.md §5.4` asks this loop to see the Core's underside. The S ring sits three screens below the Core, with Centre rooms in between, so that sightline cannot be built; flagged for the director.)* |
| **FL-4a** | (5,11) | 4 · **Trial staging** | **Completable:** `[WORD] [IS] _` | `FLOAT` (3rd copy) | Bedrock; stair up to `S-10`; launch pier into `FL-4b` | **U**↔`S-10`; **E**↔`FL-4b` | Re-arm `FLOAT` for `FL-4b`'s post-burn pier crossing. |
| **FL-4b** | (6,11) | 4 · **Trial: Outrun a Burning Bridge** | **Key lock:** `[WORD] [IS] _` (takes `HOT`) | — | Bedrock piers over a flame trench, decked by a continuous `WOOD` bridge linked to a `WOOD` gate at `FL-4c`'s entrance | **W**↔`FL-4a`; **E**↔`FL-4c` | Ignite the deck's W end, outrun the fire, and arrive as it burns the gate. All in one room, so Restart resets both. Post-`WOOD IS HOT`: piers plus hanging `FLOAT` words. |
| **FL-4c** | (7,11) | 4 · **Trial reward: Chimney Shortcut** | **Key lock:** `[DASH] [IS] _` (takes `CLIMB`) | — | Bedrock; **`360c`** single-sided chimney (envelope `328c`) up to `S-08`'s W ledge, with an overhang at the top that blocks descent | **W**↔`FL-4b`; **U**→`S-08` W ledge | Permanent one-way `CLIMB` shortcut from the trial back to the south arc. |

## 4. Loop Logic & Progression

### 4.1 Critical path

State in brackets: `[LAVA net · WORD rules standing]`.

1. **Act I: arrival (`S-01 → S-04`)** `[−1 · —]`.
   - Drop from `C-02` (`WATER IS UP` standing) and push the east-wall stopper (permanent stair home).
   - Walk W onto `S-16`'s E landing and **look down the light-well at the Crucible**, the floating island you will ride to. Across the chasm sit the arch frames.
   - Back in `S-01`, snap `HOT`: the bulkhead burns around its own sentence. Pull `HOT`.
   - `S-02`: see the engine through the pit grate; see the hovering water bead at the ceiling spring; meet `SPRING IS SPRING`.
   - `S-03`: `WATER IS HOT` boils the trap. Pull `HOT` (for NE).
   - `S-04`: pull `DOWN*` → `0`.
2. **Act II: magma, elevator, stall (`S-05`, `FL-2`, `S-06`)** `[0 → −1 · FLOAT]`.
   - In `S-05`, snap `FLOAT`.
   - `FL-2b`: stand on `DOWN*`, snap `UP`, ride `400c` to `CLIMB`. Drop to `S-04`'s high ledge, return to pull `UP`.
   - **HP#1:** throw `DOWN*` into `S-05`'s hanging plug. It homes → `−1`, the plug drains, and both `S-06` and the dry stair back to `S-04` open.
   - `S-06` stalls on `DASH IS _`. With NE's `DIG`, bore W. (S-before-NE players stop here, carry `HOT` to NE, and come back.)
3. **Act III: the south arc (`S-07 → S-10`, `FL-1`, `FL-3`)** `[−1 → 0 → +1 · FLOAT]`.
   - `S-07`: `SPRING IS LAVA` + `LAVA IS COLD` → `ROCK` bridge. Pull `COLD`; pull `LAVA` or leave it.
   - `S-08`: `FLOAT` step (up-left) to the W ledge. Push the `FL-3` stopper open.
   - `S-09★`: snap `UP`. Because `DOWN*` homed during HP#1, net lava reaches `0` (lava hangs instead of rising, and `S-10`'s trench stays blocked). Checking the grate/rule book shows `S-04`'s `DOWN*` opposing `UP`.
   - Pop back via the newly opened shortcut **`FL-3 → FL-1c → S-05 → S-04`** (using `S-05`'s drained stair) and pull `DOWN*` → immediately **`+1`**.
   - Drop back through `S-05 → FL-1c` (steps now open at `+1`) → `FL-1a★`, pull `UP*` → `FL-1b` **HP#2** → **`RIGHT`**.
   - Return via `FL-3 → S-08 (W ledge) → S-09★` to `S-10`: the trench has drained at `+1`. Snap `HOT`, burn the bulkhead, pull `HOT`. Pair `RIGHT` + `HOT`.
4. **Act IV: west wall, Ferry or Arch (`S-11 → Furnace` and `S-13 → Arch Hall`)** `[+1 · FLOAT]`.
   - `S-11`: `DASH IS CLIMB` up the `400c` wall → `S-12` (west window; the elevated ferry frame) → `S-13` (burn the dock door).
   - Then, in **either order**:
      - **Arch first:** `S-14 → Arch Hall`. Cast the ramp (`RIGHT` + `COLD`), pull both; the ring is closed to `S-01`. Walk back W (`S-16 → S-15 → S-14 → S-13`) to the W dock.
      - **Ferry first:** straight from `S-13` into the W dock.
   - **The Ferry** (§2.1) → Crucible → **`WOOD IS HOT`** (Core seal 3) → push the Crucible stopper up to `S-16`'s E landing → `S-01`.
5. **Afterwards:** fetch `RIGHT` from the W dock (`WORD IS RIGHT` has been standing).
   - **Arch-first:** 4 rooms (`S-16 → S-15 → S-14 → S-13 → W dock`).
   - **Ferry-first:** `S-01 → S-02 → S-03 → S-04 → S-05 → FL-1c → FL-3 → S-08 (W ledge) → S-09★ → S-10 → S-11 → S-12 → S-13 → W dock` (no word-stepping needed; `FL-3` lands on `S-08`'s W ledge and `WOOD IS HOT` guarantees its hatch is open), then cast the arch on the way back.
   - Carry `RIGHT` home through `S-01`'s stair to `C-02` for the Apex.

### 4.2 Route choices (the anti-Turtle-Rock clause, `00-research.md §3.3`)

- **S before NE or after:** pre-stall S (Acts I–II, including `CLIMB` and `FLOAT`) needs no NE word. NE's stall needs `HOT`, which S hands over in Act I.
- **Ferry vs Arch:** either order works. The Arch closes the ring early and shortens the `RIGHT` retrieval. The Ferry reaches the seal sooner.
- **Engine state on arrival in Act IV:** `+1` is expected (the Arch needs it). Arriving at `0` is fixed on the spot with `S-12`'s `UP`.
- **Lava rules you leave standing:** `S-08`'s gauge flags a left-on `COLD`; `FL-1c`'s pipe flags a left-on `SPRING IS LAVA`; `S-04`'s high ledge collects words risen by a left-on `WORD IS UP`.

### 4.3 Crossings & signature transitions

| Crossing | Visible-but-unreachable target | Rule set | Spatial mechanism | Shortcut afterwards |
| --- | --- | --- | --- | --- |
| **Centre → S** (decided) | `S-01` ledge `x=330..370` seen down `C-02`'s shaft | `WATER IS UP` (NW) | Fall straight down the emptied shaft | `S-01` east-wall stair to `C-02` |
| **Elevator** (`FL-2b → FL-2a`) | `CLIMB` on a shelf `400c` up | `WORD IS FLOAT` + `WORD IS UP` | Ride a word straight up | One-way drop to `S-04`'s high ledge |
| **The Ferry (Hera)** | Floating Crucible altar, seen from `S-16` (Act I), `FL-3`/`S-09★` (Act III), `FL-1b` (HP#2) | `WORD IS FLOAT` + `WORD IS RIGHT` + **launch height** (`HOT` released mid-jump at the keyhole rail) | Ride a word sideways through a `48c` keyhole onto a floating island | Crucible stair up to `S-16`'s E landing |
| **Arch** (`S-15 → S-16`) | Cantilevered E landing `220c` up, `276c` across from the alcove lip | `+1` + `LAVA IS RIGHT` + `LAVA IS COLD` together | Freeze the 45° stream `(446, 250) → (666, 30)` into a permanent `ROCK` ramp | The permanent ramp (`S-15 ↔ S-01`) |

## 5. Home Puzzles, Destruction Gates & Audits

### 5.1 Home puzzles (`02-world.md §2.9`: at least two)

1. **HP#1, Hanging Magma** (`S-04 → S-05`), §2.4: throw `DOWN*` into the hanging plug → it homes → `−1` drains the plug while `S-05` is loaded.
2. **HP#2, Two-Noun Levitation** (`FL-1a★ → FL-1b`), §2.5: one `UP*` moves `LAVA → WORD → LAVA`.

### 5.2 Destruction gates

| Room | Material | Process | Opens | Safe globally? |
| --- | --- | --- | --- | --- |
| `S-01` | `WOOD` bulkhead | `WORD IS HOT` (its own frame) | E to `S-02` | Yes; `WOOD IS HOT` also burns it |
| `S-02` | `WOOD` bridge | hot words / `WOOD IS HOT` | lower pit view | Yes; pit stairs |
| `S-03` | water U-trap | `WATER IS HOT` | `D` to `S-04` | Yes; NW/Centre paused. The trap is a closed bend, so imported `WATER IS UP` cannot float it out |
| `S-06` | packed `SAND` drift | `DASH IS DIG` / `JUMP IS DIG` | W to `S-07` | Yes; fills the corridor, so sand directions cannot open it |
| `S-10` | `WOOD` bulkhead | `WORD IS HOT` / `WOOD IS HOT` | W to `S-11`, `D` to `FL-4a` | Yes |
| `S-13` | `WOOD` door | `WORD IS HOT` / `WOOD IS HOT` | E to the W dock | Yes |
| `S-14` (opt.) | `ICE` plug | hot word / `DIG` (+ `ICE HAS LAVA`) | optional alcove | Yes; optional, so `ICE IS WATER` costs nothing |
| `FL-3` | recessed `WOOD` wedge | stopper from `S-08` W / `WOOD IS HOT` | `FL-3 ↔ S-08 W` | Yes; `4c` slit blocks `WORD IS HOT` pre-stall |
| `FL-4b` | `WOOD` deck + gate | fire race / `WOOD IS HOT` | `FL-4c` | Yes; piers + `FLOAT` |
| Crucible | `CORE-1` seal 3 (remote) | `WOOD IS HOT` | Core | Yes; every S `WOOD` has bedrock under it |

### 5.3 Per-noun audit (`02-world.md §8`)

- **`LAVA`:** `+1` / `0` / `−1` / `+2` are all designed states (§0.2). The Ferry and Furnace are state-independent. `LAVA IS COLD` left on cools lava in every loaded room: post-NE only (both `COLD`s lie past the stall), cleared by `ROCK IS WEAK` / `SAND`, flagged by `S-08`'s gauge. Imported `LAVA IS SOLID` is accepted at `S-07`/`S-10` and cannot bypass the Ferry (floating islands `340c` above the lake, `280c` Crucible underside) or the Arch Hall (open chasm beneath the span and cantilevered E landing; vertical freeze walls off the alcove).
- **`WORD` (S's object noun):**
   - `FLOAT` and `UP` can both stand globally. Rising words collect on reachable ceilings or ledges in every S room with loose words (`S-04` by design). Restart returns room-native words.
   - **`WORD IS RIGHT` standing after the Ferry:** loose words slide east to the nearest wall.
      - Every S room's east wall at loose-word height is a reachable floor corner, never a grate pocket.
      - Words that reach a doorway stop at the door frame lip (`4c` sills on every S doorway).
      - Ferry-first return routes through `FL-3 → S-08 W ledge → S-09★ → S-10 → S-11 → S-13 → W dock`, requiring zero floating word steps.
      - Outside S, Restart in the current room returns its native words.
   - `WORD IS HOT` burns only on contact. No S `ICE` is required (`ICE IS WATER`-safe).
- **`SPRING`:**
   - `SPRING IS LAVA` (`FL-1c`, `S-07`) is the only transform. `SPRING IS SPRING` (`S-02`, `FL-3`) blocks it.
   - **No S room needs either state after `S-07`.**
   - Centre `C-07`: if visited while `SPRING IS LAVA` stands, the basin's new contents are lava. `LAVA IS COLD` cools it into `ROCK` at the spillway height (`y=172`), or restored water cools it the same way, so the NE crossing stays walkable at the same height.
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
   - `ROCK IS WEAK` / `ROCK IS SAND`: affect only cooled-lava `ROCK` (`S-07` bridge, `S-16` ramp). Walking never crumbles `WEAK` rock. Sand from `ROCK IS SAND` is a walkable powder floor, and the renewable vent or spring can re-cast either.
   - `SAND IS UP/LEFT/SOLID`: `S-06` stays sealed until dug.
   - `DASH IS 4` + `CLIMB`: counted in §0.3.
- **Centre imports:** `JUMP IS 2`, `JUMP IS UP`, `COYOTE` (counted in §0.3). Portable `IS` (`CL-2b`) adds no S subject that can soft-lock.
- **Per room:**
   - Every room has a sentence, standing or completable.
   - Key locks are marked, and each takes a word the region places on the critical path.
   - Safe entrance markers: the W dock's is on the `Y=192` apron; the Crucible's is on its floor, behind the dock slot.
   - Restart restores each room, including the Arch Hall's matter after a wrong-order `COLD`.

## 6. Exact Word Copies & Homes (S Fire — 28 Screens)

| Word | Anchored | Loose (home) | Notes |
| --- | --- | --- | --- |
| `LAVA` | **7** (`S-04`, `S-07`, `S-09★`, `S-12`, Arch Hall ×2, `FL-1a★`) | **3** (`S-07`, `FL-1c`, `S-14`) | The only `[LAVA]` frames reachable pre-stall are the engine's own two |
| `WORD` | **10** (`S-01`, `S-05`, `S-08`, `S-10`, `S-13`, Furnace, `FL-1b`, `FL-2b`, `FL-4a`, `FL-4b`) | **0** | S's object noun |
| `SPRING` | **4** (`S-02`, `S-07`, `FL-1c`, `FL-3`) | **2** (`S-02`, `FL-3`) | Undo tool beside each cause |
| `WATER` | **1** (`S-03`) | **0** | — |
| `WOOD` | **1** (Crucible) | **0** | The only `WOOD` sentence: the seal |
| `ICE` | **1** (`S-14`) | **0** | Optional |
| `DASH` | **3** (`S-06`, `S-11`, `FL-4c`) | **0** | Key locks |
| `JUMP` | **1** (`FL-2a`) | **0** | S-before-NE `CLIMB` |
| `IS` | **27** | **0** | One per sentence (Arch Hall ×2, Furnace ×2) |
| `HAS` | **1** (`S-14`) | **0** | — |
| `HOT` | **0** | **3** (`S-01`, `S-03`, `S-10`) | `S-03` = NE carry; `S-10` = Ferry raft and seal |
| `COLD` | **0** | **2** (`S-07`, Arch Hall) | Scarce; both post-stall |
| `FLOAT` | **0** | **3** (`S-05`, `S-08`, `FL-4a`) | Hub + two re-arms |
| `UP` | **0** | **4** (`FL-1a★` `UP*`, `S-09★`, `S-12`, `FL-2b`) | Engine + elevator |
| `DOWN` | **0** | **1** (`S-04` `DOWN*`) | HP#1 |
| `RIGHT` | **0** | **1** (`FL-1b`) | Unique: Ferry, Arch, Apex |
| `CLIMB` | **0** | **1** (`FL-2a`) | Unique |
| **Total** | **56** | **20** | **76 tiles across 28 screens** |
