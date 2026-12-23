# Step 2 — Words, Snapping, Rule Parser, Button Rules: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Words from the room scenes become physical blocks that snap with springy welds into sentences; a parser turns sentences into a rule table; the player carries/throws words and their two buttons obey the rules.

**Architecture:** One C++ addition: `PixelWeldJoint`, a soft Box2D weld with a rest offset and an optional static-world anchor. Everything else is GDScript under `res://game/`: a pure grammar/parser/rule-table layer (`game/rules/`), a `WordSystem` node that owns word bodies, neighbour links, welds, snapping, carrying and glow (`game/words/`), and the player, whose buttons read the rule table through a small `ButtonState`. Links (not positions) are the truth for parsing, so springy wobble never changes what a sentence says.

**Tech Stack:** Godot 4.8 GDScript, C++17 GDExtension (godot-cpp, Box2D v3) built with the addon's `build.sh`, the repo's headless test runner.

**Spec:** `docs/superpowers/specs/2026-12-23-step2-words-rules-design.md`

## Global Constraints

- **Starts after the level editor plan's Task 1 is merged** (`docs/superpowers/plans/2026-12-23-level-editor.md`): rooms are `Room` scenes with `RoomWord` (`text`, `anchored`, position = top-left of the 16×8 block) and `RoomSlot` (position = top-left) children; `LevelLoader.Result.rooms: Array[Room]`; `WorldData.room_origin(room: Room)`; `Room.room_id()`; `RoomObject.draw_box(item, rect, text, filled)`; `tests/level_fixture.gd` has `write_valid`, `save_room`, `edit_room`. Check `addons/mm_level/room.gd` exists before Task 1; if not, stop and report.
- Never edit `/home/jeremy/Development/Godot/AllKindsOfRendering/noita-engine`; only `res://addons/noita_engine/` changes.
- No rules panel, no on-screen rule list. HUD/GUI minimal: the only UI stays the load-error label.
- Rebuild the addon after C++ changes: `cd addons/noita_engine && ./build.sh`, then `godot --headless --path . --import`. Also run `--import` after adding a `class_name` script.
- Tests: `godot --headless --path . -s res://tests/run_tests.gd` prints `ALL TESTS PASSED`, exit 0.
- Commit every `.gd.uid` file; never regenerate a uid.
- Units: cells and seconds. Physics tick 1/60 s. Box2D caps body speed at 960 c/s; nothing may need more.
- Numbers (starting values; tune within the spec): hitbox 8×16; word 16×8; run 480 c/s; `body_gravity` 6400; jump speed 960 (72c rise); `JUMP IS UP` rise 100c (rising gravity scale `960² / (2·100·6400) = 0.72`); dash 32c per press; dig 32c per press; climb 1 s per press; glide fall ≤ 160 c/s (3:1 at run speed); coyote 0.1 s per count; blink 48c through ≤ 16c, never bedrock; comfortable throw ~140c.
- **Every press spends exactly one charge, for every action.** No count sentence = 0 charges = button does nothing, rebinds included.
- Directions in `ButtonRules.direction` are in the **gravity frame** (`UP` = `(0,-1)` = against gravity). The player converts with `Player.GRAVITY_DIR` (always `Vector2.DOWN` in step 2). Gravity stays down whatever the `GRAVITY` sentences say.
- Dash, dig and blink aim 4 ways (dominant axis of the vector; ties go horizontal).
- Word texts are the `StringName`s of `LevelLoader.VOCABULARY` (`&"JUMP"`, `&"1"` …).
- Neighbour directions: `Word.RIGHT = 0`, `Word.DOWN = 1`, `Word.LEFT = 2`, `Word.UP = 3`; opposite = `(d + 2) % 4`. Rest offsets: right `(16, 0)`, down `(0, 8)`.
- Debug runs (`OS.is_debug_build()`) print rule changes to the console as `rules: +JUMP IS 2` / `rules: -JUMP IS 1`; nothing else reports rules.

## Review Focus

1. **A word thrown at ~900 c/s across a slot or the free end of a sentence** (15 cells per tick, far more than the snap tolerance) → it still snaps. Snapping tests the closest point on the word's path this tick, not just its end position. Test in Task 4 (`test_fast_word_snaps_into_slot`).
2. **A sentence placed in the room file already touching** (anchored `JUMP IS 1` and its crossing) → live from the first frames, glowing, with no player input. Test in Task 4 (`test_room_placed_sentence_live_at_start`).
3. **Grabbing the word at the crossing of two sentences** → both sentences end, every other link stays. Test in Task 5 (`test_grab_crossing_word`).
4. **A 2×2 block of words where all four pairs are grammatical** → four consistent links, the block rests without jitter. Test in Task 4 (`test_square_block_links`).
5. **Carrying the rule: pulling the `1` out of `JUMP IS 1`** → charges drop to 0 at once; no jump while carrying it; jumping returns when it's snapped back. Test in Task 7 (`test_carrying_the_one_disables_jump`).

---

## File Structure

```
addons/noita_engine/engine/core/physics.h, physics.cpp    + WeldParams, add_weld, static anchor body
addons/noita_engine/engine/godot/pixel_joints.h, .cpp     + PixelWeldJoint, optional static body_b
addons/noita_engine/engine/godot/register_types.cpp       + register PixelWeldJoint
game/materials/word.tres, material_set.tres              + material `word`
game/rules/grammar.gd        Grammar: word kinds, can_neighbour, fits
game/rules/sentence.gd       Sentence: one parsed sentence
game/rules/rule_parser.gd    RuleParser.parse: runs → sentences
game/rules/button_rules.gd   ButtonRules: one button's row of the table
game/rules/rule_table.gd     RuleTable: cancellation, buttons, coyote, glow, describe
game/words/word.gd           Word (PixelRigidBody): one loose word
game/words/fixed_word.gd     FixedWord (Node2D): an anchored word, bedrock under it
game/words/word_slot.gd      WordSlot (Node2D): an empty socket
game/words/word_system.gd    WordSystem (Node2D): spawning, links, welds, snapping, carry, knock, reparse, glow
game/button_state.gd         ButtonState: charges and refill of one button
game/player.gd               + carry/throw, buttons, actions, coyote, game feel
game/main.gd                 + WordSystem from room nodes, reload key
project.godot                input actions
playtest/step2/              world.tres + rooms for the manual play-test
tests/world_fixture.gd       bare worlds, images, rule tables for tests
tests/test_weld_joint.gd test_grammar.gd test_rule_parser.gd test_rule_table.gd
tests/test_word_snap.gd test_word_carry.gd test_button_state.gd
tests/test_player_carry.gd test_player_buttons.gd test_player_actions.gd   new
tests/test_main.gd           updated
```

---

### Task 1: Soft weld joint (C++) and the test world fixture

**Files:**
- Modify: `addons/noita_engine/engine/core/physics.h`, `addons/noita_engine/engine/core/physics.cpp`, `addons/noita_engine/engine/godot/pixel_joints.h`, `addons/noita_engine/engine/godot/pixel_joints.cpp`, `addons/noita_engine/engine/godot/register_types.cpp`
- Create: `tests/world_fixture.gd`, `tests/test_weld_joint.gd`

**Interfaces:**
- Produces (C++): `struct WeldParams { float linear_hertz = 15, angular_hertz = 0, linear_damping = 0.7f, angular_damping = 1, rest_x = 0, rest_y = 0; };` and `b2JointId PhysicsWorld::add_weld(int a, int b, float x, float y, const WeldParams&)`. `b >= 0`: at rest, A's centre + `(rest_x, rest_y)` = B's centre (world axes). `b == -1`: A's centre rests at world point `(x, y)`, held by a lazily created static body with no shapes. Live setters use `b2WeldJoint_SetLinearHertz` etc.
- Produces (Godot): `PixelWeldJoint extends PixelJoint` with properties `rest_offset: Vector2`, `linear_hertz: float` (15), `angular_hertz: float` (0), `linear_damping_ratio: float` (0.7), `angular_damping_ratio: float` (1). Empty `body_b` = the static world, anchored at the joint node's global position. Like the other joints it (re)creates itself whenever both bodies are joined, so a body that leaves the tree and comes back is re-welded.
- Produces (tests): `tests/world_fixture.gd` (preloaded, no `class_name`): `const ROCK, BEDROCK, SAND, WATER, ICE` colours; `static func image(w: int, h: int) -> Image` (RGBA8, air); `static func make(tree: SceneTree, img: Image, follow: Node2D) -> PixelWorld` (adds `follow` to `tree.root` first, then a `PixelWorld` with `res://game/materials/material_set.tres`, palette of the five colours, `arena_border = &"bedrock"`, `lighting_enabled = false`, `body_gravity = 6400.0`, `follow_target = follow`); `static func frames(tree: SceneTree, n: int) -> void` (awaits n physics frames). Task 3 adds `table()`.

- [ ] **Step 1: Write the failing tests** in `tests/test_weld_joint.gd` (bodies: `PixelRigidBody` with a 16×8 white `ImageTexture`, `pixel_material = &"rock"`, `lock_rotation = true`; world 256×128 with no floor):

```gdscript
func test_weld_pulls_into_line() -> bool:      # A at (60,40), B at (78,42), both gravity_scale 0
	# weld body_a=A, body_b=B, rest_offset (16,0); after 60 frames:
	return (b.global_position - a.global_position).distance_to(Vector2(16, 0)) < 0.5

func test_static_weld_holds_under_gravity() -> bool:   # A at (60,40), weld with empty body_b at (60,40)
	# after 120 frames:
	return a.global_position.distance_to(Vector2(60, 40)) < 1.5

func test_weld_rejoins_after_leave_and_return() -> bool:  # as test 1, after 60 frames remove B,
	# 10 frames, re-add B at A + (22, 0); after 60 frames:
	return (b.global_position - a.global_position).distance_to(Vector2(16, 0)) < 0.5
```

- [ ] **Step 2: Run tests, verify they fail** → `test_weld_joint.gd` failures (`PixelWeldJoint` not found).

- [ ] **Step 3: Implement `add_weld` and `PixelWeldJoint`**

Frames for `add_weld` (rotation is locked on words, but keep it correct for rotated bodies):
```cpp
// b >= 0: frameA at A's centre + rest (in A's frame), frameB at B's centre; both world-aligned.
jd.base.localFrameA.p = b2InvRotateVector(b2Body_GetRotation(A), {rest_x, rest_y});
jd.base.localFrameB.p = b2Vec2_zero;
// b == -1: B = static anchor body at the origin; frameA at A's centre, frameB at (x, y).
// Both: localFrame*.q = b2MakeRot(-angle of that body), so the weld's rest pose is world-aligned.
```
`PixelJoint` gains `virtual bool allows_static_b() const { return false; }`; `try_join` passes `-1` as `p_b` when it returns true and `body_b` is empty. `PixelWeldJoint` overrides it to `true`. Register the class after `PixelWheelJoint`.

- [ ] **Step 4: Build, import, run tests, verify they pass** → `./build.sh` succeeds; `ALL TESTS PASSED`.

- [ ] **Step 5: Commit**

```bash
git add addons/noita_engine/engine tests/world_fixture.gd tests/world_fixture.gd.uid tests/test_weld_joint.gd tests/test_weld_joint.gd.uid
git commit -m "feat(engine): soft weld joint with rest offset and static anchor"
```

---

### Task 2: Grammar and parser

**Files:**
- Create: `game/rules/grammar.gd`, `game/rules/sentence.gd`, `game/rules/rule_parser.gd`, `tests/test_grammar.gd`, `tests/test_rule_parser.gd`

**Interfaces:**
- Produces `class_name Grammar` (static only): word lists `BUTTONS [JUMP, DASH]`, `MECHANICS [COYOTE, GRAVITY]`, `MATTER [WATER, ICE, SAND, ROCK, WOOD, LAVA]`, `OBJECTS [DOOR, LIFT, CRATE, SPRING, WORD]`, `OPERATORS [IS, NEEDS, HAS]`, `NUMBERS [1, 2, 3]`, `DIRECTIONS [UP, DOWN, LEFT, RIGHT]`, `PROPERTIES [SOLID, WEAK, HOT, COLD, FLOAT]`, `ACTIONS [JUMP, DASH, DIG, CLIMB, GLIDE, BLINK]`; `static func is_subject(w: StringName) -> bool`; `static func is_value(w: StringName) -> bool` (numbers, directions, properties, actions, `GROUND`, `WALL`, matter, objects); `static func can_neighbour(a: StringName, b: StringName) -> bool` = subject→operator, operator→value, operator→`NOT`, `NOT`→value; `static func fits(subject: StringName, op: StringName, value: StringName) -> bool` per the spec's table (buttons: `IS` number/direction/action, `NEEDS` `GROUND`/`WALL`/matter/object; `COYOTE IS` number; `GRAVITY IS` direction; matter: `IS` direction/property/matter, `HAS` matter; objects incl. `SPRING`/`WORD`: `IS` direction/property/matter/own noun, `HAS` matter; and `IS` with value == subject fits every noun subject).
- Produces `class_name Sentence extends RefCounted`: `var subject: StringName`, `var op: StringName`, `var negated: bool`, `var value: StringName`, `var tiles: PackedInt32Array` (input indices, reading order), `var live: bool`; `func text() -> String` (`"JUMP IS NOT 1"`); `func key() -> String` (`"JUMP IS 1"`, NOT left out; used for cancellation).
- Produces `class_name RuleParser`: `static func parse(texts: Array[StringName], right: PackedInt32Array, down: PackedInt32Array) -> Array[Sentence]`. `right[i]`/`down[i]` are the index of tile i's right/down neighbour, or -1. Runs start at tiles with no incoming right (resp. down) link; every window of 3 (`S OP V`) or 4 (`S OP NOT V`) that has the grammar's shape is returned (live or not), ordered by run start index, horizontal runs before vertical, then window start.

- [ ] **Step 1: Write the failing tests.** A helper in `test_rule_parser.gd` builds input from rows: `_chain(["JUMP","IS","2"])` = one horizontal run.

```gdscript
# test_grammar.gd
func test_can_neighbour() -> bool:
	return (Grammar.can_neighbour(&"JUMP", &"IS") and Grammar.can_neighbour(&"IS", &"NOT")
		and Grammar.can_neighbour(&"NOT", &"1") and Grammar.can_neighbour(&"DASH", &"IS")
		and not Grammar.can_neighbour(&"JUMP", &"DOOR") and not Grammar.can_neighbour(&"2", &"IS")
		and not Grammar.can_neighbour(&"IS", &"IS"))
func test_fits() -> bool:
	return (Grammar.fits(&"JUMP", &"IS", &"2") and Grammar.fits(&"JUMP", &"NEEDS", &"WATER")
		and Grammar.fits(&"DOOR", &"IS", &"DOOR") and Grammar.fits(&"COYOTE", &"IS", &"COYOTE")
		and Grammar.fits(&"ICE", &"HAS", &"LAVA") and not Grammar.fits(&"LIFT", &"IS", &"2")
		and not Grammar.fits(&"COYOTE", &"IS", &"UP") and not Grammar.fits(&"JUMP", &"NEEDS", &"2")
		and not Grammar.fits(&"JUMP", &"HAS", &"SAND"))

# test_rule_parser.gd — each asserts the list of s.text() (and live / tiles where named)
func test_simple_sentence()      # JUMP IS 2 → ["JUMP IS 2"], live, tiles [0,1,2]
func test_vertical_sentence()    # same words linked by down → ["JUMP IS 2"]
func test_crossing()             # JUMP→IS→1 right, JUMP↓NEEDS↓GROUND → both, tile 0 in both
func test_overlapping()          # JUMP IS DASH IS 2 → ["JUMP IS DASH", "DASH IS 2"]
func test_not()                  # JUMP IS NOT 1 → ["JUMP IS NOT 1"], negated, value 1, 4 tiles
func test_inert_is_valid_not_live()  # LIFT IS 2 → one sentence, live == false
func test_bad_shape_ignored()    # IS JUMP 2 → []
func test_unlinked_words()       # three tiles, no links → []
```

- [ ] **Step 2: Run tests, verify they fail** → the new tests fail (classes missing).
- [ ] **Step 3: Implement `Grammar`, `Sentence`, `RuleParser.parse`** in the files above.
- [ ] **Step 4: Import, run tests, verify they pass** → `ALL TESTS PASSED`.
- [ ] **Step 5: Commit** — `git add game/rules tests/test_grammar.gd* tests/test_rule_parser.gd*` then `git commit -m "feat(rules): grammar and sentence parser"`.

---

### Task 3: Rule table

**Files:**
- Create: `game/rules/button_rules.gd`, `game/rules/rule_table.gd`, `tests/test_rule_table.gd`
- Modify: `tests/world_fixture.gd` (add `table()`)

**Interfaces:**
- Consumes: `RuleParser.parse`, `Sentence`, `Grammar` (Task 2).
- Produces `class_name ButtonRules extends RefCounted`: `var charges: int`, `var needs: Array[StringName]`, `var has_needs: bool`, `var direction: Vector2` (gravity frame, normalised sum, `Vector2.ZERO` when none or cancelled out), `var actions: Array[StringName]` (in `Grammar.ACTIONS` order; `[button name]` when no action sentence).
- Produces `class_name RuleTable extends RefCounted`: `static func build(sentences: Array[Sentence]) -> RuleTable`; `var sentences: Array[Sentence]` (all valid); `var active: Array[Sentence]` (live, minus positives cancelled by a live negated sentence with the same subject/op/value; live negated sentences included); `var coyote: int`; `func button(name: StringName) -> ButtonRules` (`JUMP`/`DASH`); `func glowing_tiles() -> PackedInt32Array` (unique tiles of `active`); `func describe() -> PackedStringArray` (sorted `text()` of `active`). `RuleTable.build([])` is the empty table.
- Produces in `tests/world_fixture.gd`: `static func table(lines: Array[String]) -> RuleTable` (each line its own horizontal chain, parsed and built).

- [ ] **Step 1: Write the failing tests** (`T` = the fixture):

```gdscript
func test_numbers_add()       -> T.table(["JUMP IS 1","JUMP IS 2"]).button(&"JUMP").charges == 3
func test_no_count_zero()     -> T.table(["DASH NEEDS GROUND"]).button(&"DASH").charges == 0
func test_needs_alternatives()-> needs == [&"GROUND", &"WALL"] and has_needs
func test_no_needs()          -> T.table(["JUMP IS 1"]).button(&"JUMP").has_needs == false
func test_direction_normalised() # ["JUMP IS UP","JUMP IS UP"] → (0,-1); UP+LEFT → (-0.7071,-0.7071) ±0.001; UP+DOWN → ZERO
func test_actions()           # [] → [JUMP]; ["JUMP IS DIG"] → [DIG]; ["JUMP IS DIG","JUMP IS JUMP"] → [JUMP, DIG]
func test_not_cancels_every_copy() # ["JUMP IS 1","JUMP IS 1","JUMP IS NOT 1"] → charges 0,
	# glowing_tiles excludes the two positives' tiles and includes the NOT sentence's
func test_not_alone_glows()   # ["ROCK IS NOT SOLID"] → describe == ["ROCK IS NOT SOLID"]
func test_inert_not_glowing() # ["LIFT IS 2"] → glowing_tiles empty, describe empty
func test_coyote_adds()       # ["COYOTE IS 1","COYOTE IS 2"] → coyote == 3
```

- [ ] **Step 2: Run tests, verify they fail.**
- [ ] **Step 3: Implement `ButtonRules` and `RuleTable.build`.** Numbers are `int(String(value))`; directions map `UP (0,-1)`, `DOWN (0,1)`, `LEFT (-1,0)`, `RIGHT (1,0)`.
- [ ] **Step 4: Import, run tests, verify they pass.**
- [ ] **Step 5: Commit** — `git commit -m "feat(rules): rule table with cancellation, buttons and glow"` (add the new files and the fixture).

---

### Task 4: Words in the world: bodies, anchors, slots, snapping, glow

**Files:**
- Create: `game/materials/word.tres`, `game/words/word.gd`, `game/words/fixed_word.gd`, `game/words/word_slot.gd`, `game/words/word_system.gd`, `tests/test_word_snap.gd`
- Modify: `game/materials/material_set.tres`

**Interfaces:**
- Consumes: `PixelWeldJoint` (Task 1), `RuleParser`, `RuleTable`, `Grammar` (Tasks 2–3), `RoomObject.draw_box` (editor plan).
- Produces material `word`: `material_class = 1` (solid), `density = 2.5` (sinks in water), `collision_solid = true`, no temperatures (never burns or melts), its own colour.
- Produces `class_name Word extends PixelRigidBody`: `const SIZE := Vector2i(16, 8)`; `const RIGHT := 0, DOWN := 1, LEFT := 2, UP := 3`; `var text: StringName`; `var home_room: StringName`; `var home_pos: Vector2i` (world top-left, for step 4); `var links: Array = [null, null, null, null]` (each a `Word`, `FixedWord` or null); `var welds: Dictionary` (neighbour → `PixelWeldJoint`); `var slot: WordSlot`; `var glowing: bool` (setter redraws); `var thrown: bool`; `var carried: bool`. Body: 16×8 stamped pixels of `word` (shared white texture), `lock_rotation = true`. The node position is the block's centre. `static func draw_tile(item: CanvasItem, centre: Vector2, text: String, glowing: bool, fixed: bool) -> void` draws the tile with `RoomObject.draw_box` plus a bright outline when glowing; `_draw` calls it at `Vector2.ZERO`.
- Produces `class_name FixedWord extends Node2D`: `text`, `links`, `glowing` like `Word`; position = centre; draws with `fixed = true`. No body.
- Produces `class_name WordSlot extends Node2D`: position = centre; `var occupant: Word`; `var weld: PixelWeldJoint`. Draws nothing (the `RoomSlot` node draws the outline).
- Produces `class_name WordSystem extends Node2D`:
  - `signal rules_changed(table: RuleTable)`; `var rules: RuleTable` (starts as `RuleTable.build([])`); `var world: PixelWorld` (set before adding to the tree).
  - `const SNAP_GAP := 2.0` (along the reading axis), `const SNAP_SKEW := 3.0` (across it), `const WELD_HZ := 15.0`, `const WELD_DAMPING := 0.7`.
  - `func add_word(text: StringName, top_left: Vector2, home_room: StringName) -> Word` (child of this node).
  - `func add_fixed(text: StringName, top_left: Vector2) -> FixedWord` (fills its 16×8 cells with `bedrock` via `world.fill_rect`).
  - `func add_slot(top_left: Vector2) -> WordSlot`.
  - `func tiles() -> Array[Node2D]` (words and fixed words, in creation order; carried words included).
  - `func group_of(tile: Node2D) -> Dictionary` (tile → `Vector2i` grid coordinate, start tile `(0,0)`, right = +x, down = +y, following links).
  - `func is_fixed_group(group: Dictionary) -> bool` (has a `FixedWord` or a word with a `slot`).
  - `func reparse() -> void` (index tiles, build `texts/right/down`, `RuleParser.parse`, `RuleTable.build`, set every tile's `glowing` from `glowing_tiles()`, debug-print the `describe()` diff, emit `rules_changed` when `describe()` changed).
- Snapping, once per tick on `world.bodies_stepped` (positions from `get_body_position()` / `get_previous_position()`):
  - Candidates come from a spatial hash of tiles (32-cell buckets), so cost is linear in the number of words.
  - Pair `a`→`b` in direction RIGHT or DOWN, where at least one is a loose in-world `Word` (a pair of `FixedWord`s links with no weld): `b`'s centre is within `SNAP_GAP` along and `SNAP_SKEW` across of `a`'s centre + rest offset; `a.links[d]` and `b.links[opposite]` are free; `Grammar.can_neighbour(a.text, b.text)`; if both are already in one group, their grid coordinates must already differ by exactly that step.
  - **Swept test** for a moving `Word`: use the point on its segment previous → current position closest to its target, not just the current position. When a snap comes from that point, teleport the word there and set its velocity to the partner's (zero for fixed words and slots).
  - Weld per link: Word–Word: `PixelWeldJoint` (`body_a` = a, `body_b` = b, `rest_offset` = step) as a child of this node, stored in both words' `welds`. Word–FixedWord: a static weld (empty `body_b`) at the word's aligned centre, stored in the word's `welds` under the fixed word.
  - Slot: a loose `Word` with no slot whose (swept) centre comes within `SNAP_GAP` × `SNAP_SKEW` of an empty slot's centre occupies it: static weld at the slot centre, `slot.occupant`/`word.slot` set. Slots accept any word. Link rules then apply to its neighbours as usual.
  - Any link change calls `reparse()` once at the end of the pass. A snap clears `thrown`.

- [ ] **Step 1: Write the failing tests** in `tests/test_word_snap.gd` (fixture world 256×128, rock floor rows 100–127 unless noted; `ws` = a `WordSystem` with `world` set, added to the root after the world):

```gdscript
func test_aligned_words_snap()         # JUMP top-left (40,92), IS at (57,92); 30 frames → JUMP.links[RIGHT] == IS;
	# add 2 at (74,92); 30 frames → ws.rules.describe() == ["JUMP IS 2"]
func test_non_grammatical_pair_stays_loose()  # JUMP (40,92), DOOR (57,92); 30 frames → links all null
func test_vertical_stack_by_grammar()  # IS dropped onto 2 → IS.links[DOWN] == 2; DOOR dropped onto JUMP → no link
func test_glow()                       # JUMP IS 2 → all three glowing; a lone UP not; LIFT IS 2 (separate) not
func test_slot_holds_word()            # fixed DOOR (40,40), fixed IS (56,40), slot (72,40); UP at (73,41);
	# 60 frames → slot.occupant == UP, UP within 1.5 of slot centre, describe has "DOOR IS UP"
func test_fixed_word_is_bedrock()      # add_fixed at (40,40) → world.get_material_at(Vector2i(47,43)) == &"bedrock"
func test_stretched_sentence_parses_same()  # snapped JUMP IS 2; count rules_changed; impulse (0,-400) on 2; 30 frames → 0 emissions
func test_fast_word_snaps_into_slot()  # Review Focus 1: as test_slot_holds_word but UP starts at (8,40) with velocity (900,0), gravity_scale 0
	# → within 10 frames slot.occupant == UP
func test_room_placed_sentence_live_at_start()  # Review Focus 2: fixed JUMP (40,40), IS (56,40), 1 (72,40),
	# NEEDS (40,48), GROUND (40,56) → after 2 frames describe == ["JUMP IS 1", "JUMP NEEDS GROUND"]
func test_square_block_links()         # Review Focus 4: JUMP (40,84) IS (56,84) / IS (40,92) 2 (56,92) → 4 links;
	# after 60 more frames no word moved > 0.5
```

- [ ] **Step 2: Run tests, verify they fail.**
- [ ] **Step 3: Implement the material, `Word`, `FixedWord`, `WordSlot`, and `WordSystem` (spawning, snapping, `group_of`, `reparse`, glow).**
- [ ] **Step 4: Import, run tests, verify they pass.**
- [ ] **Step 5: Commit** — `git commit -m "feat(words): word bodies, anchors, slots, springy snapping and glow"`.

---

### Task 5: Grab, release, knock

**Files:**
- Modify: `game/words/word_system.gd`, `game/words/word.gd`
- Create: `tests/test_word_carry.gd`

**Interfaces:**
- Consumes: Task 4.
- Produces on `WordSystem`:
  - `const KNOCK_SPEED := 150.0`.
  - `func nearest_word(pos: Vector2, reach: float) -> Word` (in-world, not carried; nearest centre within `reach`; null if none).
  - `func unlink_all(word: Word) -> void` (frees every weld touching it, clears both sides' links, leaves its slot; reparse).
  - `func grab(word: Word, whole_group: bool) -> Array[Word]`: whole group when `whole_group` and the group is not fixed, else `unlink_all(word)` and only it. Every piece word gets `carried = true` and is removed from the tree (its weld nodes stay, so welds inside the piece come back on release). The piece's sentences stay live. Returns the piece, its first element the grabbed word.
  - `func piece_layout(piece: Array[Word]) -> Dictionary` (word → `Vector2` centre offset from `piece[0]`, from grid coordinates × `(16, 8)`).
  - `func release(piece: Array[Word], centre: Vector2, velocity: Vector2) -> void`: placement = `centre` if every word's 16×8 rect is free (`world.probe_boxes`, solid | powder), otherwise the nearest free offset searched outwards up to 32 cells, otherwise `centre`. Re-adds the words at layout positions (`carried = false`, `thrown = velocity != Vector2.ZERO`); sets `linear_velocity` on each word's `joined` signal.
  - Knock: each `Word.hit` with `other is Word`, `other.thrown`, `speed >= KNOCK_SPEED` queues `(struck, by)`. After the snap pass, each queued pair where `by` did not end up linked into `struck`'s group calls `unlink_all(struck)`. `thrown` clears when a word's speed drops below 20 c/s.
  - `func knock(word: Word) -> void` = `unlink_all` unless carried (used by the dash in Task 8).

- [ ] **Step 1: Write the failing tests** in `tests/test_word_carry.gd`:

```gdscript
func test_grab_one_from_group()        # JUMP IS 2 snapped; grab(2,false) → piece == [2], 2 not inside tree,
	# JUMP.links[RIGHT] == IS, IS.links[RIGHT] == null, describe == []
func test_grab_whole_group_stays_live()  # grab(IS,true) → piece.size() == 3, describe == ["JUMP IS 2"]
func test_grab_fixed_group_pulls_one() # fixed JUMP IS + slot holding 1; grab(1,true) → [1], slot.occupant == null
func test_release_restores_layout()    # release the whole group at (128,60); 30 frames → offsets (16,0),(32,0) within 0.5, links unchanged
func test_release_into_wall_finds_space()  # release one word centred inside the rock floor → its rect probes free after 1 frame
func test_thrown_word_knocks_loose()   # JUMP IS 2 resting; UP released right of 2 with velocity (-600,0) on 2's row
	# (2→UP can't neighbour) → 2.links all null within 20 frames, JUMP–IS link kept
func test_thrown_word_snaps_at_free_end()  # JUMP IS resting; 2 released right of IS, velocity (-600,0) on IS's row
	# → IS.links[RIGHT] == 2 and JUMP.links[RIGHT] == IS within 20 frames
func test_grab_crossing_word()         # Review Focus 3: JUMP IS 1 crossing JUMP NEEDS GROUND, all loose and snapped;
	# grab(JUMP,false) → describe == [], IS.links[RIGHT] == 1, NEEDS.links[DOWN] == GROUND
func test_nearest_word()               # words at distance 5 and 9 → returns the 5; reach 4 → null
```

- [ ] **Step 2: Run tests, verify they fail.**
- [ ] **Step 3: Implement the API above.**
- [ ] **Step 4: Import, run tests, verify they pass.**
- [ ] **Step 5: Commit** — `git commit -m "feat(words): grab, release, throw knock-loose"`.

---

### Task 6: Player carries and throws; input actions

**Files:**
- Modify: `project.godot`, `game/player.gd`
- Create: `tests/test_player_carry.gd`

**Interfaces:**
- Consumes: `WordSystem.nearest_word/grab/release/piece_layout`, `Word.draw_tile` (Tasks 4–5).
- Produces input actions (keyboard; builder may add more keys): `jump` = Space only (W and Up removed); `move_up` = W, Up; `move_down` = S, Down; `dash` = K; `grab` = J; `reload` = R. `move_left`/`move_right` unchanged.
- Produces on `Player`: `var words: WordSystem` (may be null); `var carried: Array[Word]`; `var facing: int` (1 or -1, last horizontal input); `const GRAB_REACH := 16.0`; `const THROW_SPEED := 946.0` (≈ 140c range on a 45° arc under 6400; builder tunes the arc per direction, never above 960).
- Grab gesture on `grab` just pressed:
  - not carrying: `w = words.nearest_word(position, GRAB_REACH)`; if found, `carried = words.grab(w, horizontal input == 0)`.
  - carrying, `move_down` held, no horizontal input, on floor: drop: `release(carried, position + Vector2(facing * 12, 0), Vector2.ZERO)`.
  - carrying otherwise: throw in the held 8-way direction, or forward (`(facing, 0)`) when none: `release(carried, position + Vector2(0, -12), velocity)`.
- The carried piece is drawn by a child `Node2D` above the head (piece layout offsets, `Word.draw_tile`, glow kept).

- [ ] **Step 1: Write the failing tests** in `tests/test_player_carry.gd` (fixture world 512×128, rock floor at rows 100–127, player feet at (40,100), a `WordSystem`; input via `Input.action_press/release`):

```gdscript
func test_pick_up_and_drop()     # word at the player's feet; grab → carried.size() == 1, word not inside tree;
	# hold move_down + grab → carried empty, word inside tree within 1 frame
func test_throw_forward_lands_ahead()  # facing right, carrying; grab → word lands with centre x - 40 in 80..200
func test_carried_group_passes_crawlway()  # rock ceiling leaves a 16c gap from x=100 to 200; carrying a 3-word group,
	# hold move_right 60 frames → player.position.x > 220
func test_grab_while_moving_pulls_one()  # snapped JUMP IS 2 (loose); hold move_right + grab near 2 → carried == [2]
```

- [ ] **Step 2: Run tests, verify they fail.**
- [ ] **Step 3: Implement the input map and the player's carry code.**
- [ ] **Step 4: Run tests, verify they pass** (including the existing `test_main.gd`: `jump` lost W/Up only).
- [ ] **Step 5: Commit** — `git commit -m "feat(player): carry, drop and throw words"`.

---

### Task 7: Buttons: charges, refill, coyote, jump, game feel

**Files:**
- Create: `game/button_state.gd`, `tests/test_button_state.gd`, `tests/test_player_buttons.gd`
- Modify: `game/player.gd`

**Interfaces:**
- Consumes: `RuleTable.button/coyote`, `ButtonRules` (Task 3); `WordSystem.rules_changed` (Task 4).
- Produces `class_name ButtonState extends RefCounted`: `var charges := 0`; `func refill(rules: ButtonRules, touching: Array[StringName]) -> void` (no needs, or any need in `touching` → `charges = rules.charges`; always clamp to `rules.charges`); `func fire() -> bool` (spends one, false at 0).
- Produces on `Player`: `var rules: RuleTable` (setter; starts as `RuleTable.build([])`); `func set_rules(table: RuleTable) -> void` (connected to `rules_changed`); `const GRAVITY_DIR := Vector2.DOWN`; `func to_world(v: Vector2) -> Vector2` (gravity frame → world; identity for `DOWN`); `func touching() -> Array[StringName]` (`GROUND` when `is_on_floor()`, `WALL` when `is_on_wall()`, and every matter noun whose material (`water`, `ice`, `sand`, `rock`, `wood`, `lava`) lies in or on the 1-cell ring around the hitbox; `get_liquid_material()` counts); `var jump_state: ButtonState`, `var dash_state: ButtonState`.
- Press handling (`jump` → `JUMP` row, `dash` → `DASH` row): with charges, run every action in `actions`; spend one charge if at least one started (Task 8 adds actions that can refuse). Without charges, buffer the press for 0.1 s.
- **Coyote:** on standing support, the window resets to `rules.coyote × 0.1 s` and `touching()` is remembered. After walking off (no button fired): no fall for the window (velocity along gravity held at 0, gravity off), and the remembered conditions count as touched. Firing any button ends both.
- **Jump action:** no direction sentence: velocity along `-GRAVITY_DIR` = 960, normal air control. With a direction: launch at 960 along `to_world(direction)`, horizontal air control paused 0.15 s, gravity × 0.72 while moving against gravity.
- **Game feel (fixed):** 0.1 s jump buffer; gravity × 0.5 while the button is held and speed along gravity is under 120 c/s near the apex; ceiling corner correction up to 4 cells.

- [ ] **Step 1: Write the failing tests.**

```gdscript
# test_button_state.gd (ButtonRules built through T.table)
func test_refills_without_needs()   # ["JUMP IS 2"]: refill(rules, []) → charges 2
func test_needs_not_touched()       # ["JUMP IS 1","JUMP NEEDS GROUND"]: refill(rules, []) from 0 → 0; with [GROUND] → 1
func test_clamps_when_rule_shrinks()  # charges 3, refill with a 1-charge table and [] → 1
func test_fire()                    # charges 1: fire() true, then false, charges 0

# test_player_buttons.gd (world 512×256, rock floor rows 200–255, a ledge 64 high at x 0..100, a wall at x=480;
# player.rules = T.table([...]) directly; hold buttons with Input.action_press)
func test_no_count_no_jump()        # rules [] → press jump; 20 frames → y unchanged ±0.5
func test_jump_rises_72()           # ["JUMP IS 1","JUMP NEEDS GROUND"], hold → peak rise 70..76
func test_one_charge_no_air_jump()  # second press at the apex → velocity.y stays >= 0
func test_two_charges_double_jump() # "JUMP IS 2" → second press mid-air → velocity.y < -900
func test_no_needs_flight()         # ["JUMP IS 1"] → 5 presses 10 frames apart → rise > 150
func test_needs_wall()              # ["JUMP IS 1","JUMP NEEDS WALL"] → no jump on open floor; jump works against the wall
func test_rebind_without_count_does_nothing()  # ["DASH IS CLIMB"] at the wall, hold dash + move_up 30 frames → y unchanged ±0.5
func test_coyote_air_walk()         # ["COYOTE IS 1"], run off the ledge → 0.08 s after leaving, y within 1 of ledge height;
	# at 0.3 s dropped > 10
func test_jump_does_not_start_air_walk()  # ["JUMP IS 1","COYOTE IS 5"], jump off the ledge → falling (velocity.y > 0) at 0.4 s
func test_jump_up_reaches_100()     # ["JUMP IS 1","JUMP IS UP"] → peak rise 96..106, x drift <= 24
func test_jump_buffer()             # press jump 3 frames before landing → upward velocity on landing
func test_carrying_the_one_disables_jump()  # Review Focus 5: WordSystem with loose JUMP IS 1 snapped, player rules from
	# rules_changed; grab 1 → jump does nothing; snap it back (release aligned) → jump works
```

- [ ] **Step 2: Run tests, verify they fail.**
- [ ] **Step 3: Implement `ButtonState` and the player's buttons, coyote, jump and game feel.** The step 1 hard-coded jump goes away.
- [ ] **Step 4: Import, run tests, verify they pass.**
- [ ] **Step 5: Commit** — `git commit -m "feat(player): rule-driven buttons, coyote and jump"`.

---

### Task 8: Actions: dash, dig, climb, glide, blink

**Files:**
- Modify: `game/player.gd`
- Create: `tests/test_player_actions.gd`

**Interfaces:**
- Consumes: Task 7's press handling (each action returns whether it started); `WordSystem.knock` (Task 5).
- Direction for dash/dig/blink: the button's `direction` if non-zero, else the held direction, else `(facing, 0)`; then 4-way (dominant axis, ties horizontal). Climb and glide ignore direction.
- Produces (constants are starting values): `DASH_SPEED := 960.0`, `DASH_LEN := 32.0`, `DIG_LEN := 32.0`, `CLIMB_SPEED := 240.0`, `CLIMB_TIME := 1.0`, `GLIDE_FALL := 160.0`, `BLINK_LEN := 48.0`, `BLINK_THROUGH := 16`.
- `DASH`: velocity = dir × `DASH_SPEED` for `DASH_LEN / DASH_SPEED` s, gravity off and air control off during it. While dashing, a `hit` with a `Word` calls `words.knock(word)`. Always starts.
- `DIG`: clears every cell that is powder class or `ice` in the box the hitbox sweeps `DIG_LEN` along dir (class looked up from `world.material_set`), then moves like a dash. Always starts.
- `CLIMB`: starts only with a solid cell or body directly beside, above or below the hitbox (`probe_boxes` at 1-cell offsets, solid | powder); adds `CLIMB_TIME`. While the button is held, time is left and a surface is adjacent: gravity off, velocity = held axes × `CLIMB_SPEED`.
- `GLIDE`: always starts; while held and airborne, speed along gravity is capped at `GLIDE_FALL`; ends on landing or release.
- `BLINK`: target = centre + dir × `BLINK_LEN`; refuses (charge kept) if the centre line crosses more than `BLINK_THROUGH` non-air cells or any `bedrock`, or the target box isn't free; else `teleport`.

- [ ] **Step 1: Write the failing tests** in `tests/test_player_actions.gd` (same world as Task 7 plus a sand column at x 60..90, a 8c rock wall and a 8c bedrock wall placed per test):

```gdscript
func test_dash_moves_32()           # ["DASH IS 1","DASH NEEDS GROUND"], facing right → x travel 28..40 within 10 frames, no rise
func test_one_charge_per_press()    # ["DASH IS 3"] in the air → 3 presses move, the 4th doesn't
func test_dash_aims_up()            # hold move_up + dash → rises >= 24
func test_dash_diagonal_goes_horizontal()  # hold move_up+move_right + dash → x travel >= 24, rise < 4
func test_jump_is_dash_dashes_facing()  # ["JUMP IS 1","JUMP IS DASH"] → jump press moves x 28..40, no rise
func test_both_actions_one_charge() # ["JUMP IS 1","JUMP IS JUMP","JUMP IS DASH"] → rises and moves; jump_state.charges == 0
func test_dig_bores_sand()          # ["JUMP IS 1","JUMP IS DIG"] facing the sand → sand cells in the hitbox rows within 32c are air
func test_dig_leaves_rock()         # facing a rock wall → its cells unchanged
func test_climb_wall()              # ["DASH IS 1","DASH IS CLIMB","DASH NEEDS GROUND"] at the wall, hold dash + move_up →
	# rise >= 100 within 1 s, falling again by 1.3 s
func test_glide_slow_fall()         # ["JUMP IS 1","JUMP IS GLIDE"], start in mid-air, hold jump → velocity.y <= 165 after 30 frames
func test_blink_through_thin_wall() # ["JUMP IS 1","JUMP IS BLINK"], rock wall 8c thick 20c right → x increases by 48 ±1
func test_blink_refuses_bedrock()   # bedrock wall instead → x unchanged, jump_state.charges == 1
func test_dash_knocks_word()        # loose snapped JUMP IS 2 on the floor ahead; dash into JUMP → JUMP.links all null
```

- [ ] **Step 2: Run tests, verify they fail.**
- [ ] **Step 3: Implement the five actions.**
- [ ] **Step 4: Run tests, verify they pass.**
- [ ] **Step 5: Commit** — `git commit -m "feat(player): dash, dig, climb, glide and blink actions"`.

---

### Task 9: Game integration, reload key, play-test rooms

**Files:**
- Modify: `game/main.gd`, `tests/test_main.gd`
- Create: `playtest/step2/world.tres`, `playtest/step2/rooms/*.tscn`, `playtest/step2/rooms/*.png` (+ generated `.import` files)

**Interfaces:**
- Consumes: everything above; editor plan Task 1's `main.gd` (room nodes added at their origins).
- `main.gd`, after adding the rooms and the world: a `WordSystem` (`world` set) child; for each room, each `RoomWord` child → `add_fixed` if `anchored` else `add_word(text, origin + position, room.room_id())`, and the `RoomWord` is hidden (`visible = false`); each `RoomSlot` → `add_slot(origin + position)` (the `RoomSlot` stays visible). `player.words = words`; `words.rules_changed.connect(player.set_rules)`. Words placed touching in the file snap on the first ticks (Task 4).
- `reload` just pressed → `get_tree().reload_current_scene()` (keeps `--levels`).
- Play-test levels folder `res://playtest/step2/` in the editor's format (world grid 3×1 screens of 480×270, palette as `levels/world.tres`), built with `tools/level.gd` commands or a scratchpad script (not committed), three rooms joined by openings, each with one entrance:
  - `P-01` basics: anchored `JUMP IS _` crossing anchored `JUMP NEEDS GROUND`, anchored `COYOTE IS _`; loose `1`, `1`, `2`; a pit you can't leave without a jump (reload test).
  - `P-02` carry and throw: a 16c crawlway; a 10–12c throw-slit in front of an anchored `DASH IS _` high on a wall; loose `1`, `UP`, `DOWN`, `CLIMB`, `DIG`, plus a loose `JUMP IS` pair to build overlapping sentences.
  - `P-03` matter: a sand wall (dig), a water pool, an 8c rock wall and an 8c bedrock wall (blink), a tall wall (climb), a high ledge (glide, coyote); loose `GLIDE`, `BLINK`, `COYOTE`, `WALL`, `WATER`, `NOT`, `JUMP`, `IS`, `IS`, `NEEDS`.

- [ ] **Step 1: Write the failing tests** in `tests/test_main.gd` (the editor plan's fixture: room A has word `JUMP`, room B word `UP`):

```gdscript
func test_words_spawned()           # after 2 frames: WordSystem in main has 2 Word tiles, texts ["JUMP","UP"],
	# every RoomWord hidden
func test_anchored_word_is_fixed()  # Fixture.edit_room(A): word anchored = true → a FixedWord "JUMP", bedrock under it
func test_playtest_levels_valid()   # LevelLoader.load_levels("res://playtest/step2", names).ok()
```

- [ ] **Step 2: Run tests, verify they fail.**
- [ ] **Step 3: Implement the `main.gd` changes and the reload key; build the play-test rooms.**
- [ ] **Step 4: Run tests, verify they pass; play-test by hand:** `godot --path . -- --levels res://playtest/step2`. Check: words snap with a visible wobble; sentences glow; carrying through the crawlway; throwing into the slit; every button rule in P-01..P-03; R reloads.
- [ ] **Step 5: Commit** — `git add game/main.gd tests/test_main.gd playtest` then `git commit -m "feat: words and rules in the game; step 2 play-test rooms"`.
