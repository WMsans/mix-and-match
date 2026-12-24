extends RefCounted
# WEAK crumbling, the temperature rect and the SOLID / NOT SOLID / WEAK looks.
# The look ramp advances once per physics tick, so step(n) is n frames.

const Fixture := preload("res://tests/world_fixture.gd")

const FLOOR_Y := 120

var tree: SceneTree


## 256x128 arena with a rock floor from FLOOR_Y down; `paint` draws more.
func _world(paint: Callable = Callable()) -> PixelWorld:
	var img := Fixture.image(256, 128)
	img.fill_rect(Rect2i(0, FLOOR_Y, 256, 128 - FLOOR_Y), Fixture.ROCK)
	if paint.is_valid():
		paint.call(img)
	var follow := Node2D.new()
	follow.position = Vector2(128, 64)
	return Fixture.make(tree, img, follow)


func _count(world: PixelWorld, rect: Rect2i, mat: StringName) -> int:
	var n := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if world.get_material_at(Vector2i(x, y)) == mat:
				n += 1
	return n


func _slab(img: Image) -> void:
	img.fill_rect(Rect2i(0, 0, 64, 64), Fixture.ROCK)


func _colors(world: PixelWorld, rect: Rect2i) -> Array[Color]:
	var out: Array[Color] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			out.append(world.get_color_at(Vector2i(x, y)))
	return out


func _changed(a: Array[Color], b: Array[Color]) -> int:
	var n := 0
	for i in a.size():
		if a[i] != b[i]:
			n += 1
	return n


func test_weak_rock_hole() -> bool:
	var world := _world(_slab)
	world.set_matter_rules({&"rock": {weak = true}})
	var n := world.crumble(Vector2i(32, 32), 8)
	return n >= 120 and n <= 260 \
		and world.get_material_at(Vector2i(32, 32)) == &"air" \
		and world.get_material_at(Vector2i(32, 52)) == &"rock"


func test_not_weak_untouched() -> bool:
	var world := _world(_slab)
	var n := world.crumble(Vector2i(32, 32), 8)
	return n == 0 and _count(world, Rect2i(0, 0, 64, 64), &"rock") == 4096


func test_bedrock_survives() -> bool:
	var world := _world(func(img: Image) -> void:
		_slab(img)
		img.set_pixel(32, 32, Fixture.BEDROCK))
	world.set_matter_rules({&"rock": {weak = true}})
	world.crumble(Vector2i(32, 32), 8)
	return world.get_material_at(Vector2i(32, 32)) == &"bedrock" \
		and world.get_material_at(Vector2i(34, 32)) == &"air"


func test_crumble_leaves_product() -> bool:
	var world := _world(func(img: Image) -> void: img.fill_rect(Rect2i(100, 90, 40, 30), Fixture.ROCK))
	world.set_matter_rules({&"rock": {weak = true, leaves = [&"sand"]}})
	var n := world.crumble(Vector2i(120, 95), 8)
	world.step(120)
	var sand := _count(world, Rect2i(0, 0, 256, 128), &"sand")
	return n > 0 and sand >= n * 9 / 10 and sand <= n


## A product that is not a powder or liquid still becomes real cells.
func test_crumble_leaves_solid_product() -> bool:
	var world := _world(func(img: Image) -> void: img.fill_rect(Rect2i(100, 90, 40, 30), Fixture.ROCK))
	world.set_matter_rules({&"rock": {weak = true, leaves = [&"wood"]}})
	var n := world.crumble(Vector2i(120, 95), 8)
	world.step(120)
	var wood := _count(world, Rect2i(0, 0, 256, 128), &"wood")
	return n > 0 and wood >= n * 9 / 10 and wood <= n


func test_temperature_rect_lights_wood() -> bool:
	var world := _world(func(img: Image) -> void: img.fill_rect(Rect2i(100, 80, 20, 20), Fixture.WOOD))
	var before := _count(world, Rect2i(0, 0, 256, 128), &"wood")
	world.set_temperature_rect(Rect2i(100, 80, 20, 1), 1500)
	world.step(120)
	return _count(world, Rect2i(0, 0, 256, 128), &"fire") > 0 \
		or _count(world, Rect2i(0, 0, 256, 128), &"wood") < before


func test_solid_look_spreads() -> bool:
	var rect := Rect2i(100, 40, 10, 20)
	var world := _world(func(img: Image) -> void: img.fill_rect(rect, Fixture.WATER))
	var before := _colors(world, rect)
	world.set_matter_rules({&"water": {solid = true}})
	world.step(1)
	var first := _changed(before, _colors(world, rect))
	world.step(12)
	var last := _changed(before, _colors(world, rect))
	return first > 0 and first < before.size() and last == before.size()


func test_not_solid_faded() -> bool:
	var world := _world(func(img: Image) -> void: img.fill_rect(Rect2i(100, 80, 10, 4), Fixture.ROCK))
	world.set_matter_rules({&"rock": {not_solid = true}})
	world.step(13)
	return world.get_color_at(Vector2i(104, 81)).a < 0.5


## Ruling 7: a crumble product is a fresh cell at its own temperature, so lava from cold ice stays lava.
func test_crumble_product_own_temperature() -> bool:
	var world := _world(func(img: Image) -> void: img.fill_rect(Rect2i(0, 0, 64, 64), Fixture.ICE))
	world.set_matter_rules({&"ice": {weak = true, leaves = [&"lava"]}, &"lava": {direction = Vector2i(0, 1)}})
	var all := Rect2i(0, 0, 256, 128)
	var rock := _count(world, all, &"rock")
	var n := world.crumble(Vector2i(32, 32), 8)
	world.step(90)
	return n > 0 and _count(world, all, &"lava") >= n * 9 / 10 and _count(world, all, &"rock") == rock
