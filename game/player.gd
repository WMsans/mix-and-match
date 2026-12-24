class_name Player
extends PixelCharacter
## The player: walks, carries and throws words, and fires its two buttons by the rules on the floor.
## It stands on the side the GRAVITY sentences pull it to; with none it floats (zero G). Direction keys
## and throws are screen directions; rule directions (DASH IS UP) are in the gravity frame.

const RUN_SPEED := 480.0
const JUMP_SPEED := 960.0  # sqrt(2 * 6400 * 72): a 72-cell rise under the world's gravity
## A directed jump rises with gravity scaled by this: 960² / (2 · 100 · 6400), so JUMP IS UP rises 100 cells.
const DIRECTED_GRAVITY := 0.72
## A directed jump ignores horizontal input this long, and at least until its apex, so a launch carries.
const DIRECTED_NO_CONTROL := 0.15
## Seconds of coyote time per COYOTE count.
const COYOTE_STEP := 0.1
## A press without charges waits this long for one.
const BUFFER := 0.1
## Holding the jump button near the apex (speed along gravity under APEX_SPEED) scales gravity by APEX_GRAVITY.
const APEX_SPEED := 120.0
const APEX_GRAVITY := 0.5
## A rising head clipping a ceiling's corner by up to this many cells slides past it.
const CORNER := 4
## Submerged in a flowing liquid, the push against its flow, in body gravities at full submersion.
const BUOYANCY := 1.4
## Submerged at all, velocity is damped by this, per second.
const WATER_DRAG := 4.0
const BLOCKS := PixelWorld.RAY_SOLID | PixelWorld.RAY_POWDER
## Material -> the matter noun a NEEDS sentence names.
const NOUNS := {&"water": &"WATER", &"ice": &"ICE", &"sand": &"SAND", &"rock": &"ROCK", &"wood": &"WOOD", &"lava": &"LAVA"}
const GRAB_REACH := 16.0
## 45 degrees under gravity 6400 reaches about 140 cells; Box2D caps body speed at 960.
const THROW_SPEED := 946.0
## Up-diagonal throws leave this far above horizontal (70 degrees).
const UP_DIAGONAL := deg_to_rad(70.0)
## A dash or dig moves this fast; Box2D's cap.
const DASH_SPEED := 960.0
const DASH_LEN := 32.0
const DIG_LEN := 32.0
const CLIMB_SPEED := 240.0
## Seconds of climbing each CLIMB press adds.
const CLIMB_TIME := 1.0
## Gliding caps the speed along gravity at this: 3:1 at run speed.
const GLIDE_FALL := 160.0
const BLINK_LEN := 48.0
## A blink passes through at most this many non-air cells on its centre line, and never bedrock.
const BLINK_THROUGH := 16

## Follows the player; main.gd sets its limits to the world bounds.
var camera := Camera2D.new()
var words: WordSystem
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
## Coyote time left; it starts after leaving standing support without firing.
var _coyote := 0.0
## What touching() said while standing, counted as touched during coyote time.
var _remembered: Array[StringName] = []
## The input action of the jump in the air (for apex gravity), &"" when none.
var _jumped_with := &""
var _directed := false
var _no_control := 0.0
## The running dash or dig: its velocity (ZERO when none), the seconds it has left, whether it
## digs, and the rise against gravity it suspended.
var _dash := Vector2.ZERO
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
var _held := Node2D.new()
var _layout := {}
var _sprite := ColorRect.new()


func _init() -> void:
	super()
	_sprite.color = Color(0.3, 0.6, 1.0)
	_fit_sprite()
	add_child(_sprite)
	add_child(camera)
	_held.draw.connect(_draw_held)
	add_child(_held)
	hit.connect(_on_hit)


## Takes the rules and the gravity they give: the floor is gravity's vertical part, else its horizontal.
func set_rules(table: RuleTable) -> void:
	rules = table
	matter = MatterRules.build(table)
	gravity = matter.gravity
	floor_dir = Vector2i(0, gravity.y) if gravity.y != 0 else Vector2i(gravity.x, 0)
	gravity_direction = Vector2(gravity).normalized()
	_fit_sprite()


func _fit_sprite() -> void:
	_sprite.size = Vector2(body_size)
	_sprite.position = -_sprite.size / 2.0  # position is the box centre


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


## The walking keys along _walk_axis.
func _walk_input() -> float:
	if gravity_frame.x == 0.0:
		return Input.get_axis("move_left", "move_right")
	return Input.get_axis("move_up", "move_down")


## The held direction keys, in screen axes.
func _held_dir() -> Vector2:
	return Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))


## The refill conditions touched now: GROUND, WALL (pushing into one, or a solid cell in a side column
## of the 1-cell ring around the hitbox) and the matter in or on that ring.
func touching() -> Array[StringName]:
	var out: Array[StringName] = []
	var world := get_world_node()
	# Ruling 17: zero G has no floor, so any surface touched is GROUND
	if is_on_floor() or (world and gravity == Vector2i.ZERO and _touched_side() != Vector2.ZERO):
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
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1, 1 if y == lo.y or y == hi.y else hi.x - lo.x):
			nouns.append(NOUNS.get(world.get_material_at(Vector2i(x, y))))
	for n in nouns:
		if n and not n in out:
			out.append(n)
	return out


func _physics_process(delta: float) -> void:
	var v := velocity
	if _dash != Vector2.ZERO and _dash_time < delta / 2.0:  # done: the burst stops, a rise resumes
		if not _digging and not _crumbled:  # a wall met on the last tick still crumbles, once
			_crumble_front()
		v = _rise
		_dash = Vector2.ZERO
	if is_in_liquid():
		var flow := matter.direction_of(get_liquid_material())
		if flow != Vector2i.ZERO:  # a still liquid gives no buoyancy, only drag
			v -= Vector2(flow).normalized() * get_world_node().body_gravity * BUOYANCY * get_submerged_fraction() * delta
		v *= maxf(1.0 - WATER_DRAG * delta, 0.0)
	var dir := _walk_input()
	if dir != 0.0:
		facing = int(signf(dir))
	_no_control = maxf(_no_control - delta, 0.0)
	# zero G: no walking and no air control, so nothing slows a drift either
	if gravity != Vector2i.ZERO and _no_control == 0.0 and not (_directed and _fall_speed() < 0.0):
		var run := RUN_SPEED
		var fall := v.dot(gravity_frame)
		if _jumped_with and not _directed and fall < 0.0:
			# Box2D caps total speed at 960; leave room for the rising jump so it keeps its 72 cells
			run = minf(run, sqrt(maxf(JUMP_SPEED * JUMP_SPEED - fall * fall, 0.0)))
		if gravity_frame.x == 0.0:
			v.x = dir * run
		else:
			v.y = dir * run
	var touched := touching()
	if is_on_floor():
		# air-walk follows walking off, not an action carrying the player off
		_coyote = 0.0 if _dash != Vector2.ZERO or _climb_with else rules.coyote * COYOTE_STEP
		_remembered = touched
		_jumped_with = &""
		_directed = false
	elif _coyote > 0.0:  # walked off: keep level, and what was underfoot still counts
		touched = touched + _remembered
		v -= gravity_frame * v.dot(gravity_frame)
	velocity = v
	_button(&"JUMP", &"jump", jump_state, touched, delta)
	_button(&"DASH", &"dash", dash_state, touched, delta)
	var g := _moves(delta)
	_corner_correction(delta)
	if _coyote > 0.0 and not is_on_floor():
		g = 0.0
	if _directed and _fall_speed() < 0.0:
		g *= DIRECTED_GRAVITY
	if not _directed and _jumped_with and Input.is_action_pressed(_jumped_with) and absf(_fall_speed()) < APEX_SPEED:
		g *= APEX_GRAVITY
	gravity_scale = g
	if not is_on_floor():
		_coyote = maxf(_coyote - delta, 0.0)
	if words and Input.is_action_just_pressed("grab"):
		_grab_or_release(dir)
	if not carried.is_empty():
		_held.queue_redraw()  # glow can change while carried
	_grounded = is_on_floor()


## Speed along gravity: negative while rising.
func _fall_speed() -> float:
	return velocity.dot(gravity_frame)


## Refills one button, then runs a press (just now, or buffered) if it has a charge: every action of
## the button runs, and one charge is spent if at least one of them started.
func _button(name: StringName, input: StringName, state: ButtonState, touched: Array[StringName], delta: float) -> void:
	var b := rules.button(name)
	state.refill(b, touched)
	if Input.is_action_just_pressed(input):
		_buffer[name] = BUFFER
	if _buffer[name] <= 0.0:
		return
	if state.charges == 0:
		_buffer[name] -= delta
		return
	_buffer[name] = 0.0
	var started := false
	for a in b.actions:
		started = _act(a, b, input) or started
	if started:
		state.fire()
		_coyote = 0.0
		_remembered = []


## Runs one action of a press; true if it started.
func _act(action: StringName, b: ButtonRules, input: StringName) -> bool:
	match action:
		&"JUMP":
			return _jump(b, input)
		&"DASH":
			_burst(_aim(b), DASH_LEN)
			return true
		&"DIG":
			_burst(_aim(b), DIG_LEN)
			_digging = true
			return true
		&"CLIMB":
			if not _beside_surface():
				return false
			_climb += CLIMB_TIME
			_climb_with = input
			return true
		&"GLIDE":
			_glide_with = input
			return true
		&"BLINK":
			return _blink(_aim(b))
	return false


## A jump goes away from the floor; in zero G away from the surface touched (false, charge kept, when
## none is).
func _jump(b: ButtonRules, input: StringName) -> bool:
	var away := -gravity_frame
	if b.direction == Vector2.ZERO and gravity == Vector2i.ZERO:
		away = -_touched_side()
		if away == Vector2.ZERO:
			return false
	_jumped_with = input
	_directed = b.direction != Vector2.ZERO
	var jv: Vector2
	if _directed:
		jv = to_world(b.direction) * JUMP_SPEED
		_no_control = DIRECTED_NO_CONTROL
	else:
		# zero horizontal at launch: the rise uses Box2D's full 960 speed cap, and air control
		# returns up to RUN_SPEED as the rise slows
		jv = away * JUMP_SPEED
	if _dash != Vector2.ZERO:  # the dash still owns velocity this tick; the jump starts when it ends
		_rise = jv
	else:
		velocity = jv
	return true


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


## Dash, dig and blink direction in world axes: the rule's (gravity frame), else the held one (screen),
## else facing; then the dominant axis, ties horizontal.
func _aim(b: ButtonRules) -> Vector2:
	if b.direction != Vector2.ZERO:
		return to_world(_dominant(b.direction))
	var d := _held_dir()
	if d == Vector2.ZERO:
		d = _walk_axis() * facing
	return _dominant(d)


static func _dominant(d: Vector2) -> Vector2:
	return Vector2(signf(d.x), 0) if absf(d.x) >= absf(d.y) else Vector2(0, signf(d.y))


## Starts a dash of `length` cells along world `d` (not digging). Falling and drift stop; a rise against
## gravity (a jump fired by the same press) waits until the dash ends: Box2D's 960 cap won't take both.
func _burst(d: Vector2, length: float) -> void:
	_rise = gravity_frame * minf((velocity - d * velocity.dot(d)).dot(gravity_frame), 0.0)
	_dash = d * DASH_SPEED
	_dash_time = length / DASH_SPEED
	_digging = false
	_crumbled = false


## Clears the cells the rules let DIG bore (powder and ice, WEAK matter) in the box the hitbox sweeps
## along `offset`. A cleared cell whose matter HAS products is queued to fill with one once it is clear
## of the hitbox.
func _bore(offset: Vector2) -> void:
	var world := get_world_node()
	var powder := {}
	for m: PixelMaterial in world.material_set.materials:
		powder[m.get_material_name()] = m.material_class == PixelMaterial.CLASS_POWDER
	var size := Vector2(body_size)
	var box := Rect2(global_position - size / 2.0, size).merge(Rect2(global_position + offset - size / 2.0, size))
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
	world.crumble(Vector2i((global_position + d * (absf(d.dot(Vector2(body_size))) / 2.0 + 1.0)).floor()), MatterSystem.CRUMBLE_RADIUS)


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


## Teleports BLINK_LEN along world `d` unless the centre line crosses bedrock or more than BLINK_THROUGH
## non-air cells, or the landing box is blocked; false (charge kept) when refused.
func _blink(d: Vector2) -> bool:
	var world := get_world_node()
	var through := 0
	for i in range(1, int(BLINK_LEN) + 1):
		var m := world.get_material_at(Vector2i((global_position + d * i).floor()))
		if m == &"bedrock":
			return false
		if m != &"air":
			through += 1
	var target := global_position + d * BLINK_LEN
	if through > BLINK_THROUGH or world.probe_boxes([target], [Vector2(body_size)], BLOCKS)[0] == 1:
		return false
	teleport(target)
	return true


## Runs this tick of the dash, climb or glide in progress; returns the gravity scale it leaves.
func _moves(delta: float) -> float:
	_place_leaves()
	if _dash != Vector2.ZERO:
		if _digging:  # the rest of the bore, every tick: powder falling into it would stop the player
			_bore(_dash * _dash_time)
		elif not _crumbled:
			_crumble_front()
		velocity = _dash
		_dash_time -= delta
		return 0.0
	if _climb_with and (_climb <= 0.0 or not Input.is_action_pressed(_climb_with)):
		_climb_with = &""
	if _climb_with and _beside_surface():
		_climb -= delta
		velocity = _held_dir() * CLIMB_SPEED
		return 0.0
	if _glide_with and ((is_on_floor() and not _grounded) or not Input.is_action_pressed(_glide_with)):
		_glide_with = &""
	if _glide_with:
		var room := GLIDE_FALL - _fall_speed()
		if room < 0.0:
			velocity += gravity_frame * room
		# this tick's gravity adds at most what is left below GLIDE_FALL
		return clampf(room / (get_world_node().body_gravity * delta), 0.0, 1.0)
	return 1.0


## A dash or dig knocks loose the word it runs into.
func _on_hit(other: Object, _point: Vector2, _normal: Vector2, _speed: float) -> void:
	if _dash != Vector2.ZERO and other is Word and words:
		words.knock(other)


## Rising into a ceiling that blocks only the outer CORNER cells of the head: slide out sideways.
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
	for s in range(1, CORNER + 1):
		for side: float in [-s, s]:
			centres.append_array([global_position + across * side, global_position + across * side + rise])
			sizes.append_array([size, size])
	var blocked := world.probe_boxes(centres, sizes, BLOCKS)
	for i in range(0, blocked.size(), 2):
		if blocked[i] == 0 and blocked[i + 1] == 0:
			teleport(centres[i])
			return


func _grab_or_release(dir: float) -> void:
	if carried.is_empty():
		var w := words.nearest_word(position, GRAB_REACH)
		if w:
			carried = words.grab(w, dir == 0.0)
			_layout = words.piece_layout(carried)
			_held.queue_redraw()
		return
	var piece := carried
	carried = []
	_held.queue_redraw()
	var held := _held_dir()
	if held == Vector2(floor_dir) and is_on_floor():  # only towards the floor: set it down beside
		var side := _walk_axis() * facing
		words.release(piece, position + side * _flush(side), Vector2.ZERO)
		return
	# the held screen direction, shaped in the gravity frame
	var aim := to_frame(held if held != Vector2.ZERO else _walk_axis() * facing)
	if aim.y == 0.0:
		aim.y = -1.0  # sideways throws arc at 45 degrees
	elif aim.y < 0.0 and aim.x != 0.0:
		aim = Vector2(aim.x * cos(UP_DIAGONAL), -sin(UP_DIAGONAL))  # up-diagonals fly steeper
	# a word thrown down from above the head would hit the player, so it starts below the feet (and
	# beside them on the floor, where release moves it out of the ground)
	var at := position + _carry_offset()
	if aim.y > 0.0:
		var side := to_world(Vector2(signf(aim.x), 0))
		at = position + gravity_frame * _flush(gravity_frame) + side * _flush(side)
	words.release(piece, at, to_world(aim.normalized()) * THROW_SPEED)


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


func _draw_held() -> void:
	for w: Word in carried:
		Word.draw_tile(_held, _carry_offset() + _layout[w], String(w.text), w.glowing, false)
