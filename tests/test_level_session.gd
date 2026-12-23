extends RefCounted

const Fixture := preload("res://tests/level_fixture.gd")

const ROCK := Color8(128, 128, 128)
const BEDROCK := Color8(32, 32, 32)
const SAND := Color8(224, 192, 96)


func materials() -> PackedStringArray:
	return PackedStringArray(["rock", "bedrock", "sand", "water"])


func expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func all_color(img: Image, color: Color) -> bool:
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).to_rgba32() != color.to_rgba32():
				printerr("pixel (%d,%d) is not %s" % [x, y, color])
				return false
	return true


func test_open_missing_world_is_null() -> bool:
	var dir := "user://ls/open_missing"
	Fixture.write_valid(dir, 4)
	DirAccess.remove_absolute(dir + "/world.tres")
	return expect(LevelSession.open(dir), null, "missing world")


func test_open_trailing_slash() -> bool:
	var dir := "user://ls/open_slash"
	Fixture.write_valid(dir, 4)
	var session := LevelSession.open(dir + "/")
	if session == null:
		printerr("open with trailing slash returned null")
		return false
	return expect(session.room_ids(), PackedStringArray(["A", "B"]), "room ids")


func test_new_room_files() -> bool:
	var dir := "user://ls/new"
	Fixture.write_valid(dir, 4)
	var session := LevelSession.open(dir)
	if not expect(session.bedrock().to_rgba32(), BEDROCK.to_rgba32(), "bedrock colour"):
		return false
	if not expect(session.new_room(&"C", Rect2i(3, 0, 1, 1)), "", "new room"):
		return false
	if not expect(session.commit(), "", "commit"):
		return false
	var tscn_path := Fixture.room_tscn(dir, "C")
	var png_path := Fixture.room_png(dir, "C")
	if not expect(FileAccess.file_exists(tscn_path), true, "tscn written"):
		return false
	if not expect(FileAccess.file_exists(png_path), true, "png written"):
		return false

	var img := Image.load_from_file(ProjectSettings.globalize_path(png_path))
	if img == null or img.is_empty():
		printerr("C.png unreadable")
		return false
	img.convert(Image.FORMAT_RGBA8)
	if not expect(img.get_size(), Vector2i(64, 32), "C.png size"):
		return false
	if not all_color(img, BEDROCK):
		return false

	var root := LevelLoader.load_room_scene(tscn_path)
	var ok := expect(root != null and root.name == "C", true, "root named C")
	if root != null:
		root.free()

	var loaded := LevelLoader.load_levels(dir, materials())
	ok = ok and expect(loaded.errors, PackedStringArray(["C: no entrance"]), "loader errors")
	ok = ok and expect(loaded.warnings, PackedStringArray(["C: room has no words"]), "loader warnings")
	return ok


func test_new_room_refuses_overlap() -> bool:
	var dir := "user://ls/new_overlap"
	Fixture.write_valid(dir, 4)
	var session := LevelSession.open(dir)
	var ok := expect(session.new_room(&"C", Rect2i(1, 0, 1, 1)), "overlaps room 'A'", "overlap refused")
	ok = ok and expect(session.room_ids(), PackedStringArray(["A", "B"]), "no room added")
	ok = ok and expect(session.room(&"Z"), null, "unknown room")
	ok = ok and expect(session.matter(&"Z"), null, "unknown matter")
	return ok


func test_new_room_refuses_bad_id() -> bool:
	var dir := "user://ls/new_bad_id"
	Fixture.write_valid(dir, 4)
	var session := LevelSession.open(dir)
	var ok := expect(session.new_room(&"A", Rect2i(3, 0, 1, 1)) != "", true, "existing id refused")
	ok = ok and expect(session.new_room(&"bad id", Rect2i(3, 0, 1, 1)) != "", true, "space refused")
	ok = ok and expect(session.new_room(&"bad/id", Rect2i(3, 0, 1, 1)) != "", true, "bad filename refused")
	ok = ok and expect(session.new_room(&"C", Rect2i(3, 0, 1, 1)), "", "valid id accepted")
	return ok


func test_move_room() -> bool:
	var dir := "user://ls/move"
	Fixture.write_valid(dir, 4)
	var session := LevelSession.open(dir)
	if not expect(session.move_room(&"B", Vector2i(3, 0)), "", "move"):
		return false
	if not expect(session.commit(), "", "commit"):
		return false
	var room := LevelLoader.load_room_scene(Fixture.room_tscn(dir, "B"))
	if not expect(room != null, true, "room loads"):
		return false
	var ok := expect(room.screens, Rect2i(3, 0, 1, 1), "reloaded screens")
	room.free()
	return ok


func test_move_outside_grid_refused() -> bool:
	var dir := "user://ls/move_outside"
	Fixture.write_valid(dir, 4)
	var session := LevelSession.open(dir)
	var ok := expect(session.move_room(&"B", Vector2i(4, 0)),
			"screens (4,0,1,1) outside the grid", "out of grid refused")
	ok = ok and expect(session.room(&"B").screens, Rect2i(2, 0, 1, 1), "screens unchanged")
	return ok


func test_resize_left_keeps_world_positions() -> bool:
	var dir := "user://ls/resize_left"
	Fixture.write_valid(dir, 4)
	var session := LevelSession.open(dir)
	if not expect(session.move_room(&"B", Vector2i(3, 0)), "", "move"):
		return false
	if not expect(session.resize_room(&"B", Rect2i(2, 0, 2, 1), false), "", "resize"):
		return false
	if not expect(session.commit(), "", "commit"):
		return false

	var room := LevelLoader.load_room_scene(Fixture.room_tscn(dir, "B"))
	if room == null:
		printerr("room B unreadable")
		return false
	var entrance := room.entrance(&"e")
	var ok := expect(entrance != null, true, "entrance exists")
	ok = ok and expect(entrance.position if entrance != null else Vector2.ZERO, Vector2(120, 28), "entrance position")
	ok = ok and expect(room.screens, Rect2i(2, 0, 2, 1), "screens")
	room.free()

	var img := Image.load_from_file(ProjectSettings.globalize_path(Fixture.room_png(dir, "B")))
	if img == null or img.is_empty():
		printerr("B.png unreadable")
		return false
	img.convert(Image.FORMAT_RGBA8)
	ok = ok and expect(img.get_size(), Vector2i(128, 32), "png size")
	ok = ok and expect(img.get_pixel(127, 5).to_rgba32(), ROCK.to_rgba32(), "old wall pixel moved")
	ok = ok and expect(img.get_pixel(74, 30).to_rgba32(), ROCK.to_rgba32(), "old floor pixel moved")
	for y in img.get_height():
		for x in 64:
			if img.get_pixel(x, y).to_rgba32() != BEDROCK.to_rgba32():
				printerr("new left half pixel (%d,%d) is not bedrock" % [x, y])
				return false
	return ok


func test_shrink_refuses_without_force() -> bool:
	var dir := "user://ls/shrink"
	Fixture.write_valid(dir, 4)
	var tscn_path := Fixture.room_tscn(dir, "A")
	var png_path := Fixture.room_png(dir, "A")
	var tscn_before := FileAccess.get_file_as_bytes(tscn_path)
	var png_before := FileAccess.get_file_as_bytes(png_path)
	var session := LevelSession.open(dir)
	if not expect(session.resize_room(&"A", Rect2i(0, 0, 1, 1), false),
			"resize would cut away matter (use --force)", "shrink refused"):
		return false
	if not expect(session.commit(), "", "commit unchanged"):
		return false
	var ok := expect(FileAccess.get_file_as_bytes(tscn_path), tscn_before, "tscn unchanged")
	ok = ok and expect(FileAccess.get_file_as_bytes(png_path), png_before, "png unchanged")
	if not ok:
		return false
	if not expect(session.resize_room(&"A", Rect2i(0, 0, 1, 1), true), "", "forced resize"):
		return false
	if not expect(session.commit(), "", "commit forced"):
		return false
	var img := Image.load_from_file(ProjectSettings.globalize_path(png_path))
	if img == null or img.is_empty():
		printerr("A.png unreadable")
		return false
	return expect(img.get_size(), Vector2i(64, 32), "forced png size")


func test_nothing_written_before_commit() -> bool:
	var dir := "user://ls/no_commit"
	Fixture.write_valid(dir, 4)
	var files: Array[String] = ["world.tres", "rooms/A.tscn", "rooms/A.png", "rooms/B.tscn", "rooms/B.png"]
	var before := {}
	for file in files:
		before[file] = FileAccess.get_file_as_bytes(dir + "/" + file)
	var session := LevelSession.open(dir)
	var img := session.matter(&"A")
	MatterPaint.rect(img, Rect2i(0, 0, 8, 8), SAND)
	session.mark_changed(&"A")
	if not expect(session.move_room(&"B", Vector2i(3, 0)), "", "move"):
		return false
	session = null
	img = null
	var ok := true
	for file in files:
		ok = ok and expect(FileAccess.get_file_as_bytes(dir + "/" + file), before[file], "unchanged " + file)
	return ok


func test_delete_room() -> bool:
	var dir := "user://ls/delete"
	Fixture.write_valid(dir, 4)
	var session := LevelSession.open(dir)
	if not expect(session.delete_room(&"B"), "", "delete"):
		return false
	if not expect(session.commit(), "", "commit"):
		return false
	var ok := expect(FileAccess.file_exists(Fixture.room_tscn(dir, "B")), false, "tscn gone")
	ok = ok and expect(FileAccess.file_exists(Fixture.room_png(dir, "B")), false, "png gone")
	ok = ok and expect(session.room_ids(), PackedStringArray(["A"]), "room_ids lacks B")
	return ok
