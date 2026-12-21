# 03 — Region Design: NW Water (v12)

Gameplay design only (no worldbuilding, story, names, or tone). Follows [01-gdd.md](https://www.google.com/search?q=01-gdd.md), [02-world.md](https://www.google.com/search?q=02-world.md), and the shared contract in [03-region-centre.md](03-region-centre.md) §0. Marking: **(decided)** = locked by earlier docs; **(proposal)** = designer call open to director revision.

## 0. Rules This Region Relies On

Shared contract (from Centre §0, with NW-specific consequences):

| Rule | Status | Used by |
| --- | --- | --- |
| **Vector Math:** directions add to gravity (`UP` + gravity = weightless; `UP`×2 + gravity = rises; `LEFT` + gravity = 45° down-left; `UP` + `DOWN` = normal; `UP`×2 + `LEFT` + gravity = 45° up-left). A word at a crossroads completes both sentences. | (decided) | everything, `WL-1a★` engine |
| **Buoyancy:** normal water floats the player; weightless water (`WATER IS UP`) does not (you sink with drag and walk the bed). A weightless *player* (no `GRAVITY IS …`) drifts freely at walk speed. | (decided) | `NW-02`, `NW-09★`, `NW-10`, Centre→S |
| **`FLOAT`:** gravity does not apply to X; its own direction sentences still do. | (decided) | `WL-2b` |
| **Doors & Lifts:** move only along their installed track axis (NW gates and `NW-05`'s lift are horizontal and ignore `UP`/`DOWN`). Rest at home at net `0` (`NW-04` Gate A closed / Hatch B open; `NW-06` valve shut; `NW-05` lift dock = E-end stop). `DOOR IS LIFT` / `LIFT IS DOOR` are room-scoped reversible switches. | (decided) | `NW-04`, `NW-05`, `NW-06` |
| **Snapping & Grammar:** any word snaps into any open slot; invalid subject-value combinations are inert (no glow, no effect). | (decided) | all frames |
| **Homing & Restart:** word homing and rule re-evaluation are instant and global; lost words (in lava, buried, or sunk under ≥32c of water) fade home; words snapped into a sentence or resting at their own home never count as lost. Death respawns at the room's safe entrance marker after homing. **Restart** rewinds the room's matter, room words, and room sentences to entry state and returns you to your entry point (for a drop-in shaft like `WL-1b`, the entry lip above); carried-in words stay in hand if still in the room. | (decided) | all Home Puzzles, `NW-01`, `NW-02`, `NW-14`, `NW-16`, `WL-1b` |
| **Movement:** player `8×16`, word `16×8` (carried words pass through any opening you fit), throw-slits `10–12c`, comfortable throw `~140c`. `JUMP IS n` = `n × 72c` charges; non-zero net `JUMP IS <dir>` = single `108c` impulse per refill. `COYOTE IS n` = `48c × n` level air-walk. `JUMP IS GLIDE` rebinds the jump button to a steady 3:1 downward glide whenever held in air (no charges; ignores `JUMP` numbers/directions). `JUMP NEEDS WATER` refills while touching water (submerged included). No jump fires in a 16c crawlway. | (decided / proposal) | every barrier, `NW-08`, `NW-10`, `WL-4` |
| **Water, Ice & `X IS X`:** `WATER IS SOLID` turns water solid (stays `WATER`). `WATER IS COLD` freezes still water into `ICE` (moving water—falls, springs, visibly flowing currents—does not freeze). Frozen water counts as `GROUND` and never encases bodies. `ICE IS WATER` melts `ICE` into `WATER` while standing (so `COLD` cannot hold ice while it is active). `X IS X` blocks direct same-subject `X IS Y` transforms/rebinds (`ICE IS ICE` blocks `ICE IS WATER` so it has no effect; `JUMP IS JUMP` blocks `JUMP IS GLIDE`), not properties or chemistry. | (decided) | `NW-01`, `NW-02`, `NW-07`, `NW-08`, `NW-12★`, `WL-2a/2b`, `WL-3a`, `WL-4c` |

**Engine state at game start** (`WL-1a★` + `NW-03`): `ICE` = `+2 UP` (crossroads) `− 1` gravity + `LEFT*` = **45° up-left**. Pull `UP*` → **45° down-left**. Home `UP*` → 45° up-left again.

## 1. Grid Footprint & Screen-Grid Map

`x = 0..3, y = 0..5` plus `(4,1)`, `(5,1)`: **25 screens** (16 Main + 9 Side). `(2,1)` and `(4,0)` are solid. Screen = 480×270 cells.

- **Centre:** `C-13`'s Hera hole drops onto `C-14`'s NW ledge (`y=90`); walk W into `NW-01 (3,3)`. Two-way once `C-14`'s tunnel stopper is pushed out.
- **Apex:** `WL-3b (5,1)` → `APEX-1 (6,1)`: finale entry under `GRAVITY* IS RIGHT` (or weightless drift); returns by weightless drift.

```
        x=0        x=1        x=2        x=3        x=4        x=5        x=6
y=0   [NW-07]───[NW-06]───[NW-05]───[NW-04]    (solid)    (solid)   [APEX-2]
        │                             │B hatch                       │ (GRAVITY* IS UP)
y=1   [NW-08]═══[WL-4c]    (solid)   [NW-03]───[WL-3a]───[WL-3b]═▶[APEX-1]
        ▼         │                    │           ┆grate (C-13)   (returns: drift)
y=2   [NW-09★]──[WL-4a]───[WL-4b]═══[NW-02]
        │         │         ▼          │
y=3   [NW-10]   [WL-1a★]──[WL-1b]    [NW-01]◀═▶(C-14)
        │                             │float/sink (post-melt)
y=4   [NW-11]═══[WL-2a]───[WL-2b]──▶[NW-16]
        │         │                    │
y=5   [NW-12★]══[NW-13]───[NW-14]───[NW-15]
```

Map key: `─`/`│` two-way; `▶ ◀ ▲ ▼` one-way (`│B hatch` `NW-03↔NW-04` closes for good once HP#1 latches Hatch B); `═` gated (`NW-11↔WL-2a`, `NW-12★↔NW-13`, `WL-4b↔NW-02`, `NW-08↔WL-4c` are ice-plugged until the melt; `NW-01↔C-14` after tunnel stopper); `═▶` finale entry; `┆` viewing grate. Water-dependent edges (`NW-01↔NW-02`, `NW-09★↔NW-10` well, `WL-2a↔NW-13`, `NW-16↔NW-15`, `NW-16↔NW-01`): float up while buoyant, sink down while weightless or rising. Inside rooms: `NW-09★ ↔ NW-10` also has a dry enclosed stairwell beside the well, and `NW-10`'s wall has a melt door.

- Main Loop `NW-01..16`, counter-clockwise from `NW-01`.
- `NW-09★` (0,2): **far-side switch** `WATER IS UP` (weightless).
- `NW-12★` (0,5): **seal altar** `ICE IS WATER` (+ `WATER IS DOWN` to restore buoyancy).
- `WL-1a★` (1,3): **hidden ice engine** on the lakebed.
- Side loops: **WL-1** key loop (`WATER` + `JUMP`) · **WL-2** key loop (`COLD` + `FLOAT`) · **WL-3** window loop + Ice Lock · **WL-4** trial loop.

## 2. Multi-Room Contraptions

1. **The Hidden Ice Engine (`WL-1a★` → every ice room):** From frame 1, bergs hug ceiling corners (`NW-03`, `NW-04`, `WL-1b`) under `ICE` = 45° up-left. On the lakebed you find `[ICE] [IS] UP*` × `[ICE] [IS] UP*`. Pulling `UP*` flips bergs to 45° down-left; homing it restores 45° up-left. Drives Home Puzzle #2 and `WL-2b`'s plate ride.
2. **Gate-and-Hatch (`NW-03` + `NW-04`, Home Puzzle #1):** `LEFT*` is the only `LEFT` before `NW-05`. In `NW-04`, `DOOR IS LEFT` slides one rod 40c W, opening Gate A and closing Hatch B over your entry hole—where a mechanical pawl latches the rod shut. The berg blocking the tunnel needs `ICE IS LEFT*` back in `NW-03` below the shut hatch; dying with `LEFT*` homes it and clears the tunnel.
3. **Reservoir → Frozen Ramp → Cleanup (`NW-05`..`NW-08`):** `NW-05`'s `LIFT IS LEFT` crosses the trench; `NW-06`'s `DOOR IS LEFT` opens the reservoir valve; `NW-07` bends the sheet with `LEFT` then freezes it with `SOLID` into a ramp over the crusher; `NW-08` opens the return shaft to pull both words (required because `SOLID` freezes the curtain over `GLIDE`'s feed slit), mails `GLIDE` down the chute into the landing nook, glides down, and pulls `GLIDE` out of the trapdoor slot to drop to `NW-09★`.
4. **The Weightless Flip (`NW-09★` + `NW-10` + `NW-02`):** `WATER IS UP` drops buoyancy so you sink to the lakebed and stops `NW-02`'s float. The lake half has no way east until the seal melts `WL-4b ↔ NW-02` and `WL-4c ↔ NW-08`. A dry enclosed stairwell links `NW-09★ ↔ NW-10` in all water states, and `NW-10`'s wall has blob chains on both faces.
5. **Seal and Re-flood (`NW-11` → `NW-12★` → `NW-13..16`, Act IV):** Carry `WL-1b`'s `WATER` and `NW-11`'s `DOWN` to `NW-12★` to build `WATER IS DOWN` and `ICE IS WATER`. While `ICE IS WATER` is active, `WATER IS COLD` cannot hold ice for `WL-2b`—either pull `WATER` temporarily at `NW-12★` or pause it with `WL-4c`'s `ICE IS ICE`. Buoyancy lifts you up `NW-14` and `NW-16` back to `NW-01`, where `NW-14`'s `UP` sets weightless water to sink `C-02` → S.
6. **Obstacle → Tool Reveal #2 (water):** Portable `NEEDS` (`NW-10`) turns jet-held blobs and falls into jump refills.
7. **Window/Protection Room (`WL-3a`):** Fully anchored `[WATER] [IS] [WATER]` teaches `X IS X`.
8. **The Ice Lock (`WL-3a`, hard optional loop):** At `NW-12★` pull `WATER` out of `[ICE] [IS] WATER`, move `DOWN` into `[ICE] [IS] _` (`ICE IS DOWN`), and snap `COLD` into `[WATER] [IS] _`. Water reverts to Act III weightless; cross the ring to `WL-3a`, where `ICE`'s net vector (`UP×2 − gravity − DOWN + LEFT*`) is **pure left**, sliding the frozen slab past the ceiling notch and floor sump to park under the 168c reward shaft (alternates: `ICE IS ICE` + `DOWN` in `WL-2b`, or `ICE IS FLOAT` with `UP*` pulled).

## 3. Room-by-Room Specification (25 Screens)

Notation: `[WORD]` anchored; `WORD*` loose with home in that slot (starts snapped); plain `WORD` loose on a ledge or pedestal.

### 3.1 Main Loop (`NW-01..16`)

| ID | Grid | Act · Role | Sentence(s) | Words (homes) | Matter & objects | Exits | Solution · rule states |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **NW-01** | (3,3) | I · Entry Basin; Act IV water-socket exit | Completable: `[WATER] [IS] _` flush in a **10–12c throw-slit** at the W upper ledge | `SOLID` (E entry ledge) | Basin **200c wide**, waterline `y=90`, floor `y=230` (140c deep); fed by `NW-02`'s falls; fixed spillway at E lip; mid-basin pillar (`~110c` throw to slit, carved throw mark); ≤44c submerged climb-out steps; bedrock overhang blocking jump-carry to W ledge; frozen falls plug U exit while `SOLID` stands; floor ice plug over `NW-16` opening a flowing standpipe weir (never freezes under `COLD`); bedrock lips W of standpipe hold any `COLD` slab | **E**↔`C-14`; **U**↔`NW-02` (float up / sink down); **D**↔`NW-16` (post-melt standpipe) | Throw `SOLID` from pillar into slit → basin & falls freeze → climb to W ledge → pull `SOLID` → U exit opens. **Act IV:** float up from `NW-16` with `NW-14`'s `UP`, throw into slit → weightless → climb steps → exit E → sink `C-02` → S. Recovery: throw `SOLID` to knock `UP` out (`UP` sinks and homes), climb falls, pull `SOLID` |
| **NW-02** | (3,2) | I · Float Shaft | Completable: `[WATER] [IS] _` on **exit lip**, **56c** above waterline | `SOLID` (dry niche at waterline) | Flooded shaft, spillway 56c below exit lip; ceiling spring pours a falling curtain across the U doorway (`SOLID` freezes both shaft and curtain; `COLD` freezes only resting shaft water into a slab held by doorway lips) | **D**↔`NW-01`; **U**↔`NW-03`; **W**↔`WL-4b` (ice-plugged until melt) | Float with `SOLID`, toss 56c up into lip socket → shaft & curtain freeze → climb to lip → pull `SOLID` → U doorway opens. Weightless water: refill-jump with `JUMP NEEDS WATER`. With `COLD`: walk onto slab and climb 56c lip |
| **NW-03** | (3,1) | II · Drifting Ice: engine preview, HP#1 key | Standing: `[ICE] [IS] LEFT*` | `LEFT*` (slot) | Ceiling-channel berg (45° up-left while engine stands); ≤48c steps to high E door (`y=40`, `WL-3a`); ceiling opening to `NW-04` (sealed once Hatch B latches); `LEFT*` slot on bedrock shelf ≤56c above floor | **D**↔`NW-02`; **U**↔`NW-04` (until B latches); **E**↔`WL-3a` | Pull `LEFT*`, carry up to `NW-04` |
| **NW-04** | (3,0) | II · Gate & Hatch: **Home Puzzle #1** | Completable: `[DOOR] [IS] _` (uses `LEFT*` carried in) | none | Low W tunnel filled by a **berg** pressed against horizontal **Gate A** (home closed); horizontal **Hatch B** (home open, E of D hole); A and B share one 40c rod with a **mechanical one-way ratchet pawl** at full W travel (latches A open / B shut permanently); chimney cavity beyond A; crusher pocket; safe marker beside Hatch B | **D**↔`NW-03` (until B latches); **W**↔`NW-05` | Snap `DOOR IS LEFT` → A opens, B shuts and latches. Berg stays jammed without `LEFT*`. Die in crusher holding `LEFT*` → homes to `NW-03` → `ICE IS LEFT*` re-forms → berg climbs 45° up-left into chimney → tunnel clear |
| **NW-05** | (2,0) | II · Lift Trench | Completable: `[LIFT] [IS] _` **on lift platform** | `LEFT` (N pedestal) | W bank `x=0..40`, E bank `x=440..480` (`y=90`); **16c crawlway** (`y=74`) over a 170c **reset pit** (enclosed stair back to E bank); horizontal lift deck (40c, home dock = E-end stop `x=400..440`, W stop `x=40..80`, 360c gap) | **E**↔`NW-04`; **W**↔`NW-06` | Board at E, snap `LEFT` on platform → `LIFT IS LEFT` carries you W. Leave snapped (parks at W; pull aboard to ride back E) |
| **NW-06** | (1,0) | II · Reservoir Valve | Completable: `[DOOR] [IS] _` | `LEFT` (floor) | Spring-fed reservoir spilling into `NW-07`; horizontal **valve gate** (home shut, 40c W travel; open while net horizontal `DOOR` is `LEFT`) | **E**↔`NW-05`; **W**↔`NW-07` | Snap `LEFT` → `DOOR IS LEFT` opens valve; leave snapped |
| **NW-07** | (0,0) | II · Frozen Ramp | Completable ×2: two vertical `[WATER] [IS] _` frames in stairwell niche | `LEFT` (E ledge), `SOLID` (E ledge) | E ledge `x=240..480` (`y=40`, 8c knee wall); spout `(240,40)` draining into 4c flue when unbent; **45° crusher slope** `(240,40)→(90,190)` with parallel roof 28c above from `x=228` W (4c frozen film leaves 24c clearance); W ledge `x=0..90` (`y=190`, hooded, D hole `x=2..18`); covered stairwell from E ledge to socket niche (`y=122`) and **stopper shaft** `x=300..316` to `NW-08` | **E**↔`NW-06`; **D**→`NW-08` (W-ledge D hole); **D**↔`NW-08` (stopper shaft once opened) | Snap `LEFT` (bends sheet onto slope), then `SOLID` (freezes walkable ice skin); hop knee wall, walk down to W ledge, drop into `NW-08`. Return via stopper shaft to pull both |
| **NW-08** | (0,1) | II · Glide Drop | Completable: `[JUMP] [IS] _` flush in landing-nook floor, slot `x=64..80` **spanning a 12c hole** `x=66..78` to `NW-09★` | `GLIDE` (gallery E end, `103` ledge) | Catwalk `y=40`; 16×16 **stone stopper** at `x=300..316` (shaft walls down to `y=24`; push E into flush notch `x=320..336`, leaving 16c crawl); **feed slit** `x=190..206` opening to 45° visible **word chute** above landing-nook slot, covered by a **curtain spring** (`SOLID` freezes it shut); E column `x=420..480` (≤48c ledges); **gallery** 16c crawlway (`y=103`) to shelf edge `x=290`; **glide band** `x=90..290` (3:1 line `(290,103)→(90,170)`, roof 18c above, crusher grate 12c below over ≥32c sump); **landing nook** `x=20..86` (`y=194`, 12c knee wall); ice-plugged E doorway to `WL-4c` (8c sill step) | **U**↔`NW-07` (D hole / stopper shaft); **D**→`NW-09★` (trapdoor); **E**↔`WL-4c` (post-melt) | Push stopper → climb to `NW-07` and pull `SOLID` + `LEFT` → fetch `GLIDE` from gallery → post `GLIDE` down chute → `JUMP IS GLIDE` → drop column, crawl gallery, glide across band into nook → pull `GLIDE` (opens hole) → drop to `NW-09★` carrying `GLIDE` |
| **NW-09★** | (0,2) | III · **Far-Side Switch** | Completable: `[WATER] [IS] _` | `UP` (W shelf) | Overlook E across lake (`WL-4a`); `NW-08` tube mouth ≥168c above floor; floor **well** to `NW-10`; beside it a **dry enclosed stairwell** (≤48c risers) to `NW-10`'s E side | **U**←`NW-08` (entry only); **D**↔`NW-10` (dry stairwell always; well by sink/float); **E**↔`WL-4a` | Snap `UP` → weightless water → sink down well to `NW-10` and lakebed (stops `NW-02`'s float) |
| **NW-10** | (0,3) | III · Blob Ladder: `NEEDS` key | Completable: `[JUMP] _ [WATER]` (E side) | **`NEEDS`** (E pedestal, portable) | Dry room; **170c bedrock wall** mid-room with jet-held water **blob chains up both faces**; W hole to `NW-11`; ice-plugged **melt door** at wall foot | **U**↔`NW-09★` (well / stairwell); **D**↔`NW-11` | Snap `NEEDS` → `JUMP NEEDS WATER` → hop blob chains both ways. After seal, melt door opens |
| **NW-11** | (0,4) | III · Ice Wall Gallery | Completable: `[JUMP] _ [WATER]`; `[WATER] [IS] _` | `DOWN` (high W ledge) | Ice wall E to `WL-2a`; jet-held blob column to `DOWN` ledge; floor hole to `NW-12★` | **U**↔`NW-10`; **D**↔`NW-12★`; **E**↔`WL-2a` (post-melt) | Climb blobs with `JUMP NEEDS WATER` → carry `DOWN` to `NW-12★` |
| **NW-12★** | (0,5) | III · **Seal Altar** | Completable: `[ICE] [IS] _`; `[WATER] [IS] _` | none (`DOWN` from `NW-11` and `WATER` from `WL-1b` carried in) | **Glacier** filling E tunnel to `NW-13`; catch basin with spillway | **U**↔`NW-11`; **E**↔`NW-13` (post-melt) | Build `WATER IS DOWN` (buoyancy back) and `ICE IS WATER` (melts glacier, plugs, bergs, Core seal 2/3). Pause `ICE IS WATER` (pull `WATER` or snap `WL-4c`'s `ICE IS ICE`) when using `COLD` in `WL-2b` |
| **NW-13** | (1,5) | IV · Melt Canal | Completable: `[WATER] [IS] _` | `SOLID` (N outcrop) | Flowing canal (does not freeze under `COLD`); ceiling hole to `WL-2a` | **W**↔`NW-12★`; **E**↔`NW-14`; **U**↔`WL-2a` (float up) | E to `NW-14` for `UP`, return, float up to `WL-2a` |
| **NW-14** | (2,5) | IV · Float Pit | Completable: `[WATER] [IS] _` | **`UP`** (high E alcove) | 180c ice-plugged pit (melts to E sill); ≤44c submerged escape steps; pit-floor socket | **W**↔`NW-13`; **E**↔`NW-15` | Float up to alcove, carry `UP` out (for `WL-2a`, then `NW-01`) |
| **NW-15** | (3,5) | IV · Spring Falls | Completable: `[JUMP] [NEEDS] _` | `WATER` (floor; post-melt seal spare) | Spring-fed falls from `NW-16`; floor spillway; `ROCK` wall hiding fast-pass alcove | **W**↔`NW-14`; **U**↔`NW-16` | `JUMP NEEDS WATER` → climb falls |
| **NW-16** | (3,4) | IV · Spring Column: ring closes | Completable: `[WATER] [IS] _` | `SOLID` (W ledge, under water) | Spring column filling chamber to ceiling; ceiling ice plug opens weir up `NW-01`'s standpipe; high W door from `WL-2b` | **D**↔`NW-15`; **U**↔`NW-01` (post-melt); **W**←`WL-2b` (1-way) | Float up into `NW-01` |

### 3.2 Side Loops (`WL-1..4`, 9 screens)

| ID | Grid | Loop · Job | Sentence(s) | Words (homes) | Matter & objects | Exits | Solution · rule states |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **WL-1a★** | (1,3) | 1 · **Hidden Ice Engine** | Standing (crossroads): `[ICE] [IS] UP*` × `[ICE] [IS] UP*` | **`UP*`** (shared slot) | Lakebed under weightless water; ≤44c N stair up to `WL-4a` | **U**↔`WL-4a`; **E**↔`WL-1b` (sealed by berg while engine off) | Pull `UP*` → bergs drop 45° down-left; home `UP*` → 45° up-left |
| **WL-1b** | (2,3) | 1 · **Home Puzzle #2** (`WATER` + `JUMP`) | Completable: `[JUMP] [NEEDS] _` (altar top) | **`WATER`** (altar top; seal value), **`JUMP`** (altar top, portable) | Dry chamber (`y=270`); W corridor `x=0..100`, `y=246..270`; **berg column** `x=100..140` under cap `x=124..140` (`y=110`); **40×72 berg** sits up-left (`y=110..182`) with engine on, drops into bay (`y=198..270`, sealing corridor) with engine off; **altar** `x=36..100`, `y=102` (168c above floor, 96c above bay berg) via 24c slot `x=100..124`; **drop-shaft mouth** `x=320..360` (170c up, 350c to `WL-4b`); E crusher recess (safe marker `x≥180`) | **W**↔`WL-1a★` (open when engine on); **U**←`WL-4b` (drop shaft; restart returns to `WL-4b` drop lip as the entry point) | Carry `UP*` in via `WL-4b` drop shaft (berg drops to bay, sealing corridor). Set `UP*` down, climb berg (72c) → slot → altar (96c), bring `WATER` and `JUMP` down to floor. Step into crusher holding `UP*` → homes → berg rises → corridor opens → carry `WATER` out |
| **WL-2a** | (1,4) | 2 · Key loop: **`COLD`** | Completable: `[WATER] [IS] _` (top lip) | **`COLD`** (basin floor, portable) | Spring-fed basin with bedrock lip; ≤44c submerged steps; ice wall W (melts at `NW-12★`) | **D**↔`NW-13`; **W**↔`NW-11` (post-melt); **E**↔`WL-2b` | Snap `NW-14`'s `UP` on lip → weightless → sink, take `COLD`, climb steps, pull `UP` |
| **WL-2b** | (2,4) | 2 · Key loop: **`FLOAT`** | Completable: `[WATER] [IS] _` (basin E lip); `[ICE] [IS] _` | **`FLOAT`** (high W ledge, portable) | Floor `y=262`; **puddle** `x=282..322` (`y=262..270`) with E lip and open W top mouth (freezes into a 40×8 **plate** that flies 45° up-left to `x=40..80`, caught by tooth at `y=20`); **`FLOAT` ledge** `x=0..40`, `y=20` (242c up) with enclosed drop shaft back to W door tunnel; high E door (`y=214`) with sill dip (freezes shut under `COLD`) | **W**↔`WL-2a`; **E**→`NW-16` (1-way) | With `ICE IS WATER` paused and engine on, stand in puddle W half, throw `COLD` into lip socket → plate freezes and carries you 45° up-left to `FLOAT` ledge → take `FLOAT`, drop shaft, pull `COLD` (melts plate and E door sill) |
| **WL-3a** | (4,1) | 3 · Window/Protection & **Ice Lock** | Standing: `[WATER] [IS] [WATER]` | none | Walkway (`y=40`) → stair to E landing (`y=170`); floor grate to `C-13`; E view to Apex. **Ice Lock** below: spring-fed basin `x=440..480` (`y=210..250`, open W mouth); roofed tunnel `x=40..440` (`y=210..250`) with ceiling notch (`x=300..340`) and floor sump (`x=180..220`); W shaft (`x=40..80`) up to reward alcove (`y=82`, 168c above floor; viewing slits from walkway) | **W**↔`NW-03`; **E**↔`WL-3b` | `X IS X` lesson. **Ice Lock:** with `ICE IS DOWN` + engine + `WATER IS COLD`, the 40×40 slab slides pure `LEFT` past notch and sump to `x=40..80`; climb slab (128c, `JUMP IS 2`) to reward alcove |
| **WL-3b** | (5,1) | 3 · Apex Perch & Finale Staging | Completable (finale): carried `GRAVITY* IS` + staged `RIGHT` | none | Launch floor `x=0..60` (`y=170`) with W-end **staging pedestal** `x=0..16`; **bore** `x=60..480` (16c crawlway, solid floor `x=60..120`, crusher grate `x=120..480` over ≥32c sump) to `APEX-1`'s W doorway | **W**↔`WL-3a`; **E**→`APEX-1` (`GRAVITY* IS RIGHT` or drift) | Stage S's `RIGHT` on pedestal; bring `GRAVITY* IS` (drifting), snap `RIGHT` → fall E through bore into `APEX-1` |
| **WL-4a** | (1,2) | 4 · Trial base | Completable: `[JUMP] _ [WATER]`; separate vertical `[WATER] [IS] _` | `SOLID` (W rock) | Base of 2-screen waterfall from `WL-4c`; lake below; top of stair from `WL-1a★` | **W**↔`NW-09★`; **U**↔`WL-4c`; **E**↔`WL-4b`; **D**↔`WL-1a★` | Climb falls with `JUMP NEEDS WATER` (or freeze pillar with `SOLID`) |
| **WL-4b** | (2,2) | 4 · Lake shelf & shortcuts | Completable: `[JUMP] _ [WATER]` | none | Lake top with blob gaps; **drop shaft** `x=320..360` to `WL-1b` (350c to floor); ice-plugged E weir doorway to `NW-02` | **W**↔`WL-4a`; **D**→`WL-1b` (drop); **E**↔`NW-02` (post-melt) | Snap `NEEDS` to cross lake to `WL-1b` drop shaft. Post-melt E doorway links lake half to `NW-02` |
| **WL-4c** | (1,1) | 4 · Trial summit: **`ICE`** reward | Completable: `[ICE] [IS] _` | **`ICE`** (summit altar, portable) | Waterfall crest; ice-plugged W doorway to `NW-08` (8c sill step) | **D**↔`WL-4a`; **W**↔`NW-08` (post-melt) | `ICE IS ICE` pauses `ICE IS WATER` globally so `COLD` works in `WL-2b` without breaking the seal |

## 4. Loop Logic & Hera Crossings

### 4.1 Going All the Way Around

1. **Act I (`NW-01 → NW-02`), `SOLID`:** Pillar throw in `NW-01`, floating toss in `NW-02`; pull `SOLID` at each top lip.
2. **Act II (`NW-03 → NW-08`), `LEFT` + ice:** HP#1 (`NW-03`/`NW-04`, latched hatch + death homing); `NW-05` lift trench; `NW-06` valve; `NW-07` bent frozen ramp; `NW-08` cleanup (`SOLID`+`LEFT` pulled via stopper shaft), mail `GLIDE`, glide band, pull `GLIDE` out of trapdoor and drop carrying it.
3. **Act III (`NW-09★ → NW-12★`), the flip:** `WATER IS UP` sinks you to lakebed and stops `NW-02`'s float. Snap `NEEDS` (`NW-10`), do HP#2 in `WL-1b` for `WATER` (via `WL-4b` drop shaft), fetch `DOWN` (`NW-11`), build `WATER IS DOWN` + `ICE IS WATER` at `NW-12★`.
4. **Act IV (`NW-13 → NW-16 → NW-01`), melt and float:** Glacier and ice plugs melt. `NW-13 → NW-14` (`UP`) `→ WL-2a` (`COLD`) `→ WL-2b` (`FLOAT`, pausing `ICE IS WATER`) `→ NW-16 → NW-01`. Throw `NW-14`'s `UP` into `NW-01`'s slit → weightless → exit E → sink `C-02` → S. Restore `ICE IS WATER` before `CORE-1`. For finale staging (`NW-01 → NW-02 → NW-03 → WL-3a → WL-3b`), knock `UP` out of `NW-01` first.

### 4.2 Crossings

| Crossing | Visible-but-unreachable | Rule set | Exact drop spot | Shortcut after |
| --- | --- | --- | --- | --- |
| **Centre → NW** | `C-14`'s NW ledge (`y=90`) | `JUMP IS 2` + `DOOR ≥ 0` | `C-13` hole `x=40..88` → `C-14` ledge → `NW-01` | Push `C-14` tunnel stopper |
| **NW-07 → NW-08** | `NW-07` W ledge across crusher ramp | `WATER IS LEFT` + `WATER IS SOLID` | W-ledge D hole `x=2..18` | `NW-08` stopper opens shaft to `NW-07` |
| **NW-08 → NW-09★** | Landing nook below glide band | `JUMP IS GLIDE` (`SOLID` off) | Glide `(290,103)→(90,170)` → pull `GLIDE` over `x=66..78` | Post-melt `WL-4c ↔ NW-08` |
| **NW-16 ↔ NW-01** | `NW-01` floor plug / `NW-16` ceiling | Normal floats up / weightless sinks | Melted standpipe weir | Two-way ring closure |
| **NW → Apex** | `APEX-1` down `WL-3b`'s 420c bore | `GRAVITY* IS` + S's staged `RIGHT` | Stage `RIGHT` at `WL-3b` → fall E into `APEX-1` | Drift return from `APEX-1` |

## 5. Home Puzzles, Destruction Gates & Switchboard Audit

### 5.1 Home Puzzles

1. **Gate & Hatch (`NW-03 → NW-04`, critical path):** Pull `LEFT*` in `NW-03`, snap `DOOR IS LEFT` in `NW-04` (Gate A opens, Hatch B shuts and latches). Die in the crusher holding `LEFT*` → it homes to `NW-03`, `ICE IS LEFT*` re-forms, and the berg climbs 45° up-left into the chimney.
2. **Double-Duty Berg (`WL-1a★ → WL-1b`, key loop):** Pull `UP*` (engine off), carry via `WL-4b`'s drop shaft into `WL-1b` (the berg drops into the bay, sealing the corridor and forming the step to the altar). Bring `WATER` and `JUMP` down to the floor, then step into the crusher holding `UP*` → it homes, the berg rises, and the corridor opens.

### 5.2 Destruction Gates

| Room | Material | Process | Opens | Safe globally? |
| --- | --- | --- | --- | --- |
| `NW-12★` | `ICE` glacier | `ICE IS WATER` (blocked by `ICE IS ICE`) | Lower arc | Yes |
| `NW-11` | `ICE` wall | `ICE IS WATER` / `WORD IS HOT` | Shortcut to `WL-2a` | Yes |
| `NW-14`, `NW-15`, `NW-16` | `ICE` plugs | `ICE IS WATER` | Float routes, spring falls | Yes |
| `WL-4b↔NW-02`, `WL-4c↔NW-08`, `NW-10` | `ICE` plugs | `ICE IS WATER` / `WORD IS HOT` | Ways east/back; `NW-10` floor door | Yes |
| `NW-15` | `ROCK` | NE `ROCK IS WEAK`/`SAND`/`ROCK HAS WATER` | Fast-pass alcove | Yes |

### 5.3 Switchboard Audit

- **Standing at start:** `[ICE] [IS] UP*` ×2 (`WL-1a★`), `[ICE] [IS] LEFT*` (`NW-03`), `[WATER] [IS] [WATER]` (`WL-3a`).
- **`WATER` states along critical path:** Normal (Act I) → `LEFT`+`SOLID` (`NW-07`) → Normal (leaving `NW-08`) → `UP` weightless (`NW-09★`..`NW-12★`) → `UP`+`DOWN` normal (`NW-12★` onward) → `UP`×2+`DOWN` weightless (`WL-2a` fetch, Act IV `NW-01` exit). Rising water (`UP`×2 without `DOWN`) pools against ceilings and pushes the player down (sink routes work; pull either `UP` to recover).
- **Cross-region S rules:** `SPRING IS LAVA` must be paired with reversible `SPRING IS WATER` or gated behind NW's `WL-2`/`NW-06` (02-world); `WORD IS HOT` must not be obtainable before NW's seal; `ICE HAS LAVA` stays contained in NW's basins/channels; `DOOR IS RIGHT` cannot unlatch `NW-04`'s pawl and shuts `NW-06`'s valve (no longer needed post-`NW-08`).
- **Failure states:** `SOLID` left in `NW-01`/`NW-02`/`NW-07` is forced out before leaving each area; `WATER IS LEFT` left in `NW-07` is recoverable post-melt via `WL-4c → NW-08 → NW-07`; `GLIDE` plugs `NW-08`'s trapdoor so it cannot be left behind; `UP*` or `LEFT*` pulled are recoverable by re-snapping or homing; `ICE IS ICE` left snapped simply delays melting until pulled at `WL-4c`.
- **Objects & Buttons:** `DOOR IS LEFT` / `LIFT IS LEFT` move only horizontal devices (Centre is all vertical). `JUMP IS GLIDE` requires no `JUMP IS JUMP` standing. `JUMP NEEDS WATER` refills on any water contact.

## 6. Word Copies & Homes (NW Water — 25 Screens)

| Word | Anchored | Loose (homes) | Notes |
| --- | --- | --- | --- |
| `WATER` | 19 (`NW-01`, `NW-02`, `NW-07`×2, `NW-09★`, `NW-10`, `NW-11`×2, `NW-12★`, `NW-13`, `NW-14`, `NW-16`, `WL-2a`, `WL-2b`, `WL-3a`×2, `WL-4a`×2, `WL-4b`) | 2 (`WL-1b` altar, `NW-15`) | `WL-1b`'s is the seal word; `NW-15`'s is the post-melt spare |
| `ICE` | 6 (`NW-03`, `NW-12★`, `WL-1a★`×2, `WL-2b`, `WL-4c`) | 1 (`WL-4c`, trial reward) | `ICE IS ICE` pause button |
| `JUMP` | 7 (`NW-08`, `NW-10`, `NW-11`, `NW-15`, `WL-1b`, `WL-4a`, `WL-4b`) | 1 (`WL-1b`, key reward) | — |
| `LIFT` | 1 (`NW-05`) | 0 | Home dock = E-end stop |
| `DOOR` | 2 (`NW-04`, `NW-06`) | 0 | Horizontal gates |
| `IS` | 24 (`NW-01..06`, `NW-07`×2, `NW-08`, `NW-09★`, `NW-11`, `NW-12★`×2, `NW-13`, `NW-14`, `NW-16`, `WL-1a★`×2, `WL-2a`, `WL-2b`×2, `WL-3a`, `WL-4a`, `WL-4c`) | 0 | — |
| `NEEDS` | 2 (`NW-15`, `WL-1b`) | 1 (`NW-10`, portable) | — |
| `SOLID` | 0 | 6 (`NW-01`, `NW-02`, `NW-07`, `NW-13`, `NW-16`, `WL-4a`) | Opens Centre→NE while standing |
| `LEFT` | 0 | 4 (`NW-03` `LEFT*`, `NW-05`, `NW-06`, `NW-07`) | — |
| `UP` | 0 | 3 (`WL-1a★` `UP*`, `NW-09★`, `NW-14`) | — |
| `DOWN` | 0 | 1 (`NW-11`) | — |
| `GLIDE` | 0 | 1 (`NW-08`, gallery E end) | Carried out of `NW-08` |
| `COLD` | 0 | 1 (`WL-2a`, basin floor) | — |
| `FLOAT` | 0 | 1 (`WL-2b`, high ledge) | — |
| **Total** | **61** | **22** | **83 word tiles across 25 screens** |
