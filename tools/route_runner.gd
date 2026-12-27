class_name RouteRunner
extends RefCounted
## Plays one Route on a running main scene. Setup puts things in place before the first tick; from
## `begin` on, the game is changed only by pressing and releasing input actions.

const STEP_LIMIT := 600  # ticks a step may take: 10 game seconds
const NEAR := 8  # default distance for `expect near`
const WORD_SCENE := preload("res://game/words/word/word.tscn")

## `shot x` saves the picture <prefix>x.png; "" = pictures are skipped.
var shots_prefix := ""

var _main: Node
var _tree: SceneTree
var _route: Route
var _player: Player
var _words: WordSystem
var _objects: ObjectSystem
var _rooms := {}  # id -> Room
var _failed := ""
var _added := 0  # words `add` has made
var _tick := 0
var _path := PackedVector2Array()  # the player's feet, world cells, one per tick
var _nevers: Array[Dictionary] = []  # {line, room, area: Rect2i in world cells or no area}
var _deaths_seen := 0


## `main` has just been added to the tree; it may have ticked. Returns {ok, step: line number, tick,
## text: what went wrong, at: the feet in world cells, room, live: sentences, path}.
func run(main: Node, route: Route) -> Dictionary:
	_main = main
	_tree = main.get_tree()
	_route = route
	_player = main.player
	_words = main.player.words
	_objects = main.player.objects
	for child in main.get_node("Rooms").get_children():
		if child is Room:
			_rooms[child.room_id()] = child
	var line := 0
	_failed = "\n".join(route.errors)
	# `start`, then `add`: an added word lives at the start, and every other step may name it
	var order := ["start", "add"].map(func(verb: String) -> Array: return route.setup.filter(func(s: Dictionary) -> bool: return s.verb == verb))
	var rest := route.setup.filter(func(s: Dictionary) -> bool: return not s.verb in ["start", "add"])
	for step: Dictionary in order[0] + order[1] + rest + route.steps:
		if _failed == "":
			line = step.line
			_check_names(step)
	if _failed == "":
		line = 0
		_place()
		# The game may have entered the start room before the setup, and `restart` would go back to that. Entering
		# again on the next tick takes the entry snapshot of the room as the setup left it.
		_main.tracker.current = &""
		await _settle()
	for step in route.steps:
		if _failed != "":
			break
		line = step.line
		await _play(step)
		_release_all()
	_release_all()
	if _failed == "":
		await _next()  # a `never` or a death on the very last step counts too
	return {ok = _failed == "", step = line, tick = _tick, text = _failed, at = _feet(), room = main.tracker.current,
		live = _words.rules.describe(), path = _path}


func _feet() -> Vector2:
	return _player.position + Vector2(0, _player.body_size.y / 2.0)  # shorter when ducked


# --- names ----------------------------------------------------------------------------------

func _check_names(step: Dictionary) -> void:
	var a: PackedStringArray = step.args
	var kind := a[0] if a.size() > 0 else ""
	match step.verb:
		"start":
			if _has_room(a[0]) and _rooms[StringName(a[0])].entrance(StringName(a[1])) == null:
				_failed = "room %s has no entrance '%s'" % [a[0], a[1]]
		"put":
			if _word(a[0]) != null and a[1] != "hands" and a.size() == 2:
				_slot(a[1])
		"add":
			if not StringName(a[0]) in LevelLoader.VOCABULARY:
				_failed = "no word '%s' in the game" % a[0]
			elif a[1] == "hands" or _slot(a[1]) != null:
				step.word = _add_word(a[0])
		"set":
			_object(a[0])
		"until", "expect", "never":
			match kind:
				"room", "area":
					_has_room(a[1])
				"home", "word":
					_word(a[1])
				"still", "object":
					_object(a[1])
				"lit", "dark":
					_beacon(a[1])
				"live", "gone":
					for text in a.slice(1):
						if not _words.tiles().any(func(t: Node2D) -> bool: return t.get(&"text") == text):
							_failed = "no word '%s' in any room" % text
							return
				"slot":
					if _word(a[1]) != null:
						_slot(a[2])


## A loose word at the free spot nearest the start entrance, which is its home from here on.
func _add_word(text: String) -> Word:
	var start: PackedStringArray = _route.setup.filter(func(s: Dictionary) -> bool: return s.verb == "start")[-1].args
	var room: Room = _rooms[StringName(start[0])]
	var feet := room.position + room.entrance(StringName(start[1])).position
	var node: RoomWord = WORD_SCENE.instantiate()
	_added += 1
	node.name = "Added%d" % _added
	node.text = StringName(text)
	node.position = _words.free_spot([Vector2.ZERO], feet - Vector2(0, Word.SIZE.y / 2.0)) - Vector2(Word.SIZE) / 2.0 - room.position
	room.add_child(node)
	var word := _words.adopt_word(node, room.room_id()) as Word
	_main.matter.apply(_words.rules)  # a new word has no gravity until the rules are applied again
	return word


func _has_room(id: String) -> bool:
	if not _rooms.has(StringName(id)):
		_failed = "no room '%s'" % id
	return _failed == ""


func _node(path: String, what: String, fits: Callable) -> Node2D:
	var room := path.get_slice("/", 0)
	if not _has_room(room):
		return null
	var node: Node = _rooms[StringName(room)].get_node_or_null(path.get_slice("/", 1))
	if node == null or not fits.call(node):
		_failed = "room %s has no %s '%s'" % [room, what, path.get_slice("/", 1)]
		return null
	return node


func _word(path: String) -> Word:
	var node := _node(path, "word", func(n: Node) -> bool: return n is RoomWord and not n.anchored)
	if node:
		for t in _words.tiles():
			if t is Word and t.holder == node:  # not by home: added words share one
				return t
	return null


func _slot(path: String) -> WordSlot:
	var node := _node(path, "slot", func(n: Node) -> bool: return n is RoomSlot)
	if node:
		for s in _words.slots():
			if s.global_position.distance_to(node.global_position + Vector2(Word.SIZE) / 2.0) < 1.0:
				return s
	return null


## An ObjectSlider or a Crate; null for a crate that has broken.
func _object(path: String) -> Object:
	var node := _node(path, "door, lift or crate", func(n: Node) -> bool: return n is RoomDoor or n is RoomLift or n is RoomCrate)
	if node == null:
		return null
	var at := Vector2i(node.global_position)
	if node is RoomCrate:
		var id := 0  # crates are built in this order
		for room: Node in _rooms.values():
			for child in room.get_children():
				if child is RoomCrate:
					if child == node:
						for c in _objects.crates():
							if c.id == id:
								return c
						return null
					id += 1
	for s in _objects.sliders():
		if s.home == at:
			return s
	return null


func _beacon(path: String) -> RoomBeacon:
	return _node(path, "beacon", func(n: Node) -> bool: return n is RoomBeacon) as RoomBeacon


# --- setup ----------------------------------------------------------------------------------

func _place() -> void:
	var hands: Array[Word] = []
	var feet := Vector2.ZERO
	var corner := Vector2.ZERO  # of the start room
	for step in _route.setup:
		var a: PackedStringArray = step.args
		match step.verb:
			"start":
				var room: Room = _rooms[StringName(a[0])]
				corner = room.position
				feet = corner + room.entrance(StringName(a[1])).position
			"put", "add":
				var w: Word = step.word if step.verb == "add" else _word(a[0])
				_words.unlink_all(w)
				if a[1] == "hands":
					hands.append(w)
				elif a.size() == 3:
					RoomSnapshot.put(_words, w, corner + Vector2(a[1].to_int(), a[2].to_int()))
				else:
					RoomSnapshot.put(_words, w, _slot(a[1]).global_position)
			"set":
				var object := _object(a[0])
				var to: Vector2i = Vector2i(_rooms[StringName(a[0].get_slice("/", 0))].position) + Vector2i(a[1].to_int(), a[2].to_int())
				if object is Crate:
					object.teleport(Vector2(to) + Vector2(object.rect().size) / 2.0)
				else:
					_main.world.fill_rect(object.rect, &"air")
					object.rect.position = to
					_main.world.fill_rect(object.rect, object.material)
	for i in hands.size():  # side by side and far from every word, so they link and are taken as one piece
		RoomSnapshot.put(_words, hands[i], RoomSnapshot.ASIDE + Vector2(i * Word.SIZE.x, 0))
	_words.snap_now()
	if not hands.is_empty():
		_player.carried = _words.grab(hands[0], true)
	_player.respawn(feet)


## Lets the world come to rest: at least a third of a second, and until the player stands (or hangs still).
func _settle() -> void:
	for i in 120:
		if not await _next():
			return
		if i >= 20 and _player.velocity.length() < 1.0:
			return


# --- playing: input only from here on -------------------------------------------------------

## Waits one tick; false once the route has failed.
func _next() -> bool:
	await _tree.physics_frame
	_tick += 1
	_path.append(_feet())
	if _failed == "" and _main.life.deaths > _route.deaths:
		_failed = "the player died"
	for n in _nevers:
		if _failed != "":
			break
		if n.area.has_area():
			var box := Rect2(_player.position - Vector2(_player.body_size) / 2.0, _player.body_size)
			if box.intersects(Rect2(n.area)):
				_failed = "the player entered the area at %s (never, line %d)" % [_local(_feet()), n.line]
		elif _main.tracker.current == n.room:
			_failed = "the player entered room %s (never, line %d)" % [n.room, n.line]
	return _failed == ""


## An allowed death ends the step it happens in: its keys must not walk the player straight back.
func _just_died() -> bool:
	var died: bool = _main.life.deaths > _deaths_seen
	_deaths_seen = _main.life.deaths
	return died


func _origin() -> Vector2:
	return Vector2(_main.tracker.map.rect(_main.tracker.current).position)


func _local(p: Vector2) -> Vector2i:
	return Vector2i((p - _origin()).round())


func _hold(action: StringName, down := true) -> void:
	if down != Input.is_action_pressed(action):
		if down:
			Input.action_press(action)
		else:
			Input.action_release(action)


## Holds the direction keys of `d` and lets go of the others.
func _steer(d: Vector2i) -> void:
	_hold(&"move_left", d.x < 0)
	_hold(&"move_right", d.x > 0)
	_hold(&"move_up", d.y < 0)
	_hold(&"move_down", d.y > 0)


func _release_all() -> void:
	for action: StringName in Route.KEYS.values():
		_hold(action, false)


## Ticks until `done` returns true; fails after STEP_LIMIT, or `limit` without failing when it is given.
## An allowed death ends the wait, unless it goes on `past_death`.
func _until(done: Callable, waiting_for: String, limit := 0, past_death := false) -> void:
	_just_died()
	for i in (limit if limit > 0 else STEP_LIMIT):
		if done.call():
			return
		if not await _next() or (_just_died() and not past_death):
			return
	if limit == 0:
		_failed = "after 10 seconds, still not %s" % waiting_for


func _wait(ticks: int) -> void:
	await _until(func() -> bool: return false, "", ticks)


func _play(step: Dictionary) -> void:
	var a: PackedStringArray = step.args
	var first := a[0] if a.size() > 0 else ""
	var dir: Vector2i = Route.DIRS.get(first, Vector2i.ZERO)
	match step.verb:
		"walk":
			if dir == Vector2i.ZERO:
				var x := _origin().x + first.to_int()
				await _until(func() -> bool: return _walk_to(x), "at x %s" % first)
			else:
				await _walk_until_blocked(dir)
		"jump":
			if first.is_valid_int():
				await _jump(false, _origin().x + first.to_int(), Vector2i.ZERO)
			else:
				await _jump(a.has("short"), NAN, dir)
		"leap":
			var from := _origin().x + first.to_int()
			var to := _origin().x + a[1].to_int()
			_steer(Vector2i(int(signf(to - from)), 0))
			await _until(func() -> bool: return (_player.position.x - from) * signf(to - from) >= 0.0, "at the jump")
			await _jump(false, to, Vector2i.ZERO)
		"dash":
			_steer(dir)
			_hold(&"dash")
			await _wait(2)
			_hold(&"dash", false)
			await _wait(14)
		"duck":
			_steer(Vector2i.DOWN)
			await _wait(a[0].to_int())
		"climb":
			_steer(dir)
			_hold(&"jump")
			await _wait(a[1].to_int())
		"look":
			_hold(&"look")
			await _wait(2)
			_steer(dir)
			await _wait(a[1].to_int())
		"grab":
			await _grab("" if first == "alone" else first, a.has("alone"))
		"throw", "setdown":
			if _player.carried.is_empty():
				_failed = "nothing in hand"
				return
			_steer(dir if step.verb == "throw" else Vector2i.DOWN)
			await _tap_grab()
			await _until(func() -> bool: return _player.carried.is_empty(), "let go", 20)
			if _failed == "" and not _player.carried.is_empty():
				_failed = "the word is still in hand"
		"restart":
			_hold(&"reload")
			await _wait(36 + (roundi(_main.life.home_hold * 60) if first == "long" else 0))
		"keys":
			for key in first.split("+"):
				_hold(Route.KEYS[key])
			await _wait(a[1].to_int())
		"wait":
			await _wait(a[0].to_int())
		"until":
			var w := _word(a[1]) if first == "home" else null
			await _until(_condition(a), step.text.trim_prefix("until "), 0, true)
			if _failed != "" and w:
				_failed += ": " + _whereabouts(w)
		"expect":
			_expect(a)
		"never":
			var room := StringName(a[1])
			var area := Rect2i()
			if first == "area":
				area = Rect2i(_main.tracker.map.rect(room).position + Vector2i(a[2].to_int(), a[3].to_int()), Vector2i(a[4].to_int(), a[5].to_int()))
			_nevers.append({line = step.line, room = room, area = area})
		"shot":
			if shots_prefix != "":
				await RenderingServer.frame_post_draw
				var err := _tree.root.get_texture().get_image().save_png(shots_prefix + a[0] + ".png")
				if err != OK:
					_failed = "could not save the picture %s%s.png" % [shots_prefix, a[0]]


## Steers towards world `x`, letting go early enough to stop there; true once standing within 2 cells.
func _walk_to(x: float) -> bool:
	var left := x - _player.position.x
	var v := _player.velocity.x
	if absf(left) <= 2.0 and absf(v) < 20.0:
		_steer(Vector2i.ZERO)
		return true
	var gliding := left * v > 0.0 and v * v / (2.0 * _player.run_accel) >= absf(left)
	_steer(Vector2i.ZERO if gliding or absf(left) <= 1.0 else Vector2i(int(signf(left)), 0))
	return false


func _walk_until_blocked(dir: Vector2i) -> void:
	var still := Still.new(_player.position)
	await _until(func() -> bool:
		_steer(dir)
		return still.tick(_player.position), "blocked")


## Staying within 2 cells of one place for a third of a second. Not "no movement at all": pushed against
## rough rock the player trembles.
class Still:
	var _at: Vector2
	var _ticks := 0

	func _init(at: Vector2) -> void:
		_at = at

	func tick(now: Vector2) -> bool:
		_ticks += 1
		if now.distance_to(_at) > 2.0:
			_at = now
			_ticks = 0
		return _ticks > 20


## Presses jump, holds it while rising (2 ticks when `short`) and lands; steers to world `x` when given,
## else holds `dir`. A press that lifts nobody ends after a third of a second.
func _jump(short: bool, x: float, dir: Vector2i) -> void:
	var state := {ticks = 0, left_floor = false}
	_hold(&"jump")
	await _until(func() -> bool:
		if is_nan(x):
			_steer(dir)
		else:
			_walk_to(x)
		if state.ticks >= (2 if short else 3) and (short or _player.velocity.dot(Vector2(_player.gravity)) >= 0.0):
			_hold(&"jump", false)
		state.ticks += 1
		state.left_floor = state.left_floor or not _player.is_on_floor()
		return state.ticks > 3 and _player.is_on_floor() if state.left_floor else state.ticks > 20, "landed")


func _grab(word: String, alone: bool) -> void:
	if not _player.carried.is_empty():
		_failed = "something is already in hand"
		return
	var nearest := _words.nearest_word(_player.position, _player.grab_reach)
	if nearest == null:
		_failed = "no word in reach"
		return
	if word != "" and nearest.text != word:
		_failed = "the nearest word is %s, not %s" % [nearest.text, word]
		return
	if alone:
		_steer(Vector2i.DOWN)
	await _tap_grab()
	await _wait(14)  # the pickup freezes the player this long
	if _failed == "" and _player.carried.is_empty():
		_failed = "the grab took nothing"


func _tap_grab() -> void:
	_hold(&"grab")
	await _wait(2)
	_hold(&"grab", false)


func _condition(a: PackedStringArray) -> Callable:
	var rest := " ".join(a.slice(1))
	match a[0]:
		"ground":
			return func() -> bool: return _player.is_on_floor()
		"live":
			return func() -> bool: return _words.rules.describe().has(rest)
		"gone":
			return func() -> bool: return not _words.rules.describe().has(rest)
		"room":
			return func() -> bool: return _main.tracker.current == StringName(rest)
		"home":
			return func() -> bool: return _is_home(_word(rest))
	var slider := _object(rest)  # still
	var seen := [0, Rect2i()]
	return func() -> bool:
		var now: Rect2i = slider.rect if slider is ObjectSlider else slider.rect()
		seen[0] = seen[0] + 1 if now == seen[1] else 0
		seen[1] = now
		return seen[0] > 15


func _is_home(w: Word) -> bool:
	return not w.carried and w.is_inside_tree() and w.global_position.distance_to(Homing.home_centre(w)) <= Homing.HOME_RADIUS


func _whereabouts(w: Word) -> String:
	return "it is in hand" if w.carried else "it is at %s" % _local(w.global_position)


## Fails the route with what is the case instead.
func _expect(a: PackedStringArray) -> void:
	var rest := " ".join(a.slice(1))
	var live := _words.rules.describe()
	match a[0]:
		"room":
			if _main.tracker.current != StringName(rest):
				_failed = "the player is in room %s" % _main.tracker.current
		"near":
			var reach := a[3].to_int() if a.size() > 3 else NEAR
			var at := _feet() - _origin()
			if at.distance_to(Vector2(a[1].to_int(), a[2].to_int())) > reach:
				_failed = "the player's feet are at %s" % _local(_feet())
		"live":
			if not live.has(rest):
				_failed = "live: " + ", ".join(live)
		"gone":
			if live.has(rest):
				_failed = "it is live"
		"slot":
			var w := _word(a[1])
			if w.slot == null or w.slot != _slot(a[2]):
				_failed = "it is not in that slot" + ("" if w.slot == null else ", but in another")
		"home":
			var w := _word(a[1])
			if not _is_home(w):
				_failed = _whereabouts(w)
		"word":
			var w := _word(a[1])
			var reach := a[4].to_int() if a.size() > 4 else NEAR
			if w.carried or (w.global_position - _origin()).distance_to(Vector2(a[2].to_int(), a[3].to_int())) > reach:
				_failed = _whereabouts(w)
		"hands":
			var held := PackedStringArray()
			for w in _player.carried:
				held.append(w.text)
			var want := PackedStringArray() if rest == "empty" else a.slice(1)
			var text := " ".join(held)
			held.sort()
			want.sort()
			if held != want:
				_failed = "in hand: " + (text if text else "nothing")
		"object":
			var object := _object(a[1])
			if object == null:
				_failed = "it is gone"
				return
			var now: Rect2i = object.rect if object is ObjectSlider else object.rect()
			var room: Room = _rooms[StringName(a[1].get_slice("/", 0))]
			var at := now.position - Vector2i(room.position)
			if (at - Vector2i(a[2].to_int(), a[3].to_int())).length() > 2.0:
				_failed = "it is at %s" % at
		"lit", "dark":
			if _beacon(a[1]).lit != (a[0] == "lit"):
				_failed = "it is dark" if a[0] == "lit" else "it is lit"
		"cell":
			var got: StringName = _main.world.get_material_at(Vector2i(_origin()) + Vector2i(a[1].to_int(), a[2].to_int()))
			if got != StringName(a[3]):
				_failed = "it is %s" % got
		"deaths":
			if _main.life.deaths != a[1].to_int():
				_failed = "%d deaths" % _main.life.deaths
