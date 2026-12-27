extends RefCounted
# A word falling along a wall goes on to the floor: the wall has an edge at every 64th cell (the engine outlines the
# rock chunk by chunk), and a word used to stay on it. What really carries a word still does. The arena is
# test_crates.gd's: chunk borders at y 64, 128 and 192.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/world_fixture.gd")
const Crates := preload("res://tests/test_crates.gd")

const FLOOR_Y := Crates.FLOOR_Y
const WALL := Rect2i(100, 0, 30, 256)

var tree: SceneTree
var _c: Crates


func _setup(rocks: Array[Rect2i] = [WALL]) -> void:
	_c = Crates.new()
	_c.tree = tree
	_c._setup(func(img: Image) -> void:
		for r in rocks:
			img.fill_rect(r, Fixture.ROCK))
	_c._rules([])


func _clear() -> void:
	for child in tree.root.get_children():
		child.free()


## A word with its centre at `at`, moving at `v`, as thrown when that is fast.
func _word(at: Vector2, v := Vector2.ZERO, gravity := Vector2.DOWN) -> Word:
	var w: Word = Objects.add_word(_c.words, &"DOOR", at - Vector2(8, 8), &"A")
	w.gravity_direction = gravity
	w.thrown = v.length() > 100.0
	w.joined.connect(func() -> void: w.linear_velocity = v, CONNECT_ONE_SHOT)
	return w


## Dropped, pushed at the wall, thrown up and thrown down beside it, on both sides of it.
func test_falls_along_a_wall() -> bool:
	var hung := []
	for wall_x: int in [100, 192]:
		for side: int in [-1, 1]:
			for gap: float in [0.0, 0.02]:
				for v: Vector2 in [Vector2.ZERO, Vector2(60, 0), Vector2(0, -300), Vector2(0, 460)]:
					for y: float in [20.0, 47.0, 90.0]:
						_setup([Rect2i(wall_x, 0, 30, 256)])
						var x := wall_x - 8 - gap if side < 0 else wall_x + 38 + gap
						var w := _word(Vector2(x, y), Vector2(-side * v.x, v.y))
						await Fixture.frames(tree, 110)
						if w.get_body_position().y < FLOOR_Y - 8.5:
							hung.append([wall_x, side, gap, v, y, w.get_body_position()])
						_clear()
	return _c._expect(hung.size(), 0, "words hanging, first %s" % [hung.slice(0, 3)])


## Up along the wall, and sideways along the floor and under a ceiling.
func test_falls_under_turned_gravity() -> bool:
	var ok := true
	for y: float in [240.0, 215.0, 170.0]:
		_setup([WALL, Rect2i(0, 0, 320, 10)])
		_c.world.fill_rect(Rect2i(0, FLOOR_Y, 100, 24), &"air")
		var w := _word(Vector2(92, y), Vector2.ZERO, Vector2.UP)
		await Fixture.frames(tree, 110)
		ok = _c._expect(w.get_body_position().y < 18.5, true, "up from %d: %s" % [y, w.get_body_position()]) and ok
		_clear()
	for y: float in [FLOOR_Y - 8.0, 18.0]:
		_setup([Rect2i(0, 0, 320, 10), Rect2i(290, 0, 30, 256)])
		var w := _word(Vector2(20, y), Vector2.ZERO, Vector2.RIGHT)
		await Fixture.frames(tree, 110)
		ok = _c._expect(w.get_body_position().x > 281.5, true, "right at %d: %s" % [y, w.get_body_position()]) and ok
		_clear()
	return ok


## Two welded words, side by side and one over the other.
func test_piece_falls_along_a_wall() -> bool:
	var ok := true
	for step: Vector2 in [Vector2(-16, 0), Vector2(0, 16)]:
		_setup()
		var a := _word(Vector2(92, 30))
		var b := _word(Vector2(92, 30) + step)
		a.text = &"IS"
		await Fixture.frames(tree, 110)
		var low := maxf(a.get_body_position().y, b.get_body_position().y)
		ok = _c._expect([a.links.any(func(n: Node2D) -> bool: return n == b), low > FLOOR_Y - 8.5], [true, true],
				"piece %s: linked, on the floor (%.1f)" % [step, low]) and ok
		_clear()
	return ok


## With a bump of the wall, a grate, a crate or a word under it at the height of the border, it stays there. (One-way
## grates let everything down, so they only carry a word that falls up.)
func test_stays_on_what_carries_it() -> bool:
	var ok := true
	for what: String in ["bump", "slope", "grate", "one-way grate", "crate", "word"]:
		_setup()
		var up := what == "one-way grate"
		var rest := 136.0 if up else 120.0
		match what:
			"bump":
				_c.world.fill_rect(Rect2i(98, 128, 2, 8), &"rock")
			"slope":
				for i in 40:
					_c.world.fill_rect(Rect2i(99 - i, 128 + i, 1 + i, 1), &"rock")
			"grate":
				Objects.add_grate(_c.objects, Rect2i(80, 128, 20, 4), false, &"A")
			"one-way grate":
				Objects.add_grate(_c.objects, Rect2i(80, 124, 20, 4), true, &"A")
			"crate":
				_c.world.fill_rect(Rect2i(80, 144, 20, 8), &"rock")
				_c._crate(84, 128)
			"word":
				_c.world.fill_rect(Rect2i(80, 144, 20, 8), &"rock")
				_word(Vector2(92, 136))
		await Fixture.frames(tree, 10)
		var w := _word(Vector2(92, 156 if up else 100), Vector2.ZERO, Vector2.UP if up else Vector2.DOWN)
		await Fixture.frames(tree, 60)
		var y := w.get_body_position().y
		await Fixture.frames(tree, 60)
		ok = _c._expect([absf(y - rest) < 1.5, absf(w.get_body_position().y - y) < 0.05], [true, true],
				"on a %s: there, still (%.2f, then %s)" % [what, y, w.get_body_position()]) and ok
		_clear()
	return ok


## Dropped on a word, a crate or a lift from many heights, it comes to rest on top: landing, it is pressed cells deep into
## a body for a tick. (A crate never sleeps, nor does what lies on it.)
func test_lands_on_top() -> bool:
	var ok := true
	for what: String in ["word", "crate", "lift"]:
		var off := []
		for height in range(20, 200, 6):
			for dx: float in ([0.0] if what == "crate" else [0.0, 3.0]):  # a crate throws one off centre aside
				_setup([])
				match what:
					"word":
						_word(Vector2(108, FLOOR_Y - 8)).text = &"ICE"
					"crate":
						_c._crate(100, FLOOR_Y - 16)
					"lift":
						Objects.add_slider(_c.objects, &"LIFT", Rect2i(90, FLOOR_Y - 16, 40, 8), RoomObject.Axis.V, true, Vector2i.ZERO, &"A")
				await Fixture.frames(tree, 20)
				var w := _word(Vector2(108 + dx, FLOOR_Y - 24 - height))
				await Fixture.frames(tree, 150)
				if absf(w.get_body_position().y - FLOOR_Y + 24) > 0.5 or not (w.is_sleeping() or what == "crate"):
					off.append([height, dx, w.get_body_position().y, w.is_sleeping()])
				_clear()
		ok = _c._expect(off, [], "not at rest on top of a %s" % what) and ok
	return ok


## Dropped or thrown up, it comes to rest on the player's head, standing or ducking, and doesn't push them aside.
func test_rests_on_the_head() -> bool:
	var ok := true
	for duck: bool in [false, true]:
		for dx: float in [-3.0, 0.0, 3.0]:
			for v: float in [0.0, -300.0]:
				_c = Crates.new()
				_c.tree = tree
				_c._setup(Callable(), Vector2(200, FLOOR_Y - 8))
				_c._rules([])
				if duck:
					Input.action_press(&"move_down")
				await Fixture.frames(tree, 10)
				var x := _c.player.get_body_position().x
				var w := _word(Vector2(200 + dx, FLOOR_Y - 60), Vector2(0, v))
				await Fixture.frames(tree, 150)
				var top := _c.player.get_body_position().y - _c.player.body_size.y / 2.0
				Input.action_release(&"move_down")
				ok = _c._expect([absf(w.get_body_position().y + 8 - top) < 0.5, absf(_c.player.get_body_position().x - x) < 0.1],
						[true, true], "on the head, player still (ducking %s, %.0f off, speed %.0f): word %s, player %s" % [duck, dx, v,
						w.get_body_position(), _c.player.get_body_position()]) and ok
				_clear()
	return ok


## Sixteen words dropped on rough ground lie still in the end.
func test_a_pile_sleeps() -> bool:
	var ok := true
	for s in 6:
		var r := RandomNumberGenerator.new()
		r.seed = s
		var rocks: Array[Rect2i] = [Rect2i(30, 0, 20, 256), Rect2i(170, 0, 40, 256)]
		for i in 14:
			rocks.append(Rect2i(r.randi_range(50, 165), r.randi_range(160, 230), r.randi_range(1, 12), r.randi_range(1, 20)))
		_setup(rocks)
		var pile: Array[Word] = []
		for i in 16:
			pile.append(_word(Vector2(r.randf_range(60, 160), 15)))
			pile[i].text = &"ICE"
			await Fixture.frames(tree, 30)
		await Fixture.frames(tree, 400)
		var awake := pile.filter(func(w: Word) -> bool: return not w.is_sleeping()).size()
		ok = _c._expect(awake, 0, "awake in pile %d" % s) and ok
		_clear()
	return ok
