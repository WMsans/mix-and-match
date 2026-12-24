extends RefCounted
# One sweep per direction in use: streams stay whole along any direction, and the tick stays
# identical single-threaded and on the pool.

const Fixture := preload("res://tests/world_fixture.gd")

const FLOOR_Y := 120

var tree: SceneTree


## 256x128 arena with a rock floor from FLOOR_Y down; `paint` draws more.
func _world(paint: Callable) -> PixelWorld:
	var img := Fixture.image(256, 128)
	img.fill_rect(Rect2i(0, FLOOR_Y, 256, 128 - FLOOR_Y), Fixture.ROCK)
	paint.call(img)
	var follow := Node2D.new()
	follow.position = Vector2(128, 64)
	return Fixture.make(tree, img, follow)


## True when, in every column x of `xs`, the cells of `mat` form one unbroken vertical run.
func _columns_contiguous(world: PixelWorld, xs: Array, mat: StringName) -> bool:
	for x: int in xs:
		var top := 1 << 30
		var bottom := -1
		var n := 0
		for y in 128:
			if world.get_material_at(Vector2i(x, y)) == mat:
				top = mini(top, y)
				bottom = maxi(bottom, y)
				n += 1
		if n == 0 or bottom - top + 1 != n:
			return false
	return true


func _count(world: PixelWorld, size: Vector2i, mat: StringName) -> int:
	var n := 0
	for y in size.y:
		for x in size.x:
			if world.get_material_at(Vector2i(x, y)) == mat:
				n += 1
	return n


# The column straddles a chunk row border (y 64) and a chunk column border (x 64).
func test_rising_column_stays_contiguous() -> bool:
	var world := _world(func(img: Image) -> void: img.fill_rect(Rect2i(60, 56, 8, 64), Fixture.WATER))
	world.set_matter_rules({&"water": {direction = Vector2i(0, -1)}})
	world.step(10)
	return _count(world, Vector2i(256, 128), &"water") == 512 \
		and _columns_contiguous(world, range(60, 68), &"water")


func test_falling_unchanged() -> bool:
	var world := _world(func(img: Image) -> void: img.fill_rect(Rect2i(60, 0, 8, 64), Fixture.WATER))
	world.step(10)
	return _count(world, Vector2i(256, 128), &"water") == 512 \
		and _columns_contiguous(world, range(60, 68), &"water")


## Runs a 4x4 sand faucet for 40 ticks: its air cells refilled before every tick.
func _faucet(faucet: Rect2i, rules: Dictionary) -> PixelWorld:
	var world := _world(func(_img: Image) -> void: pass)
	world.set_matter_rules(rules)
	for i in 40:
		for y in range(faucet.position.y, faucet.end.y):
			for x in range(faucet.position.x, faucet.end.x):
				if world.get_material_at(Vector2i(x, y)) == &"air":
					world.set_cell(Vector2i(x, y), &"sand")
		world.step(1)
	return world


# A faucet stream thins into clumps as it speeds up; one that runs left from the right wall
# must clump exactly like the same faucet falling, turned on its side - no extra gaps where
# the scan meets the stream head-on or where it crosses chunk borders (x 192, 128).
func test_sideways_stream_matches_falling() -> bool:
	var falling := _faucet(Rect2i(100, 0, 4, 4), {})
	var sideways := _faucet(Rect2i(252, 60, 4, 4), {&"sand": {direction = Vector2i(-1, 0)}})
	var cells := 0
	for d in 90:  # the falling stream's in-flight part, above its pile
		for k in 4:
			var fell := falling.get_material_at(Vector2i(100 + k, d)) == &"sand"
			if fell != (sideways.get_material_at(Vector2i(255 - d, 60 + k)) == &"sand"):
				return false
			cells += int(fell)
	return cells > 40


## The same scene in a single-threaded world and a 4-worker one; `rules` set on both.
func _thread_equal(rules: Dictionary, steam: bool) -> bool:
	var size := Vector2i(512, 256)
	var img := Fixture.image(size.x, size.y)
	img.fill_rect(Rect2i(0, 240, 512, 16), Fixture.ROCK)
	for i in 8:
		var x := 20 + i * 61
		img.fill_rect(Rect2i(x, 150 + (i % 3) * 20, 40, 4), Fixture.ROCK)  # shelves
		img.fill_rect(Rect2i(x - 6, 40 + (i % 4) * 22, 24, 30), Fixture.SAND)
		img.fill_rect(Rect2i(x + 14, 100 + (i % 2) * 30, 28, 24), Fixture.WATER)
	var worlds: Array[PixelWorld] = []
	for threads: int in [0, 4]:
		var follow := Node2D.new()
		follow.position = Vector2(256, 128)
		var world := Fixture.make(tree, img, follow, threads)
		if steam:
			for i in 8:
				world.fill_rect(Rect2i(40 + i * 61, 4 + (i % 3) * 30, 20, 16), &"steam")
		world.set_matter_rules(rules)
		worlds.append(world)
	for world in worlds:
		world.step(120)
	for y in size.y:
		for x in size.x:
			var p := Vector2i(x, y)
			if worlds[0].get_material_at(p) != worlds[1].get_material_at(p):
				return false
	return true


func test_two_directions_thread_equal() -> bool:
	return _thread_equal({&"water": {direction = Vector2i(0, -1)}}, false)


func test_three_directions_thread_equal() -> bool:
	return _thread_equal({
		&"sand": {direction = Vector2i(-1, 0)},
		&"water": {direction = Vector2i(0, -1)},
		&"steam": {direction = Vector2i(0, 1)},
	}, true)
