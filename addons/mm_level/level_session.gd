class_name LevelSession
extends RefCounted
## Loads a levels folder, edits rooms in memory, and commits every change at once.
## Depends on nothing outside this folder.

## Sketch-only colour: bedrock whose edge stays exactly as drawn. Never in a palette.
const SMOOTH := Color8(255, 0, 255)
const EXTENSIONS: Array[String] = [".tscn", ".png", ".sketch.png", ".back.png", ".roughen"]

var dir: String
## What is wrong with the rooms checked so far, ready to print: a line and its indented fix each.
## Checking a room again replaces what was known about it.
var issues := PackedStringArray()
var world: WorldData

var _rooms: Dictionary[StringName, Room] = {}
var _matter: Dictionary[StringName, Image] = {}
var _sketches: Dictionary[StringName, Image] = {}
var _changed_sketches: Dictionary[StringName, bool] = {}
var _roughens: Dictionary[StringName, RoughenSettings] = {}
var _changed_roughens: Dictionary[StringName, bool] = {}
var _changed_backs: Dictionary[StringName, bool] = {}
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
	var img := _load_png(id, ".png")
	if img != null:
		_matter[id] = img
	return img


## The room's sketch, or null when it has none; `create` starts one as solid bedrock.
func sketch(id: StringName, create := false) -> Image:
	if _sketches.has(id):
		return _sketches[id]
	var r := room(id)
	if r == null:
		return null
	var img := _load_png(id, ".sketch.png")
	if img == null and create:
		var size := r.screens.size * world.screen_size
		img = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		img.fill(bedrock())
	if img != null:
		_sketches[id] = img
	return img


## Forgets an unsaved sketch.
func drop_sketch(id: StringName) -> void:
	_sketches.erase(id)
	_changed_sketches.erase(id)


func mark_sketch_changed(id: StringName) -> void:
	if not _deleted_ids.has(id):
		_changed_sketches[id] = true


func roughen_settings(id: StringName) -> RoughenSettings:
	if not _roughens.has(id):
		_roughens[id] = RoughenSettings.read(_room_path(id, ".roughen"))
	return _roughens[id]


## Turns the sketch into the room's matter. Refuses only to protect what was painted by hand; `force`
## overwrites it, and makes a sketch of the PNG when there is none. With an `area`, only that part of
## the room changes, and its `amount` (0 = as sketched, 1 = normal) and `seed` are kept for later runs.
func roughen(id: StringName, force: bool, area := Rect2i(), amount := 1.0, seed := -1) -> String:
	if room(id) == null:
		return "no room '%s'" % id
	var img := matter(id)
	if sketch(id) == null:
		if not force or img == null:
			return "room '%s' has no sketch (--force: its PNG becomes the sketch)" % id
		_sketches[id] = img.duplicate()
		mark_sketch_changed(id)
	var size := room(id).screens.size * world.screen_size
	if sketch(id).get_size() != size:
		return "room '%s': the sketch is %s, the room %s" % [id, sketch(id).get_size(), size]
	var settings := roughen_settings(id)
	var whole := not area.has_area()
	area = Rect2i(Vector2i.ZERO, size) if whole else area.intersection(Rect2i(Vector2i.ZERO, size))
	if not area.has_area():
		return "area is outside the room"
	if img != null and not force:
		var edits := settings.hand_edits(img, area)
		if edits.has_area() or (settings.cells.is_empty() and not _is_blank(img)):
			return "room '%s' was painted by hand%s (--force overwrites it)" % [id,
					" at " + _rect_text(edits) if edits.has_area() else ""]
	if not whole:
		if settings.cells.is_empty() or img == null:
			return "roughen the whole of room '%s' first" % id
		settings.add_area(area, amount, seed)
	var out := TerrainShaper.shape(sketch(id), world.palette, room(id).screens.position * world.screen_size,
			keep_rects(id), settings.areas)
	if whole:
		_matter[id] = out
		settings.remember(out)
	else:
		img.blit_rect(out, area, area.position)
		settings.remember_area(out, area)
	_changed_roughens[id] = true
	_changed_backs[id] = true
	mark_changed(id)
	return check(id)


## The background follows world position: a room that has one gets it again after a move or resize.
func _rebuild_back(id: StringName) -> void:
	if FileAccess.file_exists(_room_path(id, ".back.png")):
		_changed_backs[id] = true


## Compares the room with its sketch and puts what is wrong in `issues`.
func check(id: StringName) -> String:
	if room(id) == null:
		return "no room '%s'" % id
	if sketch(id) == null or matter(id) == null or sketch(id).get_size() != matter(id).get_size():
		return "room '%s' has no sketch to compare with" % id
	issues = PackedStringArray(Array(issues).filter(func(line: String) -> bool:
			return not (line.begins_with("ISSUE %s: " % id) or line.begins_with("  try: roughen %s " % id))))
	var bounds := Rect2i(Vector2i.ZERO, matter(id).get_size())
	for issue in TerrainCheck.issues(sketch(id), matter(id), world.palette, keep_rects(id)):
		var area: Rect2i = issue.rect.grow(12).intersection(bounds)
		issues.append("ISSUE %s: %s at %s" % [id, issue.text, _rect_text(issue.rect)])
		# Gentler; as sketched, where gentler was tried already.
		var calmed := roughen_settings(id).areas.any(func(a: Dictionary) -> bool:
				return a.amount <= 0.4 and a.rect.intersects(issue.rect))
		issues.append("  try: roughen %s --area %d %d %d %d --amount %s" % [id, area.position.x, area.position.y,
				area.size.x, area.size.y, "0" if calmed else "0.4"])
	return ""


## The cells roughening must leave as sketched: every object's, doors and lifts with their whole track,
## and the player's box at each entrance; each with 2 cells around it.
func keep_rects(id: StringName) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	for node in room(id).get_children():
		var at := Vector2i((node as Node2D).position) if node is Node2D else Vector2i.ZERO
		var r := Rect2i()
		if node is RoomEntrance:
			r = Rect2i(at - Vector2i(4, 16), Vector2i(8, 16))
		elif node is RoomWord or node is RoomSlot:
			r = Rect2i(at, Vector2i(16, 8))
		elif node is RoomSpring:
			r = Rect2i(at, Vector2i.ONE)
		elif node is RoomDoor or node is RoomLift:
			var along := Vector2i.RIGHT if node.axis == RoomObject.Axis.H else Vector2i.DOWN
			r = Rect2i(at + along * node.track.x, node.size).merge(Rect2i(at + along * node.track.y, node.size)) \
					.merge(Rect2i(at, node.size))
		elif node is RoomCrate or node is RoomCrusher or node is RoomGrate:
			r = Rect2i(at, node.size)
		if r.has_area():
			out.append(r.grow(2))
	return out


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
	_rebuild_back(id)
	mark_changed(id)
	return ""


## A pixel that is no kind of bedrock (air included) falls outside the new area, in the room or its sketch.
func cuts_matter(id: StringName, screens: Rect2i) -> bool:
	var r := room(id)
	var img := matter(id)
	if r == null or img == null:
		return false
	var drawn := sketch(id)
	return _cuts(img, r.screens, screens) or (drawn != null and _cuts(drawn, r.screens, screens))


func _cuts(img: Image, from: Rect2i, screens: Rect2i) -> bool:
	var delta := (from.position - screens.position) * world.screen_size
	var new_w := screens.size.x * world.screen_size.x
	var new_h := screens.size.y * world.screen_size.y
	var bedrocks := {}
	for color in world.palette:
		if world.palette[color].begins_with("bedrock"):
			bedrocks[color.to_rgba32()] = true
	for y in img.get_height():
		for x in img.get_width():
			var nx := x + delta.x
			var ny := y + delta.y
			if nx >= 0 and ny >= 0 and nx < new_w and ny < new_h:
				continue
			if not bedrocks.has(img.get_pixel(x, y).to_rgba32()):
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
	var new_size := screens.size * world.screen_size
	var old_sketch := sketch(id)
	if old_sketch != null:
		_sketches[id] = _shifted(old_sketch, delta, new_size)
		mark_sketch_changed(id)
	var settings := roughen_settings(id)
	if not settings.cells.is_empty():
		for a in settings.areas:
			a.rect.position += delta
		settings.remember(_shifted(Image.create_from_data(settings.size.x, settings.size.y, false,
				Image.FORMAT_RGBA8, settings.cells), delta, new_size))
		_changed_roughens[id] = true
	for child in r.get_children():
		if _is_format_node(child):
			(child as Node2D).position += Vector2(delta)
	r.screens = screens
	_matter[id] = _shifted(old_img, delta, new_size)
	_rebuild_back(id)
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
	_sketches.erase(id)
	_changed_sketches.erase(id)
	_roughens.erase(id)
	_changed_roughens.erase(id)
	_changed_backs.erase(id)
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

	for id in _changed_sketches:
		if _sketches[id].save_png(_room_path(id, ".sketch.png")) != OK:
			return "%s: could not write .sketch.png" % id
	for id in _changed_roughens:
		if _roughens[id].write(_room_path(id, ".roughen")) != OK:
			return "%s: could not write .roughen" % id
	for id in _changed_backs:
		var screens := room(id).screens
		var back := TerrainBack.paint(screens.size * world.screen_size, screens.position * world.screen_size)
		if back.save_png(_room_path(id, ".back.png")) != OK:
			return "%s: could not write .back.png" % id

	var deleted: Array[StringName] = []
	for id: StringName in _deleted_ids:
		deleted.append(id)
	deleted.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for id in deleted:
		for ext in EXTENSIONS:
			var path := _room_path(id, ext)
			if not FileAccess.file_exists(path):
				continue
			var err := OS.move_to_trash(ProjectSettings.globalize_path(path))
			if err != OK:
				return "%s: could not delete %s" % [id, ext]

	_changed_ids.clear()
	_changed_sketches.clear()
	_changed_roughens.clear()
	_changed_backs.clear()
	_deleted_ids.clear()
	_new_ids.clear()
	return ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for r: Room in _rooms.values():
			if is_instance_valid(r) and not r.is_inside_tree():
				r.free()


func _load_png(id: StringName, ext: String) -> Image:
	var path := _room_path(id, ext)
	if not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


func _is_blank(img: Image) -> bool:
	var blank := Image.create_empty(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	blank.fill(bedrock())
	return img.get_data() == blank.get_data()


## `img` moved by `delta` on a bedrock image of `size`.
func _shifted(img: Image, delta: Vector2i, size: Vector2i) -> Image:
	var out := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	out.fill(bedrock())
	out.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), delta)
	return out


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
