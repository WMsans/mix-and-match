# Step 3 — Matter Rules: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every matter sentence does what the GDD and region docs say: directions for sand, water, lava, gases, words and the player (with gravity pointing anywhere), live `SOLID`/`WEAK`/`HOT`/`COLD`/`FLOAT`/`NOT`, spreading transforms, `HAS`, and `WEAK` crumbling, all shown cell by cell.

**Architecture:** The C++ addon gains a per-material **`MatterRule`** (direction, solid, not-solid, weak, unfix, held temperature, transform targets, `HAS` targets) stored beside the compiled material table and set at runtime through one binding, `PixelWorld.set_matter_rules()`. Movement reads the rule's direction; the simulator runs one sweep per direction in use; chemistry gains held temperature, transforms and `HAS`; physics gains a per-body gravity vector. The engine never sees words: a pure GDScript `MatterRules` turns the rule table into those settings, and a `MatterSystem` node pushes them to the world, the words and the player. The player and `CharacterSystem` work in a gravity frame with a turning hitbox and screen-relative controls.

**Tech Stack:** Godot 4.8 GDScript, C++17 GDExtension (godot-cpp, Box2D v3) built with the addon's `build.sh`, the repo's headless test runner.

**Spec:** `docs/superpowers/specs/2026-12-23-step3-matter-rules-design.md`

## Global Constraints

- Never edit `/home/jeremy/Development/Godot/AllKindsOfRendering/noita-engine`; only `res://addons/noita_engine/` changes.
- The C++ addon never learns game words (`WATER`, `IS` …). It takes material names and plain settings.
- Rebuild after C++ changes: `cd addons/noita_engine && ./build.sh`, then `godot --headless --path . --import`. Also run `--import` after adding a `class_name` script.
- Tests: `godot --headless --path . -s res://tests/run_tests.gd` prints `ALL TESTS PASSED`, exit 0. Every task ends with the full suite passing.
- Commit every `.gd.uid` file; never regenerate a uid.
- `Cell` stays 8 bytes (`static_assert` in `cell.h`); a cell's direction always comes from its material's rule.
- A tick gives identical grids single-threaded (`worker_threads = 0`) and on the pool, cell for cell.
- No rule changes every affected cell on one frame, except `SOLID`/`NOT SOLID` physics (instant; only their look spreads).
- Randomness only via the existing `hash5(seed, tick, wx, wy, salt)` (deterministic); never decides whether a wall opens.
- Units: cells, seconds, degrees C. Physics tick 1/60 s. Box2D caps body speed at 960 c/s.
- Numbers (starting values; tune within the spec): `body_gravity` 6400 c/s²; HOT 1500°; COLD −50°; held-temperature step 10..50°/tick per cell (hash-jittered); water `low_temperature` −5 → ice; lava `low_temperature` 700 → rock; transform front 0.5 chance/tick per exposed cell; crumble radius 8 (16 across), rim noise 0.35; word impact = a thrown word (`Word.thrown`) hitting terrain at ≥ 300 c/s; still-word damping 6.75 /s (946 c/s throw coasts ~140c); sheen/crack/fade spreads over 12 frames.
- Directions: a net direction is a `Vector2i` with each axis in {−1, 0, 1}; `(0,0)` = still. Sweep of a direction: `dy > 0` → Down, `dy < 0` → Up, else `dx < 0` → Left, `dx > 0` → Right (diagonals sweep with their vertical part).
- Material names: `water ice sand rock wood lava` for the matter nouns; gases `steam smoke fire`; `bedrock` and `word` never take rules.
- Debug prints stay as in step 2 (`rules: +X` / `rules: -X`); no new UI, no rules panel.

## Review Focus

1. **A rule formed while the affected room is paused** (player far away, `ROCK IS SAND` built elsewhere) → nothing happens there until the player arrives; then the rock converts from its surface inward, starting from that moment. Test in Task 4 (`test_paused_chunk_transforms_on_wake`).
2. **A rule toggled every frame** (a `SOLID` word wobbling in and out of a sentence) → no cells lost or duplicated; water count conserved. Test in Task 1 (`test_toggle_solid_conserves_cells`).
3. **Three different directions at once** (sand left, water up, gas down) → still smooth streams and identical single-thread/pool results. Test in Task 3 (`test_three_directions_thread_equal`).
4. **Gravity turning while the player stands in a narrow shaft** (8 wide, `GRAVITY IS LEFT` turns the 8×16 hitbox to 16×8) → the player is moved to the nearest spot that fits, never stuck inside cells. Test in Task 9 (`test_turn_in_narrow_shaft_moves_to_fit`).
5. **Water freezing around a resting word or the player** → they end outside the ice, never overlapping solid cells. Tests in Task 7 (`test_freeze_around_word_pushes_out`) and Task 9 (`test_freeze_around_player_pushes_out`).

---

## File Structure

```
addons/noita_engine/engine/core/material.h, material.cpp     + MatterRule, rules beside the table, collides/query_class/produced
addons/noita_engine/engine/core/outline.cpp                  collision via MaterialTable::collides
addons/noita_engine/engine/core/grid_query.cpp, raycast.*    classes via MaterialTable::query_class
addons/noita_engine/rules/movement.cpp                       one directional mover for powder/liquid/gas
addons/noita_engine/rules/chemistry.cpp                      held temperature, unfix, transform front, HAS, produced
addons/noita_engine/rules/sim_rules.h                        update_cell(..., sweep, first)
addons/noita_engine/engine/core/simulator.h, simulator.cpp   Sweep, one sweep per direction, generic pair dependencies
addons/noita_engine/engine/core/particles.h, particles.cpp   explode filter/becomes for crumble
addons/noita_engine/engine/core/physics.h, physics.cpp       per-body gravity vector, body_collision, directional buoyancy
addons/noita_engine/engine/godot/pixel_world.h, .cpp         set_matter_rules, crumble, set_temperature_rect, rule looks
addons/noita_engine/engine/godot/pixel_rigid_body.h, .cpp    gravity_direction, body_collision
addons/noita_engine/demo/pixel_character.gd                  floor_dir
addons/noita_engine/demo/character_system.gd                 gravity frame, turning hitbox, zero G
game/materials/water.tres, lava.tres                         low_temperature / low_into
game/rules/grammar.gd                                        directions/FLOAT on ROCK/WOOD/ICE inert
game/rules/matter_rules.gd                                   MatterRules: rule table -> engine settings (pure)
game/matter_system.gd                                        MatterSystem: pushes settings, word heat, word impacts
game/player.gd                                               gravity from rules, screen controls, zero G, buoyancy, dig/dash WEAK + HAS
game/words/word_system.gd                                    impact signal
game/main.gd                                                 MatterSystem wiring
levels/rooms/C-01.tscn, C-02.tscn, playtest/step2/rooms/*    anchored GRAVITY IS DOWN
playtest/step3/                                              world.tres + rooms for the manual play-test
tests/test_matter_engine.gd test_matter_sweep.gd test_matter_chemistry.gd test_crumble.gd
tests/test_body_gravity.gd test_matter_rules.gd test_character_gravity.gd test_player_gravity.gd
tests/test_player_weak.gd                                    new
tests/test_player_*.gd, test_grammar.gd                      updated
```

---

### Task 1: Live matter rules in the engine (rules, collision, `SOLID`)

**Files:**
- Modify: `addons/noita_engine/engine/core/material.h`, `material.cpp`, `outline.cpp`, `grid_query.cpp`, `raycast.h`, `raycast.cpp`, `addons/noita_engine/rules/movement.cpp`, `addons/noita_engine/engine/godot/pixel_world.h`, `pixel_world.cpp`
- Test: `tests/test_matter_engine.gd`

**Interfaces:**
- Produces (C++, `material.h`):
  ```cpp
  struct MatterRule {
      int8_t dx = 0, dy = 0;          // net direction, each -1/0/1; (0,0) = still
      bool solid = false;             // X IS SOLID: powders/liquids stop and collide
      bool not_solid = false;         // X IS NOT SOLID: nothing collides with X
      bool weak = false;              // crumbles (Task 5)
      bool unfix = false;             // NOT HOT: ignore fixed_temp (Task 4)
      int16_t hold_temp = NO_TEMP;    // HOT/COLD (Task 4)
      std::vector<MatId> into;        // transform targets (Task 4)
      std::vector<MatId> leaves;      // HAS targets (Task 4)
  };
  MatterRule default_rule(const CompiledMaterial& m);  // powder/liquid (0,1), gas (0,-1), else (0,0)
  // MaterialTable:
  const MatterRule& rule(MatId id) const;               // out of range -> air's rule
  void set_rules(std::vector<MatterRule> rules);        // size() == size(); compile() fills defaults
  bool collides(MatId id) const;    // (collision_solid || (solid && cls is Powder/Liquid)) && !not_solid
  MatClass query_class(MatId id) const;  // not_solid -> Empty; solid powder/liquid -> Solid; else cls
  ```
- Produces (GDScript): `PixelWorld.set_matter_rules(rules: Dictionary) -> void`. Keys: material `StringName`; values: `Dictionary` with optional keys `direction: Vector2i`, `solid: bool`, `not_solid: bool`, `weak: bool`, `unfix: bool`, `hold_temperature: int`, `into: Array[StringName]`, `leaves: Array[StringName]`. A material not in the dictionary gets `default_rule`. An unknown material name pushes an error and is skipped. The call wakes every loaded chunk whole (sleeping chunks keep the mark for when they wake) and, for every material whose direction changed, sets the velocity bits of its cells in all loaded chunks to 0.

- [ ] **Step 1: Write the failing tests** in `tests/test_matter_engine.gd` (worlds from `tests/world_fixture.gd`, `world.step(n)` to tick):

```gdscript
func test_defaults_unchanged() -> bool       # no set_matter_rules: sand dropped at y=10 rests on the floor after 60 ticks
func test_solid_water_stops_and_collides() -> bool
    # water column in air; set_matter_rules({&"water": {solid = true}}); step 30
    # every water cell is where it was; probe_boxes over one cell -> blocked with RAY_SOLID
func test_release_solid_falls() -> bool      # then set_matter_rules({}); step 60; the water reached the floor
func test_not_solid_rock_passes() -> bool    # set_matter_rules({&"rock": {not_solid = true}}): probe_boxes(rock cell, RAY_SOLID) == 0; rock cells unchanged after 30 ticks
func test_toggle_solid_conserves_cells() -> bool
    # 200 water cells; toggle {water solid} on/off every tick for 120 ticks; count water cells == 200
func test_unknown_material_ignored() -> bool # set_matter_rules({&"nope": {}}) leaves sand falling as default
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `godot --headless --path . -s res://tests/run_tests.gd`
Expected: FAIL: `set_matter_rules` is not a method of `PixelWorld`.

- [ ] **Step 3: Implement `MatterRule` and the table's rule storage** in `material.h/.cpp`. `compile()` fills `rules` with `default_rule` per material; `set_rules` replaces it.

- [ ] **Step 4: Route every collision and class check through the table:** `outline.cpp` (both lambdas) uses `table.collides(c.mat)`; `grid_query.cpp` (`scan_box`, `box_sides`, `probe`) and `raycast.cpp` use `class_bit(table.query_class(mat))` / `query_class`. In `movement.cpp`'s `update_cell`, a cell whose rule has `solid` doesn't move (chemistry still runs).

- [ ] **Step 5: Bind `PixelWorld.set_matter_rules`** with the dictionary format above; convert `into`/`leaves` names with `table.id_of`.

- [ ] **Step 6: Rebuild and run tests**

Run: `cd addons/noita_engine && ./build.sh && cd ../.. && godot --headless --path . --import && godot --headless --path . -s res://tests/run_tests.gd`
Expected: `ALL TESTS PASSED`.

- [ ] **Step 7: Commit**

```bash
git add addons/noita_engine/engine addons/noita_engine/rules tests/test_matter_engine.gd tests/test_matter_engine.gd.uid
git commit -m "feat(engine): live per-material matter rules, SOLID and NOT SOLID"
```

---

### Task 2: Directional movement

**Files:**
- Modify: `addons/noita_engine/rules/movement.cpp`
- Test: `tests/test_matter_engine.gd`

**Interfaces:**
- Consumes: `MaterialTable::rule(id).dx/dy` (Task 1).
- Produces: powders, liquids and gases move along their rule's direction; `(0,0)` means no movement at all (no fall, no spread, no gas jitter).

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_sand_left_moves_left() -> bool     # {sand: direction (-1,0)}: a sand blob in the middle of a 256x128 box ends touching the left wall after 120 ticks
func test_sand_down_left_pours_diagonally() -> bool  # direction (-1,1): after 20 ticks the blob's mean x decreased AND mean y increased by similar amounts (within 50%)
func test_water_up_rises() -> bool           # {water: (0,-1)}: a pool at the bottom ends at the ceiling after 120 ticks
func test_still_water_stays() -> bool        # {water: (0,0)}: a floating block of water: every cell unchanged after 60 ticks
func test_gas_follows_rule() -> bool         # {steam: (0,1)}: steam released mid-box ends in the bottom half after 120 ticks
func test_direction_change_restarts_speed() -> bool
    # water falling for 20 ticks (speed > 0), then {water: (0,-1)}: on the next tick no water cell moved more than 1 cell
func test_diagonal_water_settles() -> bool   # {water: (-1,1)} in a closed box: after 300 ticks fills the bottom-left corner and no cell moves over the last 30 ticks
```

- [ ] **Step 2: Run tests to verify they fail**

Expected: FAIL (sand still falls straight down).

- [ ] **Step 3: Replace `move_powder`, `move_liquid`, `move_gas` with one directional mover** `void move_flow(Mover& m, int& lx, int& ly, int dx, int dy)`. Cardinal `d`: straight run of `v` cells along `d`, else the two diagonal slips `d ± perpendicular` (hash-chosen order, as today); liquids then spread along the perpendicular by `spread_of`; gases keep the jitter (sideways = perpendicular) before moving along `d`. Diagonal `d = (sx,sy)`: straight run along `(sx,sy)`, else slips `(sx,0)` and `(0,sy)`; liquids add no other spread (the slips walk them along floors and walls). `(0,0)`: return without moving. A test-driven tuning loop on `test_sand_down_left_pours_diagonally` and `test_diagonal_water_settles` decides the details.

- [ ] **Step 4: Rebuild and run tests** (as Task 1 Step 6). Expected: `ALL TESTS PASSED`.

- [ ] **Step 5: Commit**

```bash
git add addons/noita_engine/rules/movement.cpp tests/test_matter_engine.gd
git commit -m "feat(engine): matter moves along its rule's direction"
```

---

### Task 3: One sweep per direction in use

**Files:**
- Modify: `addons/noita_engine/engine/core/simulator.h`, `simulator.cpp`, `addons/noita_engine/rules/sim_rules.h`, `movement.cpp`
- Test: `tests/test_matter_sweep.gd`

**Interfaces:**
- Consumes: rules (Task 1), `move_flow` (Task 2).
- Produces:
  ```cpp
  enum class Sweep : uint8_t { Down, Up, Left, Right };
  Sweep sweep_of(int dx, int dy);   // see Global Constraints
  void update_cell(Neighborhood& nb, int lx, int ly, uint32_t tick, uint32_t seed,
                   const MaterialTable& mt, Sweep sweep, bool first_sweep);
  // moves the cell only if its material moves and sweep_of(rule) == sweep;
  // a cell that doesn't move (solid class, still, SOLID-held) gets its chemistry only when first_sweep.
  ```

- [ ] **Step 1: Write the failing tests** in `tests/test_matter_sweep.gd`:

```gdscript
func test_rising_column_stays_contiguous() -> bool
    # 8x64 water column, {water: (0,-1)}; step 10: the column has no air gap (every column x: water rows form one run)
func test_sideways_stream_stays_contiguous() -> bool
    # sand faucet: 4x4 sand refilled each tick at the right wall, {sand: (-1,0)}; after 40 ticks the stream row has no gap from the faucet to its head
func test_falling_unchanged() -> bool       # the same column falling with default rules stays contiguous (regression)
func test_two_directions_thread_equal() -> bool
    # two worlds, worker_threads 0 and 4, same image (sand + water), {water: (0,-1)}; step 120; every cell's material equal
func test_three_directions_thread_equal() -> bool   # sand (-1,0), water (0,-1), steam (0,1); as above
```

- [ ] **Step 2: Run tests to verify they fail**

Expected: FAIL on the contiguous tests (gaps), possibly pass on thread equality.

- [ ] **Step 3: Implement the sweeps in `Simulator::tick`.** Publish `cur` once (unchanged). Collect the sweeps in use: `sweep_of` of every powder/liquid/gas material whose rule isn't still or solid; always at least `Down`; order Down, Up, Left, Right. For each sweep: lines are rows (Down: bottom-up, Up: top-down) or columns (Left: left-to-right, Right: right-to-left), alternating direction within a line per tick as today; pairs are the two chunks adjacent **across** the sweep (horizontal pairs for Down/Up, vertical pairs for Left/Right) with interleaved lines and the existing two-tick pairing offset; pairs sorted downstream-first. `first_sweep` is true only for the first sweep of the tick.

- [ ] **Step 4: Replace the hand-written dependencies in `run_pairs`** with a generic rule: a pair depends on every earlier pair in the list whose chunks lie within one chunk (Chebyshev) of its own. Mark it `// ponytail: O(n²) dependency scan over awake pairs; index by chunk coord if pair counts grow past a few hundred`.

- [ ] **Step 5: Rebuild and run tests.** Expected: `ALL TESTS PASSED`.

- [ ] **Step 6: Commit**

```bash
git add addons/noita_engine tests/test_matter_sweep.gd tests/test_matter_sweep.gd.uid
git commit -m "feat(engine): one sweep per direction in use"
```

---

### Task 4: Chemistry rules: held temperature, `NOT HOT`, transforms, `HAS`

**Files:**
- Modify: `addons/noita_engine/rules/chemistry.cpp`, `addons/noita_engine/engine/core/material.h/.cpp`, `game/materials/water.tres`, `game/materials/lava.tres`
- Test: `tests/test_matter_chemistry.gd`

**Interfaces:**
- Consumes: `MatterRule.hold_temp`, `unfix`, `into`, `leaves` (Task 1).
- Produces: `MatId MaterialTable::produced(MatId into, uint32_t hash) const` (if `into`'s rule has transform targets, one of them picked by hash; else `into`). Used by every chemistry product and `HAS` product.

- [ ] **Step 1: Material data:** `water.tres` gets `low_temperature = -5`, `low_into = &"ice"`; `lava.tres` gets `low_temperature = 700`, `low_into = &"rock"`.

- [ ] **Step 2: Write the failing tests** in `tests/test_matter_chemistry.gd` (closed boxes, `world.step`, count materials in a rect):

```gdscript
func test_water_cold_freezes_gradually() -> bool
    # 32x16 still pool, {water: {hold_temperature = -50}}: at some tick both water and ice exist; after 240 ticks all ice
func test_wood_hot_burns() -> bool            # {wood: {hold_temperature = 1500}}: a wood block is gone (fire/smoke/air) after 600 ticks
func test_lava_cold_becomes_rock() -> bool    # {lava: {hold_temperature = -50}}: all rock after 240 ticks
func test_lava_not_hot_cools_to_rock() -> bool # {lava: {unfix = true}}, lava pool open to air: some rock after 600 ticks; without unfix no rock
func test_rock_to_sand_from_surface() -> bool
    # 32x32 rock block in air, {rock: {into = [&"sand"]}}: after 8 ticks the centre cell is still rock and some edge cells are sand; after 240 no rock
func test_breaking_transform_stops() -> bool  # as above, set_matter_rules({}) after 8 ticks; rock count unchanged over the next 60 ticks
func test_produced_follows_transform() -> bool # {water: {hold_temperature = -50}, ice: {into = [&"water"]}}: no ice after 240 ticks
func test_ice_has_lava_on_melt() -> bool      # ice block, {ice: {hold_temperature = 1500, leaves = [&"lava"]}}: lava exists, water doesn't, after 120 ticks
func test_wood_has_sand_on_burn() -> bool     # wood lit by {wood hold 1500, leaves [sand]}: sand exists after 600 ticks
func test_paused_chunk_transforms_on_wake() -> bool
    # world 1024 wide, rock block at x 900; follow target at x 50 (block outside active rect); {rock: into sand}; step 60: block all rock;
    # move the target to x 900; step 240: no rock
```

- [ ] **Step 3: Run tests to verify they fail.** Expected: FAIL.

- [ ] **Step 4: Implement the chemistry stages** in `run_chemistry` order: `hold` (new, first: temp moves toward `hold_temp` by a hash-jittered 10..50° per tick, marks the cell while not there), `transform` (new: a cell with transform targets converts with chance 0.5 per tick if any 4-neighbour is not the same material; the product is `produced(target)`, spawned with `spawn_cell`, the 3×3 marked; a cell with targets but no exposed side marks nothing), `react`, `exchange_heat` (a fixed-temp cell whose rule has `unfix` exchanges like any other; a held cell still exchanges), `phase_change` (`high_into` replaced by a `leaves` pick when the rule has any), `burn` (`burns_into` likewise), `decay`. Every product goes through `produced`. Products of `HAS` and `produced` use `hash5(..., new salts)`.

- [ ] **Step 5: Rebuild and run tests.** Expected: `ALL TESTS PASSED`.

- [ ] **Step 6: Commit**

```bash
git add addons/noita_engine game/materials tests/test_matter_chemistry.gd tests/test_matter_chemistry.gd.uid
git commit -m "feat(engine): held temperature, NOT HOT, spreading transforms, HAS"
```

---

### Task 5: Crumble, temperature rect, and rule looks

**Files:**
- Modify: `addons/noita_engine/engine/core/particles.h`, `particles.cpp`, `addons/noita_engine/engine/godot/pixel_world.h`, `pixel_world.cpp`
- Test: `tests/test_crumble.gd`

**Interfaces:**
- Consumes: `MatterRule.weak`, `leaves`, `solid`, `not_solid` (Task 1).
- Produces (GDScript):
  - `PixelWorld.crumble(position: Vector2i, radius: int) -> int`: removes `weak` cells only in a ragged disc (`explode` geometry, `rim_noise` 0.35), returns the count. Removed cells spray sparks of their colour along gravity (visual particles that fade); a cell whose material has `leaves` becomes a real particle of a picked product, thrown outward, landing as cells.
  - `PixelWorld.set_temperature_rect(rect: Rect2i, temperature: int) -> void`: sets the temperature of every loaded non-air, non-body cell in `rect` and wakes them.
  - Looks, rebuilt in `cell_rgba` on rule change and spread over 12 frames by `shade` (frame k shows the look on cells with `shade < 256·k/12`): `solid` powder/liquid = lightened 25% toward white (sheen); `not_solid` = alpha 0.45; `weak` = cells with `shade < 40` darkened 50% (cracks).
- Consumes (C++): `explode(...)` gains `ExplodeStyle::only: std::function<bool(MatId)>` (null = all) and `ExplodeStyle::becomes: std::function<MatId(MatId, uint32_t)>` (null = vanish/as today).

- [ ] **Step 1: Write the failing tests** in `tests/test_crumble.gd`:

```gdscript
func test_weak_rock_hole() -> bool
    # rock slab 64x64; {rock: {weak = true}}; crumble((32,32), 8): returns 120..260; rock at (32,32) gone; rock at (32,52) remains
func test_not_weak_untouched() -> bool       # no rule: crumble returns 0; nothing changed
func test_bedrock_survives() -> bool         # bedrock cell inside the disc stays bedrock
func test_crumble_leaves_product() -> bool   # {rock: {weak = true, leaves = [&"sand"]}}; crumble; step 120: sand cells exist on the floor
func test_temperature_rect_lights_wood() -> bool  # wood block; set_temperature_rect(one-cell ring rect, 1500); step 120: fire or less wood
func test_solid_look_spreads() -> bool
    # water cells; read get_color_at for 20 cells; {water: solid}; after 1 frame some but not all changed; after 13 frames all changed
func test_not_solid_faded() -> bool          # {rock: not_solid}: after 13 frames get_color_at(rock cell).a < 0.5
```

- [ ] **Step 2: Run tests to verify they fail.** Expected: FAIL (`crumble` missing).

- [ ] **Step 3: Implement** `only`/`becomes` in `explode`, then `crumble`, `set_temperature_rect` and the looks (a per-material "look since frame" counter in `PixelWorld`; while any counter is under 12, rebuild that material's `cell_rgba` entries each frame and mark loaded chunks `render_dirty`).

- [ ] **Step 4: Rebuild and run tests.** Expected: `ALL TESTS PASSED`.

- [ ] **Step 5: Commit**

```bash
git add addons/noita_engine tests/test_crumble.gd tests/test_crumble.gd.uid
git commit -m "feat(engine): crumble, temperature rect, SOLID/NOT SOLID/WEAK looks"
```

---

### Task 6: Per-body gravity, body collision, directional buoyancy

**Files:**
- Modify: `addons/noita_engine/engine/core/physics.h`, `physics.cpp`, `addons/noita_engine/engine/godot/pixel_rigid_body.h`, `pixel_rigid_body.cpp`, `pixel_world.cpp`
- Test: `tests/test_body_gravity.gd`

**Interfaces:**
- Produces (GDScript, `PixelRigidBody`):
  - `gravity_direction: Vector2` (default `(0, 1)`): the body's gravity is `gravity_direction × world.body_gravity × gravity_scale`, applied as a force each step. The Box2D world's own gravity becomes zero.
  - `body_collision: bool` (default `true`): `false` = collides with terrain only, not with other bodies.
- Produces (C++): `BodyProps::gravity_x, gravity_y`, `BodyProps::body_collision`.
- Buoyancy: the stamp sums, per submerged liquid cell, `density × normalised(rule direction)`; the force is `−sum × body_gravity`. A still liquid gives none.

- [ ] **Step 1: Write the failing tests** in `tests/test_body_gravity.gd` (bodies: a 16×8 `PixelRigidBody` of `word` pixels, as `Word` does, and an 8×8 one of `wood` pixels for buoyancy):

```gdscript
func test_default_falls() -> bool            # gravity_direction default: falls onto the floor (regression)
func test_gravity_left() -> bool             # gravity_direction (-1,0): ends against the left wall, y unchanged ±2
func test_zero_gravity_hangs() -> bool       # ZERO, at rest mid-air: moves < 1 cell in 60 ticks
func test_damped_coast_stops() -> bool       # ZERO, linear_damping 6.75, velocity (946, 0) in open space: travels 120..160 cells and then is at rest
func test_body_collision_off() -> bool       # two word bodies, the upper with body_collision false: it falls through the lower onto the floor
func test_wood_floats() -> bool              # wood body dropped in a water pool (default rules) ends near the surface
func test_still_water_no_buoyancy() -> bool  # {water: direction (0,0)}: the wood body sinks to the pool floor
func test_freeze_around_word_pushes_out() -> bool
    # word resting in water; {water: hold_temperature -50}; step 300: no cell under the word's rect (scan_boxes) is solid terrain overlap; the word is above or beside the ice
```

- [ ] **Step 2: Run tests to verify they fail.** Expected: FAIL (`gravity_direction` missing).

- [ ] **Step 3: Implement** in `PhysicsWorld::step` (force per enabled body before `b2World_Step`; world gravity `{0,0}`), the body filter for `body_collision`, and the buoyancy sum in `stamp()`/`apply_buoyancy()`. `PixelCharacter` (`gravity_scale` already used by `Player`) keeps working unchanged with the default direction.

- [ ] **Step 4: Rebuild and run tests** (the step 2 player tests must still pass). Expected: `ALL TESTS PASSED`.

- [ ] **Step 5: Commit**

```bash
git add addons/noita_engine tests/test_body_gravity.gd tests/test_body_gravity.gd.uid
git commit -m "feat(engine): per-body gravity vector, body collision toggle, directional buoyancy"
```

---

### Task 7: `MatterRules`: rule table → engine settings

**Files:**
- Create: `game/rules/matter_rules.gd`
- Modify: `game/rules/grammar.gd`, `tests/test_grammar.gd`
- Test: `tests/test_matter_rules.gd`

**Interfaces:**
- Consumes: `RuleTable.active: Array[Sentence]` (step 2; `NOT` already cancels positives), `Sentence.subject/op/negated/value`.
- Produces:
  ```gdscript
  class_name MatterRules extends RefCounted
  const MATERIALS := {&"WATER": &"water", &"ICE": &"ice", &"SAND": &"sand", &"ROCK": &"rock", &"WOOD": &"wood", &"LAVA": &"lava"}
  const GASES: Array[StringName] = [&"steam", &"smoke", &"fire"]
  const NATIVE_HOT: Array[StringName] = [&"lava", &"fire"]
  const HOT_TEMP := 1500
  const COLD_TEMP := -50
  const STILL_DAMPING := 6.75
  static func build(table: RuleTable) -> MatterRules
  var gravity: Vector2i                 # sign-quantised sum of GRAVITY IS dir
  var materials: Dictionary             # the exact argument for PixelWorld.set_matter_rules
  var word_direction: Vector2i          # WORD's net direction (own dirs + gravity unless WORD IS FLOAT)
  var word_hot: bool                    # WORD IS HOT (and not WORD IS COLD)
  var word_cold: bool
  var word_not_solid: bool
  func direction_of(material: StringName) -> Vector2i   # a material's net direction; (0,0) for solids and unknown
  func diggable(material: StringName, is_powder: bool) -> bool  # (is_powder or ice, unless X IS NOT WEAK) or X IS WEAK
  func leaves_of(material: StringName) -> Array[StringName]
  static func net(own: Vector2, gravity_sum: Vector2, floats: bool) -> Vector2i  # sign per axis
  ```
- Rules encoded (spec "The rules"): sand/water/lava direction = `net(own, gravity, X IS FLOAT)`; rock/wood/ice get no direction; gases = `net(Vector2.ZERO, -gravity_sum, false)`; `X IS SOLID` → `solid`; `X IS NOT SOLID` → `not_solid`; `X IS WEAK` → `weak`; `HOT` xor `COLD` → `hold_temperature` HOT_TEMP/COLD_TEMP (both = none); `X IS NOT HOT` on a NATIVE_HOT material → `unfix`; `X IS Y` (Y matter, Y ≠ X) → `into` unless `X IS X` stands; `X HAS Y` → `leaves`. Directions in a sentence use `RuleTable.DIRS`.

- [ ] **Step 1: Write the failing tests** in `tests/test_matter_rules.gd` (tables via `Fixture.table`):

```gdscript
func test_net_examples() -> bool
    # ["GRAVITY IS DOWN","WATER IS UP"] -> direction_of(&"water") == (0,0)
    # ["GRAVITY IS DOWN","WATER IS UP","WATER IS UP"] -> (0,-1)
    # ["GRAVITY IS DOWN","SAND IS LEFT"] -> (-1,1)
    # ["GRAVITY IS DOWN","GRAVITY IS DOWN"] -> sand (0,1)
    # ["GRAVITY IS DOWN","WATER IS FLOAT"] -> water (0,0)
func test_no_gravity_still() -> bool         # [] -> sand (0,0), water (0,0), steam (0,0); gravity == (0,0)
func test_gases_opposite() -> bool           # ["GRAVITY IS LEFT"] -> steam (1,0)
func test_solids_never_move() -> bool        # ["GRAVITY IS DOWN","ICE IS LEFT"] -> direction_of(&"ice") == (0,0); materials[&"ice"] has no direction
func test_switches() -> bool                 # SAND IS SOLID -> solid; ROCK IS NOT SOLID -> not_solid; ROCK IS WEAK -> weak
func test_hot_cold() -> bool                 # WOOD IS HOT -> 1500; WATER IS COLD -> -50; both on WATER -> no hold_temperature
func test_not_hot_unfixes_lava() -> bool     # LAVA IS NOT HOT -> materials[&"lava"].unfix; WOOD IS NOT HOT -> no unfix
func test_transform_and_protection() -> bool # ROCK IS SAND -> into [&"sand"]; + ROCK IS ROCK -> no into
func test_has() -> bool                      # ICE HAS LAVA -> leaves [&"lava"]; leaves_of(&"ice") == [&"lava"]
func test_diggable() -> bool                 # sand diggable; rock not; ROCK IS WEAK -> rock diggable; SAND IS NOT WEAK -> sand not
func test_word_direction() -> bool           # ["GRAVITY IS DOWN","WORD IS FLOAT"] -> (0,0); + "WORD IS UP" -> (0,-1); ["GRAVITY IS DOWN"] -> (0,1)
```

and in `tests/test_grammar.gd`:

```gdscript
func test_solid_matter_directions_inert() -> bool
    # fits(&"ICE", &"IS", &"LEFT") == false; fits(&"ROCK", &"IS", &"FLOAT") == false; fits(&"WOOD", &"IS", &"UP") == false
    # fits(&"WATER", &"IS", &"LEFT") == true; fits(&"ICE", &"IS", &"WATER") == true; fits(&"ICE", &"IS", &"SOLID") == true
```

- [ ] **Step 2: Run tests to verify they fail.** Expected: FAIL (`MatterRules` not found).

- [ ] **Step 3: Implement** `Grammar.fits` (ROCK/WOOD/ICE with `IS` + direction or `FLOAT` → false) and `MatterRules`.

- [ ] **Step 4: Run tests** (after `--import`). Expected: `ALL TESTS PASSED`.

- [ ] **Step 5: Commit**

```bash
git add game/rules tests/test_matter_rules.gd tests/test_matter_rules.gd.uid tests/test_grammar.gd
git commit -m "feat(rules): MatterRules turns the rule table into engine settings"
```

---

### Task 8: `MatterSystem` in the game; words obey matter rules

**Files:**
- Create: `game/matter_system.gd`
- Modify: `game/main.gd`, `game/words/word_system.gd`
- Test: `tests/test_matter_rules.gd` (live part), `tests/test_main.gd`

**Interfaces:**
- Consumes: `MatterRules` (Task 7), `PixelWorld.set_matter_rules`, `crumble`, `set_temperature_rect` (Tasks 1, 5), `PixelRigidBody.gravity_direction`, `body_collision`, `linear_damping` (Task 6), `WordSystem.rules_changed`, `Word.thrown`, `Word.carried`.
- Produces:
  ```gdscript
  class_name MatterSystem extends Node
  const IMPACT_SPEED := 300.0
  const CRUMBLE_RADIUS := 8
  var world: PixelWorld
  var words: WordSystem
  var matter := MatterRules.build(RuleTable.build([]))
  func apply(table: RuleTable) -> void   # matter = build(table); world.set_matter_rules(matter.materials); every Word: gravity_direction, linear_damping, body_collision
  ```
  Per word: `gravity_direction = Vector2(matter.word_direction).normalized()`; `linear_damping = STILL_DAMPING` when the direction is `(0,0)`, else 0; `body_collision = not matter.word_not_solid`. Every physics tick, each word not `carried` with `word_hot`/`word_cold` calls `world.set_temperature_rect(its rect grown by 1, HOT_TEMP/COLD_TEMP)`.
- `WordSystem` gains `signal word_hit_terrain(word: Word, point: Vector2, speed: float)`, emitted from its `_on_hit` when `other == null`. `MatterSystem` crumbles at `point` when `word.thrown and speed >= IMPACT_SPEED`.
- `main.gd` adds `MatterSystem` after `WordSystem`, connects `words.rules_changed` to `matter.apply` (before the player's handler) and calls `matter.apply(words.rules)` once.

- [ ] **Step 1: Write the failing tests** (in `tests/test_matter_rules.gd`, live worlds with a `WordSystem` and `MatterSystem`):

```gdscript
func test_system_applies_world_rules() -> bool   # sentences GRAVITY IS DOWN + SAND IS LEFT placed as anchored words: sand moves left within 60 ticks
func test_word_float_hangs() -> bool             # GRAVITY IS DOWN + WORD IS FLOAT: a loose word released mid-air moves < 2 cells in 60 ticks
func test_word_thrown_float_coasts() -> bool     # as above, released with velocity (946,0): stops after 120..160 cells
func test_word_hot_lights_wood() -> bool         # WORD IS HOT, a word resting on wood: fire appears within 120 ticks
func test_thrown_word_crumbles_weak() -> bool    # ROCK IS WEAK; a word thrown (release with velocity, thrown = true) into a rock wall: rock cells near the hit point are gone
func test_dropped_word_no_crumble() -> bool      # same wall, word released with zero velocity falling onto weak rock: rock count unchanged
```

and in `tests/test_main.gd`: `test_matter_system_present()` → the main scene has one `MatterSystem` child whose `world` is the scene's world.

- [ ] **Step 2: Run tests to verify they fail.** Expected: FAIL (`MatterSystem` not found).

- [ ] **Step 3: Implement** `MatterSystem`, the `word_hit_terrain` signal and the `main.gd` wiring.

- [ ] **Step 4: Run tests.** Expected: `ALL TESTS PASSED`.

- [ ] **Step 5: Commit**

```bash
git add game tests/test_matter_rules.gd tests/test_main.gd
git commit -m "feat: MatterSystem applies matter rules to the world and words"
```

---

### Task 9: The player under any gravity

**Files:**
- Modify: `addons/noita_engine/demo/pixel_character.gd`, `addons/noita_engine/demo/character_system.gd`, `game/player.gd`, every `tests/test_player_*.gd`
- Test: `tests/test_character_gravity.gd`, `tests/test_player_gravity.gd`

**Interfaces:**
- Consumes: `MatterRules.build(table).gravity`, `.direction_of()` (Task 7); `PixelRigidBody.gravity_direction` (Task 6).
- Produces:
  - `PixelCharacter.floor_dir: Vector2i` (default `(0,1)`; one of the four cardinals or `(0,0)` for no gravity). Setting it to a horizontal direction swaps `body_size` to `Vector2i(hitbox_size.y, hitbox_size.x)`; vertical restores it. If the turned box overlaps blocking cells, the character moves to the nearest free spot (probe outward 1..16 cells, both axes).
  - `static func CharacterSystem.local_sides(world_sides: int, floor_dir: Vector2i) -> int`: maps world `SIDE_*` bits to local ones (local FLOOR = the side `floor_dir` points to, CEILING its opposite, LEFT/RIGHT = the other two in screen-left/right or screen-up/down order).
  - `CharacterSystem` runs step-up along `−floor_dir`, floor snap along `+floor_dir`, wall detection on the axis across `floor_dir`, and with `floor_dir == (0,0)` skips step-up and snap and reports no floor.
  - `Player.matter: MatterRules` (rebuilt in `set_rules` as `MatterRules.build(table)`; Task 10 reads it).
  - `Player.gravity: Vector2i` (= `matter.gravity`); `floor_dir` = vertical part of `gravity` if non-zero, else horizontal; `gravity_direction = Vector2(gravity).normalized()`. `GRAVITY_DIR` becomes `var gravity_frame: Vector2` = `Vector2(floor_dir)` (or the last non-zero one in zero G); `to_world` uses it.
  - **Controls follow the screen:** walking uses the screen axis along the floor (left/right keys when `floor_dir` is vertical, up/down keys when horizontal). Held aims and throws are screen directions; rule directions (`DASH IS UP`) stay gravity-frame and go through `to_world`. The default jump is away from the floor.
  - **Zero G** (`gravity == (0,0)`): no walking, no air control, no damping; jump pushes away from a touched surface (the touched side's opposite; prefer the last floor side); dash and climb as usual.
  - **Buoyancy:** while submerged in a liquid whose `direction_of` is non-zero, acceleration `−normalised(direction) × body_gravity × 1.4 × submerged_fraction`; while submerged at all, velocity damped by 4 /s. Constants `BUOYANCY := 1.4`, `WATER_DRAG := 4.0`.
- Existing player tests: every rule table they build gets `"GRAVITY IS DOWN"` (add it in each file's `_setup` helper and in direct `Fixture.table` calls), since no gravity sentence now means zero G.

- [ ] **Step 1: Write the failing tests** in `tests/test_character_gravity.gd` (bare `PixelCharacter`s) and `tests/test_player_gravity.gd` (`Player` with `Fixture.table`):

```gdscript
# test_character_gravity.gd
func test_local_sides_table() -> bool   # local_sides(SIDE_LEFT, (-1,0)) == SIDE_FLOOR; local_sides(SIDE_FLOOR, (0,-1)) == SIDE_CEILING; local_sides(SIDE_CEILING, (0,-1)) == SIDE_FLOOR
func test_stands_on_left_wall() -> bool # floor_dir (-1,0), gravity_direction (-1,0): after 60 ticks touching the left wall, is_on_floor(), body_size == (16, 8)
func test_stands_on_ceiling() -> bool   # floor_dir (0,-1): ends at the ceiling, is_on_floor()
func test_step_up_on_wall() -> bool     # floor_dir (-1,0), a 3-cell bump on the wall, walking +y: passes it
func test_turn_in_narrow_shaft_moves_to_fit() -> bool  # in an 8-wide vertical shaft, set floor_dir (-1,0): scan_boxes reports 0 solid cells in the box afterwards

# test_player_gravity.gd
func test_gravity_left_walk_with_down_key() -> bool  # ["GRAVITY IS LEFT","JUMP IS 1","JUMP NEEDS GROUND"]: standing on the left wall, hold move_down 30 ticks: y increased > 100
func test_jump_away_from_wall() -> bool        # same rules: tap jump: x increases by 50..80 at the apex
func test_throw_up_is_screen_up() -> bool      # GRAVITY IS LEFT, carrying a word, throw with move_up: the word's y decreases
func test_no_gravity_floats() -> bool          # [] (+JUMP IS 1): player mid-air moves < 1 cell in 60 ticks; walking keys do nothing
func test_zero_g_push_off_drifts() -> bool     # [] standing against a floor: jump: still moving away 60 ticks later
func test_floats_in_water() -> bool            # GRAVITY IS DOWN, deep pool: dropped in, after 240 ticks the head is above the waterline
func test_sinks_in_still_water() -> bool       # + WATER IS UP: after 240 ticks the player is on the pool floor
func test_freeze_around_player_pushes_out() -> bool  # player in water, WATER IS COLD (via MatterSystem): after 300 ticks no solid cell in the player's box
```

- [ ] **Step 2: Run tests to verify they fail.** Expected: FAIL (`floor_dir` missing).

- [ ] **Step 3: Implement** `PixelCharacter.floor_dir`, `CharacterSystem` in the floor frame (each stage written with an `up := -Vector2(floor_dir)` / `across` basis instead of `x`/`y`), then the `Player` changes, then add `"GRAVITY IS DOWN"` to the existing player tests.

- [ ] **Step 4: Run tests.** Expected: `ALL TESTS PASSED` (step 2 player tests included).

- [ ] **Step 5: Commit**

```bash
git add addons/noita_engine/demo game/player.gd tests
git commit -m "feat(player): any gravity, turning hitbox, screen controls, zero G, buoyancy"
```

---

### Task 10: Dig and dash with `WEAK` and `HAS`

**Files:**
- Modify: `game/player.gd`
- Test: `tests/test_player_weak.gd`

**Interfaces:**
- Consumes: `MatterRules.diggable`, `.leaves_of` (Task 7), `PixelWorld.crumble` (Task 5), `MatterSystem.CRUMBLE_RADIUS` (Task 8).
- Produces:
  - `_bore` clears cells where `matter.diggable(material, class is powder)`; a cleared cell whose material has `leaves` is queued as `[Vector2i cell, StringName product]` and placed with `world.set_cell` on the first tick its cell is outside the player's hitbox (the tunnel fills behind the player; products picked in order when several).
  - One crumble per dash press: the first tick a dash (action `DASH`) is blocked by cells along its direction, `world.crumble(front_point, CRUMBLE_RADIUS)` where `front_point` = hitbox centre + dash direction × (half hitbox extent + 1); the dash continues.

- [ ] **Step 1: Write the failing tests** in `tests/test_player_weak.gd`:

```gdscript
func test_dig_bores_weak_rock() -> bool      # GRAVITY IS DOWN, JUMP IS DIG, JUMP IS 1, ROCK IS WEAK: dig into a rock wall: rock cells along the path gone
func test_dig_not_weak_rock_blocked() -> bool  # without ROCK IS WEAK: rock unchanged
func test_dig_sand_not_weak() -> bool        # SAND IS NOT WEAK: digging into sand removes nothing
func test_dig_products_behind() -> bool      # ROCK IS WEAK + ROCK HAS WATER: after the dig, water cells exist where the player started the bore, none ahead of the player
func test_dash_crumbles_weak() -> bool       # DASH IS 1, ROCK IS WEAK: dash into rock: a hole of ~16 across at the wall
func test_dash_no_crumble_without_weak() -> bool  # rock unchanged
```

- [ ] **Step 2: Run tests to verify they fail.** Expected: FAIL.

- [ ] **Step 3: Implement** the `_bore` change, the product queue and the dash crumble in `game/player.gd`.

- [ ] **Step 4: Run tests.** Expected: `ALL TESTS PASSED`.

- [ ] **Step 5: Commit**

```bash
git add game/player.gd tests/test_player_weak.gd tests/test_player_weak.gd.uid
git commit -m "feat(player): dig and dash crumble WEAK matter, HAS products behind the bore"
```

---

### Task 11: Rooms: gravity anchors, step 3 play-test rooms, performance check

**Files:**
- Modify: `levels/rooms/C-01.tscn`, `levels/rooms/C-02.tscn`, `playtest/step2/rooms/P-01.tscn`, `P-02.tscn`, `P-03.tscn`
- Create: `playtest/step3/world.tres`, `playtest/step3/rooms/*`

**Interfaces:**
- Consumes: the level tool `godot --headless --path . -s res://tools/level.gd -- [--levels <dir>] add <id> word <x> <y> text=<WORD> anchored=true` and `check_levels`.

- [ ] **Step 1: Add an anchored `GRAVITY IS DOWN`** (three words, 16 cells apart, against bedrock where nothing else reads into them) to C-01, C-02, P-01, P-02 and P-03 with the level tool. Verify with `godot --headless --path . -s res://tools/level.gd -- room C-01` that the sentence is there, and that the check command reports no errors.

- [ ] **Step 2: Build `playtest/step3/`** with the level tool: one room per row, each with its sentences anchored or loose as the row needs:
  weightless and rising water (`WATER IS UP` loose `UP`); sideways and diagonal sand (`SAND IS LEFT`); `SAND IS SOLID` freezing a pour; `WATER IS SOLID` walkable lake; `WATER IS COLD` and `WOOD IS HOT`; `LAVA IS COLD` / `LAVA IS NOT HOT` (NOT loose); `ROCK IS SAND` on a rock wall; `ICE HAS LAVA` with a hot word; `ROCK IS WEAK` walls to throw and dash at, with `ROCK HAS SAND`; `WORD IS FLOAT` and `WORD IS HOT`; a gravity room with loose `GRAVITY`, `LEFT`, `UP`. Every room has `GRAVITY IS DOWN` unless it's the gravity room.

- [ ] **Step 3: Run the full suite.** Run: `godot --headless --path . -s res://tests/run_tests.gd`. Expected: `ALL TESTS PASSED`.

- [ ] **Step 4: Manual play-test and performance check.** Run `godot --path . -- --levels res://playtest/step3` and play each room; watch the frame time (Godot's monitor or `PixelWorld.get_stats()` `sim_ms`) in the water room with `WATER IS UP` ×2 formed under `GRAVITY IS DOWN` and the room full of sand and water: it must hold 60 fps. Also replay `res://playtest/step2` and `res://levels`. Note any failure in the hand-off instead of tuning past the spec.

- [ ] **Step 5: Commit**

```bash
git add levels playtest
git commit -m "feat(levels): anchored gravity in existing rooms; step 3 play-test rooms"
```
