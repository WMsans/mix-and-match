extends RefCounted
## Roughening: natural outlines that keep what the sketch promises.

const Fixture := preload("res://tests/level_fixture.gd")
const Level := preload("res://tools/level.gd")
const BEDROCK := Color8(32, 32, 32)
const LOAM := Color8(90, 80, 40)
const GRAVEL := Color8(90, 100, 130)
const ROCK := Color8(128, 128, 128)
const WATER := Color8(48, 96, 224)
const SAND := Color8(224, 192, 96)
const WOOD := Color8(140, 88, 40)
const AIR := Color(0, 0, 0, 0)
const PALETTE := {BEDROCK: &"bedrock", LOAM: &"bedrock_loam", GRAVEL: &"bedrock_gravel", ROCK: &"rock",
	WATER: &"water", SAND: &"sand", WOOD: &"wood"}
const ORIGIN := Vector2i(960, 540)


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


## Solid bedrock with a hall: air from y 50 to y 110 over the whole width.
func _hall(w := 240, h := 160) -> Image:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(BEDROCK)
	img.fill_rect(Rect2i(0, 50, w, 60), AIR)
	return img


func _shape(sketch: Image, keep: Array[Rect2i] = [], areas: Array[Dictionary] = []) -> Image:
	return TerrainShaper.shape(sketch, PALETTE, ORIGIN, keep, areas)


func _solid(img: Image, x: int, y: int) -> bool:
	var c := img.get_pixel(x, y)
	return c.a > 0.0 and c.to_rgba32() != WATER.to_rgba32() and c.to_rgba32() != SAND.to_rgba32()


## The first solid cell of column `x` at or below `from`.
func _floor(img: Image, x: int, from := 80) -> int:
	var y := from
	while y < img.get_height() and not _solid(img, x, y):
		y += 1
	return y


func _ceiling(img: Image, x: int, from := 80) -> int:
	var y := from
	while y >= 0 and not _solid(img, x, y):
		y -= 1
	return y


func _same(a: Image, b: Image, r: Rect2i, what: String) -> bool:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if _solid(a, x, y) != _solid(b, x, y):
				printerr("%s: (%d,%d) differs" % [what, x, y])
				return false
	return true


func test_hall_is_natural_walkable_and_repeatable() -> bool:
	var sketch := _hall()
	var out := _shape(sketch)
	var ok := _expect(_shape(sketch).get_data() == out.get_data(), true, "same bytes every time")
	ok = ok and _same(sketch, out, Rect2i(0, 0, 1, 160), "left edge column")
	ok = ok and _same(sketch, out, Rect2i(239, 0, 1, 160), "right edge column")
	ok = ok and _same(sketch, out, Rect2i(0, 0, 240, 1), "top row")
	var moved := 0
	var worst := 0
	for x in range(1, 240):
		moved += int(_ceiling(out, x) != 49)
		worst = maxi(worst, absi(_floor(out, x) - _floor(out, x - 1)))
	ok = ok and _expect(worst <= 3, true, "tallest floor step %d" % worst)
	ok = ok and _expect(moved > 150, true, "ceiling columns that moved: %d of 239" % moved)
	var kinds := {}
	for y in 160:
		for x in 240:
			kinds[out.get_pixel(x, y).to_rgba32()] = true
	return ok and _expect(kinds.has(LOAM.to_rgba32()) and kinds.has(GRAVEL.to_rgba32()), true, "veins and gravel")


func test_thin_bridge_stays_whole() -> bool:
	var sketch := _hall()
	sketch.fill_rect(Rect2i(0, 40, 240, 100), AIR)
	sketch.fill_rect(Rect2i(0, 90, 240, 10), BEDROCK)
	var out := _shape(sketch)
	for x in 240:
		var cells := 0
		for y in range(70, 125):
			cells += int(_solid(out, x, y))
		if not _expect(cells >= 5, true, "bridge is %d thick at x %d" % [cells, x]):
			return false
	return true


func test_objects_and_smooth_edges_stay_as_drawn() -> bool:
	var sketch := _hall()
	sketch.fill_rect(Rect2i(140, 60, 30, 20), LevelSession.SMOOTH)
	sketch.fill_rect(Rect2i(180, 60, 30, 8), WOOD)
	var spot := Rect2i(60, 90, 20, 30)
	var out := _shape(sketch, [spot])
	var ok := _same(sketch, out, spot, "object")
	ok = ok and _same(sketch, out, Rect2i(138, 58, 34, 24), "smooth block")
	ok = ok and _same(sketch, out, Rect2i(178, 58, 34, 12), "wooden beam")
	return (ok and _expect(out.get_pixel(190, 63).to_rgba32(), WOOD.to_rgba32(), "wood stays wood")
		and _expect(PALETTE.has(Color(out.get_pixel(150, 70))), true, "smooth becomes a real material"))


func test_wide_room_has_no_seam() -> bool:
	var sketch := _hall(480, 160)  # two 240-wide screens
	var out := _shape(sketch)
	var moved := 0
	for x in range(220, 260):
		moved += int(_ceiling(out, x) != 49)
	return _expect(moved > 25, true, "ceiling columns that moved beside the screen line: %d of 40" % moved)


func test_water_stays_level_and_fills_its_basin() -> bool:
	var sketch := _hall()
	MatterPaint.poly(sketch, PackedVector2Array([Vector2(80, 108), Vector2(160, 108), Vector2(140, 145), Vector2(100, 145)]), AIR)
	for y in range(118, 146):
		for x in 240:
			if sketch.get_pixel(x, y).a == 0.0:
				sketch.set_pixel(x, y, WATER)
	var out := _shape(sketch)
	var water := WATER.to_rgba32()
	var ok := true
	for x in range(95, 146):
		ok = ok and _expect(out.get_pixel(x, 117).to_rgba32() != water, true, "nothing above the line at %d" % x)
		ok = ok and (_solid(out, x, 118) or _expect(out.get_pixel(x, 118).to_rgba32(), water, "top row at %d" % x))
	for y in range(119, 159):  # no air pocket touches water below the line
		for x in range(60, 180):
			if out.get_pixel(x, y).a == 0.0 and out.get_pixel(x, y - 1).to_rgba32() == water:
				return _expect(true, false, "air under water at (%d,%d)" % [x, y])
	return ok


func test_no_loose_chunks_unless_drawn() -> bool:
	var sketch := _hall()
	MatterPaint.circle(sketch, Vector2i(120, 75), 9, BEDROCK)
	var out := _shape(sketch)
	var seen := {}
	var pieces := 0
	for y in 160:
		for x in 240:
			if not _solid(out, x, y) or seen.has(Vector2i(x, y)):
				continue
			var todo: Array[Vector2i] = [Vector2i(x, y)]
			seen[todo[0]] = true
			var loose := true
			while not todo.is_empty():
				var c: Vector2i = todo.pop_back()
				loose = loose and c.x > 0 and c.y > 0 and c.x < 239 and c.y < 159
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var n := c + d
					if Rect2i(0, 0, 240, 160).has_point(n) and not seen.has(n) and _solid(out, n.x, n.y):
						seen[n] = true
						todo.append(n)
			pieces += int(loose)
	return _expect(pieces, 1, "loose pieces (the drawn one)") and _expect(_solid(out, 120, 75), true, "the drawn piece is there")


func test_roughen_command() -> bool:
	var dir := "user://lv/roughen"
	Fixture.write_valid(dir, 4, 64)
	var session := LevelSession.open(dir)
	var out := PackedStringArray()
	var run := func(line: String) -> String: return Level.run_command(session, line.split(" "), out)
	var ok := _expect(run.call("new C 3 0 1 1"), "", "new")
	ok = ok and _expect(run.call("roughen C"), "room 'C' has no sketch (--force: its PNG becomes the sketch)", "no sketch")
	ok = ok and _expect(run.call("sketch C air rect 0 16 64 32"), "", "sketch")
	ok = ok and _expect(run.call("add C entrance 32 48 --name mid"), "", "entrance")
	ok = ok and _expect(run.call("roughen C"), "", "a new room needs no force")
	ok = ok and _expect(session.matter(&"C").get_pixel(32, 40).a, 0.0, "the room has the hall")
	ok = ok and _expect(session.keep_rects(&"C").has(Rect2i(26, 30, 12, 20)), true, "entrance kept clear")
	ok = ok and _expect(session.commit(), "", "commit")
	session = LevelSession.open(dir)
	ok = ok and _expect(run.call("sketch A air rect 4 4 40 20"), "", "sketch A")
	ok = ok and _expect(run.call("roughen A").begins_with("room 'A' was painted by hand"), true, "existing PNG needs force")
	ok = ok and _expect(run.call("roughen A --force"), "", "forced")
	return ok and _expect(run.call("roughen Z"), "no room 'Z'", "unknown room")


func test_keep_rects_cover_the_track() -> bool:
	var dir := "user://lv/roughen_keep"
	Fixture.write_valid(dir)
	var session := LevelSession.open(dir)
	Level.run_command(session, PackedStringArray(["add", "A", "lift", "40", "20", "size=Vector2i(10,4)", "track=Vector2i(-12,0)"]), PackedStringArray())
	return _expect(session.keep_rects(&"A").has(Rect2i(38, 6, 14, 20)), true, "lift with its track: %s" % [session.keep_rects(&"A")])
