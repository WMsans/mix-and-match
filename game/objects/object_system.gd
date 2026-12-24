class_name ObjectSystem
extends Node
## Runs the room objects on the world's body tick: doors and lifts slide, eased, along their axis.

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


func _tick() -> void:
	var delta := get_physics_process_delta_time()
	for s in _sliders:
		if s.gone or (current_room != &"" and s.room != current_room):
			continue
		if not _has_cells(s):
			s.gone = true
		elif not s.bolted:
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
		# Task 7: check bodies in the leading strip here, before the cells move.
		if not world.move_cells(grown, s.material, step):
			s.speed = 0.0
			s.fraction = 0.0
			return
		s.rect.position += step
		grown.position += step
		s.fraction -= 1.0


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
