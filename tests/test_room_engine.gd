extends RefCounted
# Room-exact simulation: PixelWorld.active_cells clips the cell sim to a rectangle, and
# PixelRigidBody.paused freezes a body.

const Fixture := preload("res://tests/world_fixture.gd")

const FLOOR_Y := 120

var tree: SceneTree


## 256x128 arena (bedrock border), a rock floor from FLOOR_Y down; `paint` draws more.
func _world(paint: Callable = Callable()) -> PixelWorld:
	var img := Fixture.image(256, 128)
	img.fill_rect(Rect2i(0, FLOOR_Y, 256, 128 - FLOOR_Y), Fixture.ROCK)
	if paint.is_valid():
		paint.call(img)
	var follow := Node2D.new()
	follow.position = Vector2(128, 64)
	return Fixture.make(tree, img, follow)


## Positions of every `mat` cell inside `rect`.
func _cells(world: PixelWorld, rect: Rect2i, mat: StringName) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if world.get_material_at(Vector2i(x, y)) == mat:
				out.append(Vector2i(x, y))
	return out


func test_sand_outside_active_cells_stays() -> bool:
	var world := _world(func(img: Image) -> void:
		img.fill_rect(Rect2i(100, 5, 1, 15), Fixture.SAND)
		img.fill_rect(Rect2i(180, 5, 1, 15), Fixture.SAND))
	world.active_cells = Rect2i(0, 0, 150, 128)
	await Fixture.frames(tree, 60)
	return world.get_material_at(Vector2i(100, 10)) == &"air" and world.get_material_at(Vector2i(180, 10)) == &"sand"


func test_cell_crossing_edge_stops_then_resumes() -> bool:
	var world := _world(func(img: Image) -> void:
		img.fill_rect(Rect2i(120, 60, 29, FLOOR_Y - 60), Fixture.WATER))
	world.active_cells = Rect2i(0, 0, 150, 128)
	await Fixture.frames(tree, 120)
	var outside := Rect2i(150, 0, 106, 128)
	var crossed := _cells(world, outside, &"water")
	await Fixture.frames(tree, 30)
	var still := _cells(world, outside, &"water")
	world.active_cells = outside
	await Fixture.frames(tree, 30)
	var moved := _cells(world, outside, &"water")
	return (not crossed.is_empty() and crossed.all(func(c: Vector2i) -> bool: return c.x <= 155)
		and still == crossed and moved != crossed)


func test_partial_chunk_clip() -> bool:
	var world := _world(func(img: Image) -> void:
		for x: int in [5, 50, 112]:
			img.set_pixel(x, 20, Fixture.SAND))
	world.active_cells = Rect2i(10, 10, 100, 50)
	await Fixture.frames(tree, 60)
	return (world.get_material_at(Vector2i(5, 20)) == &"sand" and world.get_material_at(Vector2i(112, 20)) == &"sand"
		and world.get_material_at(Vector2i(50, 20)) == &"air")


func test_paused_body_frozen() -> bool:
	var world := _world()
	var img := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var body := PixelRigidBody.new()
	body.texture = ImageTexture.create_from_image(img)
	body.pixel_material = &"wood"
	body.position = Vector2(100, 40)
	body.paused = true
	world.add_child(body)
	await Fixture.frames(tree, 30)
	var held := body.global_position.distance_to(Vector2(100, 40)) < 0.5
	body.paused = false
	await Fixture.frames(tree, 30)
	return held and body.global_position.y > 50.0


func test_zero_active_cells_is_old_behaviour() -> bool:
	var world := _world(func(img: Image) -> void:
		img.fill_rect(Rect2i(180, 5, 1, 15), Fixture.SAND))
	world.active_cells = Rect2i(0, 0, 150, 128)
	await Fixture.frames(tree, 10)
	var held := world.get_material_at(Vector2i(180, 10)) == &"sand"
	world.active_cells = Rect2i()
	await Fixture.frames(tree, 60)
	return held and world.active_cells == Rect2i() and world.get_material_at(Vector2i(180, 10)) == &"air"
