class_name LevelLoader
extends RefCounted
## Loads a levels folder (`world.tres` + `rooms/<name>.tscn` + `rooms/<name>.png`) and composes
## every room's matter into one world-sized image. The placed nodes are the scenes in game/objects and game/words.

## The words a room may contain (GDD 3.5).
const VOCABULARY: Array[StringName] = [
	&"JUMP", &"DASH", &"COYOTE", &"GRAVITY", &"WATER", &"ICE", &"SAND", &"ROCK", &"WOOD", &"LAVA",
	&"DOOR", &"LIFT", &"CRATE", &"SPRING", &"WORD", &"IS", &"NEED", &"HAS", &"NOT",
	&"1", &"2", &"3", &"UP", &"DOWN", &"LEFT", &"RIGHT",
	&"SOLID", &"WEAK", &"HOT", &"COLD", &"FLOAT", &"DIG", &"CLIMB", &"GLIDE", &"BLINK", &"GROUND", &"WALL",
]


class Result extends RefCounted:
	var world: WorldData
	var rooms: Array[Room] = []
	## World-sized RGBA8 image; null when `errors` is not empty.
	var image: Image
	var errors := PackedStringArray()
	var warnings := PackedStringArray()

	func ok() -> bool:
		return errors.is_empty()

	func find_room(id: StringName) -> Room:
		for room in rooms:
			if room.room_id() == id:
				return room
		return null

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			for room in rooms:
				if is_instance_valid(room) and not room.is_inside_tree():
					room.free()


## A room file with its matter image, kept together so the pairing survives any reordering.
class _Entry extends RefCounted:
	var base: String
	var room: Room
	## Null when the PNG is missing or unreadable.
	var image: Image


## Every problem found is appended to `errors` / `warnings` (texts are `"<where>: <what>"`, a contract
## parsed by tools); `image` stays null when there are errors. `material_names` are the engine's materials.
## `dir` may be a res://, user:// or absolute path, with or without a trailing slash.
static func load_levels(dir: String, material_names: PackedStringArray) -> Result:
	var result := Result.new()
	dir = dir.trim_suffix("/")

	result.world = _load_resource(dir.path_join("world.tres")) as WorldData
	if result.world == null:
		result.errors.append("world: world.tres missing or unreadable")
		return result

	var entries: Array[_Entry] = []
	var rooms_dir := dir.path_join("rooms")
	# Exported builds list scene remaps (C-01.tscn.remap); the editor lists C-01.tscn.
	var files := Array(DirAccess.get_files_at(rooms_dir)).filter(
			func(f: String) -> bool: return f.trim_suffix(".remap").ends_with(".tscn"))
	files.sort_custom(func(a: String, b: String) -> bool: return a.get_basename() < b.get_basename())  # by id, not by file name
	for file: String in files:
		var entry := _Entry.new()
		entry.base = file.trim_suffix(".remap").get_basename()
		var loaded := _read_room(rooms_dir.path_join(entry.base + ".tscn"))
		var room: Room = loaded["room"]
		if room == null:
			result.errors.append("%s: %s" % [entry.base, loaded["error"]])
			continue
		entry.room = room
		var png := rooms_dir.path_join(entry.base + ".png")
		if ResourceLoader.exists(png):
			# Load the imported texture, not the raw file: exported builds pack the
			# .ctex, and the source PNG is not in the PCK.
			var texture := load(png) as Texture2D
			if texture:
				entry.image = texture.get_image()
		if entry.image == null or entry.image.is_empty():
			entry.image = null
		else:
			entry.image.convert(Image.FORMAT_RGBA8)
		entries.append(entry)
		result.rooms.append(entry.room)

	_check_world(result, entries, material_names)
	for entry in entries:
		_check_room(result, entry, material_names)
	_check_overlaps(result, entries)

	if result.ok():
		result.image = _compose(result.world, entries)
	return result


## Makes `room` the owner of the nodes added to it since it was loaded, so packing it stores them. What came
## with an object's scene keeps its owner: re-owned, the object would be stored unpacked.
static func own_nodes(room: Room) -> void:
	for node in room.find_children("*", "", true, false):
		if node.owner == null:
			node.owner = room


## Null when the file is unreadable or its root is not a Room.
static func load_room_scene(path: String) -> Room:
	return _read_room(path)["room"] as Room


static func _read_room(path: String) -> Dictionary:
	if not ResourceLoader.exists(path):
		return {"room": null, "error": "room file unreadable"}
	var packed := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if packed == null:
		return {"room": null, "error": "room file unreadable"}
	# Editor builds keep the edit state: packing the room again then stores what differs from the objects'
	# scenes, and not from their scripts' defaults.
	var root := packed.instantiate(PackedScene.GEN_EDIT_STATE_MAIN if OS.has_feature("editor") else PackedScene.GEN_EDIT_STATE_DISABLED)
	if root == null:
		return {"room": null, "error": "room file unreadable"}
	if root is not Room:
		root.free()
		return {"room": null, "error": "root is not a Room"}
	return {"room": root, "error": ""}


static func _load_resource(path: String) -> Resource:
	if not ResourceLoader.exists(path):
		return null
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)


static func _error(result: Result, where: String, what: String) -> void:
	result.errors.append("%s: %s" % [where, what])


static func _rect_text(r: Rect2i) -> String:
	return "(%d,%d,%d,%d)" % [r.position.x, r.position.y, r.size.x, r.size.y]


static func _check_world(result: Result, entries: Array[_Entry], material_names: PackedStringArray) -> void:
	var world := result.world
	var has_bedrock := false
	for color: Color in world.palette:
		var material := world.palette[color]
		if material == &"bedrock":
			has_bedrock = true
		if not material_names.has(material):
			_error(result, "world", "palette colour #%s maps to unknown material '%s'" % [color.to_html(true), material])
	if not has_bedrock:
		_error(result, "world", "palette has no bedrock colour")
	var start: Room = result.find_room(world.start_room)
	if start == null:
		_error(result, "world", "start room '%s' not found" % world.start_room)
	elif start.entrance(world.start_entrance) == null:
		_error(result, "world", "start entrance '%s' not found in room '%s'" % [world.start_entrance, world.start_room])


static func _check_room(result: Result, entry: _Entry, material_names: PackedStringArray) -> void:
	var world := result.world
	var room := entry.room
	var base := entry.base

	if room.screens.size.x <= 0 or room.screens.size.y <= 0 \
			or not Rect2i(Vector2i.ZERO, world.grid_size).encloses(room.screens):
		_error(result, base, "screens %s outside the grid" % _rect_text(room.screens))
		if room.screens.size.x <= 0 or room.screens.size.y <= 0:
			return  # no room rectangle to check the contents against
	var bounds := Rect2i(Vector2i.ZERO, room.screens.size * world.screen_size)

	var format_nodes: Array[Node] = []
	var checked: Array[Node] = []
	_walk_nodes(result, base, room, room, format_nodes, checked)
	var entrances: Array[RoomEntrance] = []
	var words: Array[RoomWord] = []
	var checked_entrances: Array[RoomEntrance] = []
	var checked_words: Array[RoomWord] = []
	var checked_slots: Array[RoomSlot] = []
	var checked_objects: Array[RoomObject] = []
	for node in format_nodes:
		if node is RoomEntrance:
			entrances.append(node)
		elif node is RoomWord:
			words.append(node)
	for node in checked:
		if node is RoomEntrance:
			checked_entrances.append(node)
		elif node is RoomWord:
			checked_words.append(node)
		elif node is RoomSlot:
			checked_slots.append(node)
		elif node is RoomObject:
			checked_objects.append(node)

	var img := entry.image
	if img == null:
		_error(result, base, "matter PNG missing or unreadable")
	elif img.get_size() != bounds.size:
		_error(result, base, "PNG is %dx%d, expected %dx%d" % [img.get_width(), img.get_height(), bounds.size.x, bounds.size.y])
	else:
		_check_colours(result, base, img, world)

	if entrances.is_empty():
		_error(result, base, "no entrance")
	for e in checked_entrances:
		var epos := Vector2i(e.position)
		if not bounds.has_point(epos):
			_error(result, base, "entrance '%s' outside the room" % e.name)
		elif img != null and img.get_size() == bounds.size and not _box_is_air(img, Rect2i(epos.x - 4, epos.y - 16, 8, 16)):
			_error(result, base, "entrance '%s' is not in air" % e.name)

	if words.is_empty():
		result.warnings.append("%s: room has no words" % base)
	for w in checked_words:
		if not VOCABULARY.has(w.text):
			_error(result, base, "unknown word '%s'" % w.text)
		var wpos := Vector2i(w.position)
		if not bounds.encloses(Rect2i(wpos, RoomWord.SIZE)):
			_error(result, base, "word '%s' at (%d,%d) outside the room" % [w.text, wpos.x, wpos.y])
	for s in checked_slots:
		var spos := Vector2i(s.position)
		if not bounds.encloses(Rect2i(spos, RoomWord.SIZE)):
			_error(result, base, "slot at (%d,%d) outside the room" % [spos.x, spos.y])

	for obj in checked_objects:
		_check_object(result, base, obj, bounds, material_names)


static func _is_format_node(node: Node) -> bool:
	return node is RoomEntrance or node is RoomWord or node is RoomSlot or node is RoomObject


## Direct children that are format nodes are checked; any other node at any depth is unknown, but for those
## that came with an object's scene.
static func _walk_nodes(result: Result, base: String, room: Room, node: Node,
		format_nodes: Array[Node], checked: Array[Node]) -> void:
	if node.owner == room:
		if node.get_parent() == room and _is_format_node(node):
			format_nodes.append(node)
			var node2d := node as Node2D
			if node2d.scene_file_path == "":
				_error(result, base, "%s is a bare script; place its scene instead" % node2d.name)
			elif node2d.position != node2d.position.round():
				_error(result, base, "%s not on a whole cell" % node2d.name)
			elif node2d.rotation != 0.0 or node2d.scale != Vector2.ONE or node2d.skew != 0.0:
				_error(result, base, "%s is rotated or scaled" % node2d.name)
			else:
				checked.append(node2d)
		else:
			_error(result, base, "unknown node '%s'" % room.get_path_to(node))
	for child in node.get_children():
		_walk_nodes(result, base, room, child, format_nodes, checked)


static func _check_object(result: Result, base: String, obj: RoomObject, bounds: Rect2i, material_names: PackedStringArray) -> void:
	if obj is RoomSpring or obj is RoomLight:
		var pos := Vector2i(obj.position)
		if not bounds.has_point(pos):
			var kind := "spring" if obj is RoomSpring else "skylight" if obj is RoomSkylight else "light"
			_error(result, base, "%s at (%d,%d) outside the room" % [kind, pos.x, pos.y])
		if obj is RoomSpring and not material_names.has(obj.emits):
			_error(result, base, "spring emits unknown material '%s'" % obj.emits)
		if obj is RoomSpring and obj.rate <= 0.0:
			_error(result, base, "spring rate %s must be positive" % String.num(obj.rate))
	elif obj is RoomDoor or obj is RoomLift or obj is RoomCrate or obj is RoomCrusher or obj is RoomGrate:
		var kind := "door" if obj is RoomDoor else "lift" if obj is RoomLift \
				else "crusher" if obj is RoomCrusher else "grate" if obj is RoomGrate else "crate"
		var rect := Rect2i(Vector2i(obj.position), obj.size)
		if rect.size.x <= 0 or rect.size.y <= 0:
			_error(result, base, "%s at %s has no size" % [kind, _rect_text(rect)])
		elif not bounds.encloses(rect):
			_error(result, base, "%s at %s outside the room" % [kind, _rect_text(rect)])
		if obj is RoomCrate and not material_names.has(obj.matter):
			_error(result, base, "crate matter '%s' unknown" % obj.matter)


## The box is air when it lies inside the image and every pixel has alpha 0.
static func _box_is_air(img: Image, box: Rect2i) -> bool:
	if not Rect2i(Vector2i.ZERO, img.get_size()).encloses(box):
		return false
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			if img.get_pixel(x, y).a != 0.0:
				return false
	return true


## Reports the first 3 pixels whose colour is not in the palette, then a count of the rest.
static func _check_colours(result: Result, base: String, img: Image, world: WorldData) -> void:
	var known := {}
	for color: Color in world.palette:
		known[color.to_rgba32()] = true
	# ponytail: GDScript pixel scan, move into C++ if world load time hurts
	var pixels := img.get_data().to_int32_array()  # little-endian: 0xAABBGGRR per pixel
	var width := img.get_width()
	var last := -1  # last non-air pixel value, so a run of one colour costs a single lookup
	var last_rgba := 0
	var last_known := true
	var shown := 0
	var more := 0
	for i in pixels.size():
		var v := pixels[i] & 0xFFFFFFFF
		if (v >> 24) == 0:
			continue
		if v != last:
			last = v
			last_rgba = ((v & 0xFF) << 24) | (((v >> 8) & 0xFF) << 16) | (((v >> 16) & 0xFF) << 8) | (v >> 24)
			last_known = known.has(last_rgba)
		if last_known:
			continue
		if shown < 3:
			shown += 1
			_error(result, base, "colour #%08x at (%d,%d) not in palette" % [last_rgba, i % width, i / width])
		else:
			more += 1
	if more > 0:
		_error(result, base, "%d more pixels not in palette" % more)


## Reports each overlapping pair once, on the room whose file name sorts later.
static func _check_overlaps(result: Result, entries: Array[_Entry]) -> void:
	for j in entries.size():
		for i in j:
			if entries[i].room.screens.intersects(entries[j].room.screens):
				_error(result, entries[j].base, "overlaps room '%s'" % entries[i].base)


static func _compose(world: WorldData, entries: Array[_Entry]) -> Image:
	var bedrock := Color.BLACK
	for color: Color in world.palette:
		if world.palette[color] == &"bedrock":
			bedrock = color
	var out := Image.create_empty(world.world_size().x, world.world_size().y, false, Image.FORMAT_RGBA8)
	out.fill(bedrock)
	for entry in entries:
		out.blit_rect(entry.image, Rect2i(Vector2i.ZERO, entry.image.get_size()), world.room_origin(entry.room))
	return out
