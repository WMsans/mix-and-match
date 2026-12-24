extends RefCounted
# PixelWorld.get_cells / set_cells / move_cells: copying, writing and moving rectangles of cells.

const Fixture := preload("res://tests/world_fixture.gd")

const FLOOR_Y := 120
const BLOCK := Rect2i(100, FLOOR_Y - 8, 4, 8)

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


func _count(world: PixelWorld, rect: Rect2i, mat: StringName) -> int:
	var n := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if world.get_material_at(Vector2i(x, y)) == mat:
				n += 1
	return n


## Temperature of one cell, from its 8 bytes (mat u16, temp s16, ...).
func _temp(world: PixelWorld, pos: Vector2i) -> int:
	return world.get_cells(Rect2i(pos, Vector2i.ONE)).decode_s16(2)


func test_round_trip() -> bool:
	var r := Rect2i(40, 100, 16, 16)
	var world := _world(func(img: Image) -> void:
		img.fill_rect(Rect2i(40, 100, 5, 16), Fixture.SAND)
		img.fill_rect(Rect2i(45, 104, 6, 8), Fixture.WATER)
		img.fill_rect(Rect2i(51, 100, 5, 5), Fixture.ROCK))
	var a := world.get_cells(r)
	world.fill_rect(r, &"rock")
	var filled := world.get_cells(r)
	var ok := world.set_cells(r, a)
	return a.size() == r.get_area() * 8 and filled != a and ok and world.get_cells(r) == a


func test_set_cells_rejects_wrong_size() -> bool:
	var world := _world()
	var before := world.get_cells(Rect2i(0, 0, 4, 4))
	return world.set_cells(Rect2i(0, 0, 4, 4), PackedByteArray([1, 2, 3])) == false \
		and world.get_cells(Rect2i(0, 0, 4, 4)) == before


func test_set_cells_wakes_sim() -> bool:
	var world := _world(func(img: Image) -> void:
		img.set_pixel(50, FLOOR_Y - 1, Fixture.SAND))
	await Fixture.frames(tree, 30)  # settle: the chunk sleeps
	var sand := world.get_cells(Rect2i(50, FLOOR_Y - 1, 1, 1))
	world.set_cells(Rect2i(80, 20, 1, 1), sand)
	var placed := world.get_material_at(Vector2i(80, 20)) == &"sand"
	await Fixture.frames(tree, 30)
	return placed and world.get_material_at(Vector2i(80, 20)) == &"air" \
		and _count(world, Rect2i(80, 21, 1, FLOOR_Y - 21), &"sand") == 1


func test_move_cells_shifts_only_material() -> bool:
	var hole := Vector2i(101, FLOOR_Y - 4)
	var hot := Vector2i(102, FLOOR_Y - 6)
	var world := _world(func(img: Image) -> void:
		img.fill_rect(BLOCK, Fixture.WOOD)
		img.set_pixel(hole.x, hole.y, Color(0, 0, 0, 0))
		img.set_pixel(99, FLOOR_Y - 1, Fixture.SAND))  # left of the block: not wood, stays
	world.set_temperature_rect(Rect2i(hot, Vector2i.ONE), 200)
	var ok := world.move_cells(BLOCK, &"wood", Vector2i.RIGHT)
	var moved := BLOCK
	moved.position.x += 1
	return (ok and _count(world, moved, &"wood") == 31
		and world.get_material_at(hole + Vector2i.RIGHT) == &"air"
		and world.get_material_at(hole) == &"wood"
		and _temp(world, hot + Vector2i.RIGHT) == 200
		and _temp(world, hot) != 200
		and _count(world, Rect2i(100, FLOOR_Y - 8, 1, 8), &"air") == 8
		and world.get_material_at(Vector2i(99, FLOOR_Y - 1)) == &"sand")


func test_move_cells_displaces_water() -> bool:
	var room := Rect2i(0, 0, 256, 128)
	var world := _world(func(img: Image) -> void:
		img.fill_rect(BLOCK, Fixture.WOOD)
		img.fill_rect(Rect2i(104, FLOOR_Y - 8, 2, 8), Fixture.WATER))
	var water := _count(world, room, &"water")
	var ok := world.move_cells(BLOCK, &"wood", Vector2i.RIGHT)
	var moved := BLOCK
	moved.position.x += 1
	var block_moved := _count(world, moved, &"wood") == 32
	await Fixture.frames(tree, 60)
	return ok and block_moved and water == 16 and _count(world, room, &"water") == water


func test_move_cells_blocked_by_rock() -> bool:
	var world := _world(func(img: Image) -> void:
		img.fill_rect(BLOCK, Fixture.WOOD)
		img.set_pixel(104, FLOOR_Y - 3, Fixture.ROCK))
	var area := Rect2i(99, FLOOR_Y - 9, 7, 10)
	var before := world.get_cells(area)
	return world.move_cells(BLOCK, &"wood", Vector2i.RIGHT) == false and world.get_cells(area) == before
