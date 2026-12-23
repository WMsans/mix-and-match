extends RefCounted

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
	var path := Fixture.room_tres(dir, id)
	var room := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as RoomData
	edit.call(room)
	assert(ResourceSaver.save(room, path) == OK)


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


func test_err_id() -> bool:
	var dir := _dir("id")
	_edit_room(dir, "B", func(r: RoomData) -> void: r.id = &"Y")
	return _only(_load(dir), "B: id 'Y' does not match the file name")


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
	_edit_room(dir, "B", func(r: RoomData) -> void: r.screens = Rect2i(3, 0, 1, 1))
	return _only(_load(dir), "B: screens (3,0,1,1) outside the grid")


func test_err_grid_zero_size() -> bool:
	var dir := _dir("grid_zero")
	_edit_room(dir, "B", func(r: RoomData) -> void: r.screens = Rect2i(2, 0, 0, 1))
	return _only(_load(dir), "B: screens (2,0,0,1) outside the grid")


func test_err_overlap() -> bool:
	var dir := _dir("overlap")
	_edit_room(dir, "B", func(r: RoomData) -> void: r.screens = Rect2i(1, 0, 1, 1))
	return _only(_load(dir), "B: overlaps room 'A'")


func test_err_no_entrance() -> bool:
	var dir := _dir("no_entrance")
	_edit_room(dir, "B", func(r: RoomData) -> void: r.entrances.clear())
	return _only(_load(dir), "B: no entrance")


func test_err_entrance_outside() -> bool:
	var dir := _dir("entrance_outside")
	_edit_room(dir, "B", func(r: RoomData) -> void: r.entrances[0].pos = Vector2i(100, 28))
	return _only(_load(dir), "B: entrance 'e' outside the room")


func test_err_entrance_not_air() -> bool:
	var dir := _dir("entrance_not_air")
	_edit_room(dir, "B", func(r: RoomData) -> void: r.entrances[0].pos = Vector2i(56, 31))
	return _only(_load(dir), "B: entrance 'e' is not in air")


func test_err_word_unknown() -> bool:
	var dir := _dir("word_unknown")
	_edit_room(dir, "A", func(r: RoomData) -> void: r.words[0].text = &"FOO")
	return _only(_load(dir), "A: unknown word 'FOO'")


func test_err_word_outside() -> bool:
	var dir := _dir("word_outside")
	_edit_room(dir, "A", func(r: RoomData) -> void: r.words[0].pos = Vector2i(120, 4))
	return _only(_load(dir), "A: word 'JUMP' at (120,4) outside the room")


func test_err_slot_outside() -> bool:
	var dir := _dir("slot_outside")
	_edit_room(dir, "A", func(r: RoomData) -> void:
		var s := RoomSlot.new()
		s.pos = Vector2i(200, 4)
		r.slots.append(s))
	return _only(_load(dir), "A: slot at (200,4) outside the room")


func test_err_object_outside() -> bool:
	var dir := _dir("object_outside")
	_edit_room(dir, "B", func(r: RoomData) -> void:
		var door := RoomDoor.new()
		door.rect = Rect2i(100, 0, 40, 10)
		var lift := RoomLift.new()
		lift.rect = Rect2i(0, 0, 16, 40)
		var crate := RoomCrate.new()
		crate.material = &"rock"
		crate.rect = Rect2i(60, 0, 8, 8)
		var spring := RoomSpring.new()
		spring.emits = &"water"
		spring.pos = Vector2i(70, 5)
		var light := RoomLight.new()
		light.pos = Vector2i(5, -1)
		r.objects.append_array([door, lift, crate, spring, light]))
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
	_edit_room(dir, "B", func(r: RoomData) -> void:
		var s := RoomSpring.new()
		s.pos = Vector2i(10, 5)
		s.emits = &"foo"
		r.objects.append(s))
	return _only(_load(dir), "B: spring emits unknown material 'foo'")


func test_err_crate_material() -> bool:
	var dir := _dir("crate_material")
	_edit_room(dir, "B", func(r: RoomData) -> void:
		var c := RoomCrate.new()
		c.rect = Rect2i(10, 5, 8, 8)
		c.material = &"foo"
		r.objects.append(c))
	return _only(_load(dir), "B: crate material 'foo' unknown")


## A null entry (an empty slot in the inspector) in one of a room's lists is reported and skipped.
func _empty_entry(list: String) -> bool:
	var dir := _dir("empty_" + list)
	_edit_room(dir, "B", func(r: RoomData) -> void: r.get(list).append(null))
	return _only(_load(dir), "B: empty entry in " + list)


func test_err_empty_entrances() -> bool:
	return _empty_entry("entrances")


func test_err_empty_words() -> bool:
	return _empty_entry("words")


func test_err_empty_slots() -> bool:
	return _empty_entry("slots")


func test_err_empty_objects() -> bool:
	return _empty_entry("objects")


func test_err_empty_entrance_in_start_room() -> bool:
	var dir := _dir("empty_start_entrance")
	_edit_room(dir, "A", func(r: RoomData) -> void: r.entrances.push_front(null))
	return _only(_load(dir), "A: empty entry in entrances")


func test_err_object_unknown_kind() -> bool:
	var dir := _dir("object_kind")
	_edit_room(dir, "B", func(r: RoomData) -> void: r.objects.append(RoomObject.new()))
	return _only(_load(dir), "B: unknown object kind")


func test_err_object_no_size() -> bool:
	var dir := _dir("object_no_size")
	_edit_room(dir, "B", func(r: RoomData) -> void:
		var door := RoomDoor.new()
		door.rect = Rect2i(10, 5, 0, 8)
		var lift := RoomLift.new()
		lift.rect = Rect2i(10, 5, 8, -3)
		var crate := RoomCrate.new()
		crate.material = &"rock"
		crate.rect = Rect2i(10, 5, 0, 0)
		r.objects.append_array([door, lift, crate]))
	var want := PackedStringArray([
		"B: door at (10,5,0,8) has no size",
		"B: lift at (10,5,8,-3) has no size",
		"B: crate at (10,5,0,0) has no size"])
	var r := _load(dir)
	if r.errors != want:
		printerr(r.errors)
		return false
	return true


func test_rooms_in_id_order() -> bool:
	var dir := _dir("id_order")
	# By file name "A-2.tres" sorts before "A.tres" ('-' < '.'); by id "A" comes first.
	DirAccess.copy_absolute(Fixture.room_tres(dir, "A"), Fixture.room_tres(dir, "A-2"))
	DirAccess.copy_absolute(Fixture.room_png(dir, "A"), Fixture.room_png(dir, "A-2"))
	_edit_room(dir, "A-2", func(r: RoomData) -> void: r.id = &"A-2")
	var ids: Array = _load(dir).rooms.map(func(r: RoomData) -> StringName: return r.id)
	return ids == [&"A", &"A-2", &"B"]


func test_warn_no_words() -> bool:
	var dir := _dir("no_words")
	_edit_room(dir, "B", func(r: RoomData) -> void: r.words.clear())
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
	_edit_room(dir, "A", func(r: RoomData) -> void: r.words[0].text = &"FOO")
	var r := _load(dir)
	return _has(r, "B: matter PNG missing or unreadable") and _has(r, "A: unknown word 'FOO'")

