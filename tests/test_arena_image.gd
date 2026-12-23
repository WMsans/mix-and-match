extends RefCounted

const ROCK := Color8(128, 128, 128)
const SAND := Color8(224, 192, 96)
const WATER := Color8(48, 96, 224)

var tree: SceneTree


func make_world(image: Image, palette: Dictionary, target: Node2D) -> PixelWorld:
	var world := PixelWorld.new()
	world.material_set = load("res://addons/noita_engine/demo/resources/materials/default_set.tres")
	world.arena_image = image
	world.arena_palette = palette
	world.arena_border = &"rock"
	world.lighting_enabled = false
	world.simulating = false
	world.active_radius = Vector2i(1, 1)
	tree.root.add_child(target)
	world.follow_target = target.get_path()
	tree.root.add_child(world)
	return world


func blank(w: int, h: int) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


func target_at(pos: Vector2) -> Node2D:
	var target := Node2D.new()
	target.position = pos
	return target


func expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func test_image_fills_cells() -> bool:
	var image := blank(128, 64)
	image.fill_rect(Rect2i(0, 63, 128, 1), ROCK)
	image.set_pixel(10, 10, SAND)
	var world := make_world(image, {ROCK: &"rock", SAND: &"sand"}, target_at(Vector2(32, 32)))
	return (expect(world.get_material_at(Vector2i(5, 63)), &"rock", "floor")
		and expect(world.get_material_at(Vector2i(10, 10)), &"sand", "sand pixel")
		and expect(world.get_material_at(Vector2i(5, 5)), &"air", "air"))


func test_transparent_pixels_are_air() -> bool:
	var image := blank(128, 64)
	image.set_pixel(3, 3, Color8(255, 0, 255, 0))
	var world := make_world(image, {ROCK: &"rock"}, target_at(Vector2(32, 32)))
	return expect(world.get_material_at(Vector2i(3, 3)), &"air", "transparent pixel")


func test_border_outside_image() -> bool:
	var world := make_world(blank(128, 64), {ROCK: &"rock"}, target_at(Vector2(32, 32)))
	return (expect(world.get_material_at(Vector2i(-1, 0)), &"rock", "left of image")
		and expect(world.get_material_at(Vector2i(130, 10)), &"rock", "right of image"))


func test_all_chunks_resident() -> bool:
	var target := target_at(Vector2(32, 32))
	var world := make_world(blank(2048, 128), {ROCK: &"rock"}, target)
	if not (expect(world.is_chunk_loaded(Vector2i(31, 1)), true, "far chunk loaded")
			and expect(world.is_chunk_loaded(Vector2i(-1, -1)), true, "border chunk loaded")):
		return false
	target.position = Vector2(2000, 32)
	world.step(5)
	await tree.process_frame  # _process would evict here on the streaming arena path
	return expect(world.is_chunk_loaded(Vector2i(0, 0)), true, "chunk left behind still loaded")


func test_far_chunks_sleep() -> bool:
	var image := blank(2048, 128)
	image.fill_rect(Rect2i(0, 127, 2048, 1), ROCK)
	image.set_pixel(1900, 10, SAND)
	var target := target_at(Vector2(32, 32))
	var world := make_world(image, {ROCK: &"rock", SAND: &"sand"}, target)
	world.step(60)
	if not expect(world.get_material_at(Vector2i(1900, 10)), &"sand", "far sand asleep"):
		return false
	target.position = Vector2(1900, 32)
	world.step(120)
	return (expect(world.get_material_at(Vector2i(1900, 10)), &"air", "sand left its spot")
		and expect(world.get_material_at(Vector2i(1900, 126)), &"sand", "sand on the floor"))


func test_water_stays_inside_world_edge() -> bool:
	var image := blank(128, 64)
	image.fill_rect(Rect2i(60, 0, 4, 4), WATER)
	var world := make_world(image, {WATER: &"water"}, target_at(Vector2(64, 32)))
	world.step(300)
	var water := 0
	for y in 64:
		for x in 128:
			if world.get_material_at(Vector2i(x, y)) == &"water":
				water += 1
	if water < 14:
		printerr("water cells left in the image: %d" % water)
		return false
	return expect(world.get_material_at(Vector2i(60, 64)), &"rock", "below the image")
