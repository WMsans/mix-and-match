class_name Life
extends Node
## Takes an entry snapshot each time the player enters a room; holding `reload` restarts the room.
## Lava, crushers and crushing doors kill: the player comes back at a safe entrance of the room.

const RESTART_HOLD := 0.5
const FADE := 0.3
## Seconds after a death in which nothing kills; the fade's length.
const GRACE := FADE

## Set before adding. `levels_dir` goes into the state, so a save is only used with the levels it was made on.
var levels_dir := ""
var world: PixelWorld
var map: RoomMap
var tracker: RoomTracker
var words: WordSystem
var objects: ObjectSystem
var homing: Homing
var player: Player

var snapshot: RoomSnapshot
## Deaths since the game started (playtests count them).
var deaths := 0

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


## Counts of the words, crates built and doors and lifts: a save fits only a world with the same ones.
func shape() -> Array:
	return [words.tiles().size(), objects.crates_built, objects.sliders().size()]


## What a save needs besides the cells: the room, its respawn point and every word, crate and door or lift
## as `restart` would find it. Items of this room are as at entry (so is the piece in hand); the rest are
## live. Words mid-homing are at home. Each item is stored once. Words by index in `words.tiles()`, crates
## by `Crate.id`, sliders by index in `objects.sliders()`.
func state() -> Dictionary:
	var out_words := {}  # index -> centre, or "carried": in hand and not from the entry (it goes home)
	var tiles := words.tiles()
	var carried_in := []
	for i in tiles.size():
		var w := tiles[i] as Word
		if w == null:
			continue
		# the entry value only where `restore` would bring the word back: held, or inside the room
		var here := w.carried or snapshot.rect.has_point(Vector2i(w.global_position.floor()))
		if homing.is_homing(w):
			out_words[i] = Homing.home_centre(w)
		elif here and w in snapshot.carried:
			carried_in.append(i)
		elif here and snapshot.words.has(w):
			out_words[i] = snapshot.words[w]
		else:
			out_words[i] = "carried" if w.carried else w.global_position
	var layout := {}
	for w in snapshot.layout:
		layout[tiles.find(w)] = snapshot.layout[w]
	var out_crates := {}  # id -> rect, or "gone"
	for id in objects.crates_built:
		out_crates[id] = "gone"
	for c in objects.crates():
		out_crates[c.id] = c.rect()
	for e: Array in snapshot.crates:
		out_crates[e[3]] = e[1]
	var out_sliders := {}  # index -> [rect, speed, target]
	var sliders := objects.sliders()
	for i in sliders.size():
		var sl := sliders[i]
		out_sliders[i] = snapshot.sliders.get(sl, [sl.rect, sl.speed, sl.target])
	return {levels_dir = levels_dir, shape = shape(), room = snapshot.room, respawn = snapshot.respawn, words = out_words,
		carried = carried_in, layout = layout, crates = out_crates, sliders = out_sliders}


## Puts everything as `state` has it, the player at the respawn point holding the piece it came in with,
## and takes the entry snapshot. Nothing may be in hand; the rest of the world is as the level built it.
func apply_state(state: Dictionary) -> void:
	world.active_cells = map.rect(state.room)  # the other rooms stay as loaded until the tracker's first tick
	var tiles := words.tiles()
	for i: int in state.words:
		var w := tiles[i] as Word if i < tiles.size() else null
		if w == null:
			continue
		var at: Variant = state.words[i]
		RoomSnapshot.put(words, w, Homing.home_centre(w) if at is String else at)
	for id: int in state.crates:
		var crate: Crate = null
		for c in objects.crates():
			if c.id == id:
				crate = c
		if crate == null:
			continue
		var rect: Variant = state.crates[id]
		if rect is Rect2i:
			crate.teleport(Vector2(rect.position) + Vector2(rect.size) / 2.0)
			crate.linear_velocity = Vector2.ZERO
		else:
			objects.remove_crate(crate)
	var sliders := objects.sliders()
	for i: int in state.sliders:
		if i < sliders.size():
			sliders[i].rect = state.sliders[i][0]
			sliders[i].speed = state.sliders[i][1]
			sliders[i].target = state.sliders[i][2]
	# The room is put back to its entry by restore, which also takes the carried-in piece into the hands.
	var entry := RoomSnapshot.new()
	entry.room = state.room
	entry.rect = map.rect(entry.room)
	entry.cells = world.get_cells(entry.rect)
	entry.respawn = state.respawn
	for i: int in state.carried:
		var w: Word = tiles[i]
		RoomSnapshot.put(words, w, entry.respawn)  # inside the room, where restore looks for it
		entry.carried.append(w)
		entry.layout[w] = state.layout[i]
	entry.restore(world, words, objects, player, homing)
	_crossing = player.position
	snapshot = RoomSnapshot.capture(world, map, entry.room, words, objects, player.carried, entry.respawn)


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
	deaths += 1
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
