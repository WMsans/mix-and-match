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
