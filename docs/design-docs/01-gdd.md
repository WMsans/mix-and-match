# 01 — Game Design Document: Mix and Match (working title)

Gameplay only. World, story, names and tone belong to the writer; region names here are
working labels. Research backing every decision: [00-research.md](00-research.md).

Marking: **(decided)** = settled with the director. **(proposal)** = designer's call, open to
change. Everything unmarked follows directly from a decided item.

---

## 1. Intent

A side-view puzzle metroidvania that plays like one giant classic Zelda dungeon. The rules of
the game (what your buttons do, how often, which way things fall, what water is) are physical
word blocks lying in a fully simulated pixel world. Snap words into sentences and the
sentence becomes true *everywhere*. Throw words while platforming. Change a rule on the far
side of the world and the whole dungeon changes shape: old paths close, new ones open.

**The feeling we sell:** the 箱庭 eureka. You hold the whole world in your head in two
states, see a ledge you've walked past for an hour, realise which rule turns it into a path,
walk all the way around to set it, come back, and drop in at exactly the right spot.

### Pillars
1. **Rules are objects.** Every rule the player can change is a block they can see, carry,
   throw, lose and recover. Nothing hides in a menu.
2. **One world, global rules.** A sentence anywhere is true everywhere. Locality comes from
   level design, never from the rule system.
3. **The world remembers.** Matter persists. What you flood stays flooded until you change it.
4. **Knowledge is the only upgrade.** The player character never gains anything. The rules
   change; you understand more.
5. **Words everywhere, and they multiply.** Every puzzle room holds at least one complete
   sentence (a handful of pure connector or foreshadowing rooms hold only an open frame, or
   none, and lean on a global rule), and every new word combines with every old one.
6. **Readable chaos.** The simulation is lively, but every puzzle-relevant state is readable
   at a glance and nothing punishes a mis-step.

### Goals
- A full puzzle metroidvania of four ring regions with side loops, around 110 screens.
- Puzzles whose solutions cross between rule states and between regions.
- Light multiplicative design: a small vocabulary whose combinations produce most of the
  puzzles (Baba's noun × property grid, Echoes of Wisdom's "same tool, different result
  depending on where you use it"), without going fully open-ended.
- Action that is light on the critical path and demanding in optional rooms.

### Non-goals
- Combat, enemies, health bars.
- Procedural generation; every screen is hand-authored.
- Narrative design (writer's domain).
- Player upgrades, inventory, currency.

### Anti-goals (would be failure even if it works)
- **Solutions that need luck.** If a puzzle's success depends on how sand happens to settle,
  it's broken.
- **Execution gates on the critical path.** A puzzle player who understands the solution must
  be able to perform it.
- **Punishing exploration.** No star-tile traps: stepping somewhere never changes the world.
- **Aimless searching.** The player must always be able to see *what* is blocking them.
- **Soft locks.** No reachable state may make the game unwinnable.
- **Rule soup.** With a sentence in every room, the player must still be able to tell which
  sentences matter where they stand.

## 2. Core loop

1. **See** a lock: a ledge out of reach, a sentence with an empty slot, a wall of wood, a
   frozen waterfall.
2. **Read** the sentences in the room and the words lying around.
3. **Hypothesise** a rule set that turns the lock into a path, often combining a word from
   this room with a sentence standing far away.
4. **Carry** words to where they need to go, with the world in a "broken" state while you
   carry the word that was holding it up. Or send a word home on purpose (§3.1).
5. **Execute**: snap the sentence, throw a word into a socket, drop from the right spot.
6. **Re-read** the world: every room sharing that noun just changed. Repeat.

## 3. The rule system

### 3.1 Words (decided unless marked)
- Words are physical rigid bodies, 16×16 cells (square tiles, as in Baba Is You), with a fixed upright orientation;
  they never rotate, so they always read correctly **(proposal)**.
- **Snapping:** words that touch end-to-end in reading order lock together magnetically into
  one rigid group. Reading order is left→right or top→bottom in world axes, unaffected by
  gravity **(proposal: world axes)**. A word can sit at the crossing of a horizontal and a
  vertical sentence (Baba).
- **Sentences are live anywhere.** A snapped group containing a valid sentence is active
  wherever it is: resting, carried or flying. Live sentences glow.
- **Anchored words:** designers fix some words in walls. They can't move; loose words snap
  onto them.
- **Breaking a sentence:** a word thrown into a group, or a dash into it, knocks the struck
  word loose **(proposal)**. The player can also grab one word out of a group.
- **Carrying (proposal):** the player holds one rigid piece at a time (one word or one
  snapped group). Carrying doesn't slow movement. Throw is aimed in 8 directions with a fixed
  arc; thrown words obey the rules like everything else. The thrower gets the throw's recoil, but no push from the
  word itself: the two pass through each other until it rests clear of them.
- **Home.** Every loose word has a **home**: the slot the designer placed it in, marked by a
  faint glyph in the world and on the map. Words are indestructible.
  - A word that is **lost** (in lava, buried or sunk in deep water for several seconds,
    outside the world) fades and reappears at home. The player can also send a room's loose
    words home by standing still and holding restart longer (§6).
  - **When the player dies, the carried word goes home at once (decided).**
  - If home is a slot in a sentence, the sentence re-forms and its rule comes back.
  - If a home slot is occupied, the homing word takes it and the occupying word pops to the
    nearest free floor cell **(proposal)**.
  - When a carried snapped group homes on death, each word returns to its own home and its
    sentences re-form **(proposal)**.
- **Home as a puzzle tool (decided).** Sending a word home is a *remote switch*: pull `UP`
  out of `LIFT IS UP`, carry it across the world, then die or drop it in lava and the lifts
  start rising again far away, while you stay where you are. Every region designs puzzles
  around deliberate homing (see [02-world.md §2](02-world.md)).
- **Words are the keys.** The Zelda key structure is built from words: side loops hold words;
  "locked doors" are anchored sentences missing a word.

### 3.2 Grammar
Three-word sentences, `SUBJECT  OPERATOR  VALUE` (four with `NOT`).

| Operator | Meaning | Example |
|---|---|---|
| `IS` | gives a property, a count, a direction, or turns the subject into something else | `JUMP IS 2`, `LIFT IS UP`, `WATER IS SOLID`, `ROCK IS SAND`, `JUMP IS DIG` |
| `NEEDS` | limits when a button's charges refill | `JUMP NEEDS GROUND`, `DASH NEEDS WALL` |
| `HAS` | what the subject leaves behind when destroyed (burned, broken, melted, dug) | `ROCK HAS WATER`, `ICE HAS LAVA`, `CRATE HAS SAND` |
| `NOT` | negates the value (second layer, see [02-world.md §7](02-world.md)) | `ROCK IS NOT SOLID` |

**The principle the player learns:** *`IS` gives, `NEEDS` limits, `HAS` leaves behind,
`NOT` removes.*

### 3.3 Missing rules: Baba-pure (decided)
No sentence means no mechanic.
- No `JUMP IS n` → the jump button has no charges: you cannot jump.
- No `JUMP NEEDS …` → nothing limits jumping → charges refill constantly (flight).
- No `GRAVITY IS …` → nothing falls: player, words, crates, powders and liquids float in
  place; gases stop rising.
- **Inert sentences (proposal):** a sentence whose value doesn't fit its subject
  (`LIFT IS 2`, `COYOTE IS UP`) doesn't glow and does nothing.

The basics start **anchored** in the centre region, so the player can't break them early.
`JUMP NEEDS GROUND` stays anchored through the main game; it can be loosened by adding
conditions (`JUMP NEEDS WATER`) and removed only in the second layer with `NOT`
**(decided)**.

### 3.4 Conflicts: everything adds (decided)
- **Numbers add:** `JUMP IS 1` + `JUMP IS 2` = 3 charges.
- **Directions add as vectors (sign-quantised to 8 directions for gravity/matter; 1D along installed track axis for `DOOR`/`LIFT`):** `UP` + `DOWN` = stop; opposite directions cancel.
- **NEEDS conditions are alternatives:** `JUMP NEEDS GROUND` + `JUMP NEEDS WALL` = refill on
  either. Adding a sentence never takes something away.
- **Transforms follow Baba:** `X IS Y` replaces X with Y. `X IS X` protects X from being
  transformed. Two transforms of the same subject both apply (for buttons: the button does
  both actions; for matter: designers avoid it and the game shows it as flicker).
- **NOT wins:** a `NOT` sentence cancels the matching positive one.

### 3.5 Vocabulary (proposal)

**Subjects (nouns)**
| Kind | Words | What they are |
|---|---|---|
| Buttons | `JUMP`, `DASH` | the player's two action buttons, named after their default action |
| Mechanics | `COYOTE`, `GRAVITY` | grace time after leaving a refill surface; world gravity |
| Matter | `WATER`, `ICE`, `SAND`, `ROCK`, `WOOD`, `LAVA` | simulation materials (never bedrock) |
| Objects | `DOOR`, `LIFT`, `CRATE`, `SPRING`, `WORD` | sliding gates, moving platforms, pushable pixel crates, emitters of matter, the word blocks themselves |

**Values**
| Kind | Words |
|---|---|
| Numbers | `1`, `2`, `3` |
| Directions | `UP`, `DOWN`, `LEFT`, `RIGHT` |
| Properties | `SOLID`, `WEAK`, `HOT`, `COLD`, `FLOAT` |
| Actions (for rebinding) | `JUMP`, `DASH`, `DIG`, `CLIMB`, `GLIDE`, `BLINK` |
| Conditions (for `NEEDS`) | `GROUND`, `WALL`, plus any matter or object noun |
| Nouns as values | any matter noun (transforms, `HAS`, `SPRING IS …`) |

About 37 distinct words. The number of *copies* of each word is the main tuning lever
(there is exactly one `GRAVITY` in the world). **Multiplication:** 15 subjects × ~20
values, but each region only introduces a handful of new words and combines them with all the
old ones.

### 3.6 What each sentence does

**Directions apply to every subject (decided; Baba's facing/fall words folded into one
rule):** `X IS dir` means "X moves or acts that way."
| Subject | `X IS dir` |
|---|---|
| `GRAVITY` | world gravity for the player, words, crates, powders, liquids (gas goes opposite) |
| matter (`WATER`, `SAND` …) | that material falls that way, added to gravity. `WATER IS UP` + `GRAVITY IS DOWN` = weightless water; `SAND IS LEFT` = sand pours sideways |
| `CRATE`, `WORD` | they fall that way, added to gravity. Throw arcs bend with it |
| `LIFT`, `DOOR` | they slide that way until blocked, then stop (Baba's FALL). One sentence moves every lift in the world |
| `JUMP`, `DASH` (buttons) | the button's action fires that way. `DASH IS UP` = every dash goes up; `JUMP IS LEFT` = jumps launch sideways |

**Buttons and rebinding (decided: rebind rules; proposal: semantics)**
| Sentence | Effect |
|---|---|
| `JUMP IS n` | the jump button has n charges per refill (first from ground, the rest mid-air). A word the player let go of is ground once it has come to rest, not in flight; a word or crate only brushed on the way up isn't ground either |
| `JUMP NEEDS X` | charges refill only while touching X |
| `JUMP IS action` | **rebind**: the jump button performs that action instead (`JUMP IS DIG`, `JUMP IS DASH`). Counts, needs and direction still apply |
| `JUMP IS JUMP` + `JUMP IS DIG` | the button does both (Baba's X IS X keeps the original) |
| `COYOTE IS n` | after leaving a refill surface it still counts as touched for n × 0.16 s (20 cells per count at run speed). Applies to every button. Large values = walking on air |
| Same rows for `DASH` | the dash button; no `DASH IS n` at start, so it's inert until NE |

**Actions**
| Action | What the button does |
|---|---|
| `JUMP` | variable-height jump (~53 cells rise, ~79 cells reach; directed `JUMP IS UP` rises 100 cells). Cannot fire while submerged in liquid unless the button `NEEDS` that liquid (e.g. `JUMP NEEDS WATER`) or has no `NEEDS` |
| `DASH` | fast 8-direction burst, 52 cells (~62 with carry) per count, in the button's direction or the aimed one, with Celeste-style dash tech (supers, hypers, wavedashes, ultras, wallbounces) |
| `DIG` | bores a body-sized tunnel through powders, ice and `WEAK` matter, 32 cells per use in 4 cardinal directions |
| `CLIMB` | while held, cling to and move along any solid surface for 1 s (100 cells) per charge |
| `GLIDE` | while held, fall slowly and drift (3:1 ratio); ends on landing |
| `BLINK` | teleport 48 cells in the button's direction, through up to 16 cells of anything except bedrock, crates included (second layer); refused, charge kept, when a grate (one-way ones too) is in the way or a crate stands where the player would land |

**Matter (switches: reversible while the sentence stands)**
| Sentence | Effect |
|---|---|
| `X IS SOLID` | stops moving and becomes collidable (walk on water, freeze sand mid-pour). For objects: default |
| `X IS WEAK` | crumbles when hit by a thrown word or a dash: the universal cracked wall. Works on `DOOR`, `CRATE` too |
| `X IS HOT` / `COLD` | held at high / low temperature; the simulation does the rest (wood ignites, ice melts, water boils or freezes, lava cools). `CRATE IS HOT` = a pushable fire; `WORD IS HOT` = thrown words burn |
| `X IS FLOAT` | gravity sentences don't apply to X; its own direction sentences still do. `WORD IS FLOAT` = words hang where thrown (build sentences mid-air). Inert on static solids (`ICE`, `ROCK`, `WOOD`, anything `SOLID`) |

**Transforms (permanent, Baba semantics)**
| Sentence | Effect |
|---|---|
| `X IS Y` (matter) | every cell of X becomes Y, now and while the sentence stands. Breaking it stops further conversion; converted cells stay converted |
| `CRATE IS WATER` | every crate dissolves into water cells (bodies become matter) |
| `SPRING IS Y` | every spring now emits Y (springs are the renewable sources) |

**HAS (destruction leaves something)**
| Sentence | Effect |
|---|---|
| `X HAS Y` | when X is destroyed (burned, broken, melted, dug, dissolved), it leaves Y. `ICE HAS LAVA`: melting ice releases lava; `ROCK HAS WATER`: digging rock opens a spring-burst; `CRATE HAS SAND` |

Switches are the crystal switches (global, reversible). Transforms and `HAS` are Eagle's
Tower collapses (global, one-way, planned). Chemistry side effects are permanent too (ice
melted by `HOT` stays water), and level design accounts for it.

### 3.7 Starting rules
Anchored in the centre region at game start: `GRAVITY IS DOWN` (inside the sealed core),
`JUMP IS 1*` crossing `JUMP NEEDS GROUND`, `COYOTE IS [1]`, plus the room sentences of
the opening loop (`DOOR IS …`, `LIFT IS …`). Result: a normal platformer with one jump and a
small grace window. Pulling `1*` out of `JUMP IS 1*` is the very first lesson.

## 4. The player

- **Baseline moves (fixed, not rules):** walk, run, duck, grab/carry/throw word, restart.
  Everything on the two action buttons is a rule. Hitbox 8×16 cells standing, 8×9 ducking.
- **Game feel (fixed):** variable jump height, jump buffering, apex gravity reduction, ceiling
  and dash corner correction, floor snap, fast fall, and Celeste-style dash tech (supers,
  hypers, wavedashes, ultras, wallbounces). Coyote time is *not* fixed; it's a rule.
- **The carry/throw button and restart can never be rebound** (proposal): they're how you
  fix a broken rule set.
- **The sprite rotates to stand on the current gravity floor; the camera never rotates**
  **(proposal)**, so the map stays readable.

## 5. World and persistence (decided)

- **One continuous world:** four ring regions plus side loops; layout in
  [02-world.md](02-world.md). Screen = 480×270 cells. Working size ≈ 110 screens within a
  14×12 grid.
- **Matter persists.** Nothing resets when you leave a room.
- **No off-screen catch-up.** Areas away from the player pause exactly as they are, but a word
  in the air lands first: hanging there it would be ground. What still moves meets the paused
  words and crates as if they were rock: it can't shove a stopper next door. When
  the player comes near they resume from that state, and any rule changed meanwhile takes
  effect from then on. Nothing is fast-forwarded. Word homing and global rule updates are
  always instant and global, even while off-screen rooms pause simulation **(proposal)**.
- **Solvability rules for level design:**
  1. Words are indestructible and go home when lost, when you die, or when restart is held longer.
  2. Every room has a safe entrance marker (never inside a closed gate or hazard).
  3. Any matter a puzzle consumes comes from a renewable source (springs, chutes) or the
     puzzle doesn't consume it.
  4. Anything the player can make permanent, the player can undo, or the design never
     needs it undone.
  5. Every region is audited against every word that can reach it, and every noun against
     every sentence about it in the world ([02-world.md §8](02-world.md)).

## 6. Failure and restart (decided)

- **Restart (Celeste-style):** hold a button; the current room returns exactly to its state
  when you entered it: matter, words, and the rules those words formed. Rule changes made in
  other rooms stay. Words you entered carrying return to your hands if still in the room;
  room-native words return to their entry positions even if held. Death respawn counts as a
  new entry **(proposal)**: if you die while holding restart, it goes back to the moment of
  death. The hold only counts once you have arrived in a room (stood, swum or climbed for a
  moment, a word in flight not counting, or been in the air for a while), so a jump that
  peeks over its edge can't restart beyond it.
- **Stand still and keep holding** after the restart, and every loose word in the room goes
  home (§3.1): not the one in your hands, nor words in a slot or snapped to an anchored
  word. This is how a word thrown out of reach comes back. It also changes the room's entry
  state: a later restart, leaving or saving keeps those words home. Moving, looking,
  jumping, dashing or grabbing after the restart ends the hold; let go and hold again.
  Otherwise the player could drop a word and be on a lift by the time it goes home.
- **What the player needs to get about comes back from anywhere.** While one of these is missing, the same long hold also
  sends its words home from whatever room they are in, out of any slot, sentence or group:
  - `GRAVITY` not pulling `DOWN` (none, or turned): the words of the gravity sentence (those whose home is one of its slots);
  - no number in any live `JUMP IS _`: the words of `JUMP`'s sentence, `1*`. A `JUMP` that has its number but goes `DOWN`
    has all it can get;
  - `LIFT` not above 0: what holds it down or would raise it at home. So an `UP*` out of its `LIFT` crossing, and any `DOWN` in a
    `LIFT IS _` that isn't its home. A `LIFT`'s own `DOWN*` that was pulled and stands in no other `LIFT` sentence stays out.

  An `UP` that this takes out of a `JUMP IS _` takes a `DOWN` out of another along, if one stands there: the two cancelled,
  and the `DOWN` alone would take the jump away.

  A word in hand stays there. In hand means as the hold begins: one the player carried into the room and let go before the
  hold goes home as well, though the restart puts it back into their hands. A `DOOR`, `LIFT` or `JUMP` whose sentence loses
  a word this way changes at once (accepted). It is hardly a shortcut: the restart
  has put the player back at the entrance (accepted: with `JUMP IS 2` a run without a tick to spare catches `C-07`'s lift as it leaves).
- **Death** (lava, crushed): you reappear at the current room's safe entrance marker after
  homing updates the rule table; the world is unchanged; **the word you carried goes home**
  (a deliberate tool, §3.1).
- **No star tiles.** Nothing in the world changes because the player stepped somewhere.

## 7. Progression (decided)

Knowledge and world state only. Progress = new words found, shortcuts opened, matter
rearranged, anchors freed. The "items" of a classic metroidvania (double jump, dash, wall
climb, digging) exist only as sentences the player builds.

## 8. Difficulty (decided)

Light on the critical path, hard in optional rooms (side loops, secrets): mid-air throws
into sockets, outrunning floods, chained rule tricks.

## 9. Camera (proposal)

Room-locked. Single-screen rooms are fixed (the whole puzzle visible, Zelda-style).
Multi-screen rooms scroll with a dead zone and lerp, clamped to room bounds. Crossing a room
edge does a short slide. A **look** button pans to the edge of the current room. Godot
`Camera2D` limits, drag margins and smoothing cover all of it.

## 10. Readability (proposal)

With a sentence in every room, the world holds 100+ live sentences at once. Showing them
all is noise, so:
- **Rule book** (pause): every live sentence in the world grouped by subject, each with its
  location on the map once visited.
- **Map** (pause): visited screens, live and anchored sentences seen, and every word's home
  glyph.
- Live sentences glow; materials and objects affected by a switch carry a subtle overlay
  (`SOLID` water has a glassy sheen, `WEAK` rock shows cracks, `HOT` things glow).

## 11. Visual direction

Noita-style pixel simulation at 480×270 internal resolution, per-pixel material texture,
emissive lava and fire with bloom, darkness outside light. The simulation is the visual
language: the player reads rules from how matter moves.

## 12. Engine requirements

Base: `noita_engine` addon (Godot 4.7 GDExtension). Required additions, from
[00-research.md §8](00-research.md):

1. **Gravity as a vector for cells**, global plus per-material (powder/liquid/gas movement is
   currently hard-coded down/up), plus per-material `FLOAT` (ignore global gravity).
2. **Live material rules:** `SOLID`, `WEAK`, `HOT`, `COLD`, direction, changeable at runtime;
   world-wide transforms applied to loaded chunks at once and to paused chunks when they
   resume (no fast-forward).
3. **`HAS`:** a runtime "destroyed into" override per material, covering burn, melt, break,
   dig (the addon already has `burns_into`, `high_into`, `decays_into`; unify and make live).
4. **Live body gravity as a vector** (currently a scalar read once at start), per body class
   (crates, words) so `CRATE IS LEFT` and `WORD IS FLOAT` work.
5. **Room snapshots** for restart, and **whole-world save/load**.
6. **Arena sized to the world** (~14×12 screens ≈ 6720×3240 cells ≈ 175 MB of cells);
   paused-chunk compression if memory becomes a problem.

Game-side (GDScript): word bodies (`PixelRigidBody`, fixed rotation, snapping via
`pixel_joints`); the rule parser (re-derived whenever a group changes, like Baba);
objects (`DOOR`, `LIFT`, `CRATE`, `SPRING`); the player controller on `PixelCharacter`
with the two rebindable buttons and the six actions. Rooms are authored as PNGs through
`PixelRoomPalette`.

## 13. Approaches considered

**World structure** (the decision with the most alternatives):
| Approach | Verdict |
|---|---|
| Hub + one region per subject (Zelda dungeon-per-item) | Rejected: regions isolated, weak 箱庭 |
| Central shaft + interdependent material regions | Rejected as drawn (arrangement abstract); its centre idea survives |
| Web with no centre | Rejected: unreadable, aimless |
| One Tower of Hera (single vertical stack) | Its *principles* adopted (dense reuse, global switch, positional falling, see-before-reach); its shape rejected |
| Overworld + separate dungeons | Rejected: global rules leak or fracture |
| **Four ring regions (centre + three outer) with side loops; region crossings as Hera drops** | **Chosen** by the director: rings give the go-all-the-way-around 箱庭; side loops give Zelda key structure; crossings give the eureka |

**Vocabulary** (revised after a second pass on Baba): directions only on gravity →
**directions on every subject** (Baba facing/fall); fixed player abilities →
**rebindable buttons** (`JUMP IS DIG`, Baba's noun transform applied to buttons); matter-only
nouns → **matter + objects** (Baba nouns are objects; objects carry the per-room sentences);
added **`HAS`** (Baba) for destruction puzzles.

**Other decisions with alternatives:** persistence (room reset / persistent / rewind →
persistent), off-screen areas (simulate until settled / fast-forward on wake / pause → pause),
rule scope (global / radius / altars → global), sentence formation (free adjacency / fixed
frames / magnetic snap + anchors → magnetic), progression (knowledge / pouch / tool upgrades
→ knowledge), missing rules (Baba-pure / hidden defaults / anchored basics → Baba-pure with
anchored basics), safety (recall button / room restart → room restart,
which recalls the room's loose words when held longer), keys (words / small
keys / physical keys → words), death (word drops / word goes home → goes home, used as a
tool).

## 14. Left to the builder
Exact numbers (word size, throw arc, dash/dig units, coyote unit), snapping tolerance, art,
audio, UI layout, the map tool (MetSys or custom), save format.
