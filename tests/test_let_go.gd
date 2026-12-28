extends RefCounted
# A word the player lets go of never pushes them: the two pass through each other until it has come to rest beside them.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/world_fixture.gd")

const W := 320
const H := 256
const FLOOR_Y := 200
const X := 160.0
const AIMS: Array = [[&"move_left"], [&"move_right"], [&"move_up"], [&"move_up", &"move_left"], [&"move_up", &"move_right"],
		[&"move_down"], [&"move_down", &"move_left"], [&"move_down", &"move_right"], []]
const KEYS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"grab"]
## What the walls leave free over the floor.
const PLACES := {
	"open": [Rect2i(20, 20, 280, 180)],
	"low roof": [Rect2i(20, FLOOR_Y - 17, 280, 17)],
	"shaft": [Rect2i(150, 20, 20, 180)],
	"chimney": [Rect2i(20, FLOOR_Y - 17, 280, 17), Rect2i(151, 40, 18, 160)],
}

var tree: SceneTree
var _words: WordSystem
var _player: Player
var _piece: Array[Word] = []


## The player in `place`, their feet `above` the floor, with `count` words in hand, linked in the direction of `step`.
func _setup(place: String, floating := false, above := 0, count := 1, step := Vector2(16, 0)) -> void:
	var img := Fixture.image(W, H)
	img.fill_rect(Rect2i(0, 0, W, H), Fixture.ROCK)
	for r: Rect2i in PLACES[place]:
		img.fill_rect(r, Color(0, 0, 0, 0))
	img.fill_rect(Rect2i(2, 2, 16, 48), Color(0, 0, 0, 0))  # where the piece is linked
	img.fill_rect(Rect2i(18, 2, 32, 16), Color(0, 0, 0, 0))
	_player = Fixture.player()
	_player.position = Vector2(X, FLOOR_Y - 8)
	var world := Fixture.make(tree, img, _player)
	_words = WordSystem.new()
	_words.world = world
	tree.root.add_child(_words)
	_player.words = _words
	var lines: Array[String] = ["JUMP IS 1", "JUMP NEED GROUND"]
	if not floating:
		lines.append("GRAVITY IS DOWN")
	_player.rules = Fixture.table(lines)
	_piece.clear()
	for i in count:
		var w := Objects.add_word(_words, [&"DOOR", &"IS", &"UP"][i], Vector2(2, 2) + step * i, &"A")
		w.gravity_direction = Vector2.ZERO if floating else Vector2.DOWN  # MatterSystem's job
		w.linear_damping = MatterRules.STILL_DAMPING if floating else 0.0
		_piece.append(w)
	await Fixture.frames(tree, 2)
	_player.carried = _words.grab(_piece[0], true)
	assert(_player.carried.size() == count, "the piece is linked")
	_player.respawn(Vector2(X, FLOOR_Y - above))
	await Fixture.frames(tree, 1 if above else 5)


func _clear() -> void:
	_hold([])
	for child in tree.root.get_children():
		child.free()


func _hold(keys: Array) -> void:
	for k in KEYS:
		if k in keys:
			Input.action_press(k)
		else:
			Input.action_release(k)


func _let_go(aim: Array) -> void:
	_hold(aim + [&"grab"])
	await Fixture.frames(tree, 2)
	_hold([])


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


## The fastest the player goes sideways and up in the second and a half after letting go: no more than two ticks
## of the aim's own key, and up not at all (in zero G the two ticks steer gently instead).
func _still(place: String, floating: bool, above: int, count: int, step := Vector2(16, 0), ducked := false) -> bool:
	var ok := true
	for aim: Array in AIMS:
		await _setup(place, floating, above, count, step)
		if ducked:
			_hold([&"move_down", &"move_right"])
			await Fixture.frames(tree, 3)
		await _let_go(aim)
		var most := Vector2.ZERO
		var from := _player.position
		for i in 90:
			most = most.max(Vector2(absf(_player.velocity.x), -_player.velocity.y))
			await Fixture.frames(tree, 1)
		var limit := 1.0
		if floating:
			limit += 2.0 * _player.zero_g_accel / 60.0
		else:
			limit = (_player.run_speed if ducked else 2.0 * _player.run_accel / 60.0) + 0.5
		var up_limit := limit if floating else 1.0
		var what := "%s, %s, %d above, %d words, ducked %s, %s" % [place, "weightless" if floating else "heavy", above, count, ducked, aim]
		ok = _expect(most.x <= limit, true, "%s: %.0f sideways" % [what, most.x]) and ok
		ok = _expect(most.y <= up_limit, true, "%s: %.0f up" % [what, most.y]) and ok
		if floating:
			ok = _expect(_player.position.distance_to(from) < 1.0, true, "%s: moved %s" % [what, _player.position - from]) and ok
		_clear()
	return ok


func test_standing() -> bool:
	var ok := true
	for place: String in PLACES:
		for count: int in [1, 2]:
			ok = await _still(place, false, 0, count) and ok
	return ok


func test_a_column() -> bool:
	return await _still("open", false, 0, 3, Vector2(0, 16))


func test_ducked() -> bool:
	var ok := true
	for place: String in PLACES:
		ok = await _still(place, false, 0, 1, Vector2(16, 0), true) and ok
	return ok


func test_in_the_air() -> bool:
	var ok := true
	for place: String in ["open", "shaft", "chimney"]:
		for above: int in [20, 60]:
			ok = await _still(place, false, above, 1) and ok
	return ok


func test_weightless() -> bool:
	var ok := true
	for place: String in PLACES:
		for count: int in [1, 2]:
			ok = await _still(place, true, 0, count) and ok
	return ok


## On the run in a low tunnel, thrown back: no faster than the run.
func test_running_under_a_low_roof() -> bool:
	var ok := true
	for aim: Array in AIMS:
		await _setup("low roof")
		_hold([&"move_right"])
		await Fixture.frames(tree, 15)
		await _let_go(aim)
		_hold([&"move_right"])
		var most := 0.0
		for i in 40:
			most = maxf(most, absf(_player.velocity.x))
			await Fixture.frames(tree, 1)
		ok = _expect(most <= _player.run_speed + 0.5, true, "%.0f, thrown %s" % [most, aim]) and ok
		_clear()
	return ok


## Thrown up, it comes down through the player and stays inside them, at rest. They walk out of it, and then it is solid.
func test_it_is_solid_once_they_are_apart() -> bool:
	await _setup("open")
	await _let_go([&"move_up"])
	await Fixture.frames(tree, 90)
	var word := _piece[0]
	var ok := _expect(word.flight, 0.0, "in flight")
	ok = _expect(absf(word.global_position.x - _player.position.x) < 8.0, true, "it lies in the player") and ok
	_hold([&"jump"])
	await Fixture.frames(tree, 60)
	ok = _expect(_player.is_on_floor() and _player.position.y < word.global_position.y - 15.0, true, "jumped, they land on it") and ok
	_hold([&"move_left"])
	await Fixture.frames(tree, 25)
	_hold([&"move_right"])
	await Fixture.frames(tree, 60)
	ok = _expect(_player.position.x < word.global_position.x - 11.0, true, "it stops them, coming back") and ok
	_clear()
	return ok


## While it lies in the player it is no ground, and they go on standing on the floor.
func test_a_word_inside_carries_nobody() -> bool:
	await _setup("open", false, 40)
	await _let_go([&"move_down"])
	var ok := true
	for i in 90:
		await Fixture.frames(tree, 1)
		ok = _expect(_player.position.y <= FLOOR_Y - 8 + 0.6 and (not _player.is_on_floor() or _player.position.y > FLOOR_Y - 10),
				true, "on the floor only, tick %d at %.1f" % [i, _player.position.y]) and ok
	_clear()
	return ok


## Only the thrower passes through it: it pushes another word as ever, and can be taken in hand again in flight.
func test_others_are_hit() -> bool:
	await _setup("open")
	var other := Objects.add_word(_words, &"ICE", Vector2(X - 8, FLOOR_Y - 80), &"A")
	other.gravity_direction = Vector2.ZERO
	await Fixture.frames(tree, 2)
	var y0 := other.global_position.y
	await _let_go([&"move_up"])
	await Fixture.frames(tree, 20)
	var ok := _expect(other.global_position.y < y0 - 5.0, true, "the other word moved, to %.1f" % other.global_position.y)
	_player.carried = _words.grab(_piece[0], false)
	ok = _expect(_piece[0].unhindered, null, "the joint in hand") and ok
	_clear()
	return ok
