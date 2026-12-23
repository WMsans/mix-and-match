extends RefCounted
## Writes small valid levels folders for tests. Preloaded, no class_name.

const ROCK := Color8(128, 128, 128)


static func room_png(dir: String, id: String) -> String:
	return dir.trim_suffix("/") + "/rooms/" + id + ".png"


static func room_tres(dir: String, id: String) -> String:
	return dir.trim_suffix("/") + "/rooms/" + id + ".tres"


## Empties `dir`, then writes a 3x1 world of 64x32 screens: room A (2 screens) and room B (1).
static func write_valid(dir: String) -> void:
	_clear(dir)
	DirAccess.make_dir_recursive_absolute(dir + "/rooms")
	var world := WorldData.new()
	world.grid_size = Vector2i(3, 1)
	world.screen_size = Vector2i(64, 32)
	world.palette = {
		ROCK: &"rock",
		Color8(32, 32, 32): &"bedrock",
		Color8(224, 192, 96): &"sand",
		Color8(48, 96, 224): &"water",
	}
	world.start_room = &"A"
	world.start_entrance = &"w"
	assert(ResourceSaver.save(world, dir + "/world.tres") == OK)
	_write_room(dir, &"A", Rect2i(0, 0, 2, 1), 0, &"w", Vector2i(8, 28), &"JUMP")
	_write_room(dir, &"B", Rect2i(2, 0, 1, 1), 63, &"e", Vector2i(56, 28), &"UP")


static func _write_room(dir: String, id: StringName, screens: Rect2i, wall_col: int,
		entrance_id: StringName, entrance_pos: Vector2i, word_text: StringName) -> void:
	var room := RoomData.new()
	room.id = id
	room.screens = screens
	var entrance := RoomEntrance.new()
	entrance.id = entrance_id
	entrance.pos = entrance_pos
	room.entrances.append(entrance)
	var word := RoomWord.new()
	word.text = word_text
	word.pos = Vector2i(20, 4)
	room.words.append(word)
	assert(ResourceSaver.save(room, room_tres(dir, id)) == OK)

	var img := Image.create_empty(screens.size.x * 64, screens.size.y * 32, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(0, 28, img.get_width(), 4), ROCK)
	img.fill_rect(Rect2i(wall_col, 0, 1, img.get_height()), ROCK)
	assert(img.save_png(room_png(dir, id)) == OK)


static func _clear(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for sub: String in ["/rooms", ""]:
		for file in DirAccess.get_files_at(dir + sub):
			DirAccess.remove_absolute(dir + sub + "/" + file)
	DirAccess.remove_absolute(dir + "/rooms")
