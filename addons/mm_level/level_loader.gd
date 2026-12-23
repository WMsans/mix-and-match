class_name LevelLoader
extends RefCounted
## Loads a levels folder (`world.tres` + `rooms/<name>.tres` + `rooms/<name>.png`) and composes
## every room's matter into one world-sized image. Depends on nothing outside this folder.

## The words a room may contain (GDD 3.5).
const VOCABULARY: Array[StringName] = [
	&"JUMP", &"DASH", &"COYOTE", &"GRAVITY", &"WATER", &"ICE", &"SAND", &"ROCK", &"WOOD", &"LAVA",
	&"DOOR", &"LIFT", &"CRATE", &"SPRING", &"WORD", &"IS", &"NEEDS", &"HAS", &"NOT",
	&"1", &"2", &"3", &"UP", &"DOWN", &"LEFT", &"RIGHT",
	&"SOLID", &"WEAK", &"HOT", &"COLD", &"FLOAT", &"DIG", &"CLIMB", &"GLIDE", &"BLINK", &"GROUND", &"WALL",
]


class Result extends RefCounted:
	var world: WorldData
	var rooms: Array[RoomData] = []
	## World-sized RGBA8 image; null when `errors` is not empty.
	var image: Image
	var errors := PackedStringArray()
	var warnings := PackedStringArray()

	func ok() -> bool:
		return errors.is_empty()

	func find_room(id: StringName) -> RoomData:
		for room in rooms:
			if room.id == id:
				return room
		return null


## `dir` may be a res://, user:// or absolute path, with or without a trailing slash.
static func load_levels(dir: String, material_names: PackedStringArray) -> Result:
	var result := Result.new()
	dir = dir.trim_suffix("/")

	result.world = _load_resource(dir.path_join("world.tres")) as WorldData
	if result.world == null:
		result.errors.append("world: world.tres missing or unreadable")
		return result

	var images: Array[Image] = []
	var files := Array(DirAccess.get_files_at(dir.path_join("rooms"))).filter(
			func(f: String) -> bool: return f.ends_with(".tres"))
	files.sort()
	for file: String in files:
		var base := file.get_basename()
		var room := _load_resource(dir.path_join("rooms").path_join(file)) as RoomData
		if room == null:
			result.errors.append("%s: room file unreadable" % base)
			continue
		var img := Image.load_from_file(dir.path_join("rooms").path_join(base + ".png"))
		if img == null or img.is_empty():
			result.errors.append("%s: matter PNG missing or unreadable" % base)
			continue
		img.convert(Image.FORMAT_RGBA8)
		result.rooms.append(room)
		images.append(img)

	if not result.ok():
		return result
	result.image = _compose(result.world, result.rooms, images)
	result.rooms.sort_custom(func(a: RoomData, b: RoomData) -> bool: return String(a.id) < String(b.id))  # StringName < compares pointers
	return result


static func _load_resource(path: String) -> Resource:
	if not FileAccess.file_exists(path):
		return null
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)


static func _compose(world: WorldData, rooms: Array[RoomData], images: Array[Image]) -> Image:
	var bedrock := Color.BLACK
	for color: Color in world.palette:
		if world.palette[color] == &"bedrock":
			bedrock = color
	var out := Image.create_empty(world.world_size().x, world.world_size().y, false, Image.FORMAT_RGBA8)
	out.fill(bedrock)
	for i in rooms.size():
		out.blit_rect(images[i], Rect2i(Vector2i.ZERO, images[i].get_size()), world.room_origin(rooms[i]))
	return out
