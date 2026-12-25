extends RefCounted
# Objects are scenes: the one placed in a room is the one that runs, and saving a room keeps it an instance.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/level_fixture.gd")
const WorldFixture := preload("res://tests/world_fixture.gd")
const MAIN := preload("res://game/main.tscn")

var tree: SceneTree


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func test_placed_objects_run() -> bool:
	var dir := "user://lv/scenes_run"
	Fixture.write_valid(dir)
	Fixture.edit_room(dir, "B", func(room: Room) -> void:
		for node: RoomObject in [Objects.make("crate"), Objects.make("door"), Objects.make("spring")]:
			node.position = Vector2(20, 4)
			if node is RoomDoor:
				node.position = Vector2(4, 4)
				node.size = Vector2i(4, 8)
			room.add_child(node, true))
	var main := MAIN.instantiate()
	main.levels_dir = dir
	tree.root.add_child(main)
	var room: Node = main.get_node("Rooms").get_child(1)
	var ok := (_expect(main.objects.crates()[0], room.get_node("Crate/Body"), "crate")
		and _expect(main.objects.crates()[0].rect(), Rect2i(148, 4, 16, 16), "crate rect")
		and _expect(main.objects.sliders()[0], room.get_node("Door/Slider"), "door")
		and _expect(main.objects.get_child_count(), 0, "objects spawned by the system"))
	main.free()
	return ok


func test_saving_a_room_keeps_instances() -> bool:
	var dir := "user://lv/scenes_save"
	Fixture.write_valid(dir)
	var session := LevelSession.open(dir)
	var crate: RoomCrate = Objects.make("crate")
	crate.size = Vector2i(24, 8)
	crate.position = Vector2(20, 4)
	session.room(&"B").add_child(crate)
	session.mark_changed(&"B")
	var ok := _expect(session.commit(), "", "commit")
	var text := FileAccess.get_file_as_string(Fixture.room_tscn(dir, "B"))
	var got: RoomCrate = LevelSession.open(dir).room(&"B").get_node("Crate").duplicate()
	ok = (ok and _expect(text.count("instance=ExtResource("), 3, "instances: " + text)
		and _expect(text.contains("Body"), false, "a crate's parts in the room")
		and _expect([got.size, got.get_node("Body").size], [Vector2i(24, 8), Vector2i(24, 8)], "size"))
	got.free()
	return ok


func test_bare_script_is_an_error() -> bool:
	var dir := "user://lv/scenes_bare"
	Fixture.write_valid(dir)
	Fixture.edit_room(dir, "B", func(room: Room) -> void:
		var crate := RoomCrate.new()
		crate.name = "Bare"
		crate.size = Vector2i(8, 8)
		room.add_child(crate))
	var result := LevelLoader.load_levels(dir, PackedStringArray(["rock", "bedrock", "sand", "water", "wood"]))
	return _expect("B: Bare is a bare script; place its scene instead" in result.errors, true, "errors %s" % result.errors)


## Joints find words by path, so a dropped sentence must go back to the nodes it was taken from.
func test_dropped_sentence_keeps_its_joints() -> bool:
	var follow := Node2D.new()
	follow.position = Vector2(64, 64)
	var words := WordSystem.new()
	words.world = WorldFixture.make(tree, WorldFixture.image(128, 128), follow)
	tree.root.add_child(words)
	var a := Objects.add_word(words, &"JUMP", Vector2(40, 40), &"A")
	var b := Objects.add_word(words, &"IS", Vector2(56, 40), &"A")
	await WorldFixture.frames(tree, 4)
	var joint: PixelWeldJoint = a.welds.get(b)
	if not _expect(joint != null, true, "linked"):
		return false
	var parent := a.get_parent()
	words.release(words.grab(a, true), Vector2(60, 80), Vector2.ZERO)
	return (_expect(a.get_parent(), parent, "parent")
		and _expect([joint.get_node(joint.body_a), joint.get_node(joint.body_b)], [a, b], "the joint's words"))


## A restart puts the broken crate itself back, with whatever was changed on it.
func test_broken_crate_comes_back() -> bool:
	var follow := Node2D.new()
	var words := WordSystem.new()
	words.world = WorldFixture.make(tree, WorldFixture.image(64, 64), follow)
	tree.root.add_child(words)
	var objects := ObjectSystem.new()
	objects.world = words.world
	objects.words = words
	tree.root.add_child(objects)
	var crate: Crate = Objects.add_crate(objects, Rect2i(8, 8, 16, 16), &"wood", &"A")
	crate.friction = 0.5
	await WorldFixture.frames(tree, 3)
	objects.remove_crate(crate)
	var ok := _expect([objects.crates().size(), crate.is_inside_tree()], [0, false], "taken out")
	objects.put_crate(crate, Vector2(40, 40))
	await WorldFixture.frames(tree, 3)
	return (ok and _expect(objects.crates(), [crate] as Array[Crate], "crates")
		and _expect(crate.get_mass() > 0.0, true, "back in the physics")
		and _expect([crate.friction, crate.rect().size], [0.5, Vector2i(16, 16)], "as it was"))


## Open in the editor, World must not run: bodies would fall and be saved where they landed.
func test_world_is_saved_disabled() -> bool:
	var main := MAIN.instantiate()
	var ok := _expect(main.get_node("World").process_mode, Node.PROCESS_MODE_DISABLED, "World")
	main.free()
	return ok
