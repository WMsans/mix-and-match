extends RefCounted
## Writes small valid levels folders for tests. Preloaded, no class_name.

const ROCK := Color8(128, 128, 128)


static func room_png(dir: String, id: String) -> String:
	return dir.trim_suffix("/") + "/rooms/" + id + ".png"


static func room_tscn(dir: String, id: String) -> String:
	return dir.trim_suffix("/") + "/rooms/" + id + ".tscn"


## Empties `dir`, then writes a 3x1 world of 64x`screen_h` screens: room A (2 screens) and room B (1),
## each with a 4-row rock floor at the bottom.
static func write_valid(dir: String, grid_w := 3, screen_h := 32) -> void:
	_clear(dir)
	DirAccess.make_dir_recursive_absolute(dir + "/rooms")
	var world := WorldData.new()
	world.grid_size = Vector2i(grid_w, 1)
	world.screen_size = Vector2i(64, screen_h)
	world.palette = {
		ROCK: &"rock",
		Color8(32, 32, 32): &"bedrock",
		Color8(224, 192, 96): &"sand",
		Color8(48, 96, 224): &"water",
	}
	world.start_room = &"A"
	world.start_entrance = &"w"
	assert(ResourceSaver.save(world, dir + "/world.tres") == OK)
	_write_room(dir, &"A", Rect2i(0, 0, 2, 1), 0, &"w", Vector2i(8, screen_h - 4), &"JUMP", screen_h)
	_write_room(dir, &"B", Rect2i(2, 0, 1, 1), 63, &"e", Vector2i(56, screen_h - 4), &"UP", screen_h)


static func save_room(dir: String, room: Room) -> void:
	for child: Node in room.get_children():
		_set_owner(child, room)
	var packed := PackedScene.new()
	assert(packed.pack(room) == OK)
	assert(ResourceSaver.save(packed, room_tscn(dir, String(room.room_id()))) == OK)


static func _set_owner(node: Node, owner: Node) -> void:
	node.owner = owner
	for child: Node in node.get_children():
		_set_owner(child, owner)


static func edit_room(dir: String, id: String, edit: Callable) -> void:
	var path := room_tscn(dir, id)
	var packed := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	assert(packed != null)
	var room := packed.instantiate() as Room
	assert(room != null)
	edit.call(room)
	save_room(dir, room)
	room.free()


static func _write_room(dir: String, id: StringName, screens: Rect2i, wall_col: int,
		entrance_id: StringName, entrance_pos: Vector2i, word_text: StringName, screen_h: int) -> void:
	var room := Room.new()
	room.name = String(id)
	room.screens = screens
	var entrance := RoomEntrance.new()
	entrance.name = String(entrance_id)
	entrance.position = Vector2(entrance_pos)
	room.add_child(entrance)
	var word := RoomWord.new()
	word.name = "Word"
	word.text = word_text
	word.position = Vector2(20, 4)
	room.add_child(word)
	save_room(dir, room)
	room.free()

	var img := Image.create_empty(screens.size.x * 64, screens.size.y * screen_h, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(0, screen_h - 4, img.get_width(), 4), ROCK)
	img.fill_rect(Rect2i(wall_col, 0, 1, img.get_height()), ROCK)
	assert(img.save_png(room_png(dir, id)) == OK)


static func _clear(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for sub: String in ["/rooms", ""]:
		for file in DirAccess.get_files_at(dir + sub):
			DirAccess.remove_absolute(dir + sub + "/" + file)
	DirAccess.remove_absolute(dir + "/rooms")
