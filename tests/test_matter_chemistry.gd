extends RefCounted
# Chemistry rules in the engine: held temperature, NOT HOT, spreading transforms, HAS.

const Fixture := preload("res://tests/world_fixture.gd")

const FLOOR_Y := 120

var tree: SceneTree


## 256x128 closed arena with a rock floor from FLOOR_Y down; `paint` draws more.
func _world(paint: Callable) -> PixelWorld:
	var img := Fixture.image(256, 128)
	img.fill_rect(Rect2i(0, FLOOR_Y, 256, 128 - FLOOR_Y), Fixture.ROCK)
	paint.call(img)
	var follow := Node2D.new()
	follow.position = Vector2(128, 64)
	return Fixture.make(tree, img, follow)


func _count(world: PixelWorld, mat: StringName) -> int:
	return _count_in(world, Rect2i(0, 0, 256, 128), mat)


func _count_in(world: PixelWorld, rect: Rect2i, mat: StringName) -> int:
	var n := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if world.get_material_at(Vector2i(x, y)) == mat:
				n += 1
	return n


## A pool resting on the floor: 32 wide, 16 tall.
func _pool(mat: Color) -> Callable:
	return func(img: Image) -> void: img.fill_rect(Rect2i(100, FLOOR_Y - 16, 32, 16), mat)


## A free-standing 32x32 block in the air.
func _block(mat: Color) -> Callable:
	return func(img: Image) -> void: img.fill_rect(Rect2i(100, 40, 32, 32), mat)


func test_water_cold_freezes_gradually() -> bool:
	var world := _world(_pool(Fixture.WATER))
	world.set_matter_rules({&"water": {hold_temperature = -50}})
	var mixed := false
	for i in 240:
		world.step(1)
		if _count(world, &"water") > 0 and _count(world, &"ice") > 0:
			mixed = true
	return mixed and _count(world, &"water") == 0 and _count(world, &"ice") == 512


func test_wood_hot_burns() -> bool:
	var world := _world(_pool(Fixture.WOOD))
	world.set_matter_rules({&"wood": {hold_temperature = 1500}})
	world.step(600)
	return _count(world, &"wood") == 0


func test_lava_cold_becomes_rock() -> bool:
	var world := _world(_pool(Fixture.LAVA))
	world.set_matter_rules({&"lava": {hold_temperature = -50}})
	world.step(240)
	return _count(world, &"lava") == 0 and _count(world, &"rock") > 512


func test_lava_not_hot_cools_to_rock() -> bool:
	var plain := _world(_pool(Fixture.LAVA))
	plain.step(600)
	var unfixed := _world(_pool(Fixture.LAVA))
	unfixed.set_matter_rules({&"lava": {unfix = true}})
	unfixed.step(600)
	var floor_rock := 256 * (128 - FLOOR_Y)
	return _count(plain, &"rock") == floor_rock and _count(unfixed, &"rock") > floor_rock


func test_rock_to_sand_from_surface() -> bool:
	var world := _world(_block(Fixture.ROCK))
	world.set_matter_rules({&"rock": {into = [&"sand"]}})
	world.step(8)
	var edge_sand := _count(world, &"sand") > 0
	var centre_rock := world.get_material_at(Vector2i(116, 56)) == &"rock"
	world.step(232)
	# the floor is rock too and borders air, so it converts as well: no rock is left anywhere
	return edge_sand and centre_rock and _count(world, &"rock") == 0


func test_breaking_transform_stops() -> bool:
	var world := _world(_block(Fixture.ROCK))
	world.set_matter_rules({&"rock": {into = [&"sand"]}})
	var start := _count(world, &"rock")
	world.step(8)
	world.set_matter_rules({})
	var before := _count(world, &"rock")
	world.step(60)
	return before < start and _count(world, &"rock") == before


func test_produced_follows_transform() -> bool:
	var world := _world(_pool(Fixture.WATER))
	world.set_matter_rules({&"water": {hold_temperature = -50}, &"ice": {into = [&"water"]}})
	world.step(240)
	return _count(world, &"ice") == 0 and _count(world, &"water") == 512


func test_ice_has_lava_on_melt() -> bool:
	var world := _world(_pool(Fixture.ICE))
	world.set_matter_rules({&"ice": {hold_temperature = 1500, leaves = [&"lava"]}})
	world.step(120)
	return _count(world, &"lava") > 0 and _count(world, &"water") == 0


func test_wood_has_sand_on_burn() -> bool:
	var world := _world(_pool(Fixture.WOOD))
	world.set_matter_rules({&"wood": {hold_temperature = 1500, leaves = [&"sand"]}})
	world.step(600)
	return _count(world, &"sand") > 0


# A rule formed while its room is paused does nothing there until the player arrives.
func test_paused_chunk_transforms_on_wake() -> bool:
	var img := Fixture.image(1024, 128)
	var block := Rect2i(900, 40, 32, 32)
	img.fill_rect(block, Fixture.ROCK)
	var follow := Node2D.new()
	follow.position = Vector2(50, 64)
	var world := Fixture.make(tree, img, follow)
	world.set_matter_rules({&"rock": {into = [&"sand"]}})
	world.step(60)
	var untouched := _count_in(world, block, &"rock") == 1024
	follow.position = Vector2(900, 64)
	world.step(240)
	return untouched and _count_in(world, Rect2i(0, 0, 1024, 128), &"rock") == 0
