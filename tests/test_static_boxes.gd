extends RefCounted
# PixelWorld.add_static_box / remove_static_box: Box2D walls for bodies only (grates), solid or
# passable along one direction.

const Fixture := preload("res://tests/world_fixture.gd")
const Buttons := preload("res://tests/test_player_buttons.gd")

const FLOOR_Y := 120
const BOX := Rect2i(40, 60, 64, 4)  # rows 60-63
const DOWN := Vector2i(0, 1)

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


## A 16x8 word body centred at `pos`.
func _word(world: PixelWorld, pos: Vector2) -> PixelRigidBody:
	var img := Image.create_empty(16, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var body := PixelRigidBody.new()
	body.texture = ImageTexture.create_from_image(img)
	body.pixel_material = &"word"
	body.lock_rotation = true
	body.position = pos
	world.add_child(body)
	return body


func test_box_stops_body() -> bool:
	var world := _world()
	var id: int = world.add_static_box(BOX, Vector2i.ZERO)
	var body := _word(world, Vector2(72, 30))
	await Fixture.frames(tree, 60)
	return id >= 0 and body.global_position.y + 4.0 <= BOX.position.y + 0.5 and body.global_position.y > 50.0


func test_matter_passes_box() -> bool:
	var world := _world(func(img: Image) -> void:
		img.fill_rect(Rect2i(64, 20, 8, 10), Fixture.SAND))
	world.add_static_box(BOX, Vector2i.ZERO)
	await Fixture.frames(tree, 120)
	var below := 0
	for x in range(40, 104):
		if world.get_material_at(Vector2i(x, FLOOR_Y - 1)) == &"sand":
			below += 1
	return below > 0


func test_pass_dir_down_lets_body_fall_through() -> bool:
	var world := _world()
	world.add_static_box(BOX, DOWN)
	var body := _word(world, Vector2(72, 30))
	await Fixture.frames(tree, 60)
	return body.global_position.y - 4.0 >= BOX.end.y


func test_pass_dir_down_blocks_from_below() -> bool:
	var world := _world()
	world.add_static_box(BOX, DOWN)
	var body := _word(world, Vector2(72, 96))
	await Fixture.frames(tree, 1)  # registered with Box2D: a velocity set before that is lost
	body.linear_velocity = Vector2(0, -400)
	var top := body.global_position.y
	for i in 60:
		await Fixture.frames(tree, 1)
		top = minf(top, body.global_position.y)
	# it reached the box (400 c/s against 1800 c/s² would carry its top to y 48) and never got into it
	return top - 4.0 >= BOX.end.y - 0.5 and top - 4.0 <= BOX.end.y + 2.0


func test_player_stopped_by_box() -> bool:
	var b := Buttons.new()
	b.tree = tree
	var player: Player = await b._setup([])
	var world: PixelWorld = tree.get_first_node_in_group("pixel_world")
	var wall := Rect2i(260, 150, 4, 50)  # down to the floor at row 200
	world.add_static_box(wall, Vector2i.ZERO)
	var furthest := player.position.x
	Input.action_press(&"move_right")
	for i in 60:
		await Fixture.frames(tree, 1)
		furthest = maxf(furthest, player.position.x)
	Input.action_release(&"move_right")
	# it walked up to the wall and stayed left of it
	return furthest + player.hitbox_size.x * 0.5 <= wall.position.x + 0.5 and furthest > 250.0


## The body resting on the box (asleep by then) falls once the box goes.
func test_remove_box() -> bool:
	var world := _world()
	var id: int = world.add_static_box(BOX, Vector2i.ZERO)
	var body := _word(world, Vector2(72, 30))
	await Fixture.frames(tree, 120)
	var rested := body.global_position.y < BOX.position.y
	world.remove_static_box(id)
	await Fixture.frames(tree, 60)
	return rested and body.global_position.y > FLOOR_Y - 10


## The grid queries see a box with RAY_SOLID: a ray, a sweep and a probe all stop at a two-way box.
func test_queries_hit_two_way_box() -> bool:
	var world := _world()
	world.add_static_box(BOX, Vector2i.ZERO)
	var ray: Dictionary = world.raycast(Vector2(72.5, 30.5), Vector2(72.5, 110.5), PixelWorld.RAY_SOLID)
	var swept: Dictionary = world.sweep_boxes([Vector2(72, 30)], [Vector2(72, 110)], [Vector2(16, 8)], PixelWorld.RAY_SOLID)
	var probes := world.probe_boxes([Vector2(72, 62), Vector2(72, 40), Vector2(72, 62)],
			[Vector2(8, 8), Vector2(8, 8), Vector2(8, 8)], PixelWorld.RAY_SOLID)
	var liquid := world.probe_boxes([Vector2(72, 62)], [Vector2(8, 8)], PixelWorld.RAY_LIQUID)
	return (_expect(ray.get("position"), Vector2i(72, BOX.position.y), "ray hit")
		and _expect(ray.get("collider"), null, "ray collider")
		and _expect(swept["position"][0], Vector2(72, BOX.position.y - 4), "sweep end")
		and _expect(swept["stopped"][0] & PixelWorld.STOPPED_Y, PixelWorld.STOPPED_Y, "sweep stopped")
		and _expect(swept["sides"][0] & PixelWorld.SIDE_FLOOR, PixelWorld.SIDE_FLOOR, "sweep floor side")
		and _expect(probes, PackedByteArray([1, 0, 1]), "probes")
		and _expect(liquid, PackedByteArray([0]), "probe without RAY_SOLID"))


## A one-way box counts only against its pass direction (sideways counts too), never for a probe.
func test_queries_respect_one_way_box() -> bool:
	var world := _world()
	world.add_static_box(BOX, DOWN)
	var down: Dictionary = world.raycast(Vector2(72.5, 30.5), Vector2(72.5, 125.5), PixelWorld.RAY_SOLID)
	var up: Dictionary = world.raycast(Vector2(72.5, 100.5), Vector2(72.5, 30.5), PixelWorld.RAY_SOLID)
	var side: Dictionary = world.raycast(Vector2(20.5, 61.5), Vector2(120.5, 61.5), PixelWorld.RAY_SOLID)
	var swept: Dictionary = world.sweep_boxes([Vector2(72, 30), Vector2(72, 100)], [Vector2(72, 116), Vector2(72, 30)],
			[Vector2(16, 8), Vector2(16, 8)], PixelWorld.RAY_SOLID)
	var probe := world.probe_boxes([Vector2(72, 62)], [Vector2(8, 8)], PixelWorld.RAY_SOLID)
	return (_expect(down.get("position"), Vector2i(72, FLOOR_Y), "down ray passes to the floor")
		and _expect(up.get("position"), Vector2i(72, BOX.end.y - 1), "up ray hit")
		and _expect(side.get("position"), Vector2i(BOX.position.x, 61), "sideways ray hit")
		and _expect(swept["position"][0], Vector2(72, 116), "down sweep passes")
		and _expect(swept["position"][1], Vector2(72, BOX.end.y + 4), "up sweep stops")
		and _expect(probe, PackedByteArray([0]), "probe ignores one-way"))


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false
