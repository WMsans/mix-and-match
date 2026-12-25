extends RefCounted

const Fixture := preload("res://tests/level_fixture.gd")

const ROCK := Color8(128, 128, 128)
const SCRIPT_PATH := "res://tools/level.gd"


func expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func run(session: LevelSession, args: Array, out: PackedStringArray) -> String:
	var script: Script = load(SCRIPT_PATH)
	if script == null:
		printerr("tools/level.gd missing or unreadable")
		return "missing script"
	return script.call("run_command", session, PackedStringArray(args), out)


func run_level(dir: String, args: Array) -> Array:
	var output: Array = []
	var all_args: Array = ["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"-s", "res://tools/level.gd", "--", "--levels", ProjectSettings.globalize_path(dir)] + args
	var code := OS.execute(OS.get_executable_path(), all_args, output, true)
	return [code, "".join(output)]


func load_png(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


func test_room_listing() -> bool:
	var dir := "user://cli/room"
	Fixture.write_valid(dir)
	var session := LevelSession.open(dir)
	var out := PackedStringArray()
	if not expect(run(session, ["room", "A"], out), "", "room A refused"):
		return false
	var text := "\n".join(out)
	var ok := expect(text.contains("  w entrance (8,28)"), true, "entrance line: " + text)
	ok = ok and expect(text.contains("map (8 cells per char):"), true, "map header")
	ok = ok and expect(text.contains("r rock"), true, "legend has rock")
	var header := -1
	for i in out.size():
		if out[i] == "map (8 cells per char):":
			header = i
			break
	if not expect(header >= 0, true, "map header index"):
		return false
	if not expect(out.size() >= header + 5, true, "map has 4 rows"):
		return false
	for row in range(1, 5):
		ok = ok and expect(out[header + row].length(), 16, "map row %d width" % row)
	return ok


func test_cells_limit_refused() -> bool:
	var dir := "user://cli/cells"
	Fixture.write_valid(dir)
	var session := LevelSession.open(dir)
	var out := PackedStringArray()
	var err := run(session, ["cells", "B", "0", "0", "201", "1"], out)
	var ok := expect(err, "area larger than 200x200", "200 width limit")
	err = run(session, ["cells", "B", "0", "0", "1", "201"], out)
	ok = ok and expect(err, "area larger than 200x200", "200 height limit")
	err = run(session, ["cells", "B", "0", "0", "0", "10"], out)
	ok = ok and expect(err, "area larger than 200x200", "non-positive width")
	return ok


func test_paint_rect_then_commit() -> bool:
	var dir := "user://cli/paint_rect"
	Fixture.write_valid(dir)
	var session := LevelSession.open(dir)
	var out := PackedStringArray()
	if not expect(run(session, ["paint", "B", "rock", "rect", "0", "0", "4", "4"], out), "",
			"paint refused"):
		return false
	var before := load_png(Fixture.room_png(dir, "B"))
	if before == null:
		printerr("B.png unreadable before commit")
		return false
	if not expect(before.get_pixel(1, 1).a, 0.0, "paint must not write before commit"):
		return false
	if not expect(session.commit(), "", "commit"):
		return false
	var img := load_png(Fixture.room_png(dir, "B"))
	if img == null:
		printerr("B.png unreadable after commit")
		return false
	return expect(img.get_pixel(1, 1).to_rgba32(), ROCK.to_rgba32(), "painted pixel is rock")


func test_paint_unknown_material_refused() -> bool:
	var dir := "user://cli/paint_unknown"
	Fixture.write_valid(dir)
	var session := LevelSession.open(dir)
	var out := PackedStringArray()
	var err := run(session, ["paint", "B", "foo", "rect", "0", "0", "1", "1"], out)
	return expect(err, "unknown material 'foo'", "unknown material refusal")


func test_paint_outside_refused() -> bool:
	var dir := "user://cli/paint_outside"
	Fixture.write_valid(dir)
	var session := LevelSession.open(dir)
	var out := PackedStringArray()
	var err := run(session, ["paint", "B", "rock", "rect", "100", "100", "2", "2"], out)
	return expect(err, "shape is outside the room", "outside refusal")


func test_add_crate_fields() -> bool:
	var dir := "user://cli/add_crate"
	Fixture.write_valid(dir)
	var session := LevelSession.open(dir)
	var out := PackedStringArray()
	var args := ["add", "B", "crate", "10", "4", "size=Vector2i(8,8)", "matter=sand",
		"--name", "Box"]
	if not expect(run(session, args, out), "", "add refused"):
		return false
	var room := session.room(&"B")
	var node := room.get_node_or_null("Box") as RoomCrate
	if not expect(node != null, true, "node Box exists"):
		return false
	var ok := expect(node.position, Vector2(10, 4), "position")
	ok = ok and expect(node.size, Vector2i(8, 8), "size")
	ok = ok and expect(node.matter, &"sand", "matter")
	ok = ok and expect(node.owner, room, "owner")
	out.clear()
	ok = ok and expect(run(session, ["room", "B"], out), "", "room B listing")
	var text := "\n".join(out)
	ok = ok and expect(text.contains("  Box crate (10,4)"), true, "listing node line: " + text)
	ok = ok and expect(text.contains("size=Vector2i(8, 8)"), true, "listing size field")
	ok = ok and expect(text.contains("matter=&\"sand\""), true, "listing matter field")
	return ok


func test_set_wrong_type_refused() -> bool:
	var dir := "user://cli/set_type"
	Fixture.write_valid(dir)
	var session := LevelSession.open(dir)
	var out := PackedStringArray()
	if not expect(run(session, ["add", "B", "crate", "10", "4", "--name", "Box"], out), "",
			"add refused"):
		return false
	var err := run(session, ["set", "B", "Box", "size=12"], out)
	var ok := expect(err, "field 'size' wants Vector2i", "wrong type refusal")
	ok = ok and expect(session.room(&"B").get_node("Box").size, Vector2i(16, 16), "size unchanged")
	err = run(session, ["set", "B", "Box", "nope=1"], out)
	ok = ok and expect(err, "unknown field 'nope' on crate", "unknown field refusal")
	return ok


func test_batch_all_or_nothing() -> bool:
	var dir := "user://cli/batch"
	Fixture.write_valid(dir)
	var files: Array[String] = ["world.tres", "rooms/A.tscn", "rooms/A.png",
		"rooms/B.tscn", "rooms/B.png"]
	var before := {}
	for file in files:
		before[file] = FileAccess.get_file_as_bytes(dir + "/" + file)
	var batch := dir + "/batch.txt"
	var text := "\n".join(PackedStringArray([
		"paint B rock rect 0 0 2 2",
		"paint B rock rect 2 0 2 2",
		"paint B sand rect 0 2 2 2",
		"paint B water rect 2 2 2 2",
		"paint B foo rect 0 0 1 1",
	]))
	var fa := FileAccess.open(batch, FileAccess.WRITE)
	fa.store_string(text)
	fa = null
	var session := LevelSession.open(dir)
	var out := PackedStringArray()
	var err := run(session, ["batch", batch], out)
	if err == "":
		session.commit()
	var ok := expect(err, "line 5: unknown material 'foo'", "batch refusal")
	for file in files:
		ok = ok and expect(FileAccess.get_file_as_bytes(dir + "/" + file), before[file],
				"unchanged " + file)
	return ok


func test_exit_codes() -> bool:
	var dir_ok := "user://cli/exit_ok"
	Fixture.write_valid(dir_ok)
	var r := run_level(dir_ok, ["paint", "B", "rock", "rect", "0", "0", "4", "4"])
	var ok := expect(r[0], 0, "clean write exit code: " + r[1])
	ok = ok and expect(String(r[1]).contains("changed: paint B rock rect 0 0 4 4"), true,
			"changed line: " + r[1])
	ok = ok and expect(String(r[1]).contains("OK"), true, "OK line: " + r[1])

	var dir_err := "user://cli/exit_err"
	Fixture.write_valid(dir_err)
	r = run_level(dir_err, ["remove", "B", "e"])
	ok = ok and expect(r[0], 2, "written with errors exit code: " + r[1])
	ok = ok and expect(String(r[1]).contains("ERROR B: no entrance"), true,
			"loader error: " + r[1])

	var dir_refused := "user://cli/exit_refused"
	Fixture.write_valid(dir_refused)
	var png_before := FileAccess.get_file_as_bytes(Fixture.room_png(dir_refused, "B"))
	r = run_level(dir_refused, ["paint", "B", "foo", "rect", "0", "0", "1", "1"])
	ok = ok and expect(r[0], 1, "refused exit code: " + r[1])
	ok = ok and expect(String(r[1]).contains("REFUSED unknown material 'foo'"), true,
			"refused line: " + r[1])
	ok = ok and expect(FileAccess.get_file_as_bytes(Fixture.room_png(dir_refused, "B")),
			png_before, "refusal writes nothing")
	return ok


func test_stamp_trailing_newline() -> bool:
	var dir := "user://cli/stamp"
	Fixture.write_valid(dir)
	var stamp_path := dir + "/stamp.txt"
	var fa := FileAccess.open(stamp_path, FileAccess.WRITE)
	fa.store_string("r\n")
	fa = null
	var session := LevelSession.open(dir)
	var out := PackedStringArray()
	var err := run(session, ["stamp", "B", "0", "31", stamp_path], out)
	if not expect(err, "", "stamp at bottom edge with trailing newline"):
		return false
	return expect(session.matter(&"B").get_pixel(0, 31).to_rgba32(), ROCK.to_rgba32(),
			"stamped pixel")


func test_render_writes_png() -> bool:
	var dir := "user://cli/render"
	Fixture.write_valid(dir)
	var out_path := ProjectSettings.globalize_path(dir + "/preview.png")
	var r := run_level(dir, ["render", "B", out_path, "--scale", "2"])
	var output := String(r[1])
	var ok := expect(r[0], 0, "render exit code: " + output)
	ok = ok and expect(FileAccess.file_exists(out_path), true, "preview written")
	ok = ok and expect(output.contains("entrance"), true, "kind legend printed: " + output)
	if not ok:
		return false
	var img := Image.load_from_file(out_path)
	if img == null or img.is_empty():
		printerr("preview unreadable")
		return false
	return expect(img.get_size(), Vector2i(128, 64), "preview size")


func test_add_crusher_and_grate() -> bool:
	var dir := "user://cli/add_crusher_grate"
	Fixture.write_valid(dir)
	var session := LevelSession.open(dir)
	var out := PackedStringArray()
	var ok := expect(run(session, ["add", "B", "crusher", "10", "20", "size=Vector2i(32,8)"], out), "", "add crusher")
	ok = ok and expect(run(session, ["add", "B", "grate", "40", "10", "size=Vector2i(48,4)", "drop=true"], out), "", "add grate")
	if not ok:
		return false
	ok = expect(session.commit(), "", "commit")
	var reopened := LevelSession.open(dir)
	var room := reopened.room(&"B")
	var crusher: RoomCrusher
	var grate: RoomGrate
	for child in room.get_children():
		if child is RoomCrusher:
			crusher = child
		elif child is RoomGrate:
			grate = child
	if not expect(crusher != null and grate != null, true, "both round-trip"):
		return false
	ok = ok and expect(crusher.position, Vector2(10, 20), "crusher position")
	ok = ok and expect(crusher.size, Vector2i(32, 8), "crusher size")
	ok = ok and expect(grate.position, Vector2(40, 10), "grate position")
	ok = ok and expect(grate.size, Vector2i(48, 4), "grate size")
	ok = ok and expect(grate.drop, true, "grate drop")
	out.clear()
	run(reopened, ["room", "B"], out)
	var text := "\n".join(out)
	return ok and expect(text.contains("crusher (10,20)") and text.contains("grate (40,10)"), true, "listing: " + text)


func test_number_words() -> bool:
	Fixture.write_valid("user://lv/number_word")
	var session := LevelSession.open("user://lv/number_word")
	return (expect(run(session, ["add", "A", "word", "30", "10", "text=1", "--name", "One"], PackedStringArray()), "", "add")
		and expect(session.room(&"A").get_node("One").text, &"1", "its text"))
