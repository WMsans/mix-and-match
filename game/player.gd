class_name Player
extends PixelCharacter
## The player: walks, makes one hard-coded jump (step 2 replaces it with rules), carries and throws words.

const RUN_SPEED := 480.0
const JUMP_SPEED := 960.0  # sqrt(2 * 6400 * 72): a 72-cell rise under the world's gravity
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
var carried: Array[Word] = []
## 1 or -1: the last horizontal input.
var facing := 1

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


func _physics_process(_delta: float) -> void:
	var v := velocity
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		facing = int(signf(dir))
	v.x = dir * RUN_SPEED
	if Input.is_action_just_pressed("jump") and is_on_floor():
		v.y = -JUMP_SPEED
	velocity = v
	if words and Input.is_action_just_pressed("grab"):
		_grab_or_release(dir)
	if not carried.is_empty():
		_held.queue_redraw()  # glow can change while carried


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
