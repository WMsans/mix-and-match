class_name Player
extends PixelCharacter
## The player: walks, carries and throws words, and fires its two buttons by the rules on the floor.
## It stands on the side the GRAVITY sentences pull it to; with none it floats (zero G). Direction keys
## and throws are screen directions; rule directions (DASH IS UP) are in the gravity frame.

@export_group("Run")
## Walking: run_speed tuned to 125; accel/reduce keep Celeste's 200/90-scaled values (RunAccel 1000, RunReduce 400, AirMult .65).
@export var run_speed := 125.0
@export var run_accel := 2200.0
## Slowing from above run_speed (a dash's carry) while still pushing that way.
@export var run_reduce := 900.0
@export var air_mult := 0.65
@export_group("Zero G")
## Gentle omnidirectional float-steering: the speed it steers toward, its acceleration, and the drag that
## bleeds off perpendicular motion (and slow drifts with no direction held).
@export var zero_g_speed := 60.0
@export var zero_g_accel := 240.0
@export var zero_g_drag := 120.0
@export_group("Jump")
## With the world's body gravity (World in main.tscn) and the var-jump hold, a held jump rises about 53 cells
## and clears about 79 at run speed.
@export var jump_speed := 255.0
## A held jump keeps its launch speed this long (Celeste's VarJumpTime, but shorter than its .2: at our size
## that long at one speed feels like a lift); letting go cuts it to a hop.
@export var var_jump_time := 8.0 / 60.0
## A directed jump launches this fast along its direction: JUMP IS UP rises 100 cells.
@export var directed_jump_speed := 327.0
@export var directed_var_time := 13.0 / 60.0
## A directed jump ignores horizontal input this long, and at least until its apex, so a launch carries.
@export var directed_no_control := 0.15
@export_group("Fall")
## The fastest fall; above a full jump's landing speed (~500), so a jump's reach is unchanged.
@export var max_fall := 540.0
## Celeste's FastMaxFall: holding down while falling at max_fall raises the cap to fast_max_fall (240/160 of
## it) at fast_max_accel (FastMaxAccel 300, scaled the same way); letting go lowers it back as fast.
@export var fast_max_fall := 810.0
@export var fast_max_accel := 1013.0
## Box2D's cap on a body's total speed (physics.cpp maximumLinearSpeed); fast fall gives way to it.
const MAX_SPEED := 960.0
@export_group("Buttons")
## Seconds of air-walk per COYOTE count: 20 cells at run speed (125 * 0.16).
@export var coyote_step := 0.16
## A press without charges waits this long for one.
@export var buffer_time := 0.1
@export_group("Air")
## Holding the jump button near the apex (speed along gravity under apex_speed) scales gravity by apex_gravity.
@export var apex_speed := 95.0
@export var apex_gravity := 0.5
## A rising head clipping a ceiling's corner by up to this many cells slides past it.
@export var corner_reach := 4
@export_group("Water")
## Submerged in a flowing liquid, the push against its flow, in body gravities at full submersion.
## Above sqrt(2) so 45-degree diagonal liquid still floats the player (1.55 / sqrt(2) ≈ 1.10 G > 1.0 G).
@export var buoyancy := 1.55
## Submerged at all, velocity is damped by this, per second.
@export var water_drag := 4.0
## Submerged this deep in a liquid, jumping is blocked unless the button NEED names that liquid (or it has no NEED).
@export var swim_depth := 0.25
const BLOCKS := PixelWorld.RAY_SOLID | PixelWorld.RAY_POWDER
## Material -> the matter noun a NEED sentence names.
const NOUNS := {&"water": &"WATER", &"ice": &"ICE", &"sand": &"SAND", &"rock": &"ROCK", &"wood": &"WOOD", &"lava": &"LAVA",
		&"door": &"DOOR", &"lift": &"LIFT",
		MatterRules.ROCK_SEAL: &"ROCK", MatterRules.ICE_SEAL: &"ICE", MatterRules.WOOD_SEAL: &"WOOD"}
@export_group("Carry and throw")
@export var grab_reach := 20.0
## Thrown words fly like Theo (see WordSystem.THROW_FLOAT): about 140 cells.
@export var throw_speed := 460.0
## A word underfoot faster than this is in flight, and nothing to stand on for good (see has_hold).
@export var flying_speed := 10.0
## A body underfoot that the player rises from faster than this is no ground any more (see _has_footing).
@export var leaving_speed := 60.0
## Picking up holds the player still this long while the piece swings overhead (Celeste's pickup).
@export var lift_time := 0.16
@export_group("Dash and dig")
## A dash or dig: the player holds still dash_freeze (Celeste's 0.05 s freeze), then moves. A dash goes
## dash_len cells in dash_time (Celeste's DashSpeed 240 for DashTime .15, scaled by dash_scale: 52 cells), a
## dig dig_len in dig_time. dash_scale tunes the dash, its carry, supers and wallbounces together: 16/11 is
## Celeste's dash for our body height, 200/90 its dash for our run speed.
@export var dash_scale := 16.0 / 11.0
@export var dash_freeze := 0.05
@export var dash_time := 9.0 / 60.0
var dash_speed: float:
	get:
		return 240.0 * dash_scale
var dash_len: float:
	get:
		return dash_speed * dash_time
## Celeste's EndDashSpeed 160 (scaled) and EndDashUpMult: the speed a sideways or upward dash leaves.
var end_dash_speed: float:
	get:
		return 160.0 * dash_scale
@export var end_dash_up_mult := 0.75
@export var dig_time := 5.0 / 60.0
@export var dig_len := 32.0
var dig_speed: float:
	get:
		return dig_len / dig_time
## Celeste's DashCooldown and DashRefillCooldown: after a dash fires, a button with DASH can't fire again for
## dash_cooldown, and the button that fired it doesn't refill for dash_refill_cooldown. Both count from the
## burst (the freeze holds them). Digs have neither.
@export var dash_cooldown := 0.2
@export var dash_refill_cooldown := 0.1
@export_group("Duck")
## Celeste's duck: the hitbox shrinks from STAND_SIZE to DUCK_SIZE (8x11 -> 8x6), its centre dropping DUCK_DROP
## towards the floor so the feet stay put. Ducked on the floor, speed across gravity bleeds off at
## duck_friction; stuck under a ceiling and still, it slides out at duck_correct_slide to room within
## duck_correct cells (DuckCorrectSlide 50, scaled).
const STAND_SIZE := Vector2i(8, 16)
const DUCK_SIZE := Vector2i(8, 9)
const DUCK_DROP := (STAND_SIZE.y - DUCK_SIZE.y) / 2.0
@export var duck_friction := 1111.0
@export var duck_correct := 4
@export var duck_correct_slide := 111.0
## Celeste's DodgeSlideSpeedMult: a dash slide (a down-diagonal dash on the floor, or landing from one)
## goes sideways this much faster.
@export var dash_slide_mult := 1.2
@export_group("Super jumps")
## Celeste's SuperJump: a jump during a sideways dash, on the floor or within super_grace of it (JumpGraceTime),
## leaves at super_jump_h (260, scaled) along facing and jump_speed up; ducked (a hyper) the sideways part is
## duck_super_x times that and the rise duck_super_y.
@export var super_grace := 0.1
var super_jump_h: float:
	get:
		return 260.0 * dash_scale
@export var duck_super_x := 1.25
@export var duck_super_y := 0.5
## Celeste's SuperWallJump (a wallbounce): a jump during a straight-up dash with a wall within wall_jump_check
## cells leaves at super_wall_jump_h away (MaxRun + 2 JumpHBoost, scaled) and super_wall_jump_speed up,
## holding it super_wall_var_time.
var super_wall_jump_h: float:
	get:
		return 170.0 * dash_scale
@export var super_wall_jump_speed := 380.0
var super_wall_var_time: float:
	get:
		return var_jump_time * 1.25
@export var wall_jump_check := 3
@export_group("Dash corrections")
## Celeste's DashCornerCorrection: a dash clipping a corner by up to dash_corner cells slides past it. For
## dash_attack_time after a sideways dash starts (DashAttackTime), the air within dash_floor_snap cells of a
## floor snaps down onto it (DashVFloorSnapDist).
@export var dash_corner := 4
@export var dash_attack_time := 0.3
@export var dash_floor_snap := 3
@export_group("Climb, glide and blink")
## 100 cells per CLIMB charge.
@export var climb_speed := 100.0
## Seconds of climbing each CLIMB press adds.
@export var climb_time := 1.0
## Gliding caps the speed along gravity at this: 3:1 at run speed.
var glide_fall: float:
	get:
		return run_speed / 3.0
@export var blink_len := 48.0
## A blink passes through at most this many cells of matter or crates on its centre line, and never bedrock.
@export var blink_through := 16
## A dash on the floor crumbles WEAK matter this far around what blocked it.
@export var crumble_radius := MatterSystem.CRUMBLE_RADIUS
@export_group("Creative")
## Free-flight speed in cells per second while creative mode is on.
@export var creative_speed := 300.0
@export_group("Look")
## The outline of the words grab would take.
@export var target_outline := Color(1, 1, 1, 0.8)

## Celeste's states: NORMAL walks, jumps and glides; DASH runs a dash or dig; CLIMB clings to a surface.
enum State { NORMAL, DASH, CLIMB }

## Emitted at the end of respawn: death, restart and resuming a save.
signal respawned

## While true every move, jump, dash and grab key reads as up (RoomCamera's look).
var input_locked := false
## Creative mode (F1): free flight with no gravity, collision, damage or word interaction.
var creative := false

## Follows the player; RoomCamera locks it to the room.
@onready var camera: Camera2D = $Camera
var words: WordSystem
## Optional: the room objects (crates), for what touching() reports and what slows a push.
var objects: ObjectSystem
## Scales run_speed; ObjectSystem lowers it while the player pushes a crate.
var run_scale := 1.0
var rules := RuleTable.build([]): set = set_rules
## The rules' matter settings, rebuilt with them.
var matter := MatterRules.build(rules)
## The pull: the sign-quantised GRAVITY sum, (0, 0) for none. Down until the first set_rules.
var gravity := Vector2i(0, 1)
## The gravity frame's down, in world axes: floor_dir, or the last non-zero one in zero G.
var gravity_frame: Vector2:
	get:
		return Vector2(_frame)
var jump_state := ButtonState.new()
var dash_state := ButtonState.new()
var carried: Array[Word] = []
## 1 or -1: the last walking input, along the screen axis the player walks (see _walk_axis).
var facing := 1

## Button word -> seconds a press without charges stays buffered.
var _buffer := {&"JUMP": 0.0, &"DASH": 0.0}
## Button word -> dash presses waiting for the running dash to end, at most the charges left.
var _queued := {&"JUMP": 0, &"DASH": 0}
## Seconds an empty-handed grab press keeps waiting for a word to come into reach.
var _grab_buffer := 0.0
## Coyote time left; it starts after leaving standing support without firing.
var _coyote := 0.0
## What touching() said while standing, counted as touched during coyote time.
var _remembered: Array[StringName] = []
var _state := State.NORMAL
## The input action of the jump in the air (for the var-jump hold and apex gravity), &"" when none.
var _jumped_with := &""
var _directed := false
var _no_control := 0.0
## The var-jump hold: seconds left, the speed along gravity it holds, and whether it holds without the
## button (a jump that waited out a dash keeps its full rise, Celeste's AutoJump).
var _var_time := 0.0
var _var_speed := 0.0
var _var_auto := false
## The running dash or dig (State.DASH): its world direction, freeze and burst seconds left, whether it
## digs, and the rise against gravity it paused (or a jump queued behind it), resumed when it ends.
var _dash := Vector2.ZERO
## The burst's velocity (set once per dash), the velocity the dash started from (Celeste's beforeDashSpeed),
## and the last dash's world direction, kept after it ends (Celeste's DashDir).
var _dash_vel := Vector2.ZERO
var _before_dash := Vector2.ZERO
var _last_dash := Vector2.ZERO
## Celeste's AutoJump: after a dash, the var-jump hold and apex gravity act as if the button were held, until
## landing or a jump.
var _auto_jump := false
## Seconds left of dash_cooldown, and of each button word's dash_refill_cooldown.
var _dash_cooldown := 0.0
var _refill_cooldown := {&"JUMP": 0.0, &"DASH": 0.0}
## Ducking (DUCK_SIZE); whether a pickup made while ducked keeps the duck from starting again until down is
## let go; and last tick's velocity (the landing check of the ultra).
var _ducking := false
var _duck_blocked := false
## Seconds a grab press is still swallowed after a duck set the carried word down (down + grab sets down,
## it doesn't pick the word straight back up).
var _drop_swallow := 0.0
## The physics frame of the last release that found no room.
var _refused_at := -1
var _prev_velocity := Vector2.ZERO
## The fall cap fast fall moves between max_fall and fast_max_fall.
var _max_fall := max_fall
## Super grace left (super_grace on the floor), and whether a dash started this tick (the press that starts a
## dash can't also super it: Celeste's DashUpdate first runs the next frame).
var _grace := 0.0
var _dash_fresh := false
## Dash-attack seconds left (the floor snap's window), and whether the running dash started on the floor.
var _dash_attack := 0.0
var _dash_on_floor := false
var _freeze := 0.0
var _dash_time := 0.0
var _digging := false
var _rise := Vector2.ZERO
## Whether this dash has crumbled what blocked it.
var _crumbled := false
## Bore products waiting for the player to pass their cell: [cell, material]. A cell's product is picked
## by a hash of the cell.
var _leaves := []
## Climbing seconds left, and the input action holding the climb (&"" when none).
var _climb := 0.0
var _climb_with := &""
## The input action holding a glide, &"" when none.
var _glide_with := &""
## Whether the player was on the floor at the end of the last tick, so a glide ends on landing.
var _grounded := false
@onready var _held: Node2D = $Held
var _layout := {}
## The tiles grab would take now (empty-handed), outlined.
var _target: Array[Node2D] = []
@onready var _sprite: ColorRect = $Sprite
## The pickup lift: seconds left, where the piece started (from the player), and the velocity the frozen
## player resumes (null when it isn't frozen).
var _lift := 0.0
var _lift_from := Vector2.ZERO
var _lift_speed: Variant = null


func _ready() -> void:
	calm_liquids = [MatterRules.RADIANT]
	_max_fall = max_fall
	_fit_sprite()
	_held.draw.connect(_draw_held)
	hit.connect(_on_hit)


## Takes the rules and the gravity they give: the floor is gravity's vertical part, else its horizontal.
func set_rules(table: RuleTable) -> void:
	rules = table
	matter = MatterRules.build(table)
	gravity = matter.gravity
	var was := floor_dir
	floor_dir = Vector2i(0, gravity.y) if gravity.y != 0 else Vector2i(gravity.x, 0)
	if floor_dir != was:  # the last dash is in world axes: in a turned frame it could read as down-diagonal
		_last_dash = Vector2.ZERO
	gravity_direction = Vector2(gravity).normalized()
	_fit_sprite()


## Stands at `feet` at rest, nothing in progress; whatever `carried` holds is drawn in hand.
func respawn(feet: Vector2) -> void:
	if creative:
		_set_creative(false)
	teleport(feet - Vector2(0, 8))
	forget_place()
	velocity = Vector2.ZERO
	_set_state(State.NORMAL)
	_dash = Vector2.ZERO; _freeze = 0.0; _dash_time = 0.0; _rise = Vector2.ZERO; _leaves = []
	_climb = 0.0; _glide_with = &""; _jumped_with = &""; _directed = false; _no_control = 0.0; _var_time = 0.0
	_buffer = {&"JUMP": 0.0, &"DASH": 0.0}; _queued = {&"JUMP": 0, &"DASH": 0}; _coyote = 0.0; _remembered = []
	_layout = words.piece_layout(carried) if words and not carried.is_empty() else {}
	_held.queue_redraw()
	respawned.emit()


func _fit_sprite() -> void:
	if not is_node_ready():
		return
	# position is the box centre
	_sprite.size = Vector2(body_size)
	_sprite.position = -_sprite.size / 2.0


## Gravity frame -> world: the frame's down is gravity_frame, its right is that turned a quarter.
func to_world(v: Vector2) -> Vector2:
	var g := gravity_frame
	return v.x * Vector2(g.y, -g.x) + v.y * g


## World -> gravity frame.
func to_frame(v: Vector2) -> Vector2:
	var g := gravity_frame
	return Vector2(v.dot(Vector2(g.y, -g.x)), v.dot(g))


## The screen axis the player walks along: left/right standing on a floor or ceiling, up/down on a wall.
func _walk_axis() -> Vector2:
	return Vector2(1, 0) if gravity_frame.x == 0.0 else Vector2(0, 1)


func _axis(neg: StringName, pos: StringName) -> float:
	return 0.0 if input_locked else Input.get_axis(neg, pos)


func _pressed(action: StringName) -> bool:
	return not input_locked and Input.is_action_pressed(action)


func _just(action: StringName) -> bool:
	return not input_locked and Input.is_action_just_pressed(action)


## Standing on a refill floor in the normal state: where look may start.
func can_look() -> bool:
	return not creative and _state == State.NORMAL and &"GROUND" in touching()


## Standing on something, swimming or climbing: held by what is here, not only passing in the air, as on a flying word.
func has_hold() -> bool:
	return not creative and ((is_on_floor() and not _on_flying_word()) or _state == State.CLIMB or get_submerged_fraction() >= swim_depth)


func _on_flying_word() -> bool:
	var feet := Rect2(position - Vector2(body_size) / 2.0 + gravity_frame * 3.0, body_size)
	return words != null and words.tiles().any(func(t: Node2D) -> bool:
		return (t is Word and not t.carried and t.is_inside_tree() and t.linear_velocity.length() > flying_speed
			and feet.intersects(Rect2(t.global_position - Vector2(Word.SIZE) / 2.0, Word.SIZE))))


## On the floor, and not only on a word still in flight since the player let go of it, nor only brushing a body on the way
## up. The contact is a tick old and doesn't say with what, so in both cases only what is under the feet now counts.
func _has_footing() -> bool:
	if not is_on_floor() or words == null:
		return is_on_floor()
	var bodies: Array[PixelRigidBody] = []
	for t in words.tiles():
		if t is Word and not t.carried and t.is_inside_tree():
			bodies.append(t)
	if _fall_speed() > -leaving_speed and not bodies.any(func(w: Word) -> bool: return w.flight > 0.0):
		return true
	bodies = bodies.filter(func(w: Word) -> bool: return w.flight == 0.0)
	if objects:
		bodies.append_array(objects.crates())
	var size := Vector2(body_size)
	var down: Dictionary = get_world_node().sweep_boxes([global_position], [global_position + gravity_frame * 2.0], [size], BLOCKS)
	var feet := Rect2(position - size / 2.0 + gravity_frame * 3.0, size)
	return (down.stopped[0] != 0  # knows a one-way grate
		or bodies.any(func(b: PixelRigidBody) -> bool:  # one that rises along, as under WORD IS UP, still carries
			return feet.intersects(b.rect()) and (b.linear_velocity - velocity).dot(gravity_frame) < leaving_speed))


## The walking keys along _walk_axis.
func _walk_input() -> float:
	if gravity_frame.x == 0.0:
		return _axis("move_left", "move_right")
	return _axis("move_up", "move_down")


## The held direction keys, in screen axes.
func _held_dir() -> Vector2:
	return Vector2(_axis("move_left", "move_right"), _axis("move_up", "move_down"))


## The refill conditions touched now: GROUND, WALL (pushing into one, or a solid cell in a side column
## of the 1-cell ring around the hitbox) and the matter in or on that ring.
func touching() -> Array[StringName]:
	if creative:
		return []
	var out: Array[StringName] = []
	var world := get_world_node()
	# Ruling 17: zero G has no floor, so any surface touched is GROUND
	if _has_footing() or (world and gravity == Vector2i.ZERO and _touched_side() != Vector2.ZERO):
		out.append(&"GROUND")
	var p := global_position
	var half := Vector2(body_size) / 2.0
	var lo := Vector2i((p - half).floor()) - Vector2i.ONE
	var hi := Vector2i((p + half).ceil())
	# the wall strips span the hitbox along the walls only: the ring's corners are floor or ceiling
	var strip := Vector2(1, body_size.y)
	var strips := [Vector2(lo.x + 0.5, p.y), Vector2(hi.x + 0.5, p.y)]
	if gravity_frame.x != 0.0:
		strip = Vector2(body_size.x, 1)
		strips = [Vector2(p.x, lo.y + 0.5), Vector2(p.x, hi.y + 0.5)]
	var sides := world.probe_boxes(strips, [strip, strip], PixelWorld.RAY_SOLID) if world else PackedByteArray()
	if is_on_wall() or sides.has(1):
		out.append(&"WALL")
	if world == null:
		return out
	var nouns := [NOUNS.get(get_liquid_material())]  # inside the box only liquid stays; powder is knocked out
	if objects:
		nouns.append_array(objects.touched_nouns(Rect2(p - half - Vector2.ONE, Vector2(body_size) + Vector2(2, 2))))
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1, 1 if y == lo.y or y == hi.y else hi.x - lo.x):
			nouns.append(NOUNS.get(world.get_material_at(Vector2i(x, y))))
	for n in nouns:
		if n and not n in out:
			out.append(n)
	return out


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed(&"creative"):
		_set_creative(not creative)
	if creative:
		_fly(delta)
		return
	# With no rise last tick that a tick of gravity wouldn't end, rising on the floor is no launch: a loose body underfoot
	# is pushing the player out of itself, and that speed fades but never gets to 0. A dash or pickup may resume a launch,
	# and a level one (JUMP IS LEFT) never rises: while its hold runs (half a tick: float residue) it hasn't landed.
	var pushed := (_state == State.NORMAL and _lift_speed == null and _var_time < delta / 2.0
			and _prev_velocity.dot(gravity_frame) > -get_world_node().body_gravity * delta)
	if not (_state == State.DASH and _freeze >= delta / 2.0):  # Celeste's freeze stops its timers too
		_dash_cooldown = maxf(_dash_cooldown - delta, 0.0)
		_dash_attack = maxf(_dash_attack - delta, 0.0)
		for b: StringName in _refill_cooldown:
			_refill_cooldown[b] = maxf(_refill_cooldown[b] - delta, 0.0)
	if _lift > 0.0:
		_lift -= delta
		_held.queue_redraw()
	if _lift_speed != null:
		# frozen through the lift; jump and dash presses wait for it, as presses during a dash do
		for b: StringName in _queued:
			if _just(b.to_lower()):
				_queued[b] += 1
		if _lift > delta / 2.0 and not _just("grab"):  # grab ends it: throw at once
			velocity = Vector2.ZERO
			gravity_scale = 0.0
			return
		velocity = _lift_speed
		_lift_speed = null
		_lift = 0.0
	var v := velocity
	if _state == State.DASH and _freeze < delta / 2.0 and _dash_time < delta / 2.0:
		v = _end_dash()
	if is_in_liquid():
		var flow := matter.direction_of(get_liquid_material())
		if flow != Vector2i.ZERO:  # a still liquid gives no buoyancy, only drag
			v -= Vector2(flow).normalized() * get_world_node().body_gravity * buoyancy * get_submerged_fraction() * delta
		v *= maxf(1.0 - water_drag * delta, 0.0)
	var dir := _walk_input()
	if dir != 0.0:
		facing = int(signf(dir))
	_no_control = maxf(_no_control - delta, 0.0)
	if _state == State.NORMAL:
		v = _run(v, dir, delta)
	var touched := touching()
	if is_on_floor() and _state == State.NORMAL:
		# air-walk follows walking off, not an action carrying the player off
		if _var_time <= 0.0 or v.dot(gravity_frame) >= 0.0:  # a crate is still floor on the tick after the jump
			_coyote = rules.coyote * coyote_step
		_remembered = touched
		if pushed or v.dot(gravity_frame) >= 0.0:  # landed, not a launch (a jump, or one resuming after a dash)
			_jumped_with = &""
			_auto_jump = false
			_directed = false
			_var_time = 0.0
			_climb = 0.0
	elif _coyote > 0.0:  # walked off: keep level, and what was underfoot still counts
		touched = touched + _remembered
		v -= gravity_frame * v.dot(gravity_frame)
	air_walking = _coyote > 0.0 and not is_on_floor()
	velocity = v
	_grace = super_grace if is_on_floor() else maxf(_grace - delta, 0.0)
	_button(&"JUMP", &"jump", jump_state, touched, delta)
	_button(&"DASH", &"dash", dash_state, touched, delta)
	_place_leaves()
	var g := 0.0
	match _state:
		State.NORMAL:
			g = _update_normal(delta)
		State.DASH:
			g = _update_dash(delta)
		State.CLIMB:
			g = _update_climb(delta)
	follow_slopes = _state == State.NORMAL  # a dash flies straight off a slope; COYOTE is for ledges only
	_corner_correction(delta)
	_floor_snap()
	_ultra()
	gravity_scale = g
	if not is_on_floor():
		_coyote = maxf(_coyote - delta, 0.0)
	if words:
		_drop_swallow = maxf(_drop_swallow - delta, 0.0)
		if _just("grab") and _drop_swallow <= 0.0:
			_grab_buffer = buffer_time
		if _grab_buffer > 0.0:
			_grab_buffer -= delta
			if not carried.is_empty() or words.nearest_word(position, grab_reach):
				_grab_buffer = 0.0
				_grab_or_release()
		_update_target()
	if not carried.is_empty():
		_held.queue_redraw()  # glow can change while carried
	_update_duck(delta)  # after grab: down + grab on the same tick sets the word down before ducking
	_grounded = is_on_floor()
	_prev_velocity = velocity
	_dash_fresh = false
	_fit_sprite()


## Turns creative mode on or off, taking the body out of physics and cell collision while on.
func _set_creative(on: bool) -> void:
	if on == creative:
		return
	creative = on
	velocity = Vector2.ZERO
	_lift = 0.0
	_lift_speed = null
	_leaves = []
	_target = []
	_held.queue_redraw()
	if on:
		_set_state(State.NORMAL)
		_dash = Vector2.ZERO; _freeze = 0.0; _dash_time = 0.0; _rise = Vector2.ZERO
		_climb = 0.0; _glide_with = &""; _jumped_with = &""; _directed = false; _no_control = 0.0
		_var_time = 0.0; _var_auto = false; _auto_jump = false; _coyote = 0.0; _remembered = []; _grace = 0.0
		_buffer = {&"JUMP": 0.0, &"DASH": 0.0}; _queued = {&"JUMP": 0, &"DASH": 0}
		_floor = false; _ceiling = false; _wall = 0; _was_on_floor = false; _submerged = 0.0; _liquid = &""
		if _system:
			_system.remove(self)
		cell_proxies = false
		paused = true
		gravity_scale = 0.0
	else:
		cell_proxies = true
		paused = false
		gravity_scale = 1.0
		forget_place()
		if _system:
			_system.add(self)


## Free flight: direction keys move in screen axes, ignoring terrain and gravity.
func _fly(delta: float) -> void:
	var dir := _held_dir()
	if dir != Vector2.ZERO:
		teleport(global_position + dir.normalized() * creative_speed * delta)
	_fit_sprite()


func _set_state(s: State) -> void:
	if s != State.CLIMB:
		_climb_with = &""
	_state = s


## Walking along the walk axis: approach run_speed in the held direction (slower in the air), and bleed
## off speed above it more gently while still pushing that way (Celeste's NormalUpdate). In zero G the
## direction keys steer gently in any direction without capping a wall jump or dash.
func _run(v: Vector2, dir: float, delta: float) -> Vector2:
	if gravity == Vector2i.ZERO:
		if _no_control > 0.0:
			return v
		var held := _held_dir()
		if held == Vector2.ZERO:
			if v.length() <= zero_g_speed:
				return v.move_toward(Vector2.ZERO, zero_g_drag * delta)
			return v
		var d := held.normalized()
		var along := v.dot(d)
		if along < zero_g_speed:
			along = move_toward(along, zero_g_speed, zero_g_accel * delta)
		var perp := (v - d * v.dot(d)).move_toward(Vector2.ZERO, zero_g_drag * delta)
		return d * along + perp
	if _no_control > 0.0 or (_directed and _fall_speed() < 0.0):
		return v
	var axis := _walk_axis()
	var s := v.dot(axis)
	if _ducking and is_on_floor():  # Celeste's DuckFriction: no walking while ducked
		return v + axis * (move_toward(s, 0.0, duck_friction * delta) - s)
	var mult := 1.0 if is_on_floor() or is_in_liquid() else air_mult
	var rate := run_reduce if absf(s) > run_speed and signf(s) == dir else run_accel
	return v + axis * (move_toward(s, dir * run_speed * run_scale, rate * mult * delta) - s)


## NORMAL's vertical: the var-jump hold, apex gravity, the fall cap (the glide's while gliding, raised by fast fall) and the
## air-walk. Returns the gravity scale for this tick (Box2D adds the gravity after it).
func _update_normal(delta: float) -> float:
	if _glide_with and ((is_on_floor() and not _grounded) or not _pressed(_glide_with)):
		_glide_with = &""
	var g := 1.0
	var held := _auto_jump or (_jumped_with != &"" and _pressed(_jumped_with))
	if is_on_ceiling():
		_var_time = 0.0  # a bumped head ends the hold, or it would pin the player to the ceiling
	if _var_time > delta / 2.0:  # half a tick: float residue would hold one tick more
		if held or _var_auto:
			velocity += gravity_frame * (minf(_fall_speed(), _var_speed) - _fall_speed())
			g = 0.0
		else:
			_var_time = 0.0
		_var_time -= delta
	if g > 0.0 and held and absf(_fall_speed()) < apex_speed:
		g = apex_gravity
	var fast := _down_held() and _fall_speed() >= max_fall - 1.0
	_max_fall = move_toward(_max_fall, fast_max_fall if fast else max_fall, fast_max_accel * delta)
	# fast fall never pushes the total past Box2D's cap, which would trim the speed across gravity too
	var across := to_frame(velocity).x
	var cap := glide_fall if _glide_with else minf(_max_fall, sqrt(maxf(MAX_SPEED * MAX_SPEED - across * across, 0.0)))
	var room := cap - _fall_speed()
	if room < 0.0:
		velocity += gravity_frame * room
	# this tick's gravity adds at most what is left below the cap
	g = minf(g, maxf(room, 0.0) / (get_world_node().body_gravity * delta))
	if _coyote > 0.0 and not is_on_floor():
		g = 0.0
	return g


## DASH: hold still through the freeze, then move at the burst velocity (a dig at dig_speed), boring (DIG)
## or crumbling what it meets. Gravity is off; _physics_process ends it.
func _update_dash(delta: float) -> float:
	if _freeze >= delta / 2.0:
		_freeze -= delta
		velocity = Vector2.ZERO
		return 0.0
	if _digging:  # the rest of the bore, every tick: powder falling into it would stop the player
		_bore(_dash * dig_speed * _dash_time)
	elif not _crumbled:
		_crumble_front()
	if not _digging:
		_dash_corner()
	velocity = _dash * dig_speed if _digging else _dash_vel
	_dash_time -= delta
	return 0.0


## The dash is over: the velocity it leaves (Celeste's DashCoroutine end). Sideways or up it carries on at
## end_dash_speed, its rise at end_dash_up_mult of that; down it keeps its speed; AutoJump starts. A dig, or
## any dash in zero G, stops. A paused rise, or a jump queued behind the dash, resumes on top, holding its
## full height unless the button is still held.
func _end_dash() -> Vector2:
	if not _digging and not _crumbled:  # a wall met on the last tick still crumbles, once
		_crumble_front()
	_set_state(State.NORMAL)
	var end := Vector2.ZERO
	if gravity != Vector2i.ZERO and not _digging:
		var f := to_frame(_dash)
		if f.y <= 0.0:
			f *= end_dash_speed
			if f.y < 0.0:
				f.y *= end_dash_up_mult
			end = to_world(f)
		else:
			end = _dash_vel  # a corner slip just before the end must not stop the fall
		_auto_jump = true
	if _rise != Vector2.ZERO:
		_var_auto = not (_jumped_with and _pressed(_jumped_with))
	_dash = Vector2.ZERO
	return end + _rise


## CLIMB: move with the held direction along the surface, gravity off, until the time runs out, the button
## is let go or the surface is lost.
func _update_climb(delta: float) -> float:
	if _climb <= 0.0 or not _pressed(_climb_with) or not _beside_surface():
		_set_state(State.NORMAL)
		return _update_normal(delta)
	_climb -= delta
	velocity = _held_dir() * climb_speed
	return 0.0


## Speed along gravity: negative while rising.
func _fall_speed() -> float:
	return velocity.dot(gravity_frame)


## Refills one button, then runs a press (just now, or buffered) if it has a charge: every action of
## the button runs, and one charge is spent if at least one of them started.
func _button(name: StringName, input: StringName, state: ButtonState, touched: Array[StringName], delta: float) -> void:
	var b := rules.button(name)
	if state.just_fired and is_on_floor() and _fall_speed() < 0.0:
		# taking off: a loose body's contact is one tick old (Box2D finds it before the step), so it is no GROUND
		touched = touched.filter(func(n: StringName) -> bool: return n != &"GROUND")
	state.just_fired = false
	var liquid_blocks: bool = (get_submerged_fraction() >= swim_depth and b.has_need
		and b.actions.has(&"JUMP") and not (NOUNS.get(get_liquid_material()) in b.need))
	if liquid_blocks:
		state.charges = 0
	elif _refill_cooldown[name] <= 0.0 and not (_state == State.CLIMB and is_on_floor() and b.actions.has(&"CLIMB")):
		state.refill(b, touched)  # not while climbing off the floor: that climb's charge is already spent
	var pressed := _just(input)
	if _state == State.DASH and (b.actions.has(&"DASH") or b.actions.has(&"DIG")):
		# a dash pressed during a dash waits, unbuffered, and fires once it ends: mashing chains every
		# charge left, none lost
		if pressed:
			_queued[name] = mini(_queued[name] + 1, state.charges)
		return
	if pressed:
		if _buffer[name] > 0.0:
			_buffer[name] = buffer_time  # already waiting for a charge: the new press only refreshes it
		else:
			_queued[name] += 1
	if _queued[name] > 0 and _buffer[name] <= 0.0:
		_queued[name] -= 1
		_queued[name] = mini(_queued[name], maxi(state.charges - 1, 0))  # never more than can still fire
		_buffer[name] = buffer_time
	if _buffer[name] <= 0.0:
		return
	if state.charges == 0 or (_dash_cooldown > 0.0 and b.actions.has(&"DASH")):
		_buffer[name] -= delta
		return
	_buffer[name] = 0.0
	var started := false
	for a in b.actions:
		started = _act(a, b, input) or started
	if started:
		state.fire()
		state.just_fired = true
		_coyote = 0.0
		_remembered = []


## Runs one action of a press; true if it started.
func _act(action: StringName, b: ButtonRules, input: StringName) -> bool:
	match action:
		&"JUMP":
			return _jump(b, input)
		&"DASH":
			_dash_cooldown = dash_cooldown
			_refill_cooldown[StringName(String(input).to_upper())] = dash_refill_cooldown
			_start_dash(_dash_aim(b), false)
			return true
		&"DIG":
			_start_dash(_aim(b), true)
			return true
		&"CLIMB":
			if not _beside_surface():
				return false
			# A press adds climb_time up to one per charge spent, over every button with CLIMB; it never cuts the climb.
			var spent := 1  # this press, not yet fired
			for other: StringName in [&"JUMP", &"DASH"]:
				var r := rules.button(other)
				if r.actions.has(&"CLIMB"):
					spent += r.charges - (jump_state if other == &"JUMP" else dash_state).charges
			_climb = maxf(_climb, minf(_climb + climb_time, spent * climb_time))
			_climb_with = input
			if _state == State.NORMAL:
				_state = State.CLIMB
			return true
		&"GLIDE":
			_glide_with = input
			return true
		&"BLINK":
			return _blink(_aim(b))
	return false


## A jump goes away from the floor; in zero G away from the surface touched (false, charge kept, when
## none is). In liquid, jumping is blocked unless the button NEED names that liquid (or it has no NEED).
func _jump(b: ButtonRules, input: StringName) -> bool:
	if (get_submerged_fraction() >= swim_depth and b.has_need
			and not (NOUNS.get(get_liquid_material()) in b.need)):
		return false
	var away := -gravity_frame
	if b.direction == Vector2.ZERO and gravity == Vector2i.ZERO:
		away = -_touched_side()
		if away == Vector2.ZERO:
			return false
	_dash_attack = 0.0  # Celeste's jumps end the dash attack, and with it the floor snap
	if (_state == State.DASH and not _digging and b.direction == Vector2.ZERO and gravity != Vector2i.ZERO
			and not _dash_fresh and (_super() or _wallbounce())):
		_jumped_with = input
		_directed = false
		_var_speed = velocity.dot(gravity_frame)
		_var_auto = false
		_auto_jump = false
		_grace = 0.0
		return true
	_jumped_with = input
	_directed = b.direction != Vector2.ZERO
	var jv: Vector2
	if _directed:
		jv = to_world(b.direction) * directed_jump_speed
		_no_control = directed_no_control
	else:
		jv = away * jump_speed
	_var_time = 0.0 if gravity == Vector2i.ZERO else directed_var_time if _directed else var_jump_time
	_var_speed = jv.dot(gravity_frame)
	_var_auto = false
	_auto_jump = false
	if _state == State.DASH:  # the dash owns velocity; the jump starts when it ends
		_rise = jv
		return true
	if _state == State.CLIMB:
		_set_state(State.NORMAL)
	# Celeste keeps the run speed through a jump; the launch replaces only the part along the jump
	var keep := velocity - gravity_frame * velocity.dot(gravity_frame) if not _directed and gravity != Vector2i.ZERO else Vector2.ZERO
	velocity = keep + jv
	return true


## Celeste's SuperJump, from a sideways dash on the floor or within super grace (needing room to stand, as
## CanUnDuck); a hyper when ducked. True if it fired; the dash is over.
func _super() -> bool:
	if to_frame(_dash).y != 0.0 or not (is_on_floor() or _grace > 0.0) or (_ducking and not _can_stand()):
		return false
	var side := _walk_axis() * facing * super_jump_h
	var up := -gravity_frame * jump_speed
	if _ducking:
		side *= duck_super_x
		up *= duck_super_y
		_unduck()
	velocity = side + up
	_var_time = var_jump_time
	_leave_dash()
	return true


## Celeste's SuperWallJump, from a straight-up dash beside a wall (the right one first, as Celeste checks).
## True if it fired; the dash is over.
func _wallbounce() -> bool:
	if to_frame(_dash) != Vector2(0, -1):
		return false
	var world := get_world_node()
	for side: float in [1.0, -1.0]:
		var at := global_position + to_world(Vector2(wall_jump_check * side, 0))
		if world.probe_boxes([at], [Vector2(body_size)], BLOCKS)[0] == 1:
			velocity = to_world(Vector2(-side * super_wall_jump_h, -super_wall_jump_speed))
			_var_time = super_wall_var_time
			_leave_dash()
			return true
	return false


## Celeste's dash corner correction (OnCollideH, OnCollideV), on a burst tick. Sideways and blocked where this
## tick's move ends (Celeste corrects mid-move; a tick later would stall a tick): on the floor where the duck
## box fits there, duck under; else shift 1..DASH_CORNER cells along gravity (down first) to where it and the
## move's end are clear. Down onto a floor, for a dash not started on one:
## shift 1..DASH_CORNER cells sideways (the side it leans first) to clear air with no floor under it.
func _dash_corner() -> void:
	var world := get_world_node()
	var size := Vector2(body_size)
	var f := to_frame(_dash_vel)
	var at := global_position
	var centres := PackedVector2Array()
	if f.y == 0.0 and f.x != 0.0:
		var ahead := to_world(Vector2(f.x * get_physics_process_delta_time(), 0))
		if world.probe_boxes([at + ahead], [size], BLOCKS)[0] == 0:
			return
		var duck_at := at + gravity_frame * DUCK_DROP + ahead
		if (is_on_floor() and not _ducking
				and world.probe_boxes([duck_at], [Vector2(_turned(DUCK_SIZE))], BLOCKS)[0] == 0):
			_duck()
			return
		for i in range(1, dash_corner + 1):
			for s: float in [1.0, -1.0]:
				var o := gravity_frame * i * s
				centres.append_array([at + o, at + o + ahead])
	elif f.y > 0.0 and not _dash_on_floor:
		if world.probe_boxes([at + gravity_frame], [size], BLOCKS)[0] == 0:
			return
		var sides: Array[float] = []
		if f.x <= 0.0:
			sides.append(-1.0)
		if f.x >= 0.0:
			sides.append(1.0)
		for s in sides:
			for i in range(1, dash_corner + 1):
				var o := to_world(Vector2(i * s, 0))
				centres.append_array([at + o, at + o + gravity_frame])
	if centres.is_empty():
		return
	var sizes := PackedVector2Array()
	sizes.resize(centres.size())
	sizes.fill(size)
	var blocked := world.probe_boxes(centres, sizes, BLOCKS)
	for k in range(0, blocked.size(), 2):
		if blocked[k] == 0 and blocked[k + 1] == 0:
			teleport(centres[k] if f.y == 0.0 else centres[k + 1])
			return


## Celeste's dash floor snap: within the dash-attack window after a sideways dash, in the air and not rising,
## a floor within dash_floor_snap cells pulls the player down onto it.
func _floor_snap() -> void:
	if (_dash_attack <= 0.0 or _digging or gravity == Vector2i.ZERO or is_on_floor() or _fall_speed() < 0.0
			or to_frame(_last_dash).y != 0.0):
		return
	var centres := PackedVector2Array()
	for k in range(1, dash_floor_snap + 2):
		centres.append(global_position + gravity_frame * k)
	var sizes := PackedVector2Array()
	sizes.resize(centres.size())
	sizes.fill(Vector2(body_size))
	var blocked := get_world_node().probe_boxes(centres, sizes, BLOCKS)
	for k in dash_floor_snap:
		if blocked[k] == 0 and blocked[k + 1] == 1:
			teleport(centres[k])
			return


## Ends the running dash for a super or wallbounce: none of _end_dash's carry, and no paused rise resumes.
func _leave_dash() -> void:
	_set_state(State.NORMAL)
	_dash = Vector2.ZERO
	_rise = Vector2.ZERO


## The side of the 1-cell ring around the hitbox a solid, powder or body touches, as a world direction;
## the last floor side first. ZERO when none.
func _touched_side() -> Vector2:
	var g := gravity_frame
	var dirs: Array[Vector2] = [g, -g, g.orthogonal(), -g.orthogonal()]
	var size := Vector2(body_size)
	var world := get_world_node()
	var blocked := world.probe_boxes(dirs.map(func(d: Vector2) -> Vector2: return global_position + d),
			[size, size, size, size], BLOCKS)
	var contacts: int = world.body_contacts([self])[0]
	for i in dirs.size():
		if blocked[i] == 1 or contacts & CharacterSystem.SIDE_DIRS.find_key(Vector2i(dirs[i])) != 0:
			return dirs[i]
	return Vector2.ZERO


## Dig and blink direction in world axes: the rule's (gravity frame), else the held one (screen),
## else facing; then the dominant axis, ties horizontal.
func _aim(b: ButtonRules) -> Vector2:
	if b.direction != Vector2.ZERO:
		return to_world(_dominant(b.direction))
	var d := _held_dir()
	if d == Vector2.ZERO:
		d = _walk_axis() * facing
	return _dominant(d)


## Celeste's dash slide on landing (OnCollideV), the ultra: landing while the last dash pointed down-diagonal,
## during it or after, goes dash_slide_mult faster sideways and ducks. The last dash turns sideways, so once;
## landed mid-dash, the dash's end then leaves a sideways end_dash_speed.
func _ultra() -> void:
	var f := to_frame(_last_dash)
	if (gravity == Vector2i.ZERO or _digging or not is_on_floor() or _grounded or f.x == 0.0 or f.y <= 0.0
			or to_frame(_prev_velocity).y <= 0.0):
		return
	_last_dash = to_world(Vector2(signf(f.x), 0))
	velocity = to_world(Vector2(to_frame(velocity).x * dash_slide_mult, 0))
	if _state == State.DASH:
		_dash = _last_dash
		_dash_vel = to_world(Vector2(to_frame(_dash_vel).x * dash_slide_mult, 0))
		velocity = _dash_vel
	_duck()


## Starts a duck: the hitbox shrinks, feet kept.
func _duck() -> void:
	if _ducking:
		return
	hitbox_size = DUCK_SIZE
	teleport(global_position + gravity_frame * DUCK_DROP)
	_ducking = true


## Whether the standing box fits at the player's standing centre moved by `offset` (Celeste's CanUnDuck).
## Unlike _fit it never moves the player.
func _can_stand(offset := Vector2.ZERO) -> bool:
	var world := get_world_node()
	var at := global_position + offset - gravity_frame * DUCK_DROP
	return world == null or world.probe_boxes([at], [Vector2(_turned(STAND_SIZE))], BLOCKS)[0] == 0


## Stands up if the standing box fits; true if it did.
func _unduck() -> bool:
	if not _can_stand():
		return false
	hitbox_size = STAND_SIZE
	teleport(global_position - gravity_frame * DUCK_DROP)
	_ducking = false
	return true


## Celeste's ducking rules (NormalUpdate, Update): holding down on the floor ducks; letting go stands up where
## there is room, and stuck and still it slides out towards room; falling in the air stands up.
func _update_duck(delta: float) -> void:
	var down := _down_held()
	if not down:
		_duck_blocked = false
	if not _ducking:
		# carrying, only straight down ducks (and drops): down-diagonal stays a throw
		var straight := carried.is_empty() or _held_dir() == Vector2(floor_dir)
		if (down and straight and _state == State.NORMAL and is_on_floor() and _fall_speed() >= 0.0
				and _lift <= 0.0 and not _duck_blocked):
			if not carried.is_empty():  # Celeste's Drop: only this duck, not a dash slide's or an ultra's
				if _set_down():
					_drop_swallow = buffer_time
			_duck()
		return
	if is_on_floor() and gravity != Vector2i.ZERO:
		if _state != State.NORMAL or down or _unduck() or absf(to_frame(velocity).x) > 0.01:
			return
		var across := gravity_frame.orthogonal()
		for i in range(duck_correct, 0, -1):
			for side: float in [1.0, -1.0]:
				if _can_stand(across * i * side):
					teleport(global_position + across * side * duck_correct_slide * delta)
					return
	elif gravity == Vector2i.ZERO or _fall_speed() > 0.0:
		_unduck()


## Sets the carried piece down beside the player, on the facing side; false if it stays in hand.
func _set_down() -> bool:
	var side := _walk_axis() * facing
	return _release(position + side * _flush(side), Vector2.ZERO)


## Lets go of the carried piece at `at`, or at the nearest place it can be moved to from here; false, still in
## hand, when there is none. `apart`: only clear of the player, and never thrown at them.
func _release(at: Vector2, v: Vector2, apart := false) -> bool:
	if _refused_at == Engine.get_physics_frames():  # down + grab asks twice in one tick
		return false
	var crates: Array[Rect2i] = []
	if objects:
		for c in objects.crates():
			if c.body_collision:
				crates.append(c.rect())
	if not words.release(carried, at, v, Rect2(position - Vector2(body_size) / 2.0, body_size), crates, apart):
		_refused_at = Engine.get_physics_frames()
		return false
	words.let_through(carried, self)
	carried = []
	_held.queue_redraw()
	return true


## Dash direction in world axes, in 8 directions (Celeste): the rule's (gravity frame), else the held one
## (screen), else facing.
func _dash_aim(b: ButtonRules) -> Vector2:
	if b.direction != Vector2.ZERO:
		return to_world(b.direction)
	var d := _held_dir()
	return d.normalized() if d != Vector2.ZERO else _walk_axis() * facing


static func _dominant(d: Vector2) -> Vector2:
	return Vector2(signf(d.x), 0) if absf(d.x) >= absf(d.y) else Vector2(0, signf(d.y))


## Starts a dash (or a dig) along world `d`. Falling and drift stop; a rise against gravity is paused and
## resumes when the dash ends, as does the rest of its var-jump hold (DASH doesn't count it down).
func _start_dash(d: Vector2, dig: bool) -> void:
	if _state != State.DASH:
		_rise = gravity_frame * minf((velocity - d * velocity.dot(d)).dot(gravity_frame), 0.0)
	_before_dash = velocity
	_dash_fresh = true
	_dash_on_floor = is_on_floor()
	_set_state(State.DASH)
	_dash = d
	_freeze = dash_freeze
	_dash_time = dig_time if dig else dash_time
	_digging = dig
	_crumbled = false
	if not dig:
		_last_dash = d
		_begin_burst()


## Sets up the dash's burst (Celeste's DashCoroutine start; the player holds still through the freeze, so
## this runs when the dash starts): dash_speed along it, keeping a faster speed across gravity that already
## went its way (beforeDashSpeed), and facing its sideways part.
func _begin_burst() -> void:
	var v := to_frame(_dash * dash_speed)
	var before := to_frame(_before_dash).x
	if signf(before) == signf(v.x) and absf(before) > absf(v.x):
		v.x = before
	var f := to_frame(_dash)
	if is_on_floor() and f.x != 0.0 and f.y > 0.0:  # Celeste's dash slide: sideways, faster, ducked
		_dash = to_world(Vector2(signf(f.x), 0))
		_last_dash = _dash
		v = Vector2(v.x * dash_slide_mult, 0)
		_duck()
	_dash_vel = to_world(v)
	_dash_attack = dash_attack_time
	var side := to_frame(_dash).x
	if side != 0.0:
		facing = int(signf(to_world(Vector2(side, 0)).dot(_walk_axis())))


## Clears the cells the rules let DIG bore (powder and ice, WEAK matter) in the box the hitbox sweeps
## along `offset`. A cleared cell whose matter HAS products is queued to fill with one once it is clear
## of the hitbox.
func _bore(offset: Vector2) -> void:
	var world := get_world_node()
	var powder := {}
	for m: PixelMaterial in world.material_set.materials:
		powder[m.get_material_name()] = m.material_class == PixelMaterial.CLASS_POWDER
	# ducked, it still bores the standing box (feet on the same floor), so the tunnel can be walked out of
	var size := Vector2(_turned(STAND_SIZE)) if _ducking else Vector2(body_size)
	var at := global_position - gravity_frame * DUCK_DROP if _ducking else global_position
	var box := Rect2(at - size / 2.0, size).merge(Rect2(at + offset - size / 2.0, size))
	box = box.grow(-0.01)  # float drift over the burst's ticks must not reach a cell past the end
	for y in range(floori(box.position.y), ceili(box.end.y)):
		for x in range(floori(box.position.x), ceili(box.end.x)):
			var cell := Vector2i(x, y)
			var material := world.get_material_at(cell)
			if not matter.diggable(material, powder.get(material, false)):
				continue
			world.set_cell(cell, &"air")
			var leaves := matter.leaves_of(material)
			if not leaves.is_empty():
				_leaves.append([cell, leaves[hash(cell) % leaves.size()]])


## Places the queued bore products on the cells the player has left: wholly behind the hitbox's
## trailing edge along the running dash (any clear cell once it is over), where nothing else has moved in.
func _place_leaves() -> void:
	var world := get_world_node()
	var size := Vector2(body_size)
	var box := Rect2(global_position - size / 2.0, size)
	var d := _dash.normalized()
	var trailing := global_position.dot(d) - absf(d.dot(size)) / 2.0
	var kept := []
	for entry: Array in _leaves:
		var cell: Vector2i = entry[0]
		var passed := true if d == Vector2.ZERO else (Vector2(cell) + Vector2(0.5, 0.5)).dot(d) + 0.5 <= trailing
		if not passed or Rect2(Vector2(cell), Vector2.ONE).intersects(box):
			kept.append(entry)
		elif world.get_material_at(cell) == &"air":
			world.set_cell(cell, entry[1])
	_leaves = kept


## The first tick the running dash is blocked: one crumble of the WEAK matter at its front.
func _crumble_front() -> void:
	var world := get_world_node()
	var d := _dash.normalized()
	if world.probe_boxes([global_position + d], [Vector2(body_size)], BLOCKS)[0] == 0:
		return
	_crumbled = true
	world.crumble(Vector2i((global_position + d * (absf(d.dot(Vector2(body_size))) / 2.0 + 1.0)).floor()), crumble_radius)


## A solid or powder cell in the 1-cell ring beside or above the hitbox (below too when airborne),
## or a non-supporting body touching it. Ruling 10: the floor you stand on is not a climb surface.
func _beside_surface() -> bool:
	var world := get_world_node()
	var size := Vector2(body_size)
	var centres := []
	var sizes := []
	var sides := 0
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		if d == gravity_frame and is_on_floor():
			continue
		centres.append(global_position + d)
		sizes.append(size)
		sides |= CharacterSystem.SIDE_DIRS.find_key(Vector2i(d))
	return (world.probe_boxes(centres, sizes, BLOCKS).has(1)
			or (world.body_contacts([self])[0] & sides) != 0)


## Teleports blink_len along world `d` unless the centre line crosses any bedrock or more than blink_through
## cells that aren't air or that a crate covers, a grate (one-way ones too) is anywhere across the box's path,
## or the landing box is blocked, by a crate too; false (charge kept) when refused.
func _blink(d: Vector2) -> bool:
	var world := get_world_node()
	var through := 0
	var crates := objects.crates().map(func(c: Crate) -> Rect2: return Rect2(c.rect())) if objects else []
	for i in range(1, int(blink_len) + 1):
		var cell := Vector2i((global_position + d * i).floor())
		var m := world.get_material_at(cell)
		if m.begins_with("bedrock"):
			return false
		if m != &"air" or crates.any(func(r: Rect2) -> bool: return r.has_point(cell)):
			through += 1
	var target := global_position + d * blink_len
	# grates are bodies' walls, not cells; `d` is one of the four directions, so the box sweeps a rectangle
	var box := Rect2(global_position - Vector2(body_size) / 2.0, body_size)
	var swept := box.merge(Rect2(box.position + d * blink_len, box.size)).grow(-0.5)  # it rests a hair into a floor
	if objects and objects.grates().any(func(g: Rect2i) -> bool: return swept.intersects(Rect2(g))):
		return false
	# the probe doesn't see crates, and one landed in would push the player out on either side
	var landing := Rect2(box.position + d * blink_len, box.size).grow(-0.5)
	if crates.any(func(r: Rect2) -> bool: return r.intersects(landing)):
		return false
	if through > blink_through or world.probe_boxes([target], [Vector2(body_size)], BLOCKS)[0] == 1:
		return false
	teleport(target)
	return true


## A dash or dig knocks loose the word it runs into.
func _on_hit(other: Object, _point: Vector2, _normal: Vector2, _speed: float) -> void:
	if _state == State.DASH and other is Word and words:
		words.knock(other)
	if _state == State.DASH and other is Crate and objects:
		objects.break_crate(other)


## Rising into a ceiling that blocks only the outer corner_reach cells of the head: slide out sideways.
func _corner_correction(delta: float) -> void:
	var world := get_world_node()
	if _fall_speed() >= 0.0 or world == null:
		return
	var size := Vector2(body_size)
	var rise := gravity_frame * _fall_speed() * delta
	var across := gravity_frame.orthogonal()
	if world.probe_boxes([global_position + rise], [size], BLOCKS)[0] == 0:
		return
	var centres := PackedVector2Array()
	var sizes := PackedVector2Array()
	for s in range(1, corner_reach + 1):
		for side: float in [-s, s]:
			centres.append_array([global_position + across * side, global_position + across * side + rise])
			sizes.append_array([size, size])
	var blocked := world.probe_boxes(centres, sizes, BLOCKS)
	for i in range(0, blocked.size(), 2):
		if blocked[i] == 0 and blocked[i + 1] == 0:
			teleport(centres[i])
			return


## Towards the floor held: grab takes one word, not its group.
func _down_held() -> bool:
	return _held_dir().dot(gravity_frame) > 0.0


func _grab_or_release() -> void:
	if carried.is_empty():
		var w := words.nearest_word(position, grab_reach)
		if w:
			_lift_from = w.global_position - global_position
			carried = words.grab(w, not _down_held())
			if _ducking:  # down + grab is made ducked: the pickup stands up, and holding down doesn't re-duck
				_unduck()
				_duck_blocked = true
			_layout = words.piece_layout(carried)
			_lift = lift_time
			if _state == State.NORMAL:
				_lift_speed = velocity
				velocity = Vector2.ZERO
				gravity_scale = 0.0
			_target = []
			_held.queue_redraw()
		return
	var held := _held_dir()
	if held == Vector2(floor_dir) and is_on_floor():  # only towards the floor: set it down beside
		_set_down()
		return
	# the held screen direction, shaped in the gravity frame
	var aim := to_frame(held if held != Vector2.ZERO else _walk_axis() * facing)
	if aim.y == 0.0:  # neutral or sideways: set it down beside, never thrown
		if held != Vector2.ZERO:
			facing = int(signf(aim.x))
		_set_down()
		return
	if aim.y < 0.0:  # up, up-left or up-right: straight away from the floor
		aim = Vector2(0.0, -1.0)
	# the word joins the world a tick later: with the player's rise till then it still leaves from over their head
	var at := position + _carry_offset() + gravity_frame * minf(_fall_speed(), 0.0) * get_physics_process_delta_time()
	# a word thrown down starts below the feet, not above the head (and
	# beside them on the floor, where release moves it out of the ground)
	if aim.y > 0.0:
		var side := to_world(Vector2(signf(aim.x), 0))
		at = position + gravity_frame * _flush(gravity_frame) + side * _flush(side)
	# down, it goes beside the player or lies there: what is thrown at them would fly through them
	_release(at, to_world(aim.normalized()) * throw_speed, aim.y > 0.0)


## How far from the player's centre a word's centre sits flush against the hitbox along world axis `d`
## (words never turn, the hitbox does).
func _flush(d: Vector2) -> float:
	return absf(d.dot(Vector2(body_size))) / 2.0 + absf(d.dot(Vector2(Word.SIZE))) / 2.0


## Where the carried piece's first word rides, from the player's centre: above the head (away from the
## floor), with the piece's nearest edge on the hitbox's, so a throw never starts inside the player.
func _carry_offset() -> Vector2:
	var up := -gravity_frame
	var reach := 0.0  # how far the piece extends back towards the player from its first word
	for o: Vector2 in _layout.values():
		reach = maxf(reach, -o.dot(up))
	return up * (_flush(up) + reach)


## The tiles grab would take: the nearest word in reach with its group (unless anchored), or alone while
## towards the floor is held. None while carrying.
func _update_target() -> void:
	var target: Array[Node2D] = []
	var w := words.nearest_word(position, grab_reach) if carried.is_empty() else null
	if w:
		target.append(w)
		var group := words.group_of(w)
		if not _down_held() and not words.is_fixed_group(group):
			for t: Node2D in group:
				if t != w:
					target.append(t)
	if target != _target or not target.is_empty():  # redrawn every tick in reach: the words move
		_target = target
		_held.queue_redraw()


func _draw_held() -> void:
	for t in _target:
		var rect := Rect2(t.global_position - global_position - Vector2(Word.SIZE) / 2.0, Word.SIZE)
		_held.draw_rect(rect.grow(2.0), target_outline, false, 1.0)
	var at := _carry_offset()
	if _lift > 0.0:  # swinging up from where it lay
		at = _lift_from.lerp(at, ease(1.0 - _lift / lift_time, -3.0))
	for w: Word in carried:
		w.draw_on(_held, at + _layout[w], w.glowing)
