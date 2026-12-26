extends RefCounted
## The real levels: they load, start in the doc's state and hold what their sketches promise. Whether they
## can be played is `tools/level.gd play all`'s job.

const LEVELS := "res://levels"
const DOC := "res://docs/design-docs/03-region-centre.md"
## Roughened edges of two rooms may differ, and an opening may miss its row, by this many cells.
const SLACK := 4

var tree: SceneTree


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


## docs/design-docs/03-region-centre.md §0.3: DOOR and LIFT both start at -1.
func test_starting_sums() -> bool:
	var main: Node = load("res://game/main.tscn").instantiate()
	var ok := _expect(main.levels_dir, LEVELS, "the game's levels")
	tree.root.add_child(main)
	for i in 5:
		await tree.physics_frame
	var live: PackedStringArray = main.player.words.rules.describe()
	var sum := func(noun: String) -> int: return live.count(noun + " IS UP") - live.count(noun + " IS DOWN")
	ok = ok and _expect(sum.call("DOOR"), -1, "DOOR in %s" % [live]) and _expect(sum.call("LIFT"), -1, "LIFT in %s" % [live])
	ok = ok and _expect([live.count("GRAVITY IS DOWN"), live.count("JUMP IS 1"), live.count("JUMP NEED GROUND")], [1, 1, 1], "gravity and jump")
	main.free()
	return ok


func test_rooms_match_their_sketches() -> bool:
	var session := LevelSession.open(LEVELS)
	var ok := true
	for id in session.room_ids():
		if FileAccess.file_exists(LEVELS + "/rooms/" + id + ".sketch.png"):
			ok = _expect(session.check(StringName(id)), "", id) and ok
	return _expect(session.issues, PackedStringArray(), "issues") and ok


## The Centre doc's room rows: id -> its place on the grid.
func _doc_rooms() -> Dictionary:
	var row := RegEx.create_from_string("(?m)^\\| \\*\\*([A-Z]+-\\w+)★?\\*\\* \\| `\\((\\d+),(\\d+)\\)`")
	var out := {}
	for m in row.search_all(FileAccess.get_file_as_string(DOC)):
		out[m.get_string(1)] = Vector2i(int(m.get_string(2)), int(m.get_string(3)))
	return out


## The rows of its table of shared openings (§1.1): [room, room, axis, from, to], cells from..to-1 along the shared edge.
func _doc_openings() -> Array:
	var row := RegEx.create_from_string("(?m)^\\| `([A-Z]+-\\w+)` [↔→] `([A-Z]+-\\w+)` \\| `([xy])=(\\d+)\\.\\.(\\d+)`")
	var out := []
	for m in row.search_all(FileAccess.get_file_as_string(DOC)):
		out.append([m.get_string(1), m.get_string(2), m.get_string(3), int(m.get_string(4)), int(m.get_string(5))])
	return out


func test_every_room_of_the_doc_is_at_its_place() -> bool:
	var places := _doc_rooms()
	var session := LevelSession.open(LEVELS)
	var ok := _expect(places.size(), 33, "rooms in the doc")
	for id: String in places:
		var room := session.room(StringName(id))
		ok = _expect(room.screens if room else null, Rect2i(places[id], Vector2i.ONE), id) and ok
	return ok


## Rows of rooms side by side give y, of rooms one above the other x; two on one edge don't overlap.
func test_the_docs_openings_fit_the_grid() -> bool:
	var places := _doc_rooms()
	var rows := _doc_openings()
	var ok := _expect(rows.size() > 40, true, "%d openings read" % rows.size())
	for i in rows.size():
		var r: Array = rows[i]
		var limit := 480 if r[2] == "x" else 270
		ok = _expect(r[3] >= 0 and r[3] < r[4] and r[4] <= limit, true, "%s is on the edge" % [r]) and ok
		if places.has(r[0]) and places.has(r[1]):
			var step: Vector2i = (places[r[0]] - places[r[1]]).abs()
			ok = _expect(step, Vector2i(0, 1) if r[2] == "x" else Vector2i(1, 0), "%s are neighbours" % [r]) and ok
		for j in i:
			var o: Array = rows[j]
			if (o[0] == r[0] and o[1] == r[1]) or (o[0] == r[1] and o[1] == r[0]):
				ok = _expect(o[2] == r[2] and (o[4] <= r[3] or r[4] <= o[3]), true, "%s and %s are apart" % [o, r]) and ok
	return ok


## Wherever a room's edge is open, the doc has an opening there and the room behind it is open too.
func test_no_opening_leads_into_rock() -> bool:
	var set: PixelMaterialSet = load("res://game/materials/material_set.tres")
	var levels := LevelLoader.load_levels(LEVELS, preload("res://tools/check_levels.gd").material_names(set))
	if not _expect(levels.errors, PackedStringArray(), "errors"):
		return false
	var at := {}  # grid place -> room id
	for room in levels.rooms:
		at[room.screens.position] = String(room.room_id())
	var rows := _doc_openings()
	var size := levels.world.screen_size
	var ok := true
	for place: Vector2i in at:
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var along := Vector2i(side.y, side.x).abs()
			var first := place * size + (size - Vector2i.ONE) * side.maxi(0)
			var other: String = at.get(place + side, "")
			var from := -1
			var behind := 0  # open cells of the other room beside this run
			var length := size.x if along.x else size.y
			for i in length + 1:
				var cell := first + along * i
				if i < length and levels.image.get_pixelv(cell).a == 0.0:
					if from < 0:
						from = i
						behind = 0
					if other != "" and levels.image.get_pixelv(cell + side).a == 0.0:
						behind += 1
				elif from >= 0:
					var axis := "x" if along.x else "y"
					var pair := [at[place], other]
					pair.sort()
					var listed := false
					for r: Array in rows:
						var named := [r[0], r[1]]
						named.sort()
						listed = listed or (named == pair and r[2] == axis and from >= r[3] - SLACK and i <= r[4] + SLACK)
					var what := "%s %s=%d..%d to '%s'" % [at[place], axis, from, i, other]
					ok = _expect(listed, true, what + " is in the doc") and ok
					ok = _expect(behind >= i - from - SLACK, true, what + " is open behind") and ok
					from = -1
	return ok
