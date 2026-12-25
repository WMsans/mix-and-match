extends RefCounted
## Sketches: drawn beside the room's PNG, never into it, and carried along by room edits.

const Fixture := preload("res://tests/level_fixture.gd")
const Level := preload("res://tools/level.gd")
const DIR := "user://lv/sketch"
const BEDROCK := Color8(32, 32, 32)


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func _open() -> LevelSession:
	Fixture.write_valid(DIR)
	return LevelSession.open(DIR)


func _run(session: LevelSession, line: String, out := PackedStringArray()) -> String:
	return Level.run_command(session, line.split(" "), out)


func _bytes(id: String, ext: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(DIR + "/rooms/" + id + ext)


func test_sketch_is_a_separate_file() -> bool:
	var session := _open()
	var png := _bytes("A", ".png")
	var ok := _expect(session.sketch(&"A"), null, "no sketch at first")
	ok = ok and _expect(_run(session, "sketch A air rect 10 5 20 10"), "", "sketch air")
	ok = ok and _expect(_run(session, "sketch A smooth rect 40 5 4 4"), "", "sketch smooth")
	ok = ok and _expect(session.commit(), "", "commit")
	var saved: Image = LevelSession.open(DIR).sketch(&"A")
	if saved == null:
		printerr("sketch was not saved")
		return false
	return (ok and _expect(_bytes("A", ".png") == png, true, "the room's PNG is untouched")
		and _expect(saved.get_size(), Vector2i(128, 32), "sketch size")
		and _expect(saved.get_pixel(0, 0).to_rgba32(), BEDROCK.to_rgba32(), "starts as bedrock")
		and _expect(saved.get_pixel(12, 6).a, 0.0, "air")
		and _expect(saved.get_pixel(41, 6).to_rgba32(), LevelSession.SMOOTH.to_rgba32(), "smooth"))


func test_smooth_is_for_sketches_only() -> bool:
	var session := _open()
	return (_expect(_run(session, "paint A smooth rect 1 1 2 2"), "unknown material 'smooth'", "paint smooth")
		and _expect(_run(session, "sketch A rock rect 900 1 2 2"), "shape is outside the room", "outside")
		and _expect(session.sketch(&"A"), null, "a refused shape makes no sketch"))


func test_blob_passes_through_its_points() -> bool:
	var img := Image.create_empty(100, 60, false, Image.FORMAT_RGBA8)
	var points := PackedVector2Array([Vector2(20, 30), Vector2(50, 10), Vector2(80, 30), Vector2(50, 50)])
	var painted := MatterPaint.blob(img, points, BEDROCK)
	var ok := _expect(img.get_pixel(50, 30).a, 1.0, "inside is filled")
	for p in points:
		var inward := (Vector2(50, 30) - p).normalized() * 2.0
		ok = ok and _expect(img.get_pixelv(Vector2i(p + inward)).a, 1.0, "just inside %s" % p)
		ok = ok and _expect(img.get_pixelv(Vector2i(p - inward)).a, 0.0, "just outside %s" % p)
	# Rounder than the diamond through the same points.
	ok = ok and _expect(img.get_pixel(31, 18).a, 1.0, "bulges past the straight edge")
	return (ok and _expect(Rect2i(18, 8, 64, 44).encloses(painted), true, "painted area %s" % painted)
		and _expect(MatterPaint.blob(img, points.slice(0, 2), BEDROCK), Rect2i(), "two points draw nothing"))


func test_blob_command() -> bool:
	var session := _open()
	return (_expect(_run(session, "paint A sand blob 20 5 40 5 40 20 20 20"), "", "paint blob")
		and _expect(session.matter(&"A").get_pixel(30, 12).to_rgba32(), Color8(224, 192, 96).to_rgba32(), "sand")
		and _expect(_run(session, "paint A sand blob 1 2 3"), "paint: blob needs at least 3 x y pairs", "odd coordinates")
		and _expect(_run(session, "sketch A air blob 20 5 40 5 40 20 20 20"), "", "sketch blob"))


func test_read_commands_show_the_sketch() -> bool:
	var session := _open()
	var out := PackedStringArray()
	var ok := _expect(_run(session, "cells A 0 0 8 2 --sketch", out), "room 'A' has no sketch", "none yet")
	_run(session, "sketch A air rect 0 0 4 2")
	_run(session, "sketch A smooth rect 4 0 2 2")
	ok = ok and _expect(_run(session, "cells A 0 0 8 2 --sketch", out), "", "cells")
	ok = ok and _expect(out[1], "....mmbb", "cells map")
	out.clear()
	ok = ok and _expect(_run(session, "room A --sketch --scale 4", out), "", "room")
	ok = ok and _expect("\n".join(out).contains("m smooth"), true, "legend names smooth")
	return ok and _expect(_run(session, "render A user://lv/sketch/r.png --sketch"), "", "render")


func test_resize_moves_the_sketch_with_the_room() -> bool:
	Fixture.write_valid(DIR, 4)
	var session := LevelSession.open(DIR)
	_run(session, "sketch B air rect 10 5 3 3")
	session.move_room(&"B", Vector2i(3, 0))
	var ok := _expect(session.resize_room(&"B", Rect2i(2, 0, 2, 1), false), "", "resize to the left")
	var img := session.sketch(&"B")
	return (ok and _expect(img.get_size(), Vector2i(128, 32), "size")
		and _expect(img.get_pixel(75, 6).a, 0.0, "shape moved by one screen")
		and _expect(img.get_pixel(11, 6).to_rgba32(), BEDROCK.to_rgba32(), "new part is bedrock"))


func test_delete_removes_every_file() -> bool:
	var session := _open()
	for ext: String in [".sketch.png", ".back.png", ".roughen"]:
		FileAccess.open(DIR + "/rooms/B" + ext, FileAccess.WRITE).store_string("x")
	var ok := _expect(session.delete_room(&"B"), "", "delete") and _expect(session.commit(), "", "commit")
	for file in DirAccess.get_files_at(DIR + "/rooms"):
		ok = ok and _expect(file.begins_with("B."), false, "left behind: " + file)
	return ok


func test_cutting_any_bedrock_is_free() -> bool:
	var session := _open()
	var loam := Color8(90, 80, 40)
	var gravel := Color8(90, 100, 130)
	session.world.palette[loam] = &"bedrock_loam"
	session.world.palette[gravel] = &"bedrock_gravel"
	var img := session.matter(&"A")
	img.fill_rect(Rect2i(64, 0, 64, 32), BEDROCK)
	img.fill_rect(Rect2i(70, 5, 9, 9), loam)
	img.fill_rect(Rect2i(90, 5, 9, 9), gravel)
	var ok := _expect(session.cuts_matter(&"A", Rect2i(0, 0, 1, 1)), false, "bedrocks only")
	img.set_pixel(100, 20, Fixture.ROCK)
	return ok and _expect(session.cuts_matter(&"A", Rect2i(0, 0, 1, 1)), true, "one rock cell")


func test_cutting_a_sketch_needs_force() -> bool:
	var session := _open()
	session.matter(&"A").fill(BEDROCK)  # drawn, not roughened yet
	var ok := _expect(_run(session, "sketch A air rect 70 5 10 10"), "", "sketch")
	return (ok and _expect(session.cuts_matter(&"A", Rect2i(0, 0, 1, 1)), true, "sketch lost")
		and _expect(session.resize_room(&"A", Rect2i(0, 0, 1, 1), false), "resize would cut away matter (use --force)", "refused"))
