class_name LevelSession
extends RefCounted
## Loads a levels folder, edits rooms in memory, and commits every change at once.
## Depends on nothing outside this folder.

var dir: String
var world: WorldData

var _rooms: Dictionary[StringName, Room] = {}
var _matter: Dictionary[StringName, Image] = {}
var _new_ids: Dictionary[StringName, bool] = {}
var _changed_ids: Dictionary[StringName, bool] = {}
var _deleted_ids: Dictionary[StringName, bool] = {}


## Null when `world.tres` is missing or unreadable. `dir` may have a trailing slash.
static func open(levels_dir: String) -> LevelSession:
	var session := LevelSession.new()
	session.dir = levels_dir.trim_suffix("/")
	var path := session.dir.path_join("world.tres")
	if not FileAccess.file_exists(path):
		return null
	var loaded := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if loaded == null or not (loaded is WorldData):
		return null
	session.world = loaded as WorldData
	return session


func room_ids() -> PackedStringArray:
	var ids := {}
	var rooms_dir := dir.path_join("rooms")
	if DirAccess.dir_exists_absolute(rooms_dir):
		for file: String in DirAccess.get_files_at(rooms_dir):
			if file.ends_with(".tscn"):
				ids[StringName(file.get_basename())] = true
	for id: StringName in _new_ids:
		ids[id] = true
	for id: StringName in _deleted_ids:
		ids.erase(id)
	var names: Array[String] = []
	for id: Variant in ids:
		names.append(String(id))
	names.sort()
	return PackedStringArray(names)


func room(id: StringName) -> Room:
	if _deleted_ids.has(id):
		return null
	if _rooms.has(id):
		return _rooms[id]
	if not _new_ids.has(id) and not FileAccess.file_exists(_room_path(id, ".tscn")):
		return null
	var loaded := LevelLoader.load_room_scene(_room_path(id, ".tscn"))
	if loaded == null:
		return null
	_rooms[id] = loaded
	return loaded


func matter(id: StringName) -> Image:
	if _deleted_ids.has(id):
		return null
	if _matter.has(id):
		return _matter[id]
	if room(id) == null:
		return null
	var path := _room_path(id, ".png")
	if not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		return null
	img.convert(Image.FORMAT_RGBA8)
	_matter[id] = img
	return img


func bedrock() -> Color:
	for color: Color in world.palette:
		if world.palette[color] == &"bedrock":
			return color
	return Color.BLACK


func mark_changed(id: StringName) -> void:
	if not _deleted_ids.has(id):
		_changed_ids[id] = true


func check_place(id: StringName, screens: Rect2i) -> String:
	if screens.size.x <= 0 or screens.size.y <= 0 \
			or not Rect2i(Vector2i.ZERO, world.grid_size).encloses(screens):
		return "screens %s outside the grid" % _rect_text(screens)
	for other: String in room_ids():
		if other == String(id):
			continue
		var r := room(StringName(other))
		if r != null and r.screens.intersects(screens):
			return "overlaps room '%s'" % other
	return ""


func new_room(id: StringName, screens: Rect2i) -> String:
	var text := String(id)
	if room_ids().has(text):
		return "room '%s' already exists" % text
	if not text.is_valid_filename() or text.contains(" "):
		return "invalid room id '%s'" % text
	var err := check_place(id, screens)
	if err != "":
		return err
	_deleted_ids.erase(id)
	var r := Room.new()
	r.name = text
	r.screens = screens
	_rooms[id] = r
	var img := Image.create_empty(screens.size.x * world.screen_size.x,
			screens.size.y * world.screen_size.y, false, Image.FORMAT_RGBA8)
	img.fill(bedrock())
	_matter[id] = img
	_new_ids[id] = true
	_changed_ids[id] = true
	return ""


func move_room(id: StringName, to: Vector2i) -> String:
	var r := room(id)
	if r == null:
		return "room '%s' not found" % id
	var screens := Rect2i(to, r.screens.size)
	var err := check_place(id, screens)
	if err != "":
		return err
	r.screens = screens
	mark_changed(id)
	return ""


## A non-bedrock pixel (air included) falls outside the new area.
func cuts_matter(id: StringName, screens: Rect2i) -> bool:
	var r := room(id)
	var img := matter(id)
	if r == null or img == null:
		return false
	var delta := (r.screens.position - screens.position) * world.screen_size
	var new_w := screens.size.x * world.screen_size.x
	var new_h := screens.size.y * world.screen_size.y
	var bedrock_rgba := bedrock().to_rgba32()
	for y in img.get_height():
		for x in img.get_width():
			var nx := x + delta.x
			var ny := y + delta.y
			if nx >= 0 and ny >= 0 and nx < new_w and ny < new_h:
				continue
			if img.get_pixel(x, y).to_rgba32() != bedrock_rgba:
				return true
	return false


func resize_room(id: StringName, screens: Rect2i, force: bool) -> String:
	var r := room(id)
	if r == null:
		return "room '%s' not found" % id
	var err := check_place(id, screens)
	if err != "":
		return err
	if not force and cuts_matter(id, screens):
		return "resize would cut away matter (use --force)"
	var old_img := matter(id)
	if old_img == null:
		return "room '%s' has no matter PNG" % id
	var delta := (r.screens.position - screens.position) * world.screen_size
	var new_w := screens.size.x * world.screen_size.x
	var new_h := screens.size.y * world.screen_size.y
	var new_img := Image.create_empty(new_w, new_h, false, Image.FORMAT_RGBA8)
	new_img.fill(bedrock())
	var src_x0 := maxi(0, -delta.x)
	var src_y0 := maxi(0, -delta.y)
	var src_x1 := mini(old_img.get_width(), new_w - delta.x)
	var src_y1 := mini(old_img.get_height(), new_h - delta.y)
	if src_x1 > src_x0 and src_y1 > src_y0:
		var src_rect := Rect2i(src_x0, src_y0, src_x1 - src_x0, src_y1 - src_y0)
		new_img.blit_rect(old_img, src_rect, src_rect.position + delta)
	for child in r.get_children():
		if _is_format_node(child):
			(child as Node2D).position += Vector2(delta)
	r.screens = screens
	_matter[id] = new_img
	mark_changed(id)
	return ""


func delete_room(id: StringName) -> String:
	if room(id) == null:
		return "room '%s' not found" % id
	var r := _rooms.get(id)
	if r != null:
		_rooms.erase(id)
		if is_instance_valid(r) and not r.is_inside_tree():
			r.free()
	_matter.erase(id)
	_changed_ids.erase(id)
	if _new_ids.has(id):
		_new_ids.erase(id)
	else:
		_deleted_ids[id] = true
	return ""


func commit() -> String:
	var changed: Array[StringName] = []
	for id: StringName in _changed_ids:
		if not _deleted_ids.has(id):
			changed.append(id)
	changed.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for id in changed:
		var r := room(id)
		var img := matter(id)
		if r == null:
			return "room '%s' not found" % id
		if img == null:
			return "room '%s' has no matter PNG" % id
		for child in r.get_children():
			_set_owner(child, r)
		var packed := PackedScene.new()
		var err := packed.pack(r)
		if err != OK:
			return "%s: could not pack room" % id
		err = ResourceSaver.save(packed, _room_path(id, ".tscn"))
		if err != OK:
			return "%s: could not write .tscn" % id
		err = img.save_png(_room_path(id, ".png"))
		if err != OK:
			return "%s: could not write .png" % id

	var deleted: Array[StringName] = []
	for id: StringName in _deleted_ids:
		deleted.append(id)
	deleted.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for id in deleted:
		for ext: String in [".tscn", ".png"]:
			var path := _room_path(id, ext)
			if not FileAccess.file_exists(path):
				continue
			var err := OS.move_to_trash(ProjectSettings.globalize_path(path))
			if err != OK:
				return "%s: could not delete %s" % [id, ext]

	_changed_ids.clear()
	_deleted_ids.clear()
	_new_ids.clear()
	return ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for r: Room in _rooms.values():
			if is_instance_valid(r) and not r.is_inside_tree():
				r.free()


func _is_format_node(node: Node) -> bool:
	return node is RoomEntrance or node is RoomWord or node is RoomSlot or node is RoomObject


func _set_owner(node: Node, owner: Node) -> void:
	node.owner = owner
	for child in node.get_children():
		_set_owner(child, owner)


func _room_path(id: StringName, ext: String) -> String:
	return dir.path_join("rooms").path_join(String(id) + ext)


func _rect_text(r: Rect2i) -> String:
	return "(%d,%d,%d,%d)" % [r.position.x, r.position.y, r.size.x, r.size.y]
