# Step 2 — Words, snapping, rule parser, button rules (design)

Part of building the Mix and Match engine described in
[01-gdd.md](../../design-docs/01-gdd.md). Steps (decided with the director, option A):

1. Room files, loader, walking around a loaded world (done)
2. **Words, snapping, rule parser, button rules** ← this document
3. Matter rules in C++ (gravity vectors, live material switches, transforms, `HAS`, body gravity)
4. Objects, homing, restart, saves, off-screen pausing
5. Camera, rule book, map (no rules panel: see below)

## Intent

Make the core loop real: pick up a word, carry it, throw it, snap it into a sentence, and
feel the player's two buttons change. Words are physical blocks in the pixel world; a
snapped sentence is true everywhere. This proves carry → throw → snap → rule change in
rooms built with the step 1 format, before the C++ simulation work of step 3.

## Goals

- Word bodies from the room files: loose words, anchored words, empty slots.
- Springy magnetic snapping (the director wants the wobble *in the physics*, not faked).
- Carry, drop, throw (8 directions), grab one word out of a group, knock a word loose.
- A rule parser that re-reads every sentence in the world whenever a group changes, and a
  rule table the rest of the game reads.
- Live sentences glow.
- All button rules of GDD §3.6: counts, `NEEDS`, `COYOTE`, directions, rebinding to
  `JUMP`, `DASH`, `DIG`, `CLIMB`, `GLIDE`, `BLINK`, and both-actions with `X IS X`.
- Small hand-built test rooms covering each rule.

## Depends on

The level editor design (`2026-12-23-level-editor-design.md`, committed during this
conversation) replaces step 1's `.tres` rooms with `.tscn` room scenes whose format nodes
(`RoomWord`, `RoomSlot` …) end up in the game world. Step 2 builds on that format and
starts after the editor's loader change has landed (designer call). Words and slots are
spawned from (or replace) the room's `RoomWord` / `RoomSlot` nodes; test rooms are scenes.

## Non-goals (this step)

- Any effect of matter or object sentences (`WATER IS SOLID`, `DOOR IS UP`, `HAS`,
  transforms, `GRAVITY IS …`). They parse, glow and sit in the rule table; steps 3 and 4
  give them effects. Gravity stays fixed down in this step, whatever the `GRAVITY`
  sentences say (designer call: with no `GRAVITY IS DOWN` in the test rooms, Baba-pure
  would make everything float, and body gravity is step 3).
- Homing, death, restart, saves (step 4). Words are indestructible but nothing sends them
  home yet; their home (placed position) is recorded for step 4.
- Doors, lifts, crates, springs behaving (step 4). `JUMP NEEDS DOOR/LIFT/CRATE/SPRING`
  parse but refill on nothing until those objects exist.
- `WEAK` matter for `DIG` and knock-to-crumble (step 3).
- The real centre rooms (the director's editor builds them).

## Anti-goals

- **A rules panel or any on-screen rule list (director: "NO rules panel").** The HUD and
  GUI are minimal. The world is the readout: live sentences glow. This also removes the
  rules panel from step 5 (GDD §10 is out of date on this point).
- Snapping that reads wrong under wobble. The springs may stretch a sentence for a moment;
  the parser must never misread it because of that.
- Accidental clumps: words that can't sit next to each other in a sentence never snap.
- Words breaking apart on their own. A sentence breaks only by a thrown word, a dash or a
  grab (GDD §3.1), never because a spring stretched too far.
- Editing the source addon in `AllKindsOfRendering/noita-engine`; only the copy in
  `res://addons/noita_engine/` changes.

## Constraints

- Godot 4.8, the copied `noita_engine` addon (Box2D v3 inside), GDScript for game code.
- Box2D caps body speed at 960 c/s (`BODY_SHAPE_MARGIN / PHYSICS_DT`); the jump already
  uses all of it. Dashes and throws live under that cap.
- Godot's own joint nodes (`DampedSpringJoint2D` etc.) can't attach to `PixelRigidBody`:
  the addon runs its own Box2D world.
- The player is `Player extends PixelCharacter`, corrected each tick by the addon's
  `CharacterSystem`, which assumes "down" for floor, step-up and floor snap. Step 3 makes
  it gravity-relative; step 2 writes all button maths in terms of a gravity vector (always
  `(0, 1)` for now) so step 3 doesn't rewrite it.
- Region-doc numbers are the tuning targets (centre §0.7, NW §0, NE §0): hitbox 8×16,
  word 16×8, run 480 c/s, gravity 6400 c/s², jump rise 72c (144c level reach),
  `JUMP IS UP` rise 100c with ≤24c drift, comfortable throw ~140c, throw-slits 10–12c,
  dash 32c per charge, dig 32c per charge, glide 3:1, coyote 0.1 s (48c) per count, climb
  1 s per charge, blink 48c through ≤16c.
- Input: the `jump` action is currently bound to Space **and W/Up**. Aiming a throw up
  needs W/Up, so jump loses them (Space only on keyboard) and `move_up`/`move_down` are
  added.

## Approaches considered

How a snapped group becomes one piece in the physics engine:

| Approach | Trade-off | Verdict |
|---|---|---|
| A. Rebuild a group as one merged body | Truly rigid, one body to carry; rebuild on every snap/break, word identity tracked across rebuilds; wobble only drawn | Designer's pick, **not chosen** |
| **B. Each word stays a body; neighbours joined by a soft weld joint added to the addon** | Real springy feel; needs a small C++ joint; many bodies to move when carried; the layout must be read from the joint graph, not positions | **Chosen by the director ("I want the feel")** |
| C. Words outside the physics engine, moved by grid logic | Exact and simple, but words stop sinking, getting buried, being pushed by sand | Rejected: GDD needs words to be lost in matter |
| B′. Godot `DampedSpringJoint2D` | Can't attach to addon bodies; a single distance spring lets words swing around each other | Rejected (director asked; answered) |

Which touching words snap (director picked **B**):
A. any touching pair (piles clump) · **B. only pairs that can be neighbours in a
sentence** · C. only complete sentences (can't carry half a sentence).

## Words

### Bodies
- Each word is a `PixelRigidBody` of 16×8 **stamped** pixels (so water, sand and other
  bodies push it and it sinks), rotation locked, made of a new game material **`word`**:
  dense (sinks in water), never burns, melts or reacts. Its text is drawn on top.
- A word knows: its text, its home (room id + placed position, for step 4), whether it is
  anchored, and its neighbours in each of the four directions (see Groups).
- **Anchored words** (`RoomWord.anchored`) never move: they are welded to the static world.
  They can't be grabbed or knocked out.
- **Slots** (`RoomSlot`) are fixed, empty 16×8 sockets that accept any word. A word that
  snaps into a slot is welded to the static world there; unlike an anchored word, it can be
  grabbed or knocked back out. An empty slot reads as a gap in the parser.
- Loose words load where the room places them.

### Snapping (director: option B)
- Two words snap when they touch **end to end in reading order** (left→right: right edge
  to left edge; top→bottom: bottom edge to top edge, in world axes) within a small
  tolerance, **and** the pair can be neighbours in a sentence:
  subject→operator, operator→value, operator→`NOT`, `NOT`→value.
  A word that is both a noun and a value (`JUMP`, `WATER`, `DASH` …) counts as either.
- A slot accepts any word on contact; a loose word next to an anchored word or a filled
  slot follows the same pair rule.
- Snapping creates a **soft weld** between the two words. The weld's rest pose is exact
  alignment (16c apart horizontally or 8c vertically, no offset), so its spring *pulls*
  the words into line: that is the magnetic snap. It resists sliding and rotation, so
  words never swing around each other; it stretches and wobbles under impacts.
- The neighbour links are recorded on the words at snap time (left/right/up/down). These
  links, not positions, are the truth for grouping and parsing, so a wobbling sentence
  always reads the same.
- A word may have neighbours on all four sides: it sits at the crossing of a horizontal
  and a vertical sentence.

### Groups
- A **group** is a connected set of words joined by welds (the anchored world counts as a
  fixed member). Groups are computed from the neighbour links.
- **Breaking:**
  - A thrown word that hits a word in a group above a speed threshold, where it can't
    snap, knocks the struck word loose (all its welds removed).
  - A thrown word that arrives aligned at a free reading end, with a valid pair, snaps
    instead (this is how a throw into a socket or a throw-slit completes a sentence).
  - A dash into a group knocks loose the word the player hits.
  - Grab on a group (not carrying) pulls out the word nearest the player's hand
    (designer call). Grab on a lone word picks it up.
  - Grab on a group the player wants whole: the player holds one rigid piece "one word or
    one snapped group" (GDD §3.1). **Designer call:** grab takes the whole group when it
    has no anchored member and the player presses grab while standing still; it pulls one
    word when the group is anchored. The builder may tune the gesture; both actions must
    exist.
- Welds never break from stretch (anti-goal); stiffness is tuned so stretch stays small.

### Carrying, dropping, throwing
- The player holds one piece: a word or an unanchored group.
- While held, the piece's bodies leave the physics world and are drawn on the player
  (above the head, designer call). They collide with nothing, so a carried piece fits
  through any opening the player fits (NW region doc). Its sentences **stay live** while
  carried (GDD §3.1: "live anywhere: resting, carried or flying").
- **Drop** puts the piece back in front of the player. If that space is blocked, it goes to
  the nearest free space that fits the whole piece (designer call), falling back to the
  player's own position.
- **Throw** puts it back with a fixed launch speed in one of 8 directions: the held
  direction, or forward when none is held. Tuned to a ~140c comfortable throw. Thrown
  words obey gravity like everything else. Welds are restored on release, so a thrown
  sentence wobbles in flight.
- Carrying doesn't slow movement. The carry/throw button can't be rebound.

### Glow
- Every word that is part of at least one valid, live sentence glows. Words in invalid or
  inert sentences (`LIFT IS 2`, `COYOTE IS UP`) don't. Nothing else is shown.

## The rule parser

- **When:** after any snap, break, pick-up, drop or throw (any change to the links). Not
  every frame.
- **Input:** every word's text and neighbour links; slots are gaps.
- **Reading:** follow right-links from every word that has no left neighbour, and
  down-links from every word that has no up neighbour. That gives maximal horizontal and
  vertical runs. Every window inside a run that forms a valid sentence counts, so
  overlapping sentences share words (`JUMP IS DASH IS 2` = `JUMP IS DASH` + `DASH IS 2`),
  and a crossing word belongs to both of its sentences.
- **Grammar** (GDD §3.2): `SUBJECT OPERATOR VALUE` or `SUBJECT OPERATOR NOT VALUE`.
  Operators `IS`, `NEEDS`, `HAS`. A sentence is **valid** if its words fit the grammar,
  and **live** if the value also fits the subject (GDD §3.3 inert sentences). Which values
  fit which subjects follows GDD §3.5–3.6:

  | Subject | `IS` | `NEEDS` | `HAS` |
  |---|---|---|---|
  | `JUMP`, `DASH` | number, direction, action | `GROUND`, `WALL`, matter, object | — |
  | `COYOTE` | number | — | — |
  | `GRAVITY` | direction | — | — |
  | matter | direction, property, matter | — | matter |
  | `DOOR`, `LIFT`, `CRATE`, `WORD` | direction, property, matter, own noun | — | matter |
  | `SPRING` | direction, property, matter, own noun | — | matter |

  `X IS X` (same noun) is live for every noun subject.
- **Output: the rule table**, one plain object with:
  - every live sentence (for glow, the step 5 rule book and tests);
  - per button (`JUMP`, `DASH`): charge count (numbers add), refill conditions (alternatives),
    direction (summed vector, then normalised: centre §0.7), action set;
  - `COYOTE` count;
  - everything else stored as sentences for steps 3–4.
  - A signal fires when it changes. In debug runs each change is printed to the console
    (the only rule readout outside the world, for testing).
- **`NOT` (designer calls).** A `NOT` sentence cancels **every copy** of the matching
  positive sentence (`JUMP IS NOT 1` removes both `JUMP IS 1`s). A cancelled sentence stops
  glowing; a live `NOT` sentence glows whether or not it cancels anything. `NOT` sentences
  stay in the rule table as their own entries, because step 3 uses them to remove built-in
  properties (`ROCK IS NOT SOLID`).
- The parser is a pure function of words and links, so it is tested without the scene.

## Button rules

Each of the two action buttons reads its row of the rule table every tick.

- **Charges (director).** `JUMP IS n` / `DASH IS n` give n charges per refill (numbers
  add). **Every press spends exactly one charge, for every action**: `DASH IS 3` = three
  separate 32c dashes, `JUMP IS DIG` + `JUMP IS 2` = two 32c bores. The first jump from the
  ground uses a charge like any other (GDD §3.6 row 1).
- **No count, no button (director, GDD Baba-pure).** No count sentence = 0 charges = the
  button does nothing, **rebinds included**: `DASH IS CLIMB` with no `DASH IS n` anywhere
  does nothing.
- **Region docs to update (not this step's work):** NE §0.2 / NE-12 / SL-4a treat
  `DASH IS n` as one n×32c dash and multi-charge `DIG` as one continuous bore; S §0 says a
  rebind supplies one base charge and that `DASH IS 3` is "one 96c burst". Both readings are
  overruled; those rooms need re-checking against one-charge-per-press and
  no-count-no-button.
- **Refill.** A button's charges refill while the player touches one of its `NEEDS`
  conditions. No `NEEDS` sentence = refills constantly (flight, GDD §3.3).
  - `GROUND`: standing on solid cells, ice or a body (crate, lift, word). Liquid water is
    not ground (centre §0.2).
  - `WALL`: touching a solid side wall.
  - A matter noun: touching or inside that material (`JUMP NEEDS WATER`: submerged counts).
  - An object noun: touching that object (refills on nothing until step 4 makes objects).
- **Coyote (centre §0.7, NE §0, GDD "large values = walking on air").** Two effects for
  `COYOTE` × 0.1 s:
  - **Air-walk:** after the player walks off something they were standing on (not after a
    jump or any button action), they don't fall: they keep level and can keep walking
    (48c per count at run speed). Starts from standing support only, whatever the `NEEDS`
    sentences say (designer call), so "no `NEEDS`" doesn't mean "never fall".
  - **Refill grace:** every button's refill conditions still count as touched.
  - Firing any button ends both.
- **Direction.** `JUMP IS dir` / `DASH IS dir` sentences add as vectors and normalise to
  a unit launch direction; a zero sum means the action's default.
  - **Defaults belong to the action, not the button** (designer call): `JUMP IS DASH`
    dashes the dash way, `JUMP IS DIG` digs the dig way.
  - Default jump: up (against gravity) with normal air control.
  - Default dash / dig / blink: facing, horizontal (NE §0), or the held direction when one
    is held. **Dash aims 4 ways only** (S §0; designer call). A direction sentence wins
    over the held direction (designer call).
  - **Directed jump** (any direction sentence): launched at jump speed along the
    direction; horizontal air control is paused for a short time (tuned) so a sideways
    launch carries. `UP`: 100c rise. The 960 c/s Box2D cap can't give 100c at 6400 c/s²
    (that needs ~1131 c/s), so **gravity is lowered while rising** on a directed jump
    (designer call; same family as the fixed apex gravity reduction). No C++ change.
- **Actions.** `JUMP IS action` replaces the button's action; `JUMP IS JUMP` plus a rebind
  keeps both (both fire on one press, sharing one charge, designer call). Counts, needs
  and direction apply to every action.

  | Action | Per charge |
  |---|---|
  | `JUMP` | fixed-height impulse: 72c rise; with an `UP` direction sentence, 100c straight up with ≤24c drift |
  | `DASH` | 32c burst in the button's direction, gravity off during it |
  | `DIG` | bores a body-sized tunnel 32c long through powders and ice, in the action's direction (default: facing), moving the player through it, gravity off during it |
  | `CLIMB` | while held, cling to and move along any solid surface for 1 s |
  | `GLIDE` | while held in the air, fall slowly at 3:1 and drift; ends on landing |
  | `BLINK` | teleport 48c in the button's direction through up to 16c of anything except bedrock; fails (charge kept) if the landing box isn't free |
- **No jump fires inside a 16c crawlway** (centre §0.7): falls out of the impulse being
  blocked by the ceiling; no special case.
- Game feel stays fixed (not rules): jump buffering, apex gravity reduction, ceiling
  corner correction.

## Engine change (in the copied addon)

- **Soft weld joint.** Add `PixelWeldJoint` next to `PixelRevoluteJoint` and
  `PixelWheelJoint`, wrapping Box2D's `b2WeldJoint` with its linear/angular stiffness (Hz)
  and damping ratios as live properties. It must allow:
  - a **rest offset** between the two bodies that differs from their pose at creation, so
    the spring pulls a slightly misaligned word into line;
  - an **empty second body = the static world**, for anchored words and filled slots.
  The exact API is the builder's call. A GDScript test covers it.
- Nothing else in C++ for this step.

## Game side

- **Word, group, parser, rule table, player buttons** in GDScript under `res://game/`
  (layout left to the builder). `main.gd` spawns real words and slots instead of
  placeholders (objects stay placeholders).
- **Input actions:** `move_up`, `move_down`, `dash`, `grab` (carry/drop/throw),
  `reload`. Keyboard bindings first, as InputMap actions so a gamepad can be added.
- **Reload stopgap:** the `reload` key rebuilds the whole world from the levels folder,
  so a player who strands themselves (pulls the `1` out of `JUMP IS 1` in a pit) can
  continue. Step 4's room restart replaces it.
- **Test rooms:** a small levels folder under `tests/levels/` (or similar) with rooms that
  exercise snapping, crossings, slots, anchors, carry/throw through a crawlway, every
  button rule and rebind. Built with the step 1 format, by script or by hand.

## Testing

- Parser unit tests: runs, overlapping windows, crossings, slots as gaps, valid vs live,
  `NOT`, numbers adding, directions normalising.
- Snap tests in a live world: aligned words snap; a non-grammatical pair doesn't; a
  stretched sentence still parses the same; a thrown word completes a socket; a thrown
  word knocks a word loose.
- Button tests driving the player headless: 0/1/2 charges, one charge per press for every
  action, a rebind with no count does nothing, refill on ground only, coyote air-walk
  length and that a jump doesn't start it, no `NEEDS` = flight, each rebind,
  both-actions, `JUMP IS UP` reaches 100c.
- The weld joint test (rest offset pulls into line; static-world anchor holds).
- Manual play-test in the test rooms.

## Left to the builder

Weld stiffness and damping, snap tolerance, knock speed threshold, throw speed and arc,
dash/dig/climb/glide/blink tuning within the region-doc numbers, the grab gesture details,
where the held piece is drawn, key bindings, file layout, word art and glow look, the test
rooms' contents, the exact C++ API of the weld joint.
