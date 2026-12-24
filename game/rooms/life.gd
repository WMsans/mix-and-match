class_name Life
extends Node
## Takes an entry snapshot each time the player enters a room; holding `reload` restarts the room.
## Lava, crushers and crushing doors kill: the player comes back at a safe entrance of the room.

const RESTART_HOLD := 0.5
const FADE := 0.3
## Seconds after a death in which nothing kills; the fade's length.
const GRACE := FADE

## Set before adding.
var world: PixelWorld
var map: RoomMap
var tracker: RoomTracker
var words: WordSystem
var objects: ObjectSystem
var homing: Homing
var player: Player

var snapshot: RoomSnapshot

var _hold := 0.0  # seconds `reload` has been held; -1 once this hold restarted
var _crossing := Vector2.ZERO  # where the player crossed into the current room
var _crushed := false  # set by the objects' tick, acted on in this node's own tick
var _fade: ColorRect
var _grace := 0.0
var _pending: Tween  # the fade; its end takes the new entry snapshot


func _ready() -> void:
	tracker.room_entered.connect(_on_room_entered)
	objects.player_crushed.connect(func() -> void: _crushed = true)
	var layer := CanvasLayer.new()
	layer.layer = 100
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)
	add_child(layer)


## The respawn point is the room's entrance nearest the crossing.
func _on_room_entered(id: StringName, crossing: Vector2) -> void:
	_crossing = crossing
	var feet := crossing + Vector2(0, 8)
	var best := INF
	for e in map.entrances(id):
		if e.distance_to(crossing) < best:
			best = e.distance_to(crossing)
			feet = e
	snapshot = RoomSnapshot.capture(world, map, id, words, objects, player.carried, feet)


func restart() -> void:
	if snapshot:
		snapshot.restore(world, words, objects, player, homing)


## The entrance of `room` nearest `near` where the player's box would stand clear of terrain, lava and
## crushers; null when none.
func respawn_point(room: StringName, near: Vector2) -> Variant:
	var feet := map.entrances(room).duplicate()
	feet.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(near) < b.distance_to(near))
	for f: Vector2 in feet:
		if _safe(f):
			return f
	return null


## The player's box standing at `feet` is clear of terrain, crushers and lava, and so is the 1-cell ring
## around it (what `touching()` reads).
func _safe(feet: Vector2) -> bool:
	var box := _player_box(feet - Vector2(0, 8))
	if world.probe_boxes(PackedVector2Array([Vector2(box.position) + Vector2(box.size) / 2.0]),
			PackedVector2Array([Vector2(box.size)]), WordSystem.BLOCKING).has(1):
		return false
	return not (objects.crushers().any(func(c: Rect2i) -> bool: return c.intersects(box)) or _has_lava(box.grow(1)))


func _has_lava(box: Rect2i) -> bool:
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			if world.get_material_at(Vector2i(x, y)) == &"lava":
				return true
	return false


## The player dies: the piece in hand goes home, the player comes back at the nearest safe entrance (or
## at the nearest one after the room is put back to its entry), and that counts as entering the room.
func die() -> void:
	_crushed = false
	_grace = GRACE
	var room := tracker.current
	if not player.carried.is_empty():
		var piece := player.carried
		player.carried = []
		words.release(piece, player.position, Vector2.ZERO)
		for w in piece:
			homing.send_home(w)
	var point: Variant = respawn_point(room, _crossing)
	if point == null:
		snapshot.restore(world, words, objects, player, homing)  # also puts the player at its respawn
		point = snapshot.respawn
		if not _safe(point):
			push_warning("Life: room %s's respawn point %s is unsafe in its entry state" % [room, point])  # a level error
	else:
		player.respawn(point)
	if _pending:
		_pending.kill()
	_fade.modulate.a = 1.0
	_pending = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_pending.tween_property(_fade, "modulate:a", 0.0, FADE)
	# once the homing words are placed, so the snapshot has them home and not where they were dropped
	_pending.tween_callback(func() -> void:
		if tracker.current == room:
			snapshot = RoomSnapshot.capture(world, map, room, words, objects, player.carried, point))


func _physics_process(delta: float) -> void:
	var crushed := _crushed
	_crushed = false
	_grace = maxf(_grace - delta, 0.0)
	if _grace == 0.0 and tracker.current != &"" and (crushed or &"LAVA" in player.touching() or _in_crusher()):
		die()
	if not Input.is_action_pressed("reload"):
		_hold = 0.0
	elif _hold >= 0.0:
		_hold += delta
		if _hold >= RESTART_HOLD:
			_hold = -1.0
			restart()


func _in_crusher() -> bool:
	var box := _player_box(player.position)
	return objects.crushers().any(func(c: Rect2i) -> bool: return c.intersects(box))


func _player_box(centre: Vector2) -> Rect2i:
	return Rect2i(Vector2i((centre - Vector2(player.body_size) / 2.0).round()), player.body_size)
