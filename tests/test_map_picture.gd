extends RefCounted
# Room pictures for the map: the world's cells sampled at block centres, unseen screens transparent, and the
# objects that are not cells (crates, crushers, grates) as overlay rects.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/level_fixture.gd")
const S := preload("res://tests/test_snapshot.gd")
const MAIN := preload("res://game/main.tscn")
const MATERIAL_SET := preload("res://game/materials/material_set.tres")
const SCREEN := Vector2i(64, 32)
const GRATE := Rect2i(20, 10, 16, 2)

var tree: SceneTree


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func _start(dir: String, edit := Callable()) -> Node:
	Fixture.write_valid(dir, 3, SCREEN.y)
	if edit.is_valid():
		Fixture.edit_room(dir, "A", edit)
	var main := MAIN.instantiate()
	main.levels_dir = dir
	tree.root.add_child(main)
	for i in 3:
		await tree.physics_frame
	return main


func test_samples_block_centres() -> bool:
	var main: Node = await _start("user://lv/picture_sample")
	var world: PixelWorld = main.world
	var rect: Rect2i = main.tracker.map.rect(&"A")
	main.world.fill_rect(Rect2i(30, 10, 9, 6), &"sand")  # some matter in the air too
	var img := MapPicture.render(world, rect, [Vector2i(0, 0), Vector2i(1, 0)] as Array[Vector2i], SCREEN)
	var ok := _expect(img.get_size(), Vector2i(43, 11), "size")
	for p: Vector2i in [Vector2i(0, 0), Vector2i(11, 4), Vector2i(12, 4), Vector2i(20, 10), Vector2i(42, 10)]:
		var c := world.get_color_at(rect.position + p * 3 + Vector2i.ONE)
		var want := world.backdrop_color if c.a == 0.0 else c
		ok = ok and _expect(img.get_pixel(p.x, p.y).to_rgba32(), want.to_rgba32(), "pixel %s" % p)
	main.free()
	return ok


func test_unseen_transparent() -> bool:
	var main: Node = await _start("user://lv/picture_unseen")
	var img := MapPicture.render(main.world, main.tracker.map.rect(&"A"), [Vector2i(0, 0)] as Array[Vector2i], SCREEN)
	var ok := (_expect(img.get_pixel(30, 5).a, 0.0, "screen (1, 0) unseen")
		and _expect(img.get_pixel(5, 5).a, 1.0, "screen (0, 0) seen"))
	main.free()
	return ok


func test_overlays() -> bool:
	var main: Node = await _start("user://lv/picture_overlays", func(room: Room) -> void:
		var box: RoomCrate = Objects.make("crate")
		box.name = "Crate"
		box.size = Vector2i(16, 16)
		box.position = Vector2(60, 12)
		room.add_child(box)
		var grate: RoomGrate = Objects.make("grate")
		grate.name = "Grate"
		grate.position = Vector2(GRATE.position)
		grate.size = GRATE.size
		room.add_child(grate))
	var objects: ObjectSystem = main.tracker.objects
	var crate: Crate = objects.crates()[0]
	var colour: Color
	for m in MATERIAL_SET.materials:
		if m.name == crate.matter:
			colour = m.color
	var in_a := MapPicture.overlays(objects, [Vector2i(0, 0), Vector2i(1, 0)] as Array[Vector2i], SCREEN, MATERIAL_SET)
	var ok := (_expect(in_a.has({rect = crate.rect(), color = colour}), true, "crate in %s" % [in_a])
		and _expect(in_a.has({rect = GRATE, color = Color(0.75, 0.75, 0.8)}), true, "grate in %s" % [in_a])
		and _expect(MapPicture.overlays(objects, [Vector2i(2, 0)] as Array[Vector2i], SCREEN, MATERIAL_SET), [], "nothing in B"))
	# only screen (1, 0) seen: the grate (screen 0) is hidden, the crate (x 60..76, both screens) still shows
	var right := MapPicture.overlays(objects, [Vector2i(1, 0)] as Array[Vector2i], SCREEN, MATERIAL_SET)
	ok = (ok and _expect(right.any(func(o: Dictionary) -> bool: return o.rect == GRATE), false, "grate on an unseen screen")
		and _expect(right.any(func(o: Dictionary) -> bool: return o.rect == crate.rect()), true, "crate on a seen screen"))
	main.free()
	return ok
