extends RefCounted
## Every kind of damage to a room is named once, at the right place.

const Fixture := preload("res://tests/level_fixture.gd")
const Level := preload("res://tools/level.gd")
const BEDROCK := Color8(32, 32, 32)
const WATER := Color8(48, 96, 224)
const AIR := Color(0, 0, 0, 0)
const PALETTE := {BEDROCK: &"bedrock", WATER: &"water"}

var tree: SceneTree


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


## A hall from y 40 to y 100 through the whole width of a 240x160 room.
func _hall() -> Image:
	var img := Image.create_empty(240, 160, false, Image.FORMAT_RGBA8)
	img.fill(BEDROCK)
	img.fill_rect(Rect2i(0, 40, 240, 60), AIR)
	return img


## `break_it` damages a copy of `sketch`: exactly one issue naming `what`, covering `at`.
func _breaks(sketch: Image, break_it: Callable, what: String, at: Rect2i, keep: Array[Rect2i] = []) -> bool:
	var clean := TerrainCheck.issues(sketch, sketch, PALETTE, keep)
	var matter: Image = sketch.duplicate()
	break_it.call(matter)
	var found := TerrainCheck.issues(sketch, matter, PALETTE, keep)
	if not (_expect(clean.size(), 0, "issues of the sketch itself: %s" % [clean]) and _expect(found.size(), 1, "issues: %s" % [found])):
		return false
	return (_expect(String(found[0].text).contains(what), true, "'%s' names '%s'" % [found[0].text, what])
		and _expect(found[0].rect.grow(12).encloses(at), true, "%s covers %s" % [found[0].rect, at])
		and _expect(found[0].rect.size.x <= at.size.x + 60 and found[0].rect.size.y <= at.size.y + 60, true, "%s is close" % found[0].rect))


func test_changed_opening() -> bool:
	return _breaks(_hall(), func(m: Image) -> void: m.fill_rect(Rect2i(0, 40, 2, 6), BEDROCK), "opening", Rect2i(0, 40, 1, 6))


func test_tall_step_on_a_floor() -> bool:
	return _breaks(_hall(), func(m: Image) -> void: m.fill_rect(Rect2i(100, 94, 20, 6), BEDROCK), "step", Rect2i(99, 94, 22, 6))


func test_snapped_bridge() -> bool:
	var sketch := _hall()
	sketch.fill_rect(Rect2i(20, 40, 200, 100), AIR)
	sketch.fill_rect(Rect2i(0, 80, 240, 10), BEDROCK)
	sketch.fill_rect(Rect2i(20, 80, 10, 60), AIR)  # above and below are one place already
	return _breaks(sketch, func(m: Image) -> void: m.fill_rect(Rect2i(110, 80, 12, 10), AIR), "cut through", Rect2i(110, 80, 12, 10))


func test_blocked_object() -> bool:
	return _breaks(_hall(), func(m: Image) -> void: m.fill_rect(Rect2i(104, 40, 6, 8), BEDROCK), "object",
			Rect2i(104, 40, 6, 8), [Rect2i(100, 40, 20, 12)])


func test_cut_off_place() -> bool:
	return _breaks(_hall(), func(m: Image) -> void: m.fill_rect(Rect2i(120, 40, 14, 50), BEDROCK), "cut off", Rect2i(120, 40, 14, 16))


func test_joined_places() -> bool:
	var sketch := _hall()
	sketch.fill_rect(Rect2i(60, 118, 60, 30), AIR)
	return _breaks(sketch, func(m: Image) -> void: m.fill_rect(Rect2i(84, 98, 12, 24), AIR), "joined", Rect2i(84, 100, 12, 18))


func test_drained_pit() -> bool:
	var sketch := _hall()
	sketch.fill_rect(Rect2i(60, 98, 50, 40), AIR)  # the pit
	sketch.fill_rect(Rect2i(60, 110, 50, 28), WATER)
	sketch.fill_rect(Rect2i(130, 98, 30, 62), AIR)  # the shaft beside it, 20 cells of rim between
	return _breaks(sketch, func(m: Image) -> void: m.fill_rect(Rect2i(110, 114, 20, 6), AIR), "drain", Rect2i(110, 114, 20, 6))


func test_command_reports_writes_and_loads() -> bool:
	var dir := "user://lv/check"
	Fixture.write_valid(dir, 4, 160)
	var session := LevelSession.open(dir)
	var out := PackedStringArray()
	var run := func(line: String) -> String: return Level.run_command(session, line.split(" "), out)
	run.call("new C 3 0 1 1")
	run.call("sketch C air rect 0 40 64 60")
	run.call("add C entrance 32 100 --name mid")
	var ok := _expect(run.call("roughen C"), "", "roughen")
	ok = ok and _expect(session.issues, PackedStringArray(), "no issues") and _expect(session.commit(), "", "commit")
	var before := FileAccess.get_file_as_bytes(dir + "/rooms/C.png")
	run.call("paint C bedrock rect 46 90 6 10")
	out.clear()
	ok = ok and _expect(run.call("roughen C --check"), "", "check")
	var first := session.issues
	ok = ok and _expect(first.size() > 0 and first[0].begins_with("ISSUE C: "), true, "reported: %s" % [first])
	ok = ok and _expect(first[1].begins_with("  try: roughen C --area "), true, "a way to fix it")
	run.call("roughen C --check")
	ok = ok and _expect(session.issues, first, "reported once, however often it is checked")
	ok = ok and _expect(session.commit(), "", "commit")
	ok = ok and _expect(FileAccess.get_file_as_bytes(dir + "/rooms/C.png") != before, true, "a room with issues is saved")
	var names := PackedStringArray(["rock", "bedrock", "sand", "water"])
	return ok and _expect(LevelLoader.load_levels(dir, names).errors, PackedStringArray(), "and loads")


func test_exit_code_and_check_writes_nothing() -> bool:
	var dir := "user://lv/check_exit"
	Fixture.write_valid(dir, 3, 160)
	var session := LevelSession.open(dir)
	Level.run_command(session, "sketch A air rect 4 40 120 60".split(" "), PackedStringArray())
	session.commit()
	var png := FileAccess.get_file_as_bytes(dir + "/rooms/A.png")
	var output: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
			"-s", "res://tools/level.gd", "--", "--levels", ProjectSettings.globalize_path(dir), "roughen", "A", "--check"], output, true)
	return (_expect(code, 2, "exit code with issues: %s" % [output])
		and _expect(String(output[0]).contains("changed:"), false, "nothing changed")
		and _expect(FileAccess.get_file_as_bytes(dir + "/rooms/A.png") == png, true, "the PNG is untouched"))
