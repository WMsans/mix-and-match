# Step 3 — Matter rules (design)

Part of building the Mix and Match engine described in
[01-gdd.md](../../design-docs/01-gdd.md). Steps (decided with the director, option A):

1. Room files, loader, walking around a loaded world (done)
2. Words, snapping, rule parser, button rules (done)
3. **Matter rules: directions, switches, transforms, `HAS`, body gravity** ← this document
4. Objects, homing, restart, saves, off-screen pausing
5. Camera, rule book, map (no rules panel)

The addon copy the request asks for already exists: step 1 copied
`AllKindsOfRendering/noita-engine/addons/noita_engine` to `res://addons/noita_engine/`, and
all engine work since then (image arena, weld joint) went into the copy. This step continues
there.

## Intent

Make every matter sentence in the GDD and the region docs do what it says, so the region
docs' matter puzzles can be built and played: weightless lakes, sand pouring sideways,
freezing waterfalls, rock collapsing into sand, ice slabs sliding through tunnels, burning
words, gravity pointing anywhere.

**The director's guiding rule: show off the pixel simulation as much as possible.** When a
rule could take effect as an instant flip or as something you watch happen cell by cell,
pick the one you watch. Every rule below was decided with that in mind.

## Goals

- Directions for every moving thing: sand, water, lava, gases, ice slabs, words, the player.
  Directions add; `FLOAT` drops gravity; no `GRAVITY` sentence means nothing falls.
- Smooth flow in every direction at once: a rising lake rises as a lake, sideways sand
  pours as a solid stream, exactly as falling looks today.
- Live switches: `SOLID`, `WEAK`, `HOT`, `COLD`, `FLOAT`, and `NOT` on each.
- Transforms (`X IS Y`) and `HAS` (`X HAS Y`), with `X IS X` protection.
- Ice moves as rigid pixel slabs.
- The player stands, walks, jumps and climbs on whichever side gravity points to.
- Play-test rooms for every rule, and the existing rooms still playable.

## Depends on

Step 2's rule table (`game/rules/rule_table.gd`): every live sentence, with `NOT`
cancellation already applied, and a signal when it changes. Matter and object sentences
already parse, glow and sit in `active`; this step gives them effects.

## Non-goals (this step)

- Crates, doors, lifts and springs behaving (step 4). `CRATE`, `DOOR`, `LIFT`, `SPRING`
  sentences stay without effect. The per-body gravity built here is generic, so step 4's
  crates plug into it.
- Homing, death, restart, saves (step 4). A word lost in lava stays lost for now.
- Camera, rule book, map (step 5). No rules panel ever (director, step 2).
- `DOOR IS WEAK` / `CRATE IS WEAK` (step 4, with the objects).
- Updating the region docs where this design differs from them (listed at the end for the
  director).

## Anti-goals

- **Instant global flips.** No rule changes every affected cell on one frame. Change
  spreads, creeps, or accelerates (the director's rule). One exception: `SOLID` / `NOT
  SOLID` change physics at once (see Switches).
- **Game words in the engine.** The C++ addon never learns `WATER` or `IS`. It takes plain
  per-material and per-body settings; a GDScript node translates sentences into them. The
  level editor shares the addon and must not depend on game rules.
- **Luck-dependent puzzle states.** Randomness is cosmetic (which cell converts first,
  debris), never what decides whether a wall opens or a slab arrives.
- **Trapping the player or a word.** Freezing water and forming slabs push bodies out to the
  nearest free space; they never encase them.
- **Thread-dependent results.** Today a tick gives the same result single-threaded and on
  the pool, cell for cell. Multi-direction sweeps keep that.
- Editing the source addon in `AllKindsOfRendering/noita-engine`.

## Constraints

- Godot 4.8, the copied `noita_engine` addon (C++ core, Box2D v3), GDScript for game code.
- `Cell` stays 8 bytes (`static_assert` in `cell.h`). Fall speed lives in 4 flag bits
  (0..15); there is no room for a stored direction per cell, so a cell's direction is always
  read from its material's current rule.
- Box2D caps body speed at 960 c/s.
- The engine already pauses chunks outside the active rect around the player
  (`Simulator::tick`, `active_radius`) and keeps their pending wake marks. "Loaded rooms" in
  the region docs means this active area.
- `CharacterSystem` (`addons/noita_engine/demo/character_system.gd`) and `game/player.gd`
  assume the floor is down (`GRAVITY_DIR := Vector2.DOWN`). Step 2 wrote the button maths in
  a gravity frame so this step only has to feed it a real vector.
- Region-doc numbers stay the tuning targets: gravity 6400 c/s², word 16×8, player 8×16.
- Performance: the world must stay at 60 fps in the step 2 play-test rooms with one
  direction in play, and with two directions in play (e.g. `WATER IS UP` ×2 under
  `GRAVITY IS DOWN`) in a room full of water and sand.

## Approaches considered

| Choice | Options | Picked |
|---|---|---|
| Does solid matter move? | A. Never · **B. Ice moves as rigid slabs; rock and wood stay fixed terrain** | **B** (director). It's what the NW region was designed around (NW §0 "Cohesive ICE rigid bodies"), reuses the per-body gravity, and keeps `GRAVITY IS LEFT` from collapsing the world. Consequence: plain ice obeys gravity, so free-standing ice anywhere falls unless held up. |
| How much does one `WEAK` hit crumble? | A. The whole connected piece · **B. A hole around the impact** | **B** (director: "I want to showcase the pixel-level simulation as much as possible"). |
| How the simulation moves things going different ways at once | A. One sweep following world gravity (anything else moves like today's gas: streams break up) · **B. One sweep per direction in use, each ordered along its direction** · C. Rotate the world to gravity (one direction only; ruled out by `WATER IS UP` beside falling sand) | **B** (director). A rising lake rises as a lake. Costs one extra sweep per extra direction in play. |
| Where sentences become engine settings | C++ reads sentences · **GDScript translates the rule table into plain engine settings** | **GDScript** (designer call): the parser is already GDScript, and the editor shares the addon. |

## The rules

### Directions

- **Net direction.** For each matter noun and each body class, sum its own direction
  sentences (`X IS UP` = (0,−1) …) and, unless `X IS FLOAT` stands, every `GRAVITY IS dir`
  sentence. Then take the **sign of each axis**: the result is one of 8 directions or
  **still**. Counts beyond the sign don't matter (`GRAVITY IS DOWN` twice falls the same as
  once; region docs: "−1 DOWN (or −2)"). Examples from the docs: `WATER IS UP` + gravity =
  still; `UP` ×2 + gravity = up; `SAND IS LEFT` + gravity = 45° down-left.
- **Gases** (steam, smoke, fire) have no words: they move opposite to the gravity sum,
  and stop when there is no gravity.
- **Powders and liquids** move along their net direction with today's rules turned to that
  direction: powders fall straight or slip diagonally; liquids fall and then spread across it.
  Diagonal directions (45°) step diagonally first, then along either axis (builder tunes so a
  45° pour looks like a pour, not a staircase).
- **Still** powders and liquids stay exactly where they are: no falling, no spreading. A
  weightless lake hangs in place as a block of water; bodies moving through it push water
  aside (the engine already displaces cells), which is what breaks it into floating blobs.
  *(Designer call: the region docs say weightless water "lifts into floating blobs". Nothing
  lifts it, so it hangs, and blobs come from the player and words moving through it.)*
- **Direction changes start from where matter is.** When a material's net direction
  changes, its cells' speed restarts from 0, so moving water visibly stops and accelerates
  the new way rather than jumping to full speed.
- **Rock, wood, bedrock and word pixels never move.** Only ice, of the solids, moves (as
  slabs, below).

### The per-direction sweep (engine)

Today each tick sweeps active chunks bottom-up (chunk rows, then lines), alternating
left-to-right and right-to-left, so a falling cell always moves into space already
processed this tick. A cell moving against the sweep lags its neighbours, which is why
rising gas breaks into wisps.

New: each tick, the simulator runs **one sweep per direction that some awake material
currently has**, skipping directions nobody uses. A sweep only moves cells whose material
has that direction, and visits rows (or columns, for sideways directions) starting from the
far end of the direction, so every mover steps into space already processed. Diagonal
directions sweep along their dominant row order. Chemistry runs once per cell per tick
whichever sweep handled it (stamps already guarantee one update per tick). The chunk-pair
scheduling (`run_pairs`) orders pairs per sweep the same way, keeping the single-thread and
pool results identical.

With one direction in play (the usual case) this is the same single sweep as today, at the
same cost.

### Ice slabs

- At level load, every connected piece of authored ice becomes one **slab**: a
  fixed-rotation `PixelRigidBody` built from those pixels, cells cleared.
- Slabs move along ice's net direction as their body gravity (6400 c/s² along the
  normalised direction), collide with terrain, words and the player, push sand and water
  aside, and float or sink in liquids by density like other pixel bodies. Still = they hang
  where they are.
- **Melting and carving.** Heat reaching a slab's pixels melts them one at a time into
  water (or into ice's `HAS` value); `DIG` and `WEAK` hits remove pixels the same way. A slab
  that loses pixels shrinks, and splits into several slabs when it falls apart into pieces.
  `ICE IS WATER` dissolves slabs from their surface inward like any transform.
- **All ice is slabs** *(designer call)*. Ice made any way (water freezing, `X IS ICE`,
  `X HAS ICE`) is gathered into slabs as below. `ROCK IS ICE` would turn walls into falling
  slabs; designers avoid it.
- **Slab pixels converted to something else** (`ICE IS SAND`, `ICE IS LAVA`, `ICE IS
  ROCK`) leave the body as grid cells where they are, then behave as their new material
  (rock stays put as terrain, sand and lava flow) *(designer call)*.
- **New ice joins slabs.** Water that freezes (`WATER IS COLD`) becomes ice cells first;
  once a patch of new ice has stopped growing for a short moment (builder tunes, ~0.5 s) it
  is gathered into a slab, merging with any slab it touches. Words and the player inside a
  freezing area are pushed out to the nearest free space, never encased (centre §0).
- `ICE IS SOLID` holds slabs in place (they stop moving, like frozen sand).
- **This is the riskiest engine piece:** body pixels are currently inert ("stamped body
  pixels never react"), and bodies can't lose pixels or split. Heat exchange with stamped
  slab pixels, pixel removal and re-splitting are new.

### Switches (reversible while the sentence stands)

| Sentence | Effect |
|---|---|
| `X IS SOLID` | Powders and liquids stop moving and become collidable and `GROUND`. They keep their pixels and colours with a glassy sheen. Ice slabs stop moving. Rock and wood: no change. Pulling `SOLID` releases them with speed 0. **Takes effect on the frame it forms** *(designer call)*: puzzles freeze a pour mid-air at a chosen moment (NE-02, GDD "freeze sand mid-pour"), so the stop is instant; the sheen spreads across the cells over a fraction of a second as a visual only. |
| `X IS NOT SOLID` | Removes collision: the player, words and slabs pass through X. Natively solid X (rock, wood) still doesn't move; it's drawn faded. Sand (collidable today) becomes something you fall through. Ice slabs keep moving and keep colliding with terrain (so they're never lost through the world), but the player and words pass through them *(designer call)*. Instant, like `SOLID`. |
| `X IS WEAK` | X crumbles on impact (below) and `DIG` bores it. Shown with cracks. |
| `X IS HOT` / `X IS COLD` | X's cells are driven toward a held temperature (builder tunes; e.g. HOT 1500°, COLD −50°), at a per-cell jittered rate, so the change creeps through a pool over a second or two rather than flipping at once. Held cells heat or cool their neighbours by normal conduction. Everything else is the existing chemistry: wood ignites, ice melts, water boils or freezes, lava cools. Both on one X cancel (no hold). Results of chemistry are permanent (GDD §3.6). |
| `X IS FLOAT` | Gravity sentences don't count toward X's net direction; X's own directions still do. |

**`NOT` removes built-in properties too** (director: "`LAVA IS NOT HOT`, lava should not
stay hot"). `X IS NOT P` cancels the matching positive sentence (the rule table already does
this) **and** takes away P where the material has it natively:
- `NOT HOT`: materials held hot by their data (lava, fire: `fixed_temperature`) stop being
  held and cool by conduction toward their surroundings, so lava cools into rock through its
  normal freezing point.
- `NOT SOLID`: removes collision (above).
- `NOT WEAK` *(designer call)*: native diggability (powders, ice) counts as weak, so
  `SAND IS NOT WEAK` makes sand undiggable.
- `NOT COLD`, `NOT FLOAT`: no material has these natively, so they only cancel sentences.

**Material data additions** (in `game/materials/`): water gets `low_temperature = 0,
low_into = ice`; lava gets a low temperature (builder tunes, below its 1200°) with
`low_into = rock`. `COLD` overrides lava's `fixed_temperature`. No other new chemistry.

### `WEAK` impacts

- An **impact** is a thrown or falling word hitting X above a speed threshold (builder
  tunes, so a dropped word doesn't count but any throw does), or the player's dash running
  into X.
- It removes a **ragged hole about 16 cells across** centred on the contact point, X cells
  only (bedrock and other materials in the hole stay).
- Removed cells burst into debris: short-lived visual particles in X's colour that tumble
  along gravity and fade. If an `X HAS Y` sentence stands, each removed cell instead becomes a
  real Y cell, thrown out with the debris.
- `DIG` (step 2's bore) now also clears `WEAK` cells, and ice slab pixels.

### Transforms (`X IS Y`)

- While `X IS Y` stands, X in the active area converts to Y as a **spreading front**: X
  cells that touch something other than X convert first, and conversion eats inward at a
  fixed rate (builder tunes; a 32-cell wall goes in well under a second). Walls visibly
  collapse from their surfaces.
- Paused chunks convert the same way when they wake (no catch-up of anything else).
- Breaking the sentence stops the front; converted cells stay converted (GDD §3.6).
- `X IS X` blocks every `X IS …` transform.
- While `X IS Y` stands, anything that would produce X (a phase change, a reaction, a
  `HAS`) produces Y instead. This is why `WATER IS COLD` can't make new ice while
  `ICE IS WATER` stands (centre §0).
- Two transforms of the same X: each cell picks one at random (the GDD's "flicker";
  designers avoid it).
- `WORD IS <matter>` does nothing: words are indestructible (S §0). `CRATE IS …` is step 4.

### `HAS` (`X HAS Y`)

- When an X cell is **destroyed**, it becomes Y instead of what it would have become.
  Destroyed means: burned (replaces `burns_into`), melted or boiled (replaces `high_into`),
  crumbled by a `WEAK` impact, or dug.
- Not destruction: cooling (`low_into`), decay, transforms.
- One Y cell per destroyed X cell. Several `HAS` sentences for one X: each cell picks one
  at random.
- **Digging:** the bore stays open ahead; the products of dug cells appear behind the
  player along the tunnel just dug (`ROCK HAS WATER` floods the tunnel behind you).

### Bodies

- **Bodies whose net direction is still coast, damped** (director). A moving word or slab
  keeps going and slows down smoothly until it comes to rest (S-07, FL-1b and WL-3a need it to
  come to rest). A thrown word under `WORD IS FLOAT` flies straight along its aim, slowing,
  and hangs where it stops; the damping is tuned so a throw carries about the comfortable
  throw distance (~140c) and S-10's 128c firing slit is within reach (builder tunes). The
  player is the exception: in zero G they drift until they hit something (below).
- **Words:** body gravity = `WORD`'s net direction × 6400 c/s² (normalised). `WORD IS
  FLOAT` + no `WORD` directions = thrown words fly straight and hang where they stop.
- **`WORD IS HOT`:** a word in the world (resting, flying; not while carried) heats the
  cells it touches toward the HOT temperature every tick. Thrown words light wood and melt
  ice along their path.
- **Other word switches** *(designer call)*: `WORD IS COLD` cools the cells a word touches
  (the mirror of `HOT`). `WORD IS SOLID` changes nothing (words are solid). `WORD IS NOT
  SOLID`: the player and other words pass through words, but words still collide with
  terrain, so none can fall out of the world before step 4's homing. `WORD IS WEAK` does
  nothing (words are indestructible).
- **Ice slabs:** ice's net direction, as above.
- **Player:** gravity sum only (the player isn't a noun).
- **Buoyancy** pushes opposite to the liquid's own net direction. A still (weightless)
  liquid gives no buoyancy, only drag: the player sinks and walks the bed, stone words
  still sink (NW §0).

### The player under any gravity

- **Controls follow the screen** (director). Each direction key always means that way on
  screen: under `GRAVITY IS LEFT` the player stands on a left wall and up/down walk along it,
  left/right do nothing until airborne; throws and held-direction aims are screen directions.
  Only the default jump is relative to the player (away from the floor). Step 2's `_aim`
  currently treats screen input as gravity-frame and rotates it; that changes.

- The player's gravity is the sign-quantised gravity sum. Their **floor** is the side
  gravity points to; under diagonal gravity the up/down side counts *(designer call)*.
- The sprite and the 8×16 hitbox turn to stand on that floor; the camera never turns. If the
  turned hitbox doesn't fit where the player is, they're moved to the nearest spot where it
  does.
- `CharacterSystem` works in the player's frame: floor, walls, ceiling, step-up and floor
  snap are all relative to gravity. Buttons already work in the gravity frame (step 2).
- **No gravity:** the player hangs in place, can't walk, and keeps their last orientation.
  Jump pushes off the surface they touch (away from it), dash goes along its direction, climb
  works on any surface. A push-off drifts in a straight line until it hits something
  *(designer call, from centre §0 "no free 360° air-swimming; push off a surface")*.

### Rule changes reaching the engine

A GDScript node (`game/rules/`, name left to the builder) listens for the rule table's
change signal, computes the settings above per material and per body class, and hands them
to the engine. The engine applies them from the next tick. Paused chunks see current rules
when they wake.

The engine API is the builder's call. It needs, roughly: a world gravity vector for gases;
per material a direction (8-way or still), solid / not-solid, weak, held temperature or
none, transform target(s), `HAS` target(s); per body a gravity vector (replacing today's one
`body_gravity` number, which is read once at start); a `WEAK` impact call (point, radius);
and slab creation, carving and merging.

### Rooms

- C-01, C-02 and the step 2 play-test rooms (`playtest/step2/rooms/P-01..03`) get an
  anchored `GRAVITY IS DOWN`, because the "no gravity sentence, nothing falls" rule becomes
  real in this step *(designer call; step 2 forced gravity down)*.
- New play-test rooms (`playtest/step3/`, built with the level tools) cover: weightless and
  rising water, sideways and diagonal sand, `SOLID` sand and water, `HOT`/`COLD`
  chemistry, `ROCK IS SAND`, `ICE HAS LAVA`, `WEAK` rock, ice slabs sliding and melting,
  `WORD IS FLOAT`/`HOT`, and `GRAVITY IS LEFT`/`UP`/none.

## Testing

Headless GDScript tests (`godot --headless --path . -s res://tests/run_tests.gd`):

- Net direction maths (pure): sign quantisation, `FLOAT`, the region-doc examples.
- Sweeps in a live world: a rising water column stays contiguous (no gaps after N ticks); a
  sideways sand stream stays contiguous; a still lake doesn't move; single-thread and pool
  give identical grids with two directions in play.
- Switches: `SOLID` stops and is collidable; pulling it releases; `NOT SOLID` lets a body
  through; `HOT`/`COLD` reach their chemistry (water → ice, wood burns, lava → rock).
- Transforms: a rock wall becomes sand from its surface inward; breaking the sentence stops
  it; `X IS X` blocks; produce-X-becomes-Y.
- `HAS`: melt, burn, crumble and dig products.
- `WEAK`: an impact makes a hole of about the right size and leaves bedrock alone.
- Slabs: authored ice becomes a slab; it moves along ice's direction; melting removes pixels;
  splitting; frozen water joins a slab without encasing a word.
- Bodies and player: word gravity follows `WORD` sentences; the player stands on a wall under
  `GRAVITY IS LEFT` and on the ceiling under `UP`; the step 2 player tests still pass.
- Manual play-test in the step 3 rooms, including a performance check against the 60 fps
  constraint.

## Left to the builder

All numbers (held temperatures, lava's freezing point, impact threshold, hole raggedness,
transform front speed, slab gather delay, debris look), the `SOLID` sheen, faded `NOT
SOLID` look and `WEAK` cracks, the exact engine API, how sweeps are scheduled on the pool,
how slab pixels exchange heat, how the player's hitbox turn is animated, file layout, and
the play-test rooms' contents.

## For the director: where this differs from the region docs

- Weightless water hangs in place rather than lifting (see Directions).
- Free-standing ice anywhere now falls under gravity (consequence of slabs, option B);
  ice plugs and walls in centre and S need something under them or an ice direction
  sentence holding them.
- `WEAK` makes holes about 16 cells across, not whole-plug removal: thick plugs need
  several hits (NE `SL-4a`, `CORE-1` seal 1, NE-11's ceiling plug).
