extends RefCounted
# Rigid bodies under rules: per-body gravity direction, body_collision, directional buoyancy.

const Fixture := preload("res://tests/world_fixture.gd")

const FLOOR_Y := 120
const POOL := Rect2i(60, 80, 70, FLOOR_Y - 80)

var tree: SceneTree


## 256x128 arena with a rock floor from FLOOR_Y down, a rock wall at the left; `paint` draws more.
func _world(paint: Callable = Callable()) -> PixelWorld:
	var img := Fixture.image(256, 128)
	img.fill_rect(Rect2i(0, FLOOR_Y, 256, 128 - FLOOR_Y), Fixture.ROCK)
	img.fill_rect(Rect2i(0, 0, 8, 128), Fixture.ROCK)
	if paint.is_valid():
		paint.call(img)
	var follow := Node2D.new()
	follow.position = Vector2(128, 64)
	return Fixture.make(tree, img, follow)


func _pool(img: Image) -> void:
	img.fill_rect(Rect2i(POOL.position.x - 4, POOL.position.y - 10, 4, POOL.size.y + 10), Fixture.ROCK)
	img.fill_rect(Rect2i(POOL.end.x, POOL.position.y - 10, 4, POOL.size.y + 10), Fixture.ROCK)
	img.fill_rect(POOL, Fixture.WATER)


func _body(world: PixelWorld, pos: Vector2, size: Vector2i, mat: StringName) -> PixelRigidBody:
	var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var body := PixelRigidBody.new()
	body.texture = ImageTexture.create_from_image(img)
	body.pixel_material = mat
	body.lock_rotation = true
	body.position = pos
	world.add_child(body)
	return body


func _word(world: PixelWorld, pos: Vector2) -> PixelRigidBody:
	return _body(world, pos, Vector2i(16, 8), &"word")


func _wood(world: PixelWorld, pos: Vector2) -> PixelRigidBody:
	return _body(world, pos, Vector2i(8, 8), &"wood")


func test_default_falls() -> bool:
	var world := _world()
	var body := _word(world, Vector2(100, 60))
	await Fixture.frames(tree, 120)
	return absf(body.global_position.y - (FLOOR_Y - 4)) < 2.0


func test_gravity_left() -> bool:
	var world := _world()
	var body := _word(world, Vector2(100, 60))
	body.gravity_direction = Vector2(-1, 0)
	await Fixture.frames(tree, 120)
	return absf(body.global_position.x - 16.0) < 2.0 and absf(body.global_position.y - 60.0) < 2.0


func test_zero_gravity_hangs() -> bool:
	var world := _world()
	var body := _word(world, Vector2(100, 60))
	body.gravity_direction = Vector2.ZERO
	await Fixture.frames(tree, 60)
	return body.global_position.distance_to(Vector2(100, 60)) < 1.0


func test_damped_coast_stops() -> bool:
	var world := _world()
	var body := _word(world, Vector2(20, 60))
	body.gravity_direction = Vector2.ZERO
	body.linear_damping = 6.75
	await Fixture.frames(tree, 2)  # joined
	body.linear_velocity = Vector2(946, 0)
	await Fixture.frames(tree, 300)
	var travelled := body.global_position.x - 20.0
	return travelled > 120.0 and travelled < 160.0 and body.linear_velocity.length() < 1.0


func test_body_collision_off() -> bool:
	var world := _world()
	var lower := _word(world, Vector2(100, FLOOR_Y - 4))
	var upper := _word(world, Vector2(100, 60))
	upper.body_collision = false
	await Fixture.frames(tree, 120)
	return absf(upper.global_position.y - (FLOOR_Y - 4)) < 2.0 and absf(lower.global_position.y - (FLOOR_Y - 4)) < 2.0


func test_body_collision_default_stacks() -> bool:
	var world := _world()
	var lower := _word(world, Vector2(100, FLOOR_Y - 4))
	var upper := _word(world, Vector2(100, 60))
	await Fixture.frames(tree, 120)
	return upper.global_position.y < lower.global_position.y - 6.0


func test_wood_floats() -> bool:
	var world := _world(_pool)
	var body := _wood(world, Vector2(95, 60))
	await Fixture.frames(tree, 240)
	var sum := 0.0  # it bobs on the sloshing water: average over 5 s
	for i in 300:
		await Fixture.frames(tree, 1)
		sum += body.global_position.y
	return absf(sum / 300.0 - (POOL.position.y + 2)) < 6.0


func test_still_water_no_buoyancy() -> bool:
	var world := _world(_pool)
	world.set_matter_rules({&"water": {direction = Vector2i.ZERO}})
	var body := _wood(world, Vector2(95, 60))
	await Fixture.frames(tree, 300)
	return body.global_position.y > FLOOR_Y - 8.0


func test_freeze_around_word_pushes_out() -> bool:
	var world := _world(_pool)
	var word := _word(world, Vector2(95, 60))
	await Fixture.frames(tree, 120)
	world.set_matter_rules({&"water": {hold_temperature = -50}})
	await Fixture.frames(tree, 300)
	# the word's rect less its edge cells, which the scan counts on both sides
	var box := world.scan_boxes(PackedVector2Array([word.global_position]), PackedVector2Array([Vector2(14, 6)]))
	return box["solid"][0] == 0


func test_solid_water_is_terrain() -> bool:
	var world := _world(_pool)
	world.set_matter_rules({&"water": {solid = true}})
	var body := _wood(world, Vector2(95, 50))
	await Fixture.frames(tree, 120)
	return absf(body.global_position.y - (POOL.position.y - 4)) < 2.0
