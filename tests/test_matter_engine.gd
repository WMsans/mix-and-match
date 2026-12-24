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


## Mean position and count of one material over the whole arena.
func _centroid(world: PixelWorld, mat: StringName) -> Vector3:
	var sum := Vector2.ZERO
	var n := 0
	for y in 128:
		for x in 256:
			if world.get_material_at(Vector2i(x, y)) == mat:
				sum += Vector2(x, y)
				n += 1
	return Vector3(sum.x / maxf(n, 1), sum.y / maxf(n, 1), n)


## Every cell position holding `mat`, in scan order.
func _cells(world: PixelWorld, mat: StringName) -> PackedVector2Array:
	var out := PackedVector2Array()
	for y in 128:
		for x in 256:
			if world.get_material_at(Vector2i(x, y)) == mat:
				out.append(Vector2(x, y))
	return out


func test_sand_left_moves_left() -> bool:
	var world := _world()
	world.fill_rect(Rect2i(120, 60, 10, 10), &"sand")
	world.set_matter_rules({&"sand": {direction = Vector2i(-1, 0)}})
	world.step(120)
	var c := _centroid(world, &"sand")
	return c.z == 100 and c.x < 12.0 and _count(world, Rect2i(0, 0, 14, 128), &"sand") == 100


func test_sand_down_left_pours_diagonally() -> bool:
	var world := _world()
	world.fill_rect(Rect2i(120, 20, 10, 10), &"sand")
	var before := _centroid(world, &"sand")
	world.set_matter_rules({&"sand": {direction = Vector2i(-1, 1)}})
	world.step(20)
	var after := _centroid(world, &"sand")
	var dx := before.x - after.x
	var dy := after.y - before.y
	return dx > 5.0 and dy > 5.0 and absf(dx - dy) < 0.5 * maxf(dx, dy)


func test_water_up_rises() -> bool:
	var world := _world(func(img: Image) -> void: img.fill_rect(Rect2i(100, 100, 20, 20), Fixture.WATER))
	world.set_matter_rules({&"water": {direction = Vector2i(0, -1)}})
	world.step(120)
	var c := _centroid(world, &"water")
	return c.z == 400 and c.y < 12.0 and _count(world, Rect2i(0, 0, 256, 14), &"water") == 400


func test_still_water_stays() -> bool:
	var world := _world(_water_column)
	world.set_matter_rules({&"water": {direction = Vector2i.ZERO}})
	world.step(60)
	return _count(world, Rect2i(100, 40, 10, 20), &"water") == 200


func test_gas_follows_rule() -> bool:
	var world := _world()
	world.fill_rect(Rect2i(120, 50, 6, 6), &"steam")
	world.set_matter_rules({&"steam": {direction = Vector2i(0, 1)}})
	world.step(120)
	var c := _centroid(world, &"steam")
	return c.z > 0 and c.y > 64.0


func test_direction_change_restarts_speed() -> bool:
	# Isolated drops (no neighbours to block or spread into) so only the speed matters.
	var world := _world(func(img: Image) -> void:
		for i in 10:
			img.set_pixel(100 + 4 * i, 40, Fixture.WATER))
	world.step(8)  # still falling: each drop carries speed ~8
	var before := _cells(world, &"water")
	world.set_matter_rules({&"water": {direction = Vector2i(0, -1)}})
	world.step(1)
	var after := _cells(world, &"water")
	if before.size() != 10 or after.size() != 10:
		return false
	for i in 10:  # scan order is row-major, so drops keep their order; the x column is fixed
		if absf(after[i].y - before[i].y) > 1.0 or after[i].x != before[i].x:
			return false
	return true


func test_diagonal_water_settles() -> bool:
	var world := _world(func(img: Image) -> void: img.fill_rect(Rect2i(120, 60, 12, 12), Fixture.WATER))
	world.set_matter_rules({&"water": {direction = Vector2i(-1, 1)}})
	world.step(300)
	var snap := _cells(world, &"water")
	world.step(30)
	return snap == _cells(world, &"water") and snap.size() == 144 \
			and world.get_material_at(Vector2i(0, FLOOR_Y - 1)) == &"water"


## Particles are cells: under ROCK IS NOT SOLID they still stop on rock instead of landing inside it.
func test_particles_stop_on_not_solid_rock() -> bool:
	var slab := Rect2i(60, 80, 140, 20)
	var floor_rect := Rect2i(0, FLOOR_Y, 256, 128 - FLOOR_Y)
	var world := _world(func(img: Image) -> void: img.fill_rect(slab, Fixture.ROCK))
	world.set_matter_rules({&"rock": {not_solid = true}, &"sand": {direction = Vector2i(0, 1)}})
	var slab_rock := _count(world, slab, &"rock")
	var floor_rock := _count(world, floor_rect, &"rock")
	world.spawn_particles(&"sand", Vector2(128, 40), Vector2(0, 300), 60, 0.5)
	world.step(60)
	return _count(world, slab, &"rock") == slab_rock and _count(world, floor_rect, &"rock") == floor_rock \
		and _count(world, Rect2i(0, 0, 256, 80), &"sand") > 0


## Lowest water row in x 90..119 after 12 ticks of a 10x10 block dropped from the top, under `rules`.
func _water_drop(rules: Dictionary, cold: bool) -> int:
	var world := _world(func(img: Image) -> void: img.fill_rect(Rect2i(100, 0, 10, 10), Fixture.WATER))
	world.set_matter_rules(rules)
	if cold:
		world.set_temperature_rect(Rect2i(100, 0, 10, 10), -50)
	world.step(12)
	var lowest := -1
	for y in 128:
		for x in range(90, 120):
			if world.get_material_at(Vector2i(x, y)) == &"water":
				lowest = maxi(lowest, y)
	for c: Node in tree.root.get_children():
		c.free()
	return lowest


## WATER IS COLD + ICE IS WATER: the freeze yields water again, which leaves the cell alone, so cold
## water falls like warm water instead of restarting from rest every tick.
func test_cold_water_redirected_freeze_falls() -> bool:
	var warm := _water_drop({&"water": {direction = Vector2i(0, 1)}}, false)
	var cold := _water_drop({&"water": {direction = Vector2i(0, 1), hold_temperature = -50}, &"ice": {into = [&"water"]}}, true)
	return warm > 30 and absi(warm - cold) <= 2


## Pulling SOLID restarts the matter from rest: a drop held mid-fall moves at most a cell the tick after.
func test_release_solid_restarts_speed() -> bool:
	var world := _world(func(img: Image) -> void:
		for i in 10:
			img.set_pixel(100 + 4 * i, 40, Fixture.WATER))
	world.step(8)  # still falling: each drop carries speed ~8
	world.set_matter_rules({&"water": {solid = true}})
	world.step(1)
	var before := _cells(world, &"water")
	world.set_matter_rules({})
	world.step(1)
	var after := _cells(world, &"water")
	if before.size() != 10 or after.size() != 10:
		return false
	for i in 10:
		if absf(after[i].y - before[i].y) > 1.0 or after[i].x != before[i].x:
			return false
	return true
