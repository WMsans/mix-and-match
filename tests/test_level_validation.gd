extends RefCounted

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/level_fixture.gd")
const MATERIALS := ["rock", "bedrock", "sand", "water"]


## Writes a valid world to its own folder.
func _dir(test: String) -> String:
	var dir := "user://lv/" + test
	Fixture.write_valid(dir)
	return dir


func _load(dir: String) -> LevelLoader.Result:
	return LevelLoader.load_levels(dir, PackedStringArray(MATERIALS))


func _edit_room(dir: String, id: String, edit: Callable) -> void:
	Fixture.edit_room(dir, id, edit)


func _edit_world(dir: String, edit: Callable) -> void:
	var path := dir + "/world.tres"
	var world := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as WorldData
	edit.call(world)
	assert(ResourceSaver.save(world, path) == OK)


func _edit_png(dir: String, id: String, edit: Callable) -> void:
	var img := Image.load_from_file(Fixture.room_png(dir, id))
	edit.call(img)
	assert(img.save_png(Fixture.room_png(dir, id)) == OK)


## Exactly `text` and nothing else.
func _only(r: LevelLoader.Result, text: String) -> bool:
	if r.errors != PackedStringArray([text]):
		printerr("expected only: ", text, " got: ", r.errors)
		return false
	return r.image == null


func _has(r: LevelLoader.Result, text: String) -> bool:
	if not r.errors.has(text):
		printerr("missing: ", text, " got: ", r.errors)
		return false
	return true


func test_valid_world_is_clean() -> bool:
	var r := _load(_dir("valid"))
	if not r.errors.is_empty() or not r.warnings.is_empty():
		printerr(r.errors, r.warnings)
		return false
	return true


func test_err_world_file() -> bool:
	var dir := _dir("world_file")
	DirAccess.remove_absolute(dir + "/world.tres")
	return _only(_load(dir), "world: world.tres missing or unreadable")


func test_err_palette_material() -> bool:
	var dir := _dir("palette_material")
	_edit_world(dir, func(w: WorldData) -> void: w.palette[Color8(1, 2, 3)] = &"nope")
	return _only(_load(dir), "world: palette colour #010203ff maps to unknown material 'nope'")


func test_err_bedrock() -> bool:
	var dir := _dir("bedrock")
	_edit_world(dir, func(w: WorldData) -> void: w.palette.erase(Color8(32, 32, 32)))
	return _only(_load(dir), "world: palette has no bedrock colour")


func test_err_start_room() -> bool:
	var dir := _dir("start_room")
	_edit_world(dir, func(w: WorldData) -> void: w.start_room = &"Z")
	return _only(_load(dir), "world: start room 'Z' not found")


func test_err_start_entrance() -> bool:
	var dir := _dir("start_entrance")
	_edit_world(dir, func(w: WorldData) -> void: w.start_entrance = &"zz")
	return _only(_load(dir), "world: start entrance 'zz' not found in room 'A'")


func test_err_png_missing() -> bool:
	var dir := _dir("png_missing")
	DirAccess.remove_absolute(Fixture.room_png(dir, "B"))
	return _only(_load(dir), "B: matter PNG missing or unreadable")


func test_err_png_size() -> bool:
	var dir := _dir("png_size")
	Image.create_empty(128, 32, false, Image.FORMAT_RGBA8).save_png(Fixture.room_png(dir, "B"))
	return _only(_load(dir), "B: PNG is 128x32, expected 64x32")


func test_err_colour() -> bool:
	var dir := _dir("colour")
	_edit_png(dir, "A", func(i: Image) -> void: i.set_pixel(40, 5, Color8(255, 0, 255)))
	return _only(_load(dir), "A: colour #ff00ffff at (40,5) not in palette")


func test_err_colours_capped() -> bool:
	var dir := _dir("colours_capped")
	_edit_png(dir, "A", func(i: Image) -> void:
		for x in range(30, 35):
			i.set_pixel(x, 5, Color8(255, 0, 255)))
	var r := _load(dir)
	var want := PackedStringArray([
		"A: colour #ff00ffff at (30,5) not in palette",
		"A: colour #ff00ffff at (31,5) not in palette",
		"A: colour #ff00ffff at (32,5) not in palette",
		"A: 2 more pixels not in palette"])
	if r.errors != want:
		printerr(r.errors)
		return false
	return true


func test_err_grid() -> bool:
	var dir := _dir("grid")
	_edit_room(dir, "B", func(r: Room) -> void: r.screens = Rect2i(3, 0, 1, 1))
	return _only(_load(dir), "B: screens (3,0,1,1) outside the grid")


func test_err_grid_zero_size() -> bool:
	var dir := _dir("grid_zero")
	_edit_room(dir, "B", func(r: Room) -> void: r.screens = Rect2i(2, 0, 0, 1))
	return _only(_load(dir), "B: screens (2,0,0,1) outside the grid")


func test_err_overlap() -> bool:
	var dir := _dir("overlap")
	_edit_room(dir, "B", func(r: Room) -> void: r.screens = Rect2i(1, 0, 1, 1))
	return _only(_load(dir), "B: overlaps room 'A'")


func test_err_no_entrance() -> bool:
	var dir := _dir("no_entrance")
	_edit_room(dir, "B", func(r: Room) -> void: r.get_node("e").free())
	return _only(_load(dir), "B: no entrance")


func test_err_entrance_outside() -> bool:
	var dir := _dir("entrance_outside")
	_edit_room(dir, "B", func(r: Room) -> void: r.get_node("e").position = Vector2(100, 28))
	return _only(_load(dir), "B: entrance 'e' outside the room")


func test_err_entrance_not_air() -> bool:
	var dir := _dir("entrance_not_air")
	_edit_room(dir, "B", func(r: Room) -> void: r.get_node("e").position = Vector2(56, 31))
	return _only(_load(dir), "B: entrance 'e' is not in air")


func test_err_word_unknown() -> bool:
	var dir := _dir("word_unknown")
	_edit_room(dir, "A", func(r: Room) -> void: r.get_node("Word").text = &"FOO")
	return _only(_load(dir), "A: unknown word 'FOO'")


func test_err_word_outside() -> bool:
	var dir := _dir("word_outside")
	_edit_room(dir, "A", func(r: Room) -> void: r.get_node("Word").position = Vector2(120, 4))
	return _only(_load(dir), "A: word 'JUMP' at (120,4) outside the room")


func test_err_slot_outside() -> bool:
	var dir := _dir("slot_outside")
	_edit_room(dir, "A", func(r: Room) -> void:
		var s: RoomSlot = Objects.make("slot")
		s.name = "Slot"
		s.position = Vector2(200, 4)
		r.add_child(s))
	return _only(_load(dir), "A: slot at (200,4) outside the room")


func test_err_object_outside() -> bool:
	var dir := _dir("object_outside")
	_edit_room(dir, "B", func(r: Room) -> void:
		var door: RoomDoor = Objects.make("door")
		door.name = "Door"
		door.position = Vector2(100, 0)
		door.size = Vector2i(40, 10)
		var lift: RoomLift = Objects.make("lift")
		lift.name = "Lift"
		lift.position = Vector2(0, 0)
		lift.size = Vector2i(16, 40)
		var crate: RoomCrate = Objects.make("crate")
		crate.name = "Crate"
		crate.matter = &"rock"
		crate.position = Vector2(60, 0)
		crate.size = Vector2i(8, 8)
		var spring: RoomSpring = Objects.make("spring")
		spring.name = "Spring"
		spring.emits = &"water"
		spring.position = Vector2(70, 5)
		var light: RoomLight = Objects.make("light")
		light.name = "Light"
		light.position = Vector2(5, -1)
		r.add_child(door)
		r.add_child(lift)
		r.add_child(crate)
		r.add_child(spring)
		r.add_child(light))
	var r := _load(dir)
	var want := PackedStringArray([
		"B: door at (100,0,40,10) outside the room",
		"B: lift at (0,0,16,40) outside the room",
		"B: crate at (60,0,8,8) outside the room",
		"B: spring at (70,5) outside the room",
		"B: light at (5,-1) outside the room"])
	if r.errors != want:
		printerr(r.errors)
		return false
	return true


func test_err_spring_emits() -> bool:
	var dir := _dir("spring_emits")
	_edit_room(dir, "B", func(r: Room) -> void:
		var s: RoomSpring = Objects.make("spring")
		s.name = "Spring"
		s.position = Vector2(10, 5)
		s.emits = &"foo"
		r.add_child(s))
	return _only(_load(dir), "B: spring emits unknown material 'foo'")


func test_err_crate_material() -> bool:
	var dir := _dir("crate_material")
	_edit_room(dir, "B", func(r: Room) -> void:
		var c: RoomCrate = Objects.make("crate")
		c.name = "Crate"
		c.position = Vector2(10, 5)
		c.size = Vector2i(8, 8)
		c.matter = &"foo"
		r.add_child(c))
	return _only(_load(dir), "B: crate matter 'foo' unknown")


func test_err_object_no_size() -> bool:
	var dir := _dir("object_no_size")
	_edit_room(dir, "B", func(r: Room) -> void:
		var door: RoomDoor = Objects.make("door")
		door.name = "Door"
		door.position = Vector2(10, 5)
		door.size = Vector2i(0, 8)
		var lift: RoomLift = Objects.make("lift")
		lift.name = "Lift"
		lift.position = Vector2(10, 5)
		lift.size = Vector2i(8, -3)
		var crate: RoomCrate = Objects.make("crate")
		crate.name = "Crate"
		crate.matter = &"rock"
		crate.position = Vector2(10, 5)
		crate.size = Vector2i(0, 0)
		r.add_child(door)
		r.add_child(lift)
		r.add_child(crate))
	var want := PackedStringArray([
		"B: door at (10,5,0,8) has no size",
		"B: lift at (10,5,8,-3) has no size",
		"B: crate at (10,5,0,0) has no size"])
	var r := _load(dir)
	if r.errors != want:
		printerr(r.errors)
		return false
	return true


func test_err_fractional_position() -> bool:
	var dir := _dir("fractional_position")
	_edit_room(dir, "B", func(r: Room) -> void:
		var c: RoomCrate = Objects.make("crate")
		c.name = "Crate"
		c.position = Vector2(12.5, 4)
		c.size = Vector2i(8, 8)
		c.matter = &"rock"
		r.add_child(c))
	return _only(_load(dir), "B: Crate not on a whole cell")


func test_err_rotated() -> bool:
	var dir := _dir("rotated")
	_edit_room(dir, "A", func(r: Room) -> void: r.get_node("Word").rotation = 0.5)
	return _only(_load(dir), "A: Word is rotated or scaled")


func test_err_unknown_node() -> bool:
	var dir := _dir("unknown_node")
	_edit_room(dir, "B", func(r: Room) -> void:
		var d := Sprite2D.new()
		d.name = "Deco"
		r.add_child(d))
	return _only(_load(dir), "B: unknown node 'Deco'")


func test_err_nested_node() -> bool:
	var dir := _dir("nested_node")
	_edit_room(dir, "A", func(r: Room) -> void:
		var inner: RoomCrate = Objects.make("crate")
		inner.name = "Inner"
		inner.position = Vector2(4, 4)
		inner.size = Vector2i(4, 4)
		r.get_node("Word").add_child(inner))
	return _only(_load(dir), "A: unknown node 'Word/Inner'")


func test_err_root_not_room() -> bool:
	var dir := _dir("root_not_room")
	var root := Node2D.new()
	var packed := PackedScene.new()
	assert(packed.pack(root) == OK)
	assert(ResourceSaver.save(packed, Fixture.room_tscn(dir, "B")) == OK)
	root.free()
	return _only(_load(dir), "B: root is not a Room")


func test_result_frees_rooms() -> bool:
	Fixture.write_valid("user://lv/frees")
	var r: LevelLoader.Result = _load("user://lv/frees")
	if r.rooms.is_empty():
		return false
	var ref: WeakRef = weakref(r.rooms[0])
	r = null
	return ref.get_ref() == null


func test_rooms_in_id_order() -> bool:
	var dir := _dir("id_order")
	# By file name "A-2.tscn" sorts before "A.tscn" ('-' < '.'); by id "A" comes first.
	DirAccess.copy_absolute(Fixture.room_tscn(dir, "A"), Fixture.room_tscn(dir, "A-2"))
	DirAccess.copy_absolute(Fixture.room_png(dir, "A"), Fixture.room_png(dir, "A-2"))
	var ids: Array = _load(dir).rooms.map(func(r: Room) -> StringName: return r.room_id())
	return ids == [&"A", &"A-2", &"B"]


func test_warn_no_words() -> bool:
	var dir := _dir("no_words")
	_edit_room(dir, "B", func(r: Room) -> void: r.get_node("Word").free())
	var r := _load(dir)
	return r.ok() and r.image != null and r.warnings == PackedStringArray(["B: room has no words"])


func test_transparent_junk_rgb_is_air() -> bool:
	var dir := _dir("junk_rgb")
	_edit_png(dir, "A", func(i: Image) -> void:
		for y in i.get_height():
			for x in i.get_width():
				if i.get_pixel(x, y).a == 0.0:
					i.set_pixel(x, y, Color8(255, 0, 255, 0)))
	var r := _load(dir)
	if not r.ok():
		printerr(r.errors)
	return r.ok()


func test_rgb8_png_loads() -> bool:
	var dir := _dir("rgb8")
	var img := Image.create_empty(64, 32, false, Image.FORMAT_RGB8)
	img.fill(Fixture.ROCK)
	img.save_png(Fixture.room_png(dir, "B"))
	for e in _load(dir).errors:
		if e.begins_with("B: colour") or e.begins_with("B: matter PNG") or e.begins_with("B: PNG is"):
			printerr(e)
			return false
	return true


func test_reports_all_rooms() -> bool:
	var dir := _dir("all_rooms")
	DirAccess.remove_absolute(Fixture.room_png(dir, "B"))
	_edit_room(dir, "A", func(r: Room) -> void: r.get_node("Word").text = &"FOO")
	var r := _load(dir)
	return _has(r, "B: matter PNG missing or unreadable") and _has(r, "A: unknown word 'FOO'")
