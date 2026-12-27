class_name Life
extends Node
## Takes an entry snapshot each time the player enters a room; holding `reload` restarts the room,
## and holding it longer, standing still, sends the room's loose words home, and from anywhere those that gravity, the
## jump or the lifts are missing.
## Lava, crushers and crushing doors kill: the player comes back at a safe entrance of the room.

## After the restart these end the hold: nobody gets anywhere before the words go home.
const MOVES: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"look", &"jump", &"dash", &"grab"]

@export var restart_hold := 0.5
## Seconds to go on holding after the restart until the loose words go home.
@export var home_hold := 1.0
## A room is arrived in once the player has stood, swum or climbed for `grip_time`, or been in it for `arrive_time`:
## before that the restart hold waits, or a jump that peeks over an edge could restart beyond it.
@export var arrive_time := 1.5
## More than a brush with something in passing. Counted across edges: walking over one is arriving at once.
@export var grip_time := 0.1
@export var fade_time := 0.3

## Set before adding. `levels_dir` goes into the state, so a save is only used with the levels it was made on.
var levels_dir := ""
@export var world: PixelWorld
var map: RoomMap
@export var tracker: RoomTracker
@export var words: WordSystem
@export var objects: ObjectSystem
@export var homing: Homing
@export var player: Player

var snapshot: RoomSnapshot
## Deaths since the game started (playtests count them).
var deaths := 0

var _hold := 0.0  # seconds `reload` has been held; INF once it restarted and the player moved or left the room
var _kept: Array[Word] = []  # what was in hand as the hold restarted the room
var _here := INF  # seconds since the crossing without arriving; INF once arrived, as after every respawn
var _grip := 0.0  # seconds the player has stood, swum or climbed without a break
var _touched := false  # whether they did at all since the crossing
var _crossing := Vector2.ZERO  # where the player crossed into the current room
var _crushed := false  # set by the objects' tick, acted on in this node's own tick
@onready var _fade: ColorRect = $Layer/Fade
var _grace := 0.0
var _pending: Tween  # the fade


func _ready() -> void:
	tracker.room_entered.connect(_on_room_entered)
	player.respawned.connect(func() -> void: _here = INF)
	objects.player_crushed.connect(func() -> void: _crushed = true)


## The respawn point is the room's entrance nearest the crossing.
func _on_room_entered(id: StringName, crossing: Vector2) -> void:
	_crossing = crossing
	if _hold >= restart_hold:
		_hold = INF
	if snapshot and snapshot.room != id:  # not the start of the game, nor the room a save resumes in
		if _here == INF or _touched:  # with nothing to hold on to anywhere, the time in several rooms adds up
			_here = 0.0
		_touched = false
	var feet := crossing + Vector2(0, 8)
	var best := INF
	for e in map.entrances(id):
		if e.distance_to(crossing) < best:
			best = e.distance_to(crossing)
			feet = e
	snapshot = RoomSnapshot.capture(world, map, id, words, objects, player.carried, feet, homing)


## Counts of the words, crates built and doors and lifts: a save fits only a world with the same ones.
func shape() -> Array:
	return [words.tiles().size(), objects.all_crates().size(), objects.sliders().size()]


## What a save needs besides the cells: the room, its respawn point and every word, crate and door or lift
## as `restart` would find it. Items of this room are as at entry (so is the piece in hand); the rest are
## live. A beacon is as it is now: no restart puts it out. Words mid-homing are "home". Each item is stored once. Words by index in `words.tiles()`, crates
## by `Crate.id`, sliders by index in `objects.sliders()`.
func state() -> Dictionary:
	var out_words := {}  # index -> centre, or "home" (also what is in hand and not from the entry)
	var tiles := words.tiles()
	var carried_in := []
	var flying := []
	for i in tiles.size():
		var w := tiles[i] as Word
		if w == null:
			continue
		# the entry value only where `restore` would bring the word back: held, or inside the room
		var here := w.carried or snapshot.rect.has_point(Vector2i(w.global_position.floor()))
		if homing.is_homing(w):
			out_words[i] = "home"
		elif here and w in snapshot.carried:
			carried_in.append(i)
		elif here and snapshot.words.has(w):
			out_words[i] = "home" if snapshot.words[w] == null else snapshot.words[w]
		else:
			out_words[i] = "home" if w.carried else w.global_position
		if out_words.get(i) is Vector2 and (w in snapshot.flying if here and snapshot.words.has(w) else w.flight > 0.0):
			flying.append(i)
	var layout := {}
	for w in snapshot.layout:
		layout[tiles.find(w)] = snapshot.layout[w]
	var out_crates := {}  # id -> rect, or "gone"
	for c in objects.all_crates():
		out_crates[c.id] = "gone"
	for c in objects.crates():
		out_crates[c.id] = c.rect()
	for e: Array in snapshot.crates:
		out_crates[e[0].id] = e[1]
	var out_sliders := {}  # index -> [rect, speed, target]
	var sliders := objects.sliders()
	for i in sliders.size():
		var sl := sliders[i]
		out_sliders[i] = snapshot.sliders.get(sl, [sl.rect, sl.speed, sl.target])
	return {levels_dir = levels_dir, shape = shape(), room = snapshot.room, respawn = snapshot.respawn, words = out_words,
		flying = flying, carried = carried_in, layout = layout, crates = out_crates, sliders = out_sliders,
		beacons = objects.beacons().map(func(b: RoomBeacon) -> bool: return b.lit)}


## Puts everything as `state` has it, the player at the respawn point holding the piece it came in with,
## and takes the entry snapshot. Nothing may be in hand; the rest of the world is as the level built it.
func apply_state(state: Dictionary) -> void:
	world.active_cells = map.rect(state.room)  # the other rooms stay as loaded until the tracker's first tick
	var tiles := words.tiles()
	var homed: Array[Word] = []
	for i: int in state.words:
		var w := tiles[i] as Word if i < tiles.size() else null
		if w == null:
			continue
		var at: Variant = state.words[i]
		if at is String:
			homed.append(w)
		else:
			RoomSnapshot.put(words, w, at)
			if i in state.get("flying", []):
				words.start_flight(w)
	for w in homed:  # last: they push aside whatever lies in their place
		homing.place(w)
	for id: int in state.crates:
		if id >= objects.all_crates().size():
			continue
		var crate := objects.all_crates()[id]
		var rect: Variant = state.crates[id]
		if rect is Rect2i:
			objects.put_crate(crate, Vector2(rect.position) + Vector2(rect.size) / 2.0)
		elif crate in objects.crates():
			objects.remove_crate(crate)
	var sliders := objects.sliders()
	for i: int in state.sliders:
		if i < sliders.size():
			sliders[i].rect = state.sliders[i][0]
			sliders[i].speed = state.sliders[i][1]
			sliders[i].target = state.sliders[i][2]
	var lit: Array = state.get("beacons", [])
	for i in objects.beacons().size():
		objects.beacons()[i].lit = i < lit.size() and lit[i]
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
	snapshot = RoomSnapshot.capture(world, map, entry.room, words, objects, player.carried, entry.respawn, homing)


func restart() -> void:
	if snapshot:
		snapshot.restore(world, words, objects, player, homing)


## Every loose word in the room goes home, and the room's entry state has them there: the rest of it stays.
## What the player may need to get on goes home from any room and out of any sentence, unless it is in hand: while
## gravity doesn't pull DOWN the words of the gravity sentence, with no number for `JUMP` those of its sentence (a `JUMP` that
## has one but goes `DOWN` has all it can get), and while the lifts don't go up what holds them down or would raise them
## at home. An `UP` that leaves a `JUMP` sentence takes a `DOWN` out of another along. Of all those, the ones the restart
## put back into the hands go too: they were let go as the hold began, and a player who can't leave the room would never
## be rid of them.
func send_words_home() -> void:
	var anywhere: Array[Word] = []
	if player.gravity != Vector2i.DOWN:
		anywhere = homing.home_sentence_words(&"GRAVITY")
	if player.rules.button(&"JUMP").charges == 0:
		anywhere.append_array(homing.home_sentence_words(&"JUMP"))
	if ObjectRules.build(words.rules).lift_dir.y >= 0:
		anywhere.append_array(homing.words_raising(&"LIFT"))
	anywhere.append_array(homing.jump_downs_for(anywhere))
	var piece := player.carried
	if piece.any(func(w: Word) -> bool: return w in anywhere and w not in _kept):
		player.carried = []
		words.release(piece, player.position, Vector2.ZERO)
		var rest := piece.filter(func(w: Word) -> bool: return w not in anywhere or w in _kept)
		for w in piece:
			if w not in rest:
				homing.send_home(w)
				snapshot.set_home(w)
		if not rest.is_empty():
			player.carried = words.grab(rest[0], true)
			player.respawn(player.position + Vector2(0, 8))  # drawn in hand
	var going: Array[Word] = []  # all picked before any goes: what hangs on one of `anywhere` in a slot isn't loose yet
	for t in words.tiles():
		if t is Word and t.is_inside_tree() and (not homing.is_at_home(t) if t in anywhere
				else not homing.is_safe(t) and snapshot.rect.has_point(Vector2i(t.global_position.floor()))):
			going.append(t)
	for w in going:
		homing.send_home(w)
		snapshot.set_home(w)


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
	_grace = fade_time  # nothing kills while it fades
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
	_pending.tween_property(_fade, "modulate:a", 0.0, fade_time)
	# taken now, before the player can change anything: it has the homing words at home
	snapshot = RoomSnapshot.capture(world, map, room, words, objects, player.carried, point, homing)


func _physics_process(delta: float) -> void:
	var crushed := _crushed
	_crushed = false
	_grace = maxf(_grace - delta, 0.0)
	if _grace == 0.0 and tracker.current != &"" and (crushed or &"LAVA" in player.touching() or _in_crusher()):
		die()
	_here += delta
	_grip = _grip + delta if player.has_hold() else 0.0
	_touched = _touched or _grip > 0.0
	if _here >= arrive_time or _grip > grip_time - delta / 2.0:
		_here = INF
	if not Input.is_action_pressed("reload"):
		_hold = 0.0
		return
	if _here < INF:
		return
	if _hold >= restart_hold and MOVES.any(func(a: StringName) -> bool: return Input.is_action_pressed(a)):
		_hold = INF
	var before := _hold
	_hold += delta
	if before < restart_hold and _hold >= restart_hold:
		_kept = player.carried.duplicate()
		restart()
	elif before < restart_hold + home_hold and _hold >= restart_hold + home_hold:
		send_words_home()


func _in_crusher() -> bool:
	var box := _player_box(player.position)
	return objects.crushers().any(func(c: Rect2i) -> bool: return c.intersects(box))


func _player_box(centre: Vector2) -> Rect2i:
	return Rect2i(Vector2i((centre - Vector2(player.body_size) / 2.0).round()), player.body_size)
