# Design: Remove Long Reset, Pure Softlock Fixes & Word-Homing Tutorial (`C-07b`)

**Date:** 2026-12-27  
**Status:** Approved by director (builder-checked & revised)  
**Marking:** *(director)* = decided with the director in conversation; *(designer call)* = designer's proposal, open to revision.

---

## 1. Intent & Why

Two tightly linked problems showed up during Centre playtesting:

1. **The hidden "long reset" broke the game's design integrity.** Holding reload past the `0.5s` room restart for an extra `1.0s` while standing still (`Life.send_words_home()`) snowballed into an invisible cross-room recall engine with special-case checks for `GRAVITY`, `JUMP`, `LIFT`, and paired `JUMP IS DOWN` words. It felt magical and arbitrary rather than honest to a physical-rules metroidvania.
2. **Players get stuck at `C-07` (Home Puzzle #1) without discovering word homing.** `C-02` only teaches water-homing if a player *accidentally* drops `DOWN*` into its pool; most players keep `DOWN*` on dry rock, arrive at `C-07` (where `UP*`'s home in `C-06` is off-screen), and never realize deep water returns a word to its home slot and re-activates its sentence remotely. Even when a word *does* sink in water, it sits motionless for 2 seconds and silently fades away with no visual link to its home glyph.

This design removes the long reset completely, eliminates the softlocks it was patching through pure level and rule design (including removing horizontal throws so words can't be flung onto unreachable high ledges), adds an optional east-of-`C-07` room (`C-07b`) that teaches water-homing on a single screen using standard global `DOOR` rules with a sneak peek into a placeholder `NE-01` room, and adds clear global visual cues for all word homing.

---

## 2. Goals, Non-Goals & Anti-Goals

### Goals
- Remove the long reset (`Life.home_hold`, `Life.send_words_home()`, and `Homing`'s cross-room recall helpers) while keeping **short reset** (`0.5s` hold = pure Celeste-style room rewind) *(director)*.
- Remove **horizontal throws** (while keeping vertical/downward throws) so loose words cannot be flung across gaps onto unreachable ledges *(director)*.
- Close all remaining softlock classes purely via level geometry and clean general rules — with **no global reset or pause-menu escape hatch** *(director)*.
- Give players who reach `C-07` optional access to **`C-07b`** (east of `C-07`), a same-screen mirror of word-homing using **100% ordinary global rules** so water-homing clicks without text *(director)*.
- Reward solving `C-07b` with a grated preview corner looking into a **placeholder `NE-01` room** that will be replaced by the real NE Sand room when NE is built *(director)*.
- Apply **global homing visual cues** (drown/burial buildup pulse, homing trail toward home, arrival flash) to **every** homing event in the game *(director)*.

### Non-Goals
- Building playable NE Sand gameplay, NE words, or an early NE diorama inside `NE-01` *(director: placeholder only for now)*.
- Rewriting NE Sand's puzzle designs or vertical shaft layout *(director: keep NE doc changes minimal)*.
- Re-stepping all 33+ Centre rooms on all 4 walls/ceilings for deliberate cross-room turned gravity outside `CORE-2` / `CL-2b` / `APEX-1` / `APEX-2` *(director)*.

### Anti-Goals
- **Hidden or magic rule exceptions** (no per-noun recall hacks, no "stand still to trigger secret reset", no local-only door/lift rules).
- **Sequence-breaking `C-07`'s NE crossing** (`C-07`'s east channel to `C-07b` must never allow reaching `C-07`'s NE ledge via `JUMP IS 2`, `JUMP IS UP`, `COYOTE 3..5`, or word-stairs before `WATER IS SOLID` / `WATER IS COLD` / `JUMP NEEDS WATER`).
- **Breaking Centre's starting switchboard sums** (`DOOR = -1`, `LIFT = -1`, `GRAVITY IS DOWN`, `JUMP IS 1`, `JUMP NEEDS GROUND` must remain exact at game start, verified by `tests/test_levels.gd`).
- **Spoiling `C-07` before reaching it** (`C-07b` is only reachable after reaching `C-07`).

---

## 3. Constraints

- **Global rules (`01-gdd.md §1`):** Every snapped sentence anywhere is true everywhere; `C-07b`'s doors and sentences are 100% ordinary global `DOOR` objects/rules and leave Centre's global switchboard unchanged when at home.
- **Room-locked camera & 2D integer grid (`RoomMap`):** A preview corner into another room requires sharing a grid edge with that room. `WorldData.grid_size` defaults to `(14, 12)` and is set to `(15, 12)` in `levels/world.tres` without changing the default in `world_data.gd`.
- **Automated level checks (`tests/test_levels.gd`):** Shared openings in `03-region-centre.md §1.1` are validated against both room PNGs and against all `03-region-*.md` room grid coordinates; `test_every_room_of_the_doc_is_at_its_place()` checks room count and screen rects; `play all` verifies all routes.
- **Purely visual homing cues:** New homing VFX must not alter `Homing.lost_after` (`2.0s`), `Homing.fade_time` (`0.2s`), physics collisions, or route determinism.

---

## 4. Approaches Considered

### Part 1: Removing Long Reset & Preventing Softlocks

| Approach | Summary | Trade-off | Verdict |
| --- | --- | --- | --- |
| **1. Pause-menu "Return to Start & Reset Words"** | Delete long reset; add a confirmed pause-menu warp to `C-01` that homes all words. | Zero special-case code and exploit-proof, but relies on a menu escape hatch. | Rejected |
| **2. Pure level & rule redesign (no global reset)** | Delete long reset; remove horizontal throws; close all softlocks directly in room geometry and general physics/movement rules. | 100% menu-free, honest physical world; eliminates unreachable high-ledge throws across the whole game; accepts deliberate cross-room turned-gravity traps outside Core/Apex. | **Chosen *(director)*** |
| **3. Hybrid (local fixes + pause-menu backstop)** | Fix unfair local traps in geometry and keep a pause-menu warp for bizarre cross-room states. | Still keeps a menu warp. | Rejected |

### Part 2: Optional Word-Homing Tutorial (`C-07b`)

| Choice | Options Considered | Trade-off | Verdict |
| --- | --- | --- | --- |
| **Placement** | West `(8,3)` vs. **East `(10,3)`** (swim across `C-07` water, borders NE) | East gets stuck players into `C-07`'s water and directly borders a real future NE room, with a minimal 1-column shift of unbuilt NE rooms. | **East `(10,3)` *(director)*** |
| **Reward now** | Playable NE Sand diorama now vs. **Placeholder `NE-01` room** replaced later | Placeholder avoids throwaway NE work while keeping the real room-camera peek structure ready for when NE is built. | **Placeholder `NE-01` *(director)*** |
| **Tutorial contraption** | `0`-net `LIFT` lift vs. **`0`-net global `DOOR` opposing gates** | Stuck players arrive at `C-07` with `C-06`'s `UP*` already pulled (`LIFT = -1`), so a `0`-net `LIFT` lift wouldn't rise. Global `DOOR` is `+1` on arrival and untouched by `C-06`, using 100% ordinary global `DOOR` rules with zero local exceptions. | **Global `DOOR` opposing gates *(designer call, confirmed global-only by director)*** |
| **Tutorial style** | **Same-screen mirror + global visual cues** vs. Two-beat forced drop vs. Dual water+lava demo | Pure eureka on one sightline + clear global homing VFX everywhere. | **Same-screen mirror + global VFX *(director)*** |

---

## 5. Detailed Design

### Part 1A: Delete the Long Reset

- **`game/rooms/life.gd`:**
  - Remove `home_hold`, `MOVES`, `_kept`, `send_words_home()`, and the `restart_hold + home_hold` branch in `_physics_process()`.
  - Keep `restart_hold` (`0.5s`) and `restart()` as the Celeste-style current-room entry rewind.
  - Keep `die()` unchanged (sends carried piece home, leaves room state intact, respawns at safe entrance).
  - Keep `_here` / `arrive_time` / `grip_time` room-arrival guard unchanged.
- **`game/rooms/room_snapshot.gd`** *(designer call)*:
  - In `RoomSnapshot.restore()`, also restore words that started inside this room (`words.has(w)`) even if they crossed into an adjacent room during this visit (while still leaving words mid-homing alone). Strictly local to the room being restarted; prevents throwing or dropping a word across a room border from escaping a short `restart`.
- **`game/homing.gd`:**
  - Remove the long-reset-only helpers: `_home_sentences()`, `_slot_waits_for()`, `home_sentence_words()`, `words_raising()`, `_pull()`, and `jump_downs_for()`.
- **Docs (`01-gdd.md §6`, `03-region-centre.md §0.5/§7.2`, `docs/level-authoring.md`):**
  - Remove all long-restart rules and update with the throw rules and pure-design invariants below.

---

### Part 1B: Remove Horizontal Throws *(director)*

In **`game/player/player.gd`** (`_grab_or_release()`):
- **Neutral, `LEFT`, or `RIGHT` (`aim.y == 0` in gravity frame):** gently sets the carried piece down beside the player (`_set_down()`, zero launch velocity, zero recoil). No sideways throw.
- **`UP`, `UP-LEFT`, or `UP-RIGHT` (`aim.y < 0` in gravity frame):** throws **straight UP** (`aim = Vector2(0, -1)` in gravity frame) at `throw_speed`, zero horizontal velocity and zero recoil *(designer call: removing up-diagonals alongside pure horizontal throws is required so words still cannot arc sideways onto `CL-2a`/`C-12` high ledges or over `C-09`/`C-17` guard lips)*.
- **`DOWN` on the floor:** sets the piece down beside the player (unchanged).
- **`DOWN` in mid-air, or `DOWN-LEFT` / `DOWN-RIGHT` (on floor or in air):** throws straight down or down-diagonal (`aim.y > 0`, unchanged) — lets players cleanly toss words down into water basins (`C-02`, `C-07`, `C-07b`, `CL-1b`) and down floor drop-grate slots (`NW-02`, `NW-04`) while never arcing upward onto a high ledge or over a guard lip.

**Consequences (all positive):**
- Eliminates `CL-2a/word-on-landing`, `C-12` high-ledge stranding, `C-09` shelf/west-step throw-outs, `C-17` basin-lip throw-outs, `C-16` hole throw-outs, `C-01` east-step throw-outs, and all sideways throw-recoil exploits in `CL-4a`/`CL-4b`.
- Preserves every vertical throw puzzle in Centre (`CL-4b` chimney, `C-01` `NOT` slot, `APEX-1`/`APEX-2`, overhead crossings/slots) and NW (`NW-01` chimney, `NW-02`/`NW-04` floor drop-grate knock-outs).
- *Existing Centre routes using `throw left`/`throw right` to snap into wall/overhead slots (`C-02/put-back`, `C-11/flip`, `C-15/sentence`, etc.) or toss into water (`C-07/solve`, `CL-1b/solve`):* update to walk up and set down / `throw up` (for slots) or `throw down-right`/`down-left` (for water pools). In `C-15`, ensure the vertical `[LIFT] [IS] _` slot in the grotto is reachable by hand/vertical throw from the floor.
- *Future doc note (`03-region-s-fire.md`):* note that `S-08`'s `WORD IS FLOAT` step will adapt to jumping + releasing/down-diagonal placement when S Fire is built.

---

### Part 1C: Pure Level & Rule Softlock Fixes

#### 1. `JUMP = 0` and `JUMP IS DOWN` Cross-Room Locks *(designer call)*
**Invariant:** *No room holding a `JUMP IS _` slot can be exited while `JUMP` has 0 charges or points `DOWN`, and no word can be dropped into deep water from inside a `JUMP`-guarded pit.*

- **`C-01` east exit:** Add a jump-required step (`~28c` high on the `C-01` side, droppable coming back west from `C-02`). With horizontal throws removed, a player with `JUMP = 0` can neither walk out to `C-02` nor throw a number over the step into `C-02`.
  - *Effect:* Eliminates `C-02/jump-lost`, `CL-4a/one-in-coyote`, and `CL-4b/no-jump`, and sharpens Frame 1's tutorial beat.
- **`C-09`, `C-12`, `C-16`/`C-17`:** With horizontal and up-diagonal throws removed, their existing step/lip guards (`40c` step in `C-09`, `40c` lip in `C-12`, `40c` basin lip in `C-17`) already prevent throwing words out when `JUMP` is broken! Make `C-16`'s west floor walkable back to the `C-16`/`C-17` ramp (replacing the `35c` west step out of the well hole with a walkable `45°` slope) so a word dropped on `C-16`'s west floor is always reachable without a jump (`C-16/up-lost`).

#### 2. `LIFT <= 0` East-Half Strand Locks *(designer call)*
- **`C-08` ↔ `C-07` permanent stopper shortcut (mirrors `C-04` ↔ `C-05`):**
  - Add a **required pushable stone stopper** (`24×16`) in `C-08` blocking the path west from the lift arrival floor toward `C-09`, sealing a stepped return shaft (`≤44c` steps) down to `C-07`'s landing/shelf area.
  - Pushing the stopper west drops it into a flush recess (clear of paths) and permanently opens the `≤44c` stepped climb between `C-07` and `C-08`.
  - First visit to `C-08` still strictly requires solving Home Puzzle #1 in `C-07`; every subsequent visit keeps `C-07 ↔ C-08` permanently two-way, eliminating `C-07/up-in-west*`, `C-07/up-in-jump`, and `C-07/lift-down-own`.

#### 3. Zero-G & Turned-Gravity Recovery (`CORE-2`, `CL-2b`, `APEX-1`, `APEX-2`)
- **Zero-G gentle float-steering (`game/player/player.gd`) *(designer call)*:**
  - Revise `03-region-centre.md §0.1`: in zero-G (`gravity == Vector2i.ZERO`), holding direction keys applies slow, gentle omnidirectional float-steering (max drift `~55–65 c/s`), while wall push-offs (`JUMP`), `DASH`, and `CLIMB` still launch at full speed. Eliminates mid-air stranding in `CORE-2`, `CL-2b`, `CL-1b`, `APEX-1`, and `APEX-2`.
- **Stepped `CORE-2`, `CL-2b`, `APEX-1`, and `APEX-2` *(director: option 3a)*:**
  - Ensure `APEX-1` and `APEX-2`'s antechambers (and `CORE-2`/`CL-2b` doorway returns) have `≤44c` steps along both `x` and `y` axes so `APEX-2`'s gravity niche and `DOWN` pocket are always reachable under `UP`, `DOWN`, `LEFT`, and `RIGHT` gravity (including after leaving to `APEX-1` and returning).
  - Deliberate cross-room turned-gravity traps in earlier Centre rooms outside `CORE-2`/`CL-2b`/`APEX-1`/`APEX-2` are accepted *(director)*.

#### 4. Unjammable Stoppers & `C-07` Landing Edge *(designer call)*
- **Crate-push word displacement (`game/objects/object_system.gd`):**
  - Whenever a crate is being pushed by the player or settling under gravity in the current room and **any** loose non-slotted, non-carried word obstructs its forward/settling path (even with open air behind the word, as in `C-14/mouth-words-3`, as well as in tight bowls like `CL-2b/bowl-word`), displace the blocking word (or small loose snapped group, without unlinking live sentences unless no group spot fits) to the nearest reachable free spot clear of the crate (preferring upward/away from the crate's push direction).
  - Displacement MUST respect walls and grates (using reachability from the word's side of any wall/grate so a crate can never clip a word through a grate into a locked area or preview corner). Never home a word via crate-push.
- **`C-07` landing edge:**
  - Bevel/recess `C-07`'s landing edge on the shaft side so a loose word set down on `C-07`'s landing cannot overhang into the lift track and jam the descending lift (`C-07/restart-long`).

---

### Part 2A: Optional Word-Homing Tutorial (`C-07b`) & Placeholder `NE-01`

#### Grid Layout (Minimal NE Change)
- Set `grid_size = Vector2i(15, 12)` in `levels/world.tres` (keeping the default `(14, 12)` in `world_data.gd` untouched).
- Place **`C-07b`** at **`(10,3)`** (east of `C-07 (9,3)`).
- Place **`NE-01` (placeholder)** at **`(11,3)`** (east of `C-07b`).
- In `docs/design-docs/03-region-ne-sand.md` (doc-only update, since NE isn't built yet): shift NE's `x=10..13` columns east by 1 to `x=11..14`, and widen the four west-border rooms `NE-06`, `NE-03`, `NE-02`, and `NE-16` to `2×1` (`x=10..11`). Every existing Centre touchpoint (`C-08`, `C-06`, `CL-4c`, `NE-04`, `NE-05`) and every internal vertical shaft in NE remains 100% aligned with zero NE room redesigns:

```
        x=8      x=9      x=10      x=11     x=12     x=13     x=14
y=0   [SL-3b]  [NE-05]  [NE-06 (2×1) ────] [NE-07]  [NE-08]  [NE-09]
y=1   [SL-3a]  [NE-04]  [NE-03 (2×1) ────] [SL-4a]  [SL-4b]  [NE-10]
y=2   [C-09]   [C-08]   [NE-02 (2×1) ────] [SL-1a★] [SL-1b]  [NE-11★]
y=3   (solid)  [C-07]   [C-07b]   [NE-01*] [SL-2a]  [SL-2b]  [NE-12]
y=4   [CL-2b]  [C-06]   [NE-16 (2×1) ────] [NE-15]  [NE-14★] [NE-13]
y=5   [CL-2a]  [C-05]   [CL-4c]
```
*(`NE-01*` = placeholder room built now, replaced in-place by the full `NE-01` when NE Sand is built.)*

#### `C-07` → `C-07b` Waterline Channel (Immune to `COYOTE 5` & Word-Stairs) *(designer call)*
- Extend `C-07`'s `y=150` deep water basin (`y=150..266`, no shallow ramp inside `C-07`) continuously across the `C-07 ↔ C-07b` east border (`x=480`) under a solid bedrock roof at **`y=130`** (`20c` headroom above the `y=150` waterline, running from `C-07 x=392` straight across into `C-07b x=40`).
- Inside `C-07b`, the entry pool (`y=150`, fed by its own local trickle `RoomSpring` at `y=150` so off-screen pause never breaks the seam) rises on a walkable 45° east bank starting at **`C-07b x ≥ 40`** (world `x ≥ 520`, which is **`>130c` east** of `C-07`'s `x=387` NE-ledge gap — strictly beyond `COYOTE 5`'s `110c` max reach, with zero shallow floor inside `C-07` for word-stairs).
- **Reserved upper corridor in `C-07b`:** `y=32..56` along `C-07b`'s ceiling stays solid rock for now (will connect `C-07`'s `y=56` NE ledge straight through to `NE-01` when NE is built).

#### `C-07b` Room Design — Same-Screen Mirror Word-Homing Tutorial
```
C-07 (9,3)               C-07b (10,3)                               NE-01 placeholder (11,3)
┌────────────────┐       ┌──────────────────────────────────┐       ┌────────────────────────┐
│      NE ledge ─┼───────┼─ [reserved rock y=32..56] ───────┼───────┼─ (future NE-01 entry)  │
│  lift  teeth   │       │  [DOOR][IS][DOWN]×2 (niche)      │       │                        │
│  ===  \ /\ /   │       │      ┌─── one-way return ◀──┐    │       │                        │
│  y=130 ════════╪═══════╡   drop grate               │    │       │                        │
│  ~~~water~~~~~~┼───────┼~~\  [DOOR][IS]  ║G1    ║G2  │ E ─┼───────┼─┐ grated preview       │
│  ~~~~~~~~~~~~~~│       │~~~\   [UP*]     ║(bot) ║(top)═══ │       │ │ corner (placeholder, │
│  ~~~~~~~~~~~~~~│       │    ═════════════╩~well~╩════════ │       │ │ replaced by real     │
└────────────────┘       └──────────────────~58c~~──────────┘       └─┴─ NE-01 later) ───────┘
```

- **100% ordinary global `DOOR` rules, zero global ripple:**
  - Anchored `[DOOR] [IS] [DOWN]` ×2 (`-2`, crossing on shared `[DOWN]`, visible in a sealed wall niche) + loose crossing `[DOOR] [IS] UP*` ×2 (`+2`, shared loose `UP*` whose home is that slot).
  - When `UP*` is home: `C-07b` adds `+2 - 2 = 0` to global `DOOR` (Centre starts at `DOOR = -1`, and arrives at `C-07` at `DOOR = +1`, completely unchanged).
  - Because `C-06` only modifies `LIFT` (never `DOOR`), **`C-07b` works identically even when the player has just pulled `C-06`'s `UP*` (`LIFT = -1`)!**
  - Both gates in `C-07b` are ordinary global vertical-track `RoomDoor` objects:
    - **Gate 1 (Bottom-open):** closed at `DOOR = +1`, sinks open at `DOOR < 0`.
    - **Gate 2 (Top-open):** open at `DOOR = +1`, slides shut at `DOOR < 0`.
- **Same-screen sightline & flow:**
  1. Player swims east from `C-07` into `C-07b` at `DOOR = +1`. They see `[DOOR] [IS] UP*` ×2 right beside closed Gate 1, a steep-walled **`≥58c`-deep water well** immediately behind Gate 1 (with a walkable 45° bank on its east side so the player never traps themselves, and steep/undercut rock under the well lip so any dropped word sinks past `48c`), and open Gate 2 beyond the well leading to `NE-01`'s east opening.
  2. Player pulls `UP*` → global `DOOR` flips `+1 → -1` → **Gate 1 sinks open**, **Gate 2 slides shut**, and **`UP*`'s faint home glyph glows right beside Gate 1 on the exact same screen**.
  3. Player walks through Gate 1 carrying `UP*` into the mid chamber: Gate 2 is now shut in front of them, and the deep water well sits right at their feet.
  4. Player drops or tosses (`down-right`/`down`) `UP*` into the deep water well → **on the exact same screen**, they watch `UP*` sink, pulse/shimmer during the 2s timer, streak back to its home glyph in `[DOOR] [IS] UP*` ×2 with a bright arrival flash → global `DOOR` flips `-1 → +1` → **Gate 1 closes behind them and Gate 2 slides open**, revealing the east walkway into the placeholder `NE-01` preview corner!
  5. **Exit back to `C-07`:** Above Gate 2 / the mid chamber, a stepped ledge (`≤44c`) leads to a one-way upper walkway back over Gate 1 with a one-way `drop` grate back onto `C-07b`'s entry floor (so you can never be trapped behind Gate 1 at `DOOR = +1`, and can never bypass Gate 1 going east!).
  6. **Zero-softlock check:** Because horizontal throws are gone and the upper return walkway is guarded by a one-way `drop` grate, `UP*` can't be thrown past Gate 1 or Gate 2; if dropped dry in the mid-chamber while `DOOR = -1`, Gate 1 is open so you can always walk back to grab it.

#### Placeholder `NE-01` Room (`levels/rooms/NE-01.tscn`, at `(11,3)`)
- Minimal placeholder room (no playable words, no NE mechanics yet) *(director)*.
- West edge holds a **grated preview corner** meeting `C-07b`'s east doorway (grate blocks player/words/`BLINK`, safe entrance marker inside the corner, no jump required to enter/leave).
- Beyond the grate sits a clean placeholder cave silhouette ready to be replaced in-place by the real `NE-01` when NE Sand is built.

---

### Part 2B: Global Homing Visual Cues *(director: applies to ALL homing)*

Implemented in `game/homing.gd` (with a lightweight drawing/effect overlay node under `Homing` so it applies uniformly to every word homing from water, sand burial, lava, out-of-world, or player death):

1. **Buildup shimmer (`_lost[w]` from `0` to `lost_after`):**
   - While a word accumulates drown or burial time (`_lost.get(w, 0.0) > 0.0`), pulse its tint toward bright white/gold (pulse speed ramping up as `_lost[w] / lost_after` approaches `1.0`) and emit subtle rising glint particles. Clears immediately if rescued or moved out of danger.
2. **Homing streak / trail (`send_home(w)` through `2 * fade_time`):**
   - When `send_home(w)` fires (from any cause: water, burial, lava, out-of-world, or death), spawn a **glowing homing mote with a fading trail** that streaks smoothly from the word's lost position toward `home_centre(w)` over `fade_time` (`0.2s`).
   - Same-screen (`C-07b`, `C-02`): player watches the light fly straight into the home glyph. Cross-room (`C-07` → `C-06`, `CL-1b` → `CL-1a`): player sees the trail streak off-screen in the direction of the word's home room.
3. **Arrival flash (`place(w)`):**
   - When `place(w)` places the word back at `home_centre(w)`, emit a brief bright flash / expanding square outline pulse around the word and its home glyph.

*(Purely visual — zero changes to `lost_after`, `fade_time`, physics ticks, or route determinism.)*

---

## 6. Verification & Route Migration

- **Unit tests (`tests/test_life.gd`, `tests/test_routes.gd`, `tests/test_levels.gd`, `tests/test_player.gd`):**
  - Remove long-restart tests (`send_words_home`, `test_a_long_restart_sends_words_home`).
  - Add tests for: horizontal/up-diagonal throws disabled while vertical/down-diagonal throws remain; `RoomSnapshot.restore()` restoring entry-room words that crossed a border; zero-G gentle float-steering; crate-push displacing blocking loose words without crossing grates; global homing VFX lifecycle; `test_levels.gd` updated for `C-07b` + placeholder `NE-01` (verifying starting sums remain `DOOR = -1`, `LIFT = -1`).
- **Existing routes:**
  - Update routes that used `throw left`/`throw right` to set down / `throw up` / `throw down-left`/`down-right`.
  - Migrate every `restart long` route to verify pure-design recovery without long reset (`C-01` step guard, `C-08` stopper shortcut, zero-G steering, stepped `APEX-1`/`2`, crate word displacement, no horizontal throws into `CL-2a`/`C-09`/`C-17`, `C-16` walkable W floor, `C-07` beveled lip).
- **New routes:**
  - `C-07b/solve` (swim from `C-07` → pull `UP*` → pass Gate 1 → sink `UP*` in well → pass Gate 2 → enter placeholder `NE-01` preview corner → return via upper walkway to `C-07`), both with `C-06`'s `UP*` home (`LIFT = +1`) AND with `C-06`'s `UP*` pulled (`LIFT = -1`).
  - `C-07/gate-east-ne` (verify `JUMP IS 2`, `JUMP IS 1 + UP`, `COYOTE 5`, and word-stairs from `C-07`'s east channel / `C-07b`'s bank cannot reach `C-07`'s NE ledge without `WATER IS SOLID`/`COLD`/`JUMP NEEDS WATER`).
  - `C-08/stopper` (verify `C-08`'s stopper blocks W path until pushed and opens permanent `C-07 ↔ C-08` steps).
  - Full `play all`, `bash tests/run.sh`, and `C-01/critical-path.txt` pass with 0 failures.

---

## 7. Left to the Builder

- Exact cell coordinates for `C-01`'s east step, `C-16`'s west slope, `C-08`'s stopper chute & steps, `APEX-1`/`APEX-2`'s stepped walls, `C-07`'s beveled landing lip and `y=130` east channel, `C-07b`'s room sketch & roughening, and `C-15`'s vertical slot reachability without horizontal throw.
- Exact tuning values for zero-G float-steering speed/acceleration/drag in `player.gd`.
- Exact visual polish (colors, curve/arc, particle counts, pulse timing) for the global homing VFX in `homing.gd`, and placeholder cave look for `NE-01.tscn`.
- Exact `free_spot` reachable-search offset order when a pushed crate displaces a blocking loose word.
