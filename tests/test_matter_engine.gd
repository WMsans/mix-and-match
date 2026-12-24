extends RefCounted
# Per-material matter rules in the engine: SOLID / NOT SOLID, set_matter_rules.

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


func _water_column(img: Image) -> void:
	img.fill_rect(Rect2i(100, 40, 10, 20), Fixture.WATER)


func test_defaults_unchanged() -> bool:
	var world := _world(func(img: Image) -> void: img.set_pixel(128, 10, Fixture.SAND))
	world.step(60)
	return world.get_material_at(Vector2i(128, FLOOR_Y - 1)) == &"sand" \
		and world.get_material_at(Vector2i(128, 10)) == &"air"


func test_solid_water_stops_and_collides() -> bool:
	var world := _world(_water_column)
	var before := _count(world, Rect2i(100, 40, 10, 20), &"water")
	world.set_matter_rules({&"water": {solid = true}})
	world.step(30)
	var after := _count(world, Rect2i(100, 40, 10, 20), &"water")
	var blocked := world.probe_boxes(PackedVector2Array([Vector2(104.5, 50.5)]),
			PackedVector2Array([Vector2(1, 1)]), PixelWorld.RAY_SOLID)
	return before == 200 and after == 200 and blocked[0] == 1


func test_release_solid_falls() -> bool:
	var world := _world(_water_column)
	world.set_matter_rules({&"water": {solid = true}})
	world.step(30)
	world.set_matter_rules({})
	world.step(60)
	return _count(world, Rect2i(0, 40, 256, 20), &"water") == 0 \
		and _count(world, Rect2i(0, 100, 256, FLOOR_Y - 100), &"water") == 200


func test_not_solid_rock_passes() -> bool:
	var world := _world(func(img: Image) -> void: img.fill_rect(Rect2i(100, 80, 10, 4), Fixture.ROCK))
	var centres := PackedVector2Array([Vector2(104.5, 81.5)])
	var sizes := PackedVector2Array([Vector2(1, 1)])
	if world.probe_boxes(centres, sizes, PixelWorld.RAY_SOLID)[0] != 1:
		return false
	world.set_matter_rules({&"rock": {not_solid = true}})
	world.step(30)
	return world.probe_boxes(centres, sizes, PixelWorld.RAY_SOLID)[0] == 0 \
		and _count(world, Rect2i(100, 80, 10, 4), &"rock") == 40


func test_toggle_solid_conserves_cells() -> bool:
	var world := _world(_water_column)
	for i in 120:
		world.set_matter_rules({&"water": {solid = true}} if i % 2 == 0 else {})
		world.step(1)
	return _count(world, Rect2i(0, 0, 256, 128), &"water") == 200


func test_unknown_material_ignored() -> bool:
	var world := _world(func(img: Image) -> void: img.set_pixel(128, 10, Fixture.SAND))
	world.set_matter_rules({&"nope": {}})
	world.step(60)
	return world.get_material_at(Vector2i(128, FLOOR_Y - 1)) == &"sand"
