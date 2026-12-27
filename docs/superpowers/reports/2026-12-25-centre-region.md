# Centre region report — 29 new rooms, the finale and the whole path

**Task:** build the remaining Centre screens (`C-05`–`C-18`, `CL-1a`–`CL-5b`, `CORE-1`–`2`, `APEX-1`–`2`), prove them with routes, add the preview corners, and play a new game from `C-01` through the critical path to the NW ledge.

**Status:** done. No `roughen` issue is left in any of the 33 Centre rooms. The last fix (long restart when gravity is not `DOWN`) is in this tree with its test and two regression routes.

## What is here

- All 33 Centre screens in the world: the director's `C-01`–`C-04` with only the named openings added, and the 29 new rooms built, shaped and roughened.
- Two preview corners in Centre: `C-06` through `CL-2b`'s east edge (loose `IS` in view), and the window loop from `CL-3a` through the top corners of `CORE-2` and `CORE-1` to `CL-3b` (the gravity sentence and the three seals in view).
- The wordless radiant fluid (`radiant`), the beacon that stays lit for good, the sealed Core matter (`rock_seal`, `ice_seal`, `wood_seal`) and the final lock in `APEX-2`.
- **One route from a new game:** `levels/routes/C-01/critical-path.txt` starts at `C-01 start` with no setup and follows Centre doc §5 steps 1–8 to the NW ledge of `C-14`.
- This report with a picture of every room, route results, changes from the design docs, every use of bedrock in a preview corner, and the doubts left for the director.

**Checks on the finished tree**

| Check | Result |
| --- | --- |
| `godot --headless --path . -s res://tools/level.gd -- play all` | **332 routes, 0 failed** |
| `levels/routes/C-01/critical-path.txt` | **PASS, 206.3 s**, 0 deaths |
| `bash tests/run.sh` | **ALL TESTS PASSED** |
| `roughen <room> --check` for all 33 rooms | **0 issues** |
| New fix: `APEX-2/stuck-left.txt`, `APEX-2/stuck-right.txt` | **both PASS**; the long restart sends a hanging `GRAVITY IS LEFT/RIGHT` home and the short restart leaves it |

## Pictures of every room

These are game screenshots (`play <room> --shots`), one per room, not the editor terrain sheets. Click one for the full-size 1440×810 picture.

### Main loop (`C-01`–`C-18`)

<table>
<tr>
<td align="center"><a href="2026-12-25-centre-region/C-01.png"><img src="2026-12-25-centre-region/C-01.png" width="340"><br><b>C-01</b><br>Start / Skylight</a></td>
<td align="center"><a href="2026-12-25-centre-region/C-02.png"><img src="2026-12-25-centre-region/C-02.png" width="340"><br><b>C-02</b><br>First Break, Sinking Lesson & S-Crossing</a></td>
<td align="center"><a href="2026-12-25-centre-region/C-03.png"><img src="2026-12-25-centre-region/C-03.png" width="340"><br><b>C-03</b><br>Coyote Hall</a></td>
</tr>
<tr>
<td align="center"><a href="2026-12-25-centre-region/C-04.png"><img src="2026-12-25-centre-region/C-04.png" width="340"><br><b>C-04</b><br>Lift Counterweight & Trial Gate</a></td>
<td align="center"><a href="2026-12-25-centre-region/C-05.png"><img src="2026-12-25-centre-region/C-05.png" width="340"><br><b>C-05</b><br>Downward Anchor, Stopper & Loop 2 Gate</a></td>
<td align="center"><a href="2026-12-25-centre-region/C-06.png"><img src="2026-12-25-centre-region/C-06.png" width="340"><br><b>C-06</b><br>Lift Counterweight #1 & Sand Preview</a></td>
</tr>
<tr>
<td align="center"><a href="2026-12-25-centre-region/C-07.png"><img src="2026-12-25-centre-region/C-07.png" width="340"><br><b>C-07</b><br>Spring Basin — Home Puzzle #1 & NE Crossing</a></td>
<td align="center"><a href="2026-12-25-centre-region/C-08.png"><img src="2026-12-25-centre-region/C-08.png" width="340"><br><b>C-08</b><br>NE Corner & Basin Overlook</a></td>
<td align="center"><a href="2026-12-25-centre-region/C-09.png"><img src="2026-12-25-centre-region/C-09.png" width="340"><br><b>C-09</b><br>Wood Span & JUMP IS UP Intro</a></td>
</tr>
<tr>
<td align="center"><a href="2026-12-25-centre-region/C-10.png"><img src="2026-12-25-centre-region/C-10.png" width="340"><br><b>C-10</b><br>Bolted Lift Gallery</a></td>
<td align="center"><a href="2026-12-25-centre-region/C-11.png"><img src="2026-12-25-centre-region/C-11.png" width="340"><br><b>C-11</b><br>Centre Crown — Far-Side Flip</a></td>
<td align="center"><a href="2026-12-25-centre-region/C-12.png"><img src="2026-12-25-centre-region/C-12.png" width="340"><br><b>C-12</b><br>NW Gallery — JUMP IS 2 Gate</a></td>
</tr>
<tr>
<td align="center"><a href="2026-12-25-centre-region/C-13.png"><img src="2026-12-25-centre-region/C-13.png" width="340"><br><b>C-13</b><br>NW Drop Perch</a></td>
<td align="center"><a href="2026-12-25-centre-region/C-14.png"><img src="2026-12-25-centre-region/C-14.png" width="340"><br><b>C-14</b><br>West Wall — Enclosed NW Chamber</a></td>
<td align="center"><a href="2026-12-25-centre-region/C-15.png"><img src="2026-12-25-centre-region/C-15.png" width="340"><br><b>C-15</b><br>West Well Drop</a></td>
</tr>
<tr>
<td align="center"><a href="2026-12-25-centre-region/C-16.png"><img src="2026-12-25-centre-region/C-16.png" width="340"><br><b>C-16</b><br>West Well Chimney</a></td>
<td align="center"><a href="2026-12-25-centre-region/C-17.png"><img src="2026-12-25-centre-region/C-17.png" width="340"><br><b>C-17</b><br>West Foundry</a></td>
<td align="center"><a href="2026-12-25-centre-region/C-18.png"><img src="2026-12-25-centre-region/C-18.png" width="340"><br><b>C-18</b><br>Climb the Locked Door</a></td>
</tr>
</table>

### Side loops (`CL-1a`–`CL-5b`)

<table>
<tr>
<td align="center"><a href="2026-12-25-centre-region/CL-1a.png"><img src="2026-12-25-centre-region/CL-1a.png" width="340"><br><b>CL-1a</b><br>Loop 1: Hidden Counterweights</a></td>
<td align="center"><a href="2026-12-25-centre-region/CL-1b.png"><img src="2026-12-25-centre-region/CL-1b.png" width="340"><br><b>CL-1b</b><br>Loop 1: The 2 Pit — Home Puzzle #2</a></td>
<td align="center"><a href="2026-12-25-centre-region/CL-2a.png"><img src="2026-12-25-centre-region/CL-2a.png" width="340"><br><b>CL-2a</b><br>Loop 2: IS Approach</a></td>
</tr>
<tr>
<td align="center"><a href="2026-12-25-centre-region/CL-2b.png"><img src="2026-12-25-centre-region/CL-2b.png" width="340"><br><b>CL-2b</b><br>Loop 2: Key Loop IS</a></td>
<td align="center"><a href="2026-12-25-centre-region/CL-3a.png"><img src="2026-12-25-centre-region/CL-3a.png" width="340"><br><b>CL-3a</b><br>Loop 3: Window Loop East</a></td>
<td align="center"><a href="2026-12-25-centre-region/CL-3b.png"><img src="2026-12-25-centre-region/CL-3b.png" width="340"><br><b>CL-3b</b><br>Loop 3: Window Loop West</a></td>
</tr>
<tr>
<td align="center"><a href="2026-12-25-centre-region/CL-4a.png"><img src="2026-12-25-centre-region/CL-4a.png" width="340"><br><b>CL-4a</b><br>Loop 4: Trial Loop COYOTE (1/3)</a></td>
<td align="center"><a href="2026-12-25-centre-region/CL-4b.png"><img src="2026-12-25-centre-region/CL-4b.png" width="340"><br><b>CL-4b</b><br>Loop 4: Trial Loop COYOTE (2/3)</a></td>
<td align="center"><a href="2026-12-25-centre-region/CL-4c.png"><img src="2026-12-25-centre-region/CL-4c.png" width="340"><br><b>CL-4c</b><br>Loop 4: Trial Loop COYOTE (3/3)</a></td>
</tr>
<tr>
<td align="center"><a href="2026-12-25-centre-region/CL-5a.png"><img src="2026-12-25-centre-region/CL-5a.png" width="340"><br><b>CL-5a</b><br>Loop 5: Secret Loop NOT (1/2)</a></td>
<td align="center"><a href="2026-12-25-centre-region/CL-5b.png"><img src="2026-12-25-centre-region/CL-5b.png" width="340"><br><b>CL-5b</b><br>Loop 5: Secret Loop NOT (2/2)</a></td>
</tr>
</table>

### Core and Apex (`CORE-1`–`2`, `APEX-1`–`2`)

<table>
<tr>
<td align="center"><a href="2026-12-25-centre-region/CORE-1.png"><img src="2026-12-25-centre-region/CORE-1.png" width="340"><br><b>CORE-1</b><br>Three-Seal Vault</a></td>
<td align="center"><a href="2026-12-25-centre-region/CORE-2.png"><img src="2026-12-25-centre-region/CORE-2.png" width="340"><br><b>CORE-2</b><br>Gravity Heart</a></td>
<td align="center"><a href="2026-12-25-centre-region/APEX-1.png"><img src="2026-12-25-centre-region/APEX-1.png" width="340"><br><b>APEX-1</b><br>Apex Approach</a></td>
</tr>
<tr>
<td align="center"><a href="2026-12-25-centre-region/APEX-2.png"><img src="2026-12-25-centre-region/APEX-2.png" width="340"><br><b>APEX-2</b><br>Apex Summit — Finale</a></td>
</tr>
</table>

## Route results

- **The new-game route:** `start C-01 start`, no `put`/`set`/`add`; it plays `C-01 → C-02 → C-03 → C-04 → C-05 → C-06 → C-07 (HP#1) → C-08 → C-09 (shelf) → C-10 → CL-3a → the Core corner → CL-3b → C-11 (flip) → C-12 → C-13 → C-14 → C-15 → C-16 (UP, chimney, stopper) → CL-1a → CL-1b (HP#2) → C-18 → C-01 (2 into JUMP IS _, back over the door) → C-18 → C-17 → C-16 → C-15 → C-14 → C-13 → C-12 (step-gap) → C-13 balcony → C-14 NW chamber → NW ledge`. Time 206.3 s, 0 deaths.
- **Whole suite:** 332 routes, 0 failed. Counts by room: `APEX-1` 9, `APEX-2` 16, `C-01` 12, `C-02` 12, `C-03` 3, `C-04` 18, `C-05` 7, `C-06` 5, `C-07` 32, `C-08` 4, `C-09` 12, `C-10` 4, `C-11` 11, `C-12` 9, `C-13` 12, `C-14` 4, `C-15` 5, `C-16` 15, `C-17` 12, `C-18` 6, `CL-1a` 6, `CL-1b` 22, `CL-2a` 10, `CL-2b` 10, `CL-3a` 2, `CL-3b` 2, `CL-4a` 15, `CL-4b` 11, `CL-4c` 7, `CL-5a` 9, `CL-5b` 5, `CORE-1` 11, `CORE-2` 14.
- The routes cover through, solve, gate/attempt and back-out cases for each room where they apply. Gate and "attempt" routes record attempts that failed; they are **these attempts failed**, not a proof that no shortcut exists. Route headers and setups state what setup puts where; setup never moves anything after `begin`.
- **Restart regression routes:** before the fix, `APEX-2/stuck-left` and `stuck-right` stayed sideways for good after descending to `APEX-1` and returning, because the room's entry state kept the hanging sentence and the long restart only recalled gravity when weightless. Now the long restart recalls the gravity sentence's words whenever net gravity is not `DOWN`; a short restart still only rewinds the room. Both routes pass (and `tests/test_life.gd` covers the rule directly).

## Changes from the design docs

The docs were changed in the same commits as the rooms; the tables below list every divergence from the original Centre v19/spec text and the doc corrections made along the way.

### `03-region-centre.md` — geometry, objects, rooms and rules

- **Shell / shared layout (Task 3):** the grid map, opening table and preview-corner table were rewritten. Resolved contradictions: `CL-1b`'s `CORE-1` corridor is a separate E strip (`x≥350`, floor 204) behind the pit, reached by its own E stair; the `CL-2b` corner is a climb (one step ≤44, no jump down) like `CL-4c`'s; `C-12`'s lower way leaves from the pit floor (launch 218, gallery 130, pit/lower way 246); `C-13`'s viewing shaft is dropped and the pillar ends under the balcony; `C-08`→`C-07`'s shaft is 12 wider than the lift; `CL-1a`'s floor-door is an upright gate in front of the drop; `C-18` has a second bolted door back to back with `C-01`'s; `C-17`'s `ROCK` shortcut is a stepped shaft E of the chimney; `CL-3a` and `CL-3b` no longer join directly; `CL-4c`↔`CL-4a` is two-way; `CL-5a`'s floor has a lip at 262 so the climb is 96; `C-11`/`APEX-1` skylights are light only; cross-region room grates are dropped.
- **`C-04` and the COYOTE trial (Task 1 / Task 11):** `C-04`'s chasm has a dry non-lethal 60c pit and walkable W return (lava gone); the stopper lands in a floor pit; `C-04`'s chasm is documented as not a gate against a late jump below its lip.
- **`C-05`, `C-06`, `CL-2a`, `CL-2b` (Task 4/4b/4c/7):** `C-05`'s hatch stopper falls into a hole, with a tall E cave and a 14c curb; `CL-2a`'s pool wall is sheer only to 160 then leans back, with a sill behind the stopper and footholds in both climb openings; `CL-2b`'s corner grate is `x=372..392` (20c thick) with more than 30c of floor under it; `C-06`'s sand is behind a `32c` grate. `CL-2b`'s floor in front of `LIFT _ LIFT` is sunk to 250 and its entrance moved to 206; `CL-2a`'s ledge ends near x=62 so the zero-G stopper falls to the landing.
- **`C-07` (Task 5):** shaft `x=44..80`, travel 181, waterline 150, floor 266; NE ledge lip 62 rising to 56 (88 above water, 204 above floor); W bank is 45° to the waterline, then 2:1, then 45°; two rock teeth to about 126 replace the solid 168c baffle; `LIFT` and the sentence are in the lower cave.
- **`C-09`, `C-10`, `C-11` (Task 6):** `C-10`'s column is 144 high; `C-09`'s `UP` is in the low cave; `C-10`'s `LIFT` is on a ledge over the stairs; `C-11`'s `DOWN` is under the skylight in the middle; `C-11`'s row now states what `DOOR −1` and `−3` do; `C-11`/`C-02`/`C-05` gates use doorway shape, not per-door speed.
- **Core (Task 7/7b):** plugs are at x=106/182/290, 30c tall (no wood flue; smoke goes into the domes); the sump is under fixed grates with no exit ramp and does not home `GRAVITY`; `CORE-2` has one level floor at 201; the catwalk grates are at 29 under rock at 28; the stopper is 20×20 and drops into a bowl in `CL-2b` with a roof tooth that keeps it from being pushed W; entrances at both doors are in mid-air flush to rock teeth; the seals are their own materials (`rock_seal`, `ice_seal`, `wood_seal`) with exclusive processes.
- **`C-12`, `C-13`, `C-14`, `CL-3a`, `CL-3b` (Task 8):** `C-12` has a pit, horn and lip instead of two steps E of the pool, with a vertical sentence; E lip 200 (6 over water), W bank 200 at x=8..14; `C-13`/`C-14` mark the hole with a small light instead of a masonry drip seam; `C-14`'s NW ledge is x≤88, its tunnel mouth is 28 over the main floor, with a bowl; `C-11`'s gate row and §1.1's "built" marks updated.
- **`C-15`, `C-16`, `C-17` (Task 9/9b/9c):** `C-16`'s sentence is horizontal under the ledge; curb and sill are 3 high; passage edge 115; a tooth closes the space over the stopper; `floor` entrance is on the ramp; `UP`'s home is in a cellar under the chimney's foot behind a thin grate (`x=384..402, y=203..219`); `C-17` is a basin with a lip as the slot guard, `DOWN` is in the basin, chamber floor 84; `C-15`/`C-16` gap numbers follow the built room.
- **`C-18`, `CL-1a`, `CL-1b` (Task 10/10b/10c):** `CL-1b`'s anchored `DOWN` becomes loose `DOWN*` at home in its crossing; vault doorway and door are 18 high with bars over it, shutting in about 0.4 s; chute and lift shaft are 14 wide; the lift bottom hangs over a hollow; the pool is 66 deep with a trickle spring; stairs are W `x=72..108` and E `x=400..440`; `C-18`'s door is `x=470..478`; an inner gate sits before the chute; §2.4, §5, §7.2, §8 and the C-18/CL-1a/CL-1b rows are rewritten; eight openings are marked built.
- **`CL-4a`, `CL-4b`, `CL-4c` (Task 11):** `CL-4a`'s gaps are 64 and 86, crawlway 84, lower opening `y=67..84`; `CL-4b`'s gaps are 86 and 106 and its sentence is horizontal; pits are 145–152 deep with a drop grate 2 under the floor; `CL-4c`'s way out is `y=44..62` with a one-way grate; §0.7 has the measured COYOTE numbers; five openings marked built.
- **`CL-5a`, `CL-5b` and the C-01/C-02 drops (Task 12):** `CL-5a`'s gate is 4 thick in a 45° passage 27 high (no floor pocket to wedge); drops into C-01/C-02 are 24 wide (`x=372..396` and `x=352..376`) at the top edges; `CL-5a`'s shaft starts at 186; the drops into C-01 and C-02 are sheer.
- **`APEX-1`, `APEX-2` and the finale (Task 13):** a closed bedrock vessel replaces the spout, catch-hood and open altar so no fluid can run out; a bare slot and niche hold the three-word column during the swap; horn, ledge and step let the player climb down under `GRAVITY IS UP`; `UP` hangs in the shaft rather than a recess; a `JUMP IS _` frame is sunk in `APEX-1`'s floor; the beacon lights when 1000 radiant cells rest in either bowl and stays lit through restarts/deaths/saves; the vessel's 9c bedrock floor keeps out `BLINK` and `DIG`.
- **Restart recalls (Tasks 4c, 7, 10b/c, 13b and the final fix):** the long restart now recalls the gravity sentence from any room whenever net gravity is not `DOWN` (not only in zero-G), sending its words home from slots, other sentences and the `APEX-2` niche; the `JUMP` recall and `LIFT` recall rules were added/corrected; the `CORE-2` sentence and `APEX-2`/`GRAVITY` notes were updated to match.
- **`APEX-2` finale numbers:** the slot's swap windows are narrow (LEFT works around player y 134–136, RIGHT around y 138–141; in the niche the staged word must be >16 and ≤20 from the player); the closed vessel loses no fluid over 25 mixed-gravity turns.

### `01-gdd.md` and `02-world.md`

- `01-gdd.md`: `BLINK` refuses grates and counts crossed crates toward its 16-cell limit; the restart section gained the stand-still/long-hold recall rules; `GRAVITY` recall condition is now "not pulling `DOWN` (none, or turned)"; seal/heat/fire wording and the `DIG` exception for the rock seal under `ROCK IS WEAK` were aligned; §3.1/§5/§13 updated with the homing and recall wording.
- `02-world.md`: §2.15 was aligned with the new exclusive seal materials and `ROCK IS WEAK` + impact/dash/dig behaviour.

### `docs/level-authoring.md`

- Preview-corner rules 1–8 added; openings, materials (including the three seal materials), slot-between-anchored-words aim help, wedged doors, sheer shafts, smooth gate faces, pit guards for `JUMP IS _`, how far a shutting gate must stand from an entrance, bank angle/depth rules, all lifts/door speeds alike, lifted-through-rock and C-17's guarded slot were added/corrected. `tools/route.gd`/`play` gained the `put <room>/<word> <x> <y>` and `add` setup steps, `expect lit/dark` beacon checks and the playtest hand-off; `--shots` now gives every running route its own screen.

## Every use of bedrock in a preview corner

Only the two Centre preview corners exist; the later-region corners (`C-15`→NW, `C-08`/`C-09`→NE, `CL-4c`→NE, `C-17`/`C-18`→S) are not carved because those regions are not built, and their ground is kept free.

1. **`CL-2b`, from `C-06` (corner `x=388..480, y=50..150`).**
   - The **floor of the corner** is bedrock, thick (>30c), and the **12-cell slab between the two legs** is bedrock. Reason: the path leaves and returns through the same edge, so distance cannot keep the player out; the floor carries the player and the slab is what makes the two legs one step apart. The view W into the rest of `CL-2b` is closed by the **20c-thick grate** at `x=372..392` (not bedrock), because `UP*` is carried through here and words must bounce back rather than be lost behind it. No other bedrock seals this corner.
2. **`CORE-2` top-left and `CORE-1` top-right (`x=0..124, y=0..30` and `x=356..480, y=0..30`).**
   - **No bedrock was added to seal either Core corner.** The path crosses on a grated catwalk (`CORE-2` grate `x=8..98, y=29`; `CORE-1` grate `x=380..472, y=29`), with the grate level with the rock beside it; the open sides are bounded by grates and the rooms' own boundary rock, not by a new bedrock wall. The only rock there is the rooms' own ceiling/outer wall and the shallow end shelves that carry the catwalk. The player cannot meet the Core rooms' own paths because the grates stand between the catwalk and the rooms.
3. **Not a preview corner, for completeness:** `APEX-2`'s closed vessel uses 9c of bedrock under it to keep `BLINK`/`DIG` out and the radiant fluid in; the walls of the two Apex rooms are the rooms' own edges, with NW/NE doorways left as rock until those regions are built.

## Doubts, known wrinkles and questions for the director

- **Finale swap windows are narrow.** The reported finalize test measured LEFT at player y 134–136 and RIGHT at y 138–141; in the niche the staged word must be between 16 and 20 cells from the player. A reviewer is measuring natural-spot success and forgiveness; the route is scripted from setup positions, and flight in through the real NW/NE doorways was not played (their rooms are rock).
- **NW/NE must hand over the gravity sentence as a column**, `GRAVITY` on top. With the three words in a row the swap failed in about ten tries; this is noted in the Apex rows, not changed in the unbuilt NW/NE docs.
- **The Apex exits are rock** until NW/NE are built; only the test setup can put you in the Apex from those sides. The banner in `C-01`/`C-11` is blue while the Apex glow is gold; the light colours were left for the director. The closed vessel replaced the spout/catch-hood so a wrong turn cannot lose fluid; the beacon lighting is the whole ending (no ending sequence yet).
- **`C-01`'s west half can be climbed with `JUMP IS 1` and five words without `JUMP NEEDS DOOR`** (its ledge at 40,38 helps). This is the director's room; left unchanged and recorded as an open question (ruling 68).
- **`C-04`'s chasm is not a gate** against a jump pressed below its lip in the fall (from the start, with `JUMP IS 1` + `COYOTE 1`). Left as the director's room; a drop grate at `y=86` would close it but is not applied. Separately, back in from `C-04`'s E crawl after a long restart that sends `DOWN*` home, walking left at once goes under the falling piston in 7 of 48 tries (standing is safe); needs a room change in `C-04`.
- **`C-02`'s E gate** still kills a dashing (14/46) or ducking (10/21) player who dives under it as it shuts; accepted because no Centre room grants a dash and every other shape tried killed walkers (ruling 48). Its W-facing lintel face is deliberately straight.
- **LIFT edge cases.** While `LIFT > 0`, with no `DOWN` left in the E half (C-04's, CL-1b's and CL-2a's `DOWN`s all carried off, and C-12's `DOWN` in C-04's crossing), Home Puzzle #1 can work and then a long restart in C-07 shuts the player in. It needs three rounds of moving those `DOWN`s, and the recall can still lead into it from an already shut-in state; accepted and recorded, not fixed. `C-07`'s HP#1 can also be skipped by a pile of 8 words under the lift + `JUMP NEED LIFT` (only about 4–6 loose words exist before HP#1; set by tool, not keys); accepted.
- **`C-05`'s hatch stopper** can still be stopped by four stacked words under it; ordinary restart or long restart (if built since entry) is the way out. `C-14`'s stopper blocked by three or more words opens only by the long restart and the room gives no hint.
- **Feel/game code questions left for the director:** a held `JUMP IS LEFT/RIGHT` flies level off a word/crate but drops off rock (older, unchanged); zero-G `DASH` can strand the player at rest (restart rescues; refusal to change dash feel); mid-peek saves/deaths need fixing before saves are turned back on; movement on a moving lift feels rough in older code unless covered by the later lift-carry fix. The `_into_slot` aim help for a word thrown at a slot one word wide between anchored words is game-code help the director has not seen (only `C-01`'s second slot and `CL-2b`'s); accepted provisionally (ruling 81).
- **`C-13`'s hole is marked with a light**, not the drawn masonry drip seam (rooms have no hand-drawn decoration); same job, a later cosmetic change if wanted.
- **`C-16` is easier than first drawn:** `UP`'s home moved into a cellar under a thin grate at the chimney's foot (`x=384..402, y=203..219`) and the W cave is now an empty landing cave (ruling 56).
- **CL-4 wrinkles:** a player can perch on their own word between two teeth in CL-4a's first pocket (restart/grab frees them); 109 falls with C4 from a word on the pillar's edge (16 of 174); the teeth over CL-4a's second gap look like a comb and may want shaping later. These are recorded in the Task 11 report and not changed.
- **Not tested / outside this pass:** a person playing it; save/load with a word in flight, words fading or water carried between rooms; `BLINK`/`DASH IS n` in the Core/Apex beyond the routes; flight in through the real Apex doorways; handing the sentence through unbuilt NW/NE; late-game `JUMP` above 3 and `COYOTE` above 4 beyond the recorded routes; whether the eight-word skip states matter once more loose words exist in later regions.
- **No roughen issue was waived:** `roughen <room> --check` reports no issue for any of the 33 rooms.

## Files and where to look

- Design docs: `docs/design-docs/01-gdd.md`, `02-world.md`, `03-region-centre.md`, and the affected lines of the NE/S region docs (Task 5's waterline/ledge numbers).
- Authoring guide: `docs/level-authoring.md`.
- Full new-game route: `levels/routes/C-01/critical-path.txt`.
- Restart regression routes: `levels/routes/APEX-2/stuck-left.txt`, `levels/routes/APEX-2/stuck-right.txt`.
- Pictures: `docs/superpowers/reports/2026-12-25-centre-region/<room>.png`.
- Per-task working reports with the full attempt sweeps and reviewer findings are in `.superpowers/sdd/2026-12-25-centre-region/`.

Stop here for the director to play.
