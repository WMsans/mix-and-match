class_name ObjectSystem
extends Node
## Runs the room objects on the world's body tick: doors and lifts slide, eased, along their axis,
## carrying what rides on them and pushing what is in their way.

signal player_crushed

## How far a trackless door looks ahead for what stops it, in cells.
const SCAN := 540
## PixelWorld's largest query box side (MAX_QUERY_BOX in the engine).
const QUERY_MAX := 64

## Set before adding to the tree.
var world: PixelWorld
var words: WordSystem
var player: Player
## Only objects of this room run; &"" = every object runs (tests).
var current_room := &""

var _sliders: Array[ObjectSlider] = []
var _rules := ObjectRules.build(RuleTable.build([]))
## The side bodies stand on, as the player reads it from MatterRules.gravity: (0, 0) in zero G.
var _floor := Vector2i.ZERO
var _mat_ids := {}  # material name -> cell material id, as get_cells stores it


func _ready() -> void:
	world.bodies_stepped.connect(_tick)


## Fills `rect` (world cells) with the kind's material.
func add_slider(kind: StringName, rect: Rect2i, axis: RoomObject.Axis, bolted: bool, track: Vector2i, room: StringName) -> ObjectSlider:
	var s := ObjectSlider.new()
	s.kind = kind
	s.material = StringName(String(kind).to_lower())
	s.rect = rect
	s.home = rect.position
	s.axis = axis
	s.bolted = bolted
	s.track = track
	s.room = room
	world.fill_rect(rect, s.material)
	if not _mat_ids.has(s.material):
		_mat_ids[s.material] = world.get_cells(Rect2i(rect.position, Vector2i.ONE)).decode_u16(0)
	_sliders.append(s)
	return s


func sliders() -> Array[ObjectSlider]:
	return _sliders


func apply(table: RuleTable) -> void:
	_rules = ObjectRules.build(table)
	var g := MatterRules.build(table).gravity
	_floor = Vector2i(0, g.y) if g.y != 0 else Vector2i(g.x, 0)


## Every body a door or lift can carry or push: the loose words in the tree and the player.
func bodies() -> Array[PixelRigidBody]:
	var out: Array[PixelRigidBody] = []
	for t in words.tiles():
		if t is Word and not t.carried and t.is_inside_tree():
			out.append(t)
	if player and player.is_inside_tree():
		out.append(player)
	return out


func _tick() -> void:
	var delta := get_physics_process_delta_time()
	for s in _sliders:
		if s.gone or (current_room != &"" and s.room != current_room):
			continue
		if not _has_cells(s):
			s.gone = true
		elif not s.bolted and (s.kind == &"DOOR" or s.track != Vector2i.ZERO):  # a trackless lift has no travel
			_slide(s, delta)


func _slide(s: ObjectSlider, delta: float) -> void:
	var dir := _rules.door_dir if s.kind == &"DOOR" else _rules.lift_dir
	var net := dir.x if s.axis == RoomObject.Axis.H else dir.y
	if net == 0 or s.speed * net < 0:
		s.speed = 0.0
		s.fraction = 0.0
		if net == 0:
			return
	if s.track != Vector2i.ZERO:
		s.target = s.track.y if net > 0 else s.track.x
	elif s.speed == 0.0:
		s.target = s.offset() + net * _clear_ahead(s, net)
	var left := (s.target - s.offset()) * net
	s.speed = ObjectSlider.next_speed(absf(s.speed), left - s.fraction, delta) * net
	s.fraction = minf(s.fraction + absf(s.speed) * delta, maxi(left, 0))
	var step := s.step(net)
	var grown := s.rect.grow_individual(1, 0, 1, 0) if s.axis == RoomObject.Axis.H else s.rect.grow_individual(0, 1, 0, 1)
	while s.fraction >= 1.0:
		if not _step(s, step, grown):
			s.speed = 0.0
			s.fraction = 0.0
			return
		grown.position += step
		s.fraction -= 1.0


## One cell step of `s` and the bodies it moves: those in the cells it steps into are pushed (and what
## they run into, down the chain), those
## resting on its top (the side away from the floor) ride along; either kind moves only where it fits
## among the cells. False, nothing moved, when a word in its way has no room (it never pins a word into
## terrain) or its cells can't move. A player with no room is crushed and the step goes on.
func _step(s: ObjectSlider, step: Vector2i, grown: Rect2i) -> bool:
	var ahead := _side(s.rect, step)
	var top := _side(s.rect, -_floor) if _floor != Vector2i.ZERO else Rect2()
	var pushed: Array[PixelRigidBody] = []
	var rest: Array[PixelRigidBody] = []
	for b in bodies():
		var box := _box(b)
		if box.intersects(Rect2(s.rect)):
			continue  # already inside it: crushed, or stuck where it was placed
		if box.intersects(ahead):
			pushed.append(b)
		else:
			rest.append(b)
	# A chain: a pushed body pushes every body its moved box runs into, and so on.
	var i := 0
	while i < pushed.size():
		var moved := _box(pushed[i])
		moved.position += Vector2(step)
		for b in rest.duplicate():
			if moved.intersects(_box(b)):
				pushed.append(b)
				rest.erase(b)
		i += 1
	var riders: Array[PixelRigidBody] = []
	for b in rest:
		if top.has_area() and _box(b).intersects(top):
			riders.append(b)
	var blocked := _blocked(pushed, step)
	for j in pushed.size():
		if blocked[j] and pushed[j] != player:
			return false
	if not world.move_cells(grown, s.material, step):
		return false
	s.rect.position += step
	for j in pushed.size():
		if blocked[j]:
			player_crushed.emit()
		else:
			pushed[j].teleport(pushed[j].global_position + Vector2(step))
	blocked = _blocked(riders, step)  # after the cells moved: a rider going down fits where the top was
	for j in riders.size():
		if not blocked[j]:
			riders[j].teleport(riders[j].global_position + Vector2(step))
	return true


## 1 for each body whose box, moved by `step`, would overlap solid cells.
func _blocked(list: Array[PixelRigidBody], step: Vector2i) -> PackedByteArray:
	var centres := PackedVector2Array()
	var sizes := PackedVector2Array()
	for b in list:
		var box := _box(b)
		centres.append(box.get_center() + Vector2(step))
		sizes.append(box.size)
	return world.probe_boxes(centres, sizes, PixelWorld.RAY_SOLID) if list else PackedByteArray()


## A body's box, snapped to whole cells: a body resting a hair into its floor still fits beside it.
static func _box(b: PixelRigidBody) -> Rect2:
	var size := Vector2(Word.SIZE if b is Word else b.body_size)
	return Rect2((b.global_position - size / 2.0).round(), size)


## The one-cell strip just outside `r` on its side `d` (a unit vector).
static func _side(r: Rect2i, d: Vector2i) -> Rect2:
	var at := r.position + Vector2i(r.size.x if d.x > 0 else mini(d.x, 0), r.size.y if d.y > 0 else mini(d.y, 0))
	return Rect2(at, Vector2i(r.size.x if d.x == 0 else 1, r.size.y if d.y == 0 else 1))


## Free cells ahead of the slider's leading edge toward `net`, up to SCAN: the first solid cell that isn't its own stops it.
func _clear_ahead(s: ObjectSlider, net: int) -> int:
	var along := s.step(net)
	var across := Vector2i(absi(along.y), absi(along.x))
	var h := s.axis == RoomObject.Axis.H
	var length := s.rect.size.x if h else s.rect.size.y
	var width := s.rect.size.y if h else s.rect.size.x
	# Sweep its own leading row: a sweep never tests where it starts, only each cell step on.
	var lead := s.rect.position + (along * (length - 1) if net > 0 else Vector2i.ZERO)
	var from := PackedVector2Array()
	var to := PackedVector2Array()
	var sizes := PackedVector2Array()
	for i in range(0, width, QUERY_MAX):  # in pieces the engine's queries accept
		var size := Vector2(along.abs() + across * mini(QUERY_MAX, width - i))
		var centre := Vector2(lead + across * i) + size / 2.0
		from.append(centre)
		to.append(centre + Vector2(along * SCAN))
		sizes.append(size)
	var ends: PackedVector2Array = world.sweep_boxes(from, to, sizes, PixelWorld.RAY_SOLID)["position"]
	var clear := SCAN
	for i in ends.size():
		clear = mini(clear, roundi(absf((ends[i] - from[i]).dot(Vector2(along)))))
	return clear


## Any of its material left in its rect.
func _has_cells(s: ObjectSlider) -> bool:
	var cells := world.get_cells(s.rect)
	var id: int = _mat_ids[s.material]
	for i in range(0, cells.size(), 8):
		if cells.decode_u16(i) == id:
			return true
	return false
