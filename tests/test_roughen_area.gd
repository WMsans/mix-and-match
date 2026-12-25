extends RefCounted
## Redoing one part of a room, and never losing hand edits.

const Fixture := preload("res://tests/level_fixture.gd")
const Level := preload("res://tools/level.gd")
const BEDROCK := Color8(32, 32, 32)
const SAND := Color8(224, 192, 96)
const DIR := "user://lv/area"

var session: LevelSession


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func _run(line: String) -> String:
	return Level.run_command(session, line.split(" "), PackedStringArray())


## A new room C, 128x160 (two screens), with a hall from y 50 to y 110, roughened and saved.
func _open() -> void:
	Fixture.write_valid(DIR, 6, 160)
	session = LevelSession.open(DIR)
	_run("new C 3 0 2 1")
	_run("sketch C air rect 0 50 128 60")
	_run("add C entrance 20 110 --name w")
	_run("roughen C")
	session.commit()
	session = LevelSession.open(DIR)


func _img() -> Image:
	return session.matter(&"C").duplicate()


## True when `a` and `b` are equal outside `r` (inside = false) or within it.
func _equal(a: Image, b: Image, r: Rect2i, inside: bool) -> bool:
	for y in a.get_height():
		for x in a.get_width():
			if r.has_point(Vector2i(x, y)) == inside and a.get_pixel(x, y) != b.get_pixel(x, y):
				return false
	return true


func test_only_the_area_changes() -> bool:
	_open()
	var area := Rect2i(50, 30, 50, 40)
	var before := _img()
	var ok := _expect(_run("roughen C --area 50 30 50 40"), "", "redo")
	var other := _img()
	ok = ok and _expect(_equal(before, other, area, false), true, "outside is untouched")
	ok = ok and _expect(_equal(before, other, area, true), false, "a new seed gives different rock")
	ok = ok and _expect(_run("roughen C --area 50 30 50 40 --amount 0"), "", "flat")
	var flat := _img()
	for x in range(60, 90):
		ok = ok and _expect([flat.get_pixel(x, 49).a, flat.get_pixel(x, 50).a], [1.0, 0.0], "drawn edge at %d" % x)
	ok = ok and _expect(_equal(before, flat, area, false), true, "still untouched outside")
	ok = ok and _expect(session.commit(), "", "commit")
	session = LevelSession.open(DIR)
	ok = ok and _expect(_run("roughen C"), "", "full roughen")
	var full := _img()
	for x in range(60, 90):
		ok = ok and _expect([full.get_pixel(x, 49).a, full.get_pixel(x, 50).a], [1.0, 0.0], "kept by a full roughen at %d" % x)
	return ok


func test_seed_is_repeatable() -> bool:
	_open()
	_run("roughen C --area 50 30 50 40 --seed 7")
	var a := _img()
	_run("roughen C --area 50 30 50 40 --seed 8")
	var b := _img()
	_run("roughen C --area 50 30 50 40 --seed 7")
	return _expect(a.get_data() == b.get_data(), false, "seeds differ") and _expect(a.get_data() == _img().get_data(), true, "same seed, same rock")


func test_hand_edits_are_protected() -> bool:
	_open()
	_run("paint C sand rect 10 60 3 3")
	var painted := _img()
	var ok := _expect(_run("roughen C"), "room 'C' was painted by hand at (10,60,3,3) (--force overwrites it)", "full")
	ok = ok and _expect(_run("roughen C --area 5 40 40 40"), "room 'C' was painted by hand at (10,60,3,3) (--force overwrites it)", "over the edit")
	ok = ok and _expect(_equal(painted, _img(), Rect2i(0, 0, 128, 160), true), true, "nothing changed")
	ok = ok and _expect(_run("roughen C --area 60 30 40 40"), "", "beside the edit")
	ok = ok and _expect(_img().get_pixel(11, 61).to_rgba32(), SAND.to_rgba32(), "the edit is still there")
	ok = ok and _expect(_run("roughen C").contains("(10,60,3,3)"), true, "and still protected")
	ok = ok and _expect(_run("roughen C --area 5 40 40 40 --force"), "", "forced")
	return ok and _expect(_run("roughen C"), "", "no edits left")


func test_areas_follow_the_room() -> bool:
	_open()
	_run("roughen C --area 50 30 50 40 --amount 0")
	var ok := _expect(_run("move-room C 4 0"), "", "move")
	ok = ok and _expect(session.roughen_settings(&"C").areas[0].rect, Rect2i(50, 30, 50, 40), "same place in the room")
	ok = ok and _expect(_run("resize C 3 0 3 1"), "", "resize to the left")
	ok = ok and _expect(session.roughen_settings(&"C").areas[0].rect, Rect2i(114, 30, 50, 40), "moved with the rock")
	ok = ok and _expect(session.commit(), "", "commit")
	session = LevelSession.open(DIR)
	ok = ok and _expect(_run("roughen C"), "", "resizing is not a hand edit")
	return ok and _expect([_img().get_pixel(140, 49).a, _img().get_pixel(140, 50).a], [1.0, 0.0], "the fix is on the same rock")


func test_area_is_clipped_or_refused() -> bool:
	_open()
	return (_expect(_run("roughen C --area 100 30 90 40"), "", "partly outside")
		and _expect(session.roughen_settings(&"C").areas[0].rect, Rect2i(100, 30, 28, 40), "clipped")
		and _expect(_run("roughen C --area 200 30 40 40"), "area is outside the room", "outside")
		and _expect(_run("roughen C --area 10 30 0 40"), "area is outside the room", "empty")
		and _expect(_run("roughen C --area 10 30 40"), "roughen: --area needs x y w h", "missing number")
		and _expect(_run("roughen C --area 10 30 x 40"), "roughen: --area needs x y w h", "not a number")
		and _expect(_run("roughen C --area 10 30 40 40 --amount 2"), "roughen: --amount is 0 to 1", "amount")
		and _expect(_run("roughen C --amount 0.5"), "roughen: --amount and --seed need --area", "amount alone")
		and _expect(_run("roughen B --area 1 1 9 9"), "room 'B' has no sketch (--force: its PNG becomes the sketch)", "no sketch"))


func test_area_needs_a_first_roughen() -> bool:
	_open()
	_run("sketch A air rect 4 40 90 60")
	return _expect(_run("roughen A --area 10 30 40 40").begins_with("room 'A' was painted by hand"), true, "never roughened")
