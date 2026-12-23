class_name Player
extends PixelCharacter
## The player: walks, carries and throws words, and fires its two buttons by the rules on the floor.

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
## Gravity is down in step 2, whatever the GRAVITY sentences say; button directions are relative to it.
const GRAVITY_DIR := Vector2.DOWN
const BLOCKS := PixelWorld.RAY_SOLID | PixelWorld.RAY_POWDER
## Material -> the matter noun a NEEDS sentence names.
const NOUNS := {&"water": &"WATER", &"ice": &"ICE", &"sand": &"SAND", &"rock": &"ROCK", &"wood": &"WOOD", &"lava": &"LAVA"}
const GRAB_REACH := 16.0
## 45 degrees under gravity 6400 reaches about 140 cells; Box2D caps body speed at 960.
const THROW_SPEED := 946.0
## Up-diagonal throws leave this far above horizontal (70 degrees).
const UP_DIAGONAL := deg_to_rad(70.0)
## A carried piece rides this far above the head: its bottom row's centre.
const CARRY_LIFT := Vector2(0, -12)

## Follows the player; main.gd sets its limits to the world bounds.
var camera := Camera2D.new()
var words: WordSystem
var rules := RuleTable.build([]): set = set_rules
var jump_state := ButtonState.new()
var dash_state := ButtonState.new()
var carried: Array[Word] = []
## 1 or -1: the last horizontal input.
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
var _held := Node2D.new()
var _layout := {}
## A piece reaching below its first word is lifted by this, so it never starts inside the player.
var _lift := Vector2.ZERO


func _init() -> void:
	super()
	var sprite := ColorRect.new()
	sprite.color = Color(0.3, 0.6, 1.0)
	sprite.size = Vector2(hitbox_size)
	sprite.position = -sprite.size / 2.0  # position is the box centre
	add_child(sprite)
	add_child(camera)
	_held.draw.connect(_draw_held)
	add_child(_held)


func set_rules(table: RuleTable) -> void:
	rules = table


## Gravity frame -> world.
func to_world(v: Vector2) -> Vector2:
	return v.rotated(Vector2.DOWN.angle_to(GRAVITY_DIR))


## The refill conditions touched now: GROUND, WALL (pushing into one, or a solid cell in a side column
## of the 1-cell ring around the hitbox) and the matter in or on that ring.
func touching() -> Array[StringName]:
	var out: Array[StringName] = []
	if is_on_floor():
		out.append(&"GROUND")
	var world := get_world_node()
	var half := Vector2(hitbox_size) / 2.0
	var lo := Vector2i((global_position - half).floor()) - Vector2i.ONE
	var hi := Vector2i((global_position + half).ceil())
	# the side columns span the hitbox's rows only: the ring's corners are floor or ceiling, not wall
	var column := Vector2(1, hitbox_size.y)
	var sides := world.probe_boxes([Vector2(lo.x + 0.5, global_position.y), Vector2(hi.x + 0.5, global_position.y)],
			[column, column], PixelWorld.RAY_SOLID) if world else PackedByteArray()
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
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		facing = int(signf(dir))
	_no_control = maxf(_no_control - delta, 0.0)
	if _no_control == 0.0 and not (_directed and _fall_speed() < 0.0):
		v.x = dir * RUN_SPEED
	var touched := touching()
	if is_on_floor():
		_coyote = rules.coyote * COYOTE_STEP
		_remembered = touched
		_jumped_with = &""
		_directed = false
	elif _coyote > 0.0:  # walked off: keep level, and what was underfoot still counts
		touched = touched + _remembered
		v -= GRAVITY_DIR * v.dot(GRAVITY_DIR)
	velocity = v
	_button(&"JUMP", &"jump", jump_state, touched, delta)
	_button(&"DASH", &"dash", dash_state, touched, delta)
	_corner_correction(delta)
	var g := 0.0 if _coyote > 0.0 and not is_on_floor() else 1.0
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


## Speed along gravity: negative while rising.
func _fall_speed() -> float:
	return velocity.dot(GRAVITY_DIR)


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
	return false  # Task 8's actions


func _jump(b: ButtonRules, input: StringName) -> bool:
	_jumped_with = input
	_directed = b.direction != Vector2.ZERO
	if _directed:
		velocity = to_world(b.direction) * JUMP_SPEED
		_no_control = DIRECTED_NO_CONTROL
	else:
		velocity += to_world(Vector2.UP) * JUMP_SPEED - GRAVITY_DIR * _fall_speed()
	return true


## Rising into a ceiling that blocks only the outer CORNER cells of the head: slide out sideways.
func _corner_correction(delta: float) -> void:
	var world := get_world_node()
	if _fall_speed() >= 0.0 or world == null:
		return
	var size := Vector2(hitbox_size)
	var rise := GRAVITY_DIR * _fall_speed() * delta
	var across := GRAVITY_DIR.orthogonal()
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
			_lift = Vector2(0, -_layout.values().reduce(func(m: float, o: Vector2) -> float: return maxf(m, o.y), 0.0))
			_held.queue_redraw()
		return
	var piece := carried
	carried = []
	_held.queue_redraw()
	if Input.is_action_pressed("move_down") and dir == 0.0 and is_on_floor():
		words.release(piece, position + Vector2(facing * 12, 0), Vector2.ZERO)
		return
	var aim := Vector2(dir, Input.get_axis("move_up", "move_down"))
	if aim == Vector2.ZERO:
		aim.x = facing
	if aim.y == 0.0:
		aim.y = -1.0  # sideways throws arc at 45 degrees
	elif aim.y < 0.0 and aim.x != 0.0:
		aim = Vector2(aim.x * cos(UP_DIAGONAL), -sin(UP_DIAGONAL))  # up-diagonals fly steeper
	# a word thrown down from above the head would hit the player, so it starts below the feet (and
	# beside them on the floor, where release moves it out of the ground)
	var at := position + CARRY_LIFT + _lift
	if aim.y > 0.0:
		at = position + Vector2(signf(aim.x) * 12.0, 12.0)
	words.release(piece, at, aim.normalized() * THROW_SPEED)


func _draw_held() -> void:
	for w: Word in carried:
		Word.draw_tile(_held, CARRY_LIFT + _lift + _layout[w], String(w.text), w.glowing, false)
