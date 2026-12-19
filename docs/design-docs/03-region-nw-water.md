# 03 — Region Design: NW Water (v4)

Gameplay design only (no worldbuilding, story, names, or tone). Follows [01-gdd.md](01-gdd.md), [02-world.md](02-world.md) and the world anchor in [03-region-centre.md](03-region-centre.md).
Marking: **(decided)** = locked by earlier docs; **(proposal)** = designer call open to director revision.

**v4 revision** (after the v3 walkthrough review; director chose **rule A**: keep the GDD's vector math):
1. **Rule A applied everywhere.** `X IS UP` + `GRAVITY IS DOWN` = weightless (hovers in place). Icebergs are pinned to ceilings only because the hidden engine is a *crossroads* worth two `UP`s (`WL-1a★`). The lake is never "lifted"; weightless water instead stops holding you up (§0).
2. **`SOLID` lifecycle fixed.** Region idiom: *build below, pull above*. Every `WATER IS SOLID` you need is pulled at the far end of the path it built, so water is never left frozen behind you.
3. **Home Puzzle #1 rebuilt** (`NW-03 → NW-04`): no first-visit bypass, no spare `LEFT` before it, and death is the only way back (the same `DOOR IS LEFT` that opens the gate shuts the hatch behind you).
4. **Home Puzzle #2 works under rule A** (`WL-1a★` crossroads `UP*`: pull = ice falls, home = ice rises again).
5. **No word chutes.** The player (8×16) fits through any chute a word (16×8) fits through. `NW-07` now uses two sockets on the far wall, reached by throwing.
6. **Water directions corrected.** `WATER IS LEFT` with gravity = a 45° pour (`NW-07` builds a frozen *ramp*). `NW-08` forces you to pull it again.
7. **Lower arc floods locally.** Each room melts its own ice into its own bedrock basin with a spillway; `NW-15`/`NW-16` run on a renewable spring. Nothing depends on water crossing into paused rooms.
8. **One `DOOR IS LEFT` lock left** (`NW-04`) plus the `NW-06` valve. `WL-3c` removed (region is now **25 screens**). Doors move only along their track (§0).
9. **Trial Loop grid fixed** (`WL-4a` ↑ `WL-4c`, `WL-4b` east). Portable `NEEDS` is now the key that opens it.
10. Removed: both crossroads side effects on `LIFT`, the dead `WATER IS WATER` shield on the critical path, the redundant portable `WATER`, and the fake `WL-1b` "Hera crossing".

---

## 0. Rules this region relies on

| Rule | Status | Used by |
|---|---|---|
| Matter directions add to gravity: `X IS UP` alone = weightless; two `UP`s = rises; `X IS LEFT` alone = 45° down-left; `UP` + `LEFT` = horizontal | (decided, GDD §3.4/3.6) | everything |
| A word at a crossroads completes **both** sentences (one `UP*` there = two `ICE IS UP`) | (decided, GDD §3.1; Centre `CL-1a★`) | `WL-1a★` engine |
| **Buoyancy follows the water's own pull.** Normal water floats the player up (no swim-down). Weightless water does not: the player sinks and walks the bed with drag | **(proposal, GDD addition)** | `NW-09★`/`NW-10`, Centre→S crossing |
| `FLOAT`: gravity doesn't apply to X; its own directions still do | (decided) | `WL-2b` |
| Doors and lifts move **only along their track axis** (Centre's vertical doors ignore `LEFT`; NW's horizontal-track gates ignore Centre's `DOOR = −1`) | **(proposal)** | §5.3 audit |
| Frozen water / ice counts as `GROUND` for jump refills | (follows from `SOLID`) | `NW-02` |
| "Near" = the player's current screen. Rooms the player isn't on are paused | **(proposal, pins GDD §5)** | home puzzles, floods |
| `ICE IS WATER` converts paused ice only if the sentence still stands when the player arrives | (follows from no catch-up) | Core seal, §5.3 |

**Engine state at game start** (`WL-1a★`): `ICE` = +2 `UP` (crossroads) − 1 gravity = **+1: all ice rises and pins under ceilings**. Plus `ICE IS LEFT*` (`NW-03`): ice also slides west along ceilings.

## 1. Grid Footprint & Screen-Grid Map

`x = 0..3, y = 0..5` plus `(4,1)`, `(5,1)`: **25 screens** (16 Main + 9 Side). `(2,1)` and `(4,0)` are solid. Screen = 480×270 cells.

- **Centre:** `NW-01 (3,3)` ↔ `C-14 (4,3)` (Hera drop in, stopper step back).
- **Apex:** `WL-3b (5,1)` → `APEX-1 (6,1)` (finale, `GRAVITY IS RIGHT`).

```
        x=0        x=1        x=2        x=3        x=4        x=5        x=6
y=0   [NW-07]───[NW-06]───[NW-05]───[NW-04]    (solid)    (solid)   [APEX-2]
        │▼                              ▲B hatch
y=1   [NW-08]◀──[WL-4c]    (solid)    [NW-03]───[WL-3a]───[WL-3b]═▶[APEX-1]
        │▼         ▲                    │           ┆grate (into C-13)
y=2   [NW-09★]──[WL-4a]───[WL-4b]──▶[NW-02]
        │▼well     │▼sink    │▼drop     │▲float
y=3   [NW-10]   [WL-1a★]──[WL-1b]    [NW-01]◀═(C-14)
        │▼                               ▲float (post-melt)
y=4   [NW-11]═══[WL-2a]───[WL-2b]──▶[NW-16]
        │▼         ▲                    ▲spring falls
y=5   [NW-12★]──[NW-13]───[NW-14]───[NW-15]
```

- Main Loop `NW-01..16`, counter-clockwise from `NW-01`.
- `NW-09★` (0,2): **far-side switch** `WATER IS UP` (weightless).
- `NW-12★` (0,5): **seal altar** `ICE IS WATER` (+ `WATER IS DOWN` to restore buoyancy).
- `WL-1a★` (1,3): **hidden ice engine** on the lakebed.
- Side loops: **WL-1** key loop `JUMP` (2) · **WL-2** key loop `COLD` + `FLOAT` (2) · **WL-3** window loop (2) · **WL-4** trial loop (3).
- `═` = 1-way or gated: `NW-11 ═ WL-2a` ice wall (melts at `NW-12★`); `WL-3b ═▶ APEX-1` finale only.

## 2. Multi-Room Contraptions

1. **The Hidden Ice Engine (`WL-1a★` → every ice room). Obstacle → tool reveal #1.**
   - From frame 1, icebergs hang pinned under ceilings (`NW-03`, `NW-04`, `WL-1b`) and slide west. They read as strange terrain.
   - On the lakebed you find `[ICE] [IS] UP*` crossing `[ICE] [IS] UP*`: **one `UP*`, two sentences**. That's +2 against gravity's −1, so ice rises. It echoes Centre's `CL-1a★` counterweight, which the player already knows.
   - Pull `UP*`: ice gets gravity back and every berg near you falls. Home `UP*`: they rise to the ceilings again. This is Home Puzzle #2.
2. **Gate-and-Hatch (`NW-03` + `NW-04`). Home Puzzle #1.** `NW-03` holds the only `LEFT` reachable in early Act II (`LEFT*`). In `NW-04` one `DOOR IS LEFT` opens the west gate *and* slides a floor hatch over the hole you came up through. The berg that must clear the tunnel needs `ICE IS LEFT*` back home in `NW-03`, below the now-closed hatch. Only death gets it there.
3. **Reservoir → Frozen Ramp → Cleanup (`NW-06` + `NW-07` + `NW-08`).**
   - `NW-06` opens a valve gate, so reservoir water spills into `NW-07`.
   - In `NW-07` you throw `LEFT` into a far-wall socket, and the falling sheet bends 45° down-left across the chasm. Throw `SOLID` into the second socket and the sheet freezes into a ramp. Walk down it, then pull both words.
   - `NW-08` checks the cleanup: while `WATER IS LEFT` stands, its drain water piles over the drop hole and floats you away from it.
4. **The Weightless Flip (`NW-09★` + `NW-10` + `NW-02` + Centre `C-02`).**
   - `WATER IS UP` doesn't move the lake; it stops the lake *holding you*. You sink into `NW-09★`'s well and walk the lakebed (`WL-1`).
   - The far-side rule closes the way you came: `NW-02`'s float shaft no longer lifts you.
   - It also opens Centre's S crossing, because you now sink through `C-02`'s water shaft.
5. **Seal and Re-flood (`NW-11` → `NW-12★` → `NW-13..16`, Act IV).**
   - Carry `DOWN` from `NW-11`; at `NW-12★` build `WATER IS DOWN` (weightless cancelled, buoyancy back) and `ICE IS WATER` (melts Core seal 2/3, the glacier and every iceberg).
   - Each lower-arc room then melts its own ice into its own spillway basin when you arrive.
   - Buoyancy carries you up `NW-14`'s pit, through the `NW-16` spring column and out through `NW-01`'s basin floor. The ring closes where it began.
6. **Obstacle → tool reveal #2 (water).** In Act I water is a thing you freeze. In Act III, portable `NEEDS` (`NW-10`) turns hovering water blobs and later falling water into jump refills.

## 3. Room-by-Room Specification (25 Screens)

Notation: `[WORD]` anchored; `WORD*` loose, home inside that slot (starts snapped); plain `WORD` loose on a ledge or pedestal.

### 3.1 Main Loop (`NW-01..16`)

| ID | Grid | Act · Role | Sentence(s) | Words (homes) | Matter & objects | Exits | Solution · rule states |
|---|---|---|---|---|---|---|---|
| **NW-01** | (3,3) | I · Entry Basin: *build below, pull above* | Completable: `[WATER] [IS] _` socket on the **W upper ledge** beside the U exit | `SOLID` (E entry ledge) | 200c basin; waterfall from `NW-02` pours down the W wall; its frozen column plugs the U exit while `SOLID` stands; floor **ice plug** over `NW-16` | **E**↔`C-14`; **U**→`NW-02`; **D**←`NW-16` (float up, post-melt) | Throw `SOLID` across into the socket → basin and falls freeze → walk over, climb the frozen falls → pull `SOLID` at the socket → falls melt, U exit opens. `WATER IS SOLID` anywhere also opens Centre→NE |
| **NW-02** | (3,2) | I · Float Shaft: ice is ground | Completable: `[WATER] [IS] _` socket on the **exit lip** | `SOLID` (surface ledge) | Flooded shaft, spillway 60c below the lip; you float to the surface but can't jump from water (`JUMP NEEDS GROUND`) | **D**→`NW-01`; **U**→`NW-03`; **E**←`WL-4b` (1-way) | Throw `SOLID` up into the lip socket → surface freezes → stand on it (ground) → jump to the lip → pull `SOLID`. Under `WATER IS UP` the shaft stops floating you (the far-side flip closes this way) |
| **NW-03** | (3,1) | II · Drifting Ice: engine preview, HP#1 key | Standing: `[ICE] [IS] LEFT*` | `LEFT*` (slot) | Ceiling-pinned berg sliding W along a ceiling channel; bedrock steps up; floor hole above leads to `NW-04` | **D**→`NW-02`; **U**→`NW-04` (closable by hatch B); **E**→`WL-3a` | Pull `LEFT*` (the only `LEFT` before `NW-05`): the berg stops where it is. Shows that ice here rises and drifts |
| **NW-04** | (3,0) | II · Gate & Hatch: **Home Puzzle #1** | Completable: `[DOOR] [IS] _` (uses `LEFT*`) | none (`LEFT*` carried in, intended) | Low W tunnel to `NW-05`, filled by a ceiling-pinned **berg** pressed W against **gate A** (horizontal-track gate at the tunnel's W end); **hatch B** (horizontal-track slab beside the D hole); tall chimney cavity above the tunnel's W end; crusher pocket | **D**→`NW-03` (until B closes); **W**→`NW-05` | §5.1 #1 |
| **NW-05** | (2,0) | II · Lift Canal | Completable: `[LIFT] [IS] _` | `LEFT` (N pedestal) | 200c liquid canal; lift on a track with end stops (Centre `LIFT = +1` keeps it at the top stop) | **E**→`NW-04`; **W**→`NW-06` | `LIFT IS LEFT` → lift moves up-left and runs W along its track → ride over the canal. Every lift in the world also gains `LEFT` (Centre `C-04` slides W, anticipated by Centre) |
| **NW-06** | (1,0) | II · Reservoir Valve | Completable: `[DOOR] [IS] _` | `LEFT` (floor) | Reservoir held by a horizontal-track **valve gate**; spill lip into `NW-07`'s ceiling | **E**→`NW-05`; **W**→`NW-07` | `DOOR IS LEFT` → valve opens, water spills into `NW-07`. `NW-04`'s A/B are already fully left; no other door in NW |
| **NW-07** | (0,0) | II · Frozen Ramp: contraption payoff | Completable ×2: two `[WATER] [IS] _` sockets on the **far W wall** above the W ledge | `LEFT` (E ledge), `SOLID` (E ledge) | 320c chasm; spill from `NW-06` falls straight down the E side into a drain; W ledge 150c lower than E | **E**→`NW-06`; **D**→`NW-08` (hole in W ledge) | Throw `LEFT` into socket 1 → sheet pours 45° down-left, landing on the W ledge. Throw `SOLID` into socket 2 → sheet freezes into a ramp. Walk down, pull both (carry one, leave one). Light aimed throws at fixed sockets; no timing |
| **NW-08** | (0,1) | II · Glide Drop: cleanup check | Completable: `[JUMP] [IS] _` | `GLIDE` (shaft-top ledge) | 270c shaft; a straight drop lands in a drain pool with no exit but back up; the hole to `NW-09★` is on a W side ledge; drain spill piles over that hole if `WATER IS LEFT` stands | **U**→`NW-07`; **D**→`NW-09★`; **E**←`WL-4c` (1-way) | `JUMP IS GLIDE` (+ Centre `JUMP IS JUMP`) → glide W onto the ledge, drop through. If `WATER IS LEFT` was left standing, the hole floats you off: go back up and pull it |
| **NW-09★** | (0,2) | III · **Far-Side Switch** | Completable: `[WATER] [IS] _` | `UP` (W shelf) | Overlook E across the lake (`WL-4a`); floor **well** full of water leading to `NW-10` | **U**←`NW-08` (1-way); **D**→`NW-10` (well); **E**→`WL-4a` | `WATER IS UP` → weightless water: you sink down the well and into the lake. Closes `NW-02`'s float. Opens Centre→S |
| **NW-10** | (0,3) | III · Blob Ladder: `NEEDS` key | Completable: `[JUMP] _ [WATER]` (gap for `NEEDS`) | **`NEEDS`** (pedestal, **portable**) | Entered sinking from the well; 160c bedrock wall mid-room; hovering water blobs beside it; exit hole W, beyond the wall | **U**→`NW-09★`; **D**→`NW-11` | `JUMP NEEDS WATER` → touching a blob refills your jump → hop the blob chain over the wall. Carry `NEEDS` on: it's the Trial Loop key (`WL-4a`) |
| **NW-11** | (0,4) | III · Ice Wall Gallery | Completable: `[JUMP] _ [WATER]`; `[WATER] [IS] _` | `DOWN` (high W ledge) | Thick **ice wall** E (to `WL-2a`); blob column up to the `DOWN` ledge; floor hole to `NW-12★` | **U**→`NW-10`; **D**→`NW-12★`; **E**→`WL-2a` (after melt) | Snap the carried `NEEDS` → climb blobs → take `DOWN` to `NW-12★` (or build `WATER IS DOWN` here: same effect) |
| **NW-12★** | (0,5) | III · **Seal Altar** | Completable: `[ICE] [IS] _`; `[WATER] [IS] _` | `WATER` (S pedestal); `DOWN` carried in | **Glacier** filling the E tunnel to `NW-13`; catch basin with spillway | **U**→`NW-11`; **E**→`NW-13` (after melt) | `ICE IS WATER` → glacier melts (Core seal 2/3 when you reach the Core while it still stands). `WATER IS DOWN` → buoyancy back. Without `DOWN` the tunnel still opens (you walk through weightless meltwater), but `NW-14`/`NW-16` need buoyancy |
| **NW-13** | (1,5) | IV · Melt Canal | Completable: `[WATER] [IS] _` | `SOLID` (N outcrop) | Glacier-choked before; after, its own ice melts into a canal to a spillway; ceiling hole up to `WL-2a` | **W**→`NW-12★`; **E**→`NW-14`; **U**→`WL-2a` (float up) | Float up into `WL-2a` (melt + buoyancy), or freeze the canal (`SOLID`) to walk E. Socket on the E bank: pull it as you leave |
| **NW-14** | (2,5) | IV · Float Pit | Completable: `[WATER] [IS] _` | **`UP`** (high E alcove) | 180c pit plugged with ice; melts into water up to the spillway at the E doorway sill | **W**→`NW-13`; **E**→`NW-15` (high) | Melt + buoyancy floats you to the E door. The `UP` here lets you remake `WATER IS UP` anywhere (Centre→S) without undoing `NW-12★` |
| **NW-15** | (3,5) | IV · Spring Falls | Completable: `[JUMP] [NEEDS] _` | `WATER` (floor) | Waterfall from a **spring** in `NW-16` (outlet plugged by ice until the melt); drains through a floor spillway; **`ROCK` wall** hiding a fast-pass alcove | **W**→`NW-14`; **U**→`NW-16` | `JUMP NEEDS WATER` → climb the falls (renewable). Anchored `NEEDS` so a player who left the portable one in `NW-11` isn't stuck. NE's `ROCK IS WEAK`/`SAND` opens the alcove later |
| **NW-16** | (3,4) | IV · Spring Column: ring closes | Completable: `[WATER] [IS] _` | `SOLID` (W ledge) | Spring fills the chamber to the ceiling; a ceiling hole (ice plug, melted) joins `NW-01`'s basin floor; high W door from `WL-2b` | **D**→`NW-15`; **U**→`NW-01` (float up through the basin); **W**←`WL-2b` (1-way) | Float up through the column into `NW-01`. Optional: freeze the column to stand at the W door. Socket at the W door: pull as you leave |

### 3.2 Side Loops (`WL-1..4`, 9 screens)

| ID | Grid | Loop · Job | Sentence(s) | Words (homes) | Matter & objects | Exits | Solution · rule states |
|---|---|---|---|---|---|---|---|
| **WL-1a★** | (1,3) | 1 · Key loop: **Hidden Ice Engine** | Standing (crossroads): `[ICE] [IS] UP*` × `[ICE] [IS] UP*` | **`UP*`** (shared slot) | Lakebed under weightless water (you walk it after `NW-09★`); glowing crossroads on the floor | **U**↔`WL-4a` (sink down / climb blobs); **E**↔`WL-1b` | Pull `UP*` → ice +2 → +0 from words: gravity wins, bergs fall. Home `UP*` → ice rises again. The reveal: this is why every berg hugs a ceiling |
| **WL-1b** | (2,3) | 1 · Key loop reward: 2nd `JUMP`, **Home Puzzle #2** | Completable: `[JUMP] [IS] _` | **`JUMP`** (high N altar, **portable**) | Altar 2.5 double-jumps up the N wall; berg pinned in the ceiling corner directly over the **W doorway**; crusher pocket; thin spring trickle down the altar wall; drop hole from `WL-4b` 200c up (out of reach of `JUMP IS UP` + `2`) | **W**↔`WL-1a★`; **U**←`WL-4b` (drop only) | §5.1 #2. Accepted alternate: once `JUMP NEEDS WATER` stands, climb the spring trickle (this is also the post-melt route) |
| **WL-2a** | (1,4) | 2 · Key loop: **`COLD`** | Completable: `[WATER] [IS] _` socket on the **top lip** | **`COLD`** (surface ledge, **portable**) | Sump fed by a spring, entered by floating up from `NW-13`; ice wall W (melts at `NW-12★`); E exit at the top | **D**↔`NW-13`; **W**↔`NW-11` (after melt); **E**→`WL-2b` | Throw `COLD` up into the lip socket → sump freezes → the engine lifts the new ice, carrying you to the lip → pull `COLD` (ice stays, permanent). Renewable: the spring refills the sump |
| **WL-2b** | (2,4) | 2 · Key loop: **`FLOAT`** | Completable: `[WATER] [IS] _` socket at the **basin lip**; `[ICE] [IS] _` | **`FLOAT`** (basin floor pedestal, **portable**) | Spring basin; you float, so you can't reach the floor; high E door to `NW-16` | **W**↔`WL-2a`; **E**→`NW-16` (1-way) | Snap `COLD` at the lip → basin freezes and the engine lifts it off like a lid → walk down to `FLOAT` → back up the bedrock steps → pull `COLD`. `ICE IS FLOAT` is optional here (ice ignores gravity). `FLOAT`'s real lock is in S Fire (`WORD IS FLOAT`) |
| **WL-3a** | (4,1) | 3 · Window: Centre & Apex | Standing: `[WATER] [IS] [WATER]` (all anchored) | none | Floor grate into `C-13`'s NW drop perch; E view to the Apex light; dry bedrock climb | **W**↔`NW-03`; **E**↔`WL-3b` | Window job: see the drop perch you used and the Apex. Shows `X IS X` protection before `WL-4c`'s `ICE`. Fully anchored, so no portable `WATER` leaks into Centre's `C-05` crossroads |
| **WL-3b** | (5,1) | 3 · Window: Apex Perch | Completable: `[JUMP] [IS] _` | `GLIDE` (2nd copy, floor) | A 300c E tunnel along the **top of a shaft** toward `APEX-1` (the tunnel has no floor; normal gravity drops you into the shaft back to the perch); `GLIDE` loses 1c of height per 2c forward, so it can't cross | **W**↔`WL-3a`; **E**→`APEX-1` (finale) | Readable "not yet": gliding fails. Finale: carrying a snapped `GRAVITY IS RIGHT`, the tunnel becomes a straight fall east into `APEX-1` |
| **WL-4a** | (1,2) | 4 · Trial base | Completable: `[JUMP] _ [WATER]` (gap for `NEEDS`) | `SOLID` (W rock) | Base of a **2-screen waterfall** (into `WL-4c`), sheer walls; lake below (weightless after `NW-09★`) | **W**↔`NW-09★`; **U**→`WL-4c`; **E**↔`WL-4b`; **D**↔`WL-1a★` | Bring `NEEDS` (from `NW-10`) → climb the falls by refills. Weightless: the falls hang as a column (easier). Normal: falling sheets with gaps (hard, the intended trial). `SOLID` here: freezing the falls makes a sheer pillar (no help, teaches why) |
| **WL-4b** | (2,2) | 4 · Lake shelf & shortcuts | Completable: `[JUMP] [NEEDS] _` | `WATER` (shelf) | Hovering/standing lake top with blob gaps; **drop hole** to `WL-1b` (`x=180..220`); 1-way E shortcut to `NW-02` | **W**↔`WL-4a`; **D**→`WL-1b` (drop); **E**→`NW-02` (1-way) | `JUMP NEEDS WATER` → hop the lake blobs E to the shortcut, or drop into `WL-1b` |
| **WL-4c** | (1,1) | 4 · Trial summit: **`ICE`** reward | Completable: `[ICE] [IS] _` | **`ICE`** (summit altar, **portable**) | Waterfall crest; 1-way drop W to `NW-08` | **D**→`WL-4a`; **W**→`NW-08` (1-way) | `ICE IS ICE` protects ice from `ICE IS WATER`: carry it to choose which ice survives the seal. While it stands, Core seal 2/3 also refuses to melt (a planned trade-off) |

## 4. Loop Logic & Hera Crossings

### 4.1 Going all the way around

1. **Act I (`NW-01 → NW-02`), `SOLID`:**
   - Throw-freeze-climb-pull twice.
   - Lesson: one sentence opens a path and blocks another. Pull it at the far end or it stays true everywhere.
2. **Act II (`NW-03 → NW-08`), `LEFT` + ice:**
   - Home Puzzle #1 (the hatch closes the way back).
   - Lift canal, valve, frozen ramp.
   - `NW-08` makes you clean up `WATER IS LEFT` before it lets you drop.
3. **Act III (`NW-09★ → NW-12★`), the flip:**
   - `WATER IS UP` (far side from the entry): you sink instead of float. `NW-02` stops lifting, so the way you came is closed.
   - Lakebed side loop: ice engine, Home Puzzle #2, 2nd `JUMP`.
   - `NEEDS` blob ladder (`NW-10`), `DOWN` (`NW-11`), then the seal (`NW-12★`).
4. **Act IV (`NW-13 → NW-16 → NW-01`), melt and float:**
   - Every room re-reads with buoyancy back.
   - `WL-2` (`COLD`, `FLOAT`) branches off `NW-13` and rejoins at `NW-16`.
   - Float up through `NW-01`'s floor: the ring closes at its entrance.

### 4.2 Crossings

| Crossing | Visible-but-unreachable | Rule set | Exact drop spot | Shortcut after |
|---|---|---|---|---|
| **Centre → NW** (in) | `C-14` W ledge | `JUMP IS 2` | `C-13` upper balcony hole `x=40..88` | Stone stopper step on `C-14` (Centre doc) |
| **NW-08 → NW-09★** (internal, positional) | `NW-09★` overlook ledge, seen from `NW-08`'s shaft top | `JUMP IS GLIDE` | Glide W from the shaft top, land on the W ledge (`x=20..90`), drop through its hole | `NW-09★` → `NW-08` stays 1-way; `WL-4c` → `NW-08` is the return |
| **NW → Apex** (finale) | `APEX-1`, seen down `WL-3b`'s tunnel from Act II on | Carried snapped `GRAVITY IS RIGHT` | Step into `WL-3b`'s tunnel mouth (`y=110..170`) and fall E | `APEX-1` drop back (Centre doc) |

Opened in Centre by NW rules: **NE** while any `WATER IS SOLID` stands; **S** while net `WATER` = weightless (`NW-09★`'s `UP` without `NW-12★`'s `DOWN`, or `NW-14`'s `UP` in any `WATER` socket).

## 5. Home Puzzles, Destruction Gates & Switchboard Audit

### 5.1 Home Puzzles

1. **Gate & Hatch (`NW-03 → NW-04`, critical path).**
   - *Start:* `ICE IS LEFT*` presses the tunnel berg W against closed gate A. On the first visit the berg is already blocked, so there's nothing to bypass. No other `LEFT` is reachable (`NW-05` lies beyond the tunnel; `WL-3` has none).
   - *Steps:* Pull `LEFT*` in `NW-03` and carry it up. Snap `DOOR IS LEFT`: gate A slides into the wall (tunnel's W end open), and **hatch B slides over the D hole**, closing the way back to `NW-03`. The berg no longer has `LEFT`, so it stays put and still blocks the tunnel. Pull `LEFT*`; both gates stay put.
   - *Eureka:* `NW-03` is now behind a closed hatch. **Die in the crusher pocket holding `LEFT*`.** `LEFT*` homes, `ICE IS LEFT` re-forms, and the berg slides W through gate A and rises into the chimney cavity. Tunnel clear.
   - *Alternate:* none. Hatch B can only reopen with a `DOOR IS RIGHT` (S Fire), and `NW-03` stays reachable from `NW-02`.
2. **Double-Duty Berg (`WL-1a★ → WL-1b`, key loop).**
   - *Start:* Pull `UP*` (engine off: ice falls) and carry it E. Entering `WL-1b`, the ceiling berg falls down-left (`LEFT*`) into the W doorway: **it blocks the exit and becomes the step to the altar.**
   - *Steps:* Climb it and knock `JUMP` to the floor. You can carry one word, and the slot is beyond the blocked door. `UP*` in `WL-1b`'s `[JUMP] [IS] _` gives straight-up jumps, but the drop hole is too high.
   - *Eureka:* **Die holding `UP*`.** It homes and the crossroads re-forms (+2), so the berg rises back to its ceiling corner, the doorway clears and `JUMP` lies on the floor. Carry it out.
   - *Alternate (accepted):* with `JUMP NEEDS WATER` standing, climb the spring trickle instead.

### 5.2 Destruction Gates

| Room | Material | Process | Opens | Safe globally? |
|---|---|---|---|---|
| `NW-12★` E tunnel | `ICE` glacier | `ICE IS WATER` | Lower arc | Yes: each room's own ice → own spillway basin |
| `NW-11` E wall | `ICE` | `ICE IS WATER`, or S `WORD IS HOT` | Shortcut to `WL-2a` | Yes |
| `NW-14` pit, `NW-15` spring outlet, `NW-16` ceiling hole | `ICE` plugs | `ICE IS WATER` | Float routes, renewable falls | Yes |
| `NW-15` alcove | `ROCK` | NE `ROCK IS WEAK` / `SAND` | Fast-pass alcove | Yes (no structural `ROCK` in NW) |

**All static ice (plugs, walls, glacier) sits under narrower bedrock lips** (keyways), so neither the engine (rise) nor pulling `UP*` (fall) nor `LEFT*` (drift) can move it.

### 5.3 Switchboard Audit

**Standing at game start:** `[ICE] [IS] UP*` ×2 (`WL-1a★`), `[ICE] [IS] LEFT*` (`NW-03`), `[WATER] [IS] [WATER]` (`WL-3a`).
- **Into Centre, ice:** the only Centre ice is `CORE-1`'s seal. It must sit in a bedrock keyway, or `LEFT*` slides it W into the `ROCK` seal, and once that breaks, out of the corridor (seal 2/3 bypassed). *Centre doc change required.*
- **Into Centre, water:** `WATER IS WATER` is fully anchored, so **no water transform can ever stand** (`WATER IS ICE/LAVA/SAND`). None is planned; NE and S must respect it.

**`WATER` direction, along the critical path:**

| Point | Water sentences standing | Net | Player in water |
|---|---|---|---|
| Start → `NW-07` | none (`SOLID` pulled at each lip) | normal | floats |
| In `NW-07` | `LEFT` + `SOLID` | frozen ramp | n/a |
| Leaving `NW-08` | none (forced by `NW-08`'s drop hole) | normal | floats |
| `NW-09★` → `NW-12★` | `UP` | weightless | **sinks** |
| After `NW-12★` | `UP` + `DOWN` | normal | floats |
| `NW-14`'s `UP` snapped anywhere | `UP` ×2 + `DOWN` | weightless | sinks (S crossing open; lower arc loses its floats, reversible) |

**`ICE`:** engine +2 vs gravity, so it rises. `UP*` pulled → falls. Engine + `ICE IS FLOAT` → +2, rises faster. `ICE IS ICE` (`WL-4c`) blocks the melt, *including Core seal 2/3*. `ICE IS WATER` must still stand when the player reaches `CORE-1` (no catch-up). The rules panel lists it under "pending effects" until then **(proposal, UI)**.

**Failure states:**
- **`SOLID` left standing:** every `SOLID` socket sits where you finish the path, so pulling is natural. If left, the cost shows within one screen (`NW-02` won't float, `NW-05` canal frozen) and the socket is behind you on bedrock. Reversible.
- **`WATER IS LEFT` left standing:** blocked at `NW-08` and sent back one screen.
- **`COLD` left standing** (both sockets sit on the lip you leave from): lower-arc water freezes and the engine lifts it away when you arrive, killing the float routes. Recovery is `NW-16 → NW-15 → NW-14 → NW-13 → NW-12★ → NW-11 → WL-2a` (all downhill or bedrock). Pull `COLD`, and the springs refill everything except ice that has already formed. Re-snap `ICE IS WATER` at `NW-12★` to melt that.
- **`UP*` pulled and not homed:** bergs fall as you visit rooms. Nothing on the critical path needs a hanging berg after Home Puzzle #1, and the tunnel berg is caught in `NW-04`'s chimney under a lip. Reversible by homing.

**Objects:**
- `DOOR IS LEFT` (`NW-04`, `NW-06`) moves only NW's horizontal-track gates; Centre doors run on vertical tracks.
- `LIFT IS LEFT` (`NW-05`) moves Centre's lifts W where a track allows (`C-04`, anticipated by the Centre doc).

**Buttons:**
- `JUMP IS GLIDE` stays harmless in Centre (jump then glide).
- `JUMP NEEDS WATER` lets you jump out of Centre `C-07`'s basin. That may reach the NE ledge without `SOLID`, but the player already owns `SOLID`, so it isn't a real break.

**Post-melt:**
- `NW-03` berg: cosmetic.
- `NW-04` berg: already used; Home Puzzle #1 lies before `NW-12★` on the only path.
- `WL-1b` berg: the `JUMP` altar stays reachable by the spring trickle with `NEEDS`.
- `WL-2` ice: renewable from springs with `COLD`.
- Every lower-arc basin level is fixed by its own spillway.

## 6. Word Copies & Homes (NW Water)

| Word | Anchored | Loose (homes) | Notes |
|---|---|---|---|
| `WATER` | 17 (`NW-01`, `NW-02`, `NW-07`×2, `NW-09★`, `NW-10`, `NW-11`×2, `NW-12★`, `NW-13`, `NW-14`, `NW-16`, `WL-2a`, `WL-2b`, `WL-3a`×2, `WL-4a`) | 3 (`NW-12★`, `NW-15`, `WL-4b`) | No loose `WATER` before Act III |
| `ICE` | 6 (`NW-03`, `NW-12★`, `WL-1a★`×2, `WL-2b`, `WL-4c`) | 1 (`WL-4c`, trial reward) | Portable `ICE` = `ICE IS ICE` |
| `JUMP` | 8 (`NW-08`, `NW-10`, `NW-11`, `NW-15`, `WL-1b`, `WL-3b`, `WL-4a`, `WL-4b`) | 1 (`WL-1b`, key reward) | 2nd portable `JUMP` |
| `LIFT` | 1 (`NW-05`) | 0 | |
| `DOOR` | 2 (`NW-04`, `NW-06`) | 0 | Horizontal-track gates only |
| `IS` | 25 | 0 | Portable `IS` stays unique to Centre `CL-2b` |
| `NEEDS` | 2 (`NW-15`, `WL-4b`) | 1 (`NW-10`, portable) | Key for `NW-11` and `WL-4a` |
| `SOLID` | 0 | 6 (`NW-01`, `NW-02`, `NW-07`, `NW-13`, `NW-16`, `WL-4a`) | Opens Centre→NE while standing |
| `LEFT` | 0 | 4 (`NW-03` `LEFT*`, `NW-05`, `NW-06`, `NW-07`) | Only `LEFT*` before `NW-05` |
| `UP` | 0 | 3 (`WL-1a★` `UP*`, `NW-09★`, `NW-14`) | `UP*` starts snapped |
| `DOWN` | 0 | 1 (`NW-11`) | |
| `GLIDE` | 0 | 2 (`NW-08`, `WL-3b`) | |
| `COLD` | 0 | 1 (`WL-2a`) | Key reward |
| `FLOAT` | 0 | 1 (`WL-2b`) | Key reward; its lock is in S (`WORD IS FLOAT`) |

## 7. Open Questions for the Director

1. **Buoyancy follows the water's pull** (§0). Rule A needs it for the lakebed and for Centre's S crossing. Approve, or name another way for weightless water to let you through.
2. **Doors and lifts move only along their track** (§0). It keeps `DOOR IS LEFT` and Centre's `DOOR = −1` from interfering.
3. **`WL-3a`'s anchored `WATER IS WATER` forbids water transforms worldwide**, forever. Keep it (a clean protection lesson), or make the last `WATER` loose (then it's a portable `WATER`, which leaks into Centre's `C-05` crossroads)?
4. **Early S access.** A Centre `UP` carried down the NW drop into `NW-01`'s socket builds `WATER IS UP` after one NW screen. (a) Accept: S still needs later NW words. (b) Move `NW-01`'s socket so you can only reach it after pulling `SOLID`. **Recommend (a)** if S's design needs `GLIDE`/`NEEDS`/`COLD`, otherwise (b).
5. **Where are the locks for the 2nd `JUMP` and for `FLOAT`?** Both are NW key rewards whose use lies outside NW (proposal: `FLOAT` → S `WORD IS FLOAT`; `JUMP` → NE `DASH IS JUMP`).
