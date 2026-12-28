extends RefCounted
## The real levels: they load, start in the doc's state and hold what their sketches promise. Whether they
## can be played is `tools/level.gd play all`'s job.

const LEVELS := "res://levels"
const DOC := "res://docs/design-docs/03-region-centre.md"
## Roughened edges of two rooms may differ, and an opening may miss its row, by this many cells.
const SLACK := 4
## The colour of `ROCK` in a room's picture.
const PLUG_ROCK := "808080ff"
## The colour of `WATER` in a room's picture: a water seam is open to swim through.
const OPEN_WATER := "3060e0ff"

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


## A region doc's room rows: id -> the grid cells it takes.
func _doc_rooms(doc: String) -> Dictionary:
	var row := RegEx.create_from_string("(?m)^\\| \\*\\*([A-Z]+-\\w+)★?(?: / [^*]*)?\\*\\* \\| `?\\((\\d+), ?(\\d+)\\)(?:`?–`?\\((\\d+), ?(\\d+)\\))?")
	var out := {}
	for m in row.search_all(FileAccess.get_file_as_string(doc)):
		var first := Vector2i(int(m.get_string(2)), int(m.get_string(3)))
		var last := Vector2i(int(m.get_string(4)), int(m.get_string(5))) if m.get_string(4) else first
		out[m.get_string(1)] = Rect2i(first, last - first + Vector2i.ONE)
	return out


## The rows of the Centre doc's tables of shared openings (§1.1): [room, room, axis, from, to, opened by, matter that
## plugs it, water seam], cells from..to-1 along the shared edge. A row "once the `ROCK` plug is gone" names its plug;
## only the C-07 ↔ C-07b water seam allows water instead of air.
func _doc_openings() -> Array:
	var row := RegEx.create_from_string("(?m)^\\| `([A-Z]+-\\w+)` [↔→] `([A-Z]+-\\w+)` \\| `([xy])=(\\d+)\\.\\.(\\d+)`.*\\| ([^|]+) \\|$")
	var plug := RegEx.create_from_string("once the `([A-Z]+)` plug is gone")
	var out := []
	for m in row.search_all(FileAccess.get_file_as_string(DOC)):
		var a := m.get_string(1)
		var b := m.get_string(2)
		out.append([a, b, m.get_string(3), int(m.get_string(4)), int(m.get_string(5)), m.get_string(6),
				plug.search(m.get_string()).get_string(1).to_lower() if plug.search(m.get_string()) else "",
				(a == "C-07" and b == "C-07b") or (a == "C-07b" and b == "C-07")])
	return out


## NE-01 is a placeholder: a west preview corner meeting C-07b's east doorway, a grate beyond it, and no playable NE words or objects.
func test_ne01_is_a_placeholder_preview_corner() -> bool:
	var session := LevelSession.open(LEVELS)
	var room := session.room(&"NE-01")
	var ok := _expect(room != null, true, "NE-01 exists")
	if room == null:
		return false
	ok = _expect(room.screens, Rect2i(11, 3, 1, 1), "NE-01 is at (11,3)") and ok
	var extra: Array = []
	var grates := 0
	for child in room.get_children():
		if child is RoomGrate:
			grates += 1
		elif not child is RoomEntrance:
			extra.append(child.name)
	ok = _expect(extra, [], "NE-01 holds only its corner markers and grate") and ok
	ok = _expect(grates, 1, "NE-01 has a grate") and ok
	var c07b := session.room(&"C-07b")
	if not _expect(c07b != null, true, "C-07b exists"):
		return false
	for edge in [[session.matter(&"C-07b"), 479], [session.matter(&"NE-01"), 0]]:
		for y in range(118, 150):
			if not _open(edge[0].get_pixel(edge[1], y), ""):
				ok = _expect(false, true, "placeholder opening at x=%d y=%d is open" % [edge[1], y]) and ok
				break
	return ok


func test_every_room_of_the_doc_is_at_its_place() -> bool:
	var places := _doc_rooms(DOC)
	var session := LevelSession.open(LEVELS)
	var ok := _expect(places.size(), 34, "rooms in the doc")
	for id: String in places:
		var room := session.room(StringName(id))
		ok = _expect(room.screens if room else null, places[id], id) and ok
	return ok


## Rows of rooms side by side give y, of rooms one above the other x; two on one edge don't overlap.
func test_the_docs_openings_fit_the_grid() -> bool:
	var places := {}
	for file in DirAccess.get_files_at(DOC.get_base_dir()):
		if file.begins_with("03-region-"):
			places.merge(_doc_rooms(DOC.get_base_dir().path_join(file)))
	var rows := _doc_openings()
	var ok := _expect(rows.size() > 40, true, "%d openings read" % rows.size())
	for i in rows.size():
		var r: Array = rows[i]
		var limit := 480 if r[2] == "x" else 270
		ok = _expect(r[3] >= 0 and r[3] < r[4] and r[4] <= limit, true, "%s is on the edge" % [r]) and ok
		if not _expect(places.has(r[0]) and places.has(r[1]), true, "both rooms of %s are in the region docs" % [r]):
			ok = false
			continue
		var a: Rect2i = places[r[0]]
		var b: Rect2i = places[r[1]]
		var beside := a.end.x == b.position.x or b.end.x == a.position.x
		var level := a.position.y < b.end.y and b.position.y < a.end.y
		var stacked := a.end.y == b.position.y or b.end.y == a.position.y
		var over := a.position.x < b.end.x and b.position.x < a.end.x
		ok = _expect(stacked and over if r[2] == "x" else beside and level, true, "%s are neighbours" % [r]) and ok
		for j in i:
			var o: Array = rows[j]
			if (o[0] == r[0] and o[1] == r[1]) or (o[0] == r[1] and o[1] == r[0]):
				ok = _expect(o[2] == r[2] and (o[4] <= r[3] or r[4] <= o[3]), true, "%s and %s are apart" % [o, r]) and ok
	return ok


## The cell is air, of the plug the doc names, or (only in the C-07 ↔ C-07b water seam) water.
func _open(color: Color, plug: String, water := false) -> bool:
	return color.a == 0.0 or (water and color.to_html() == OPEN_WATER) or (plug == "rock" and color.to_html() == PLUG_ROCK)


## A row marked built is open in both rooms, but for the plug it names.
func test_built_openings_are_open() -> bool:
	var rows := _doc_openings().filter(func(r: Array) -> bool: return r[5] == "built")
	var session := LevelSession.open(LEVELS)
	var ok := _expect(rows.size() > 0, true, "rows marked built")
	for r: Array in rows:
		for i in 2:
			var room := session.room(StringName(r[i]))
			var other := session.room(StringName(r[1 - i]))
			if not _expect(room != null and other != null, true, "%s: both rooms exist" % [r]):
				ok = false
				continue
			var matter := session.matter(StringName(r[i]))
			var side := other.screens.position - room.screens.position
			var open := 0
			for c in range(r[3], r[4]):
				var cell := Vector2i(c, 0) if r[2] == "x" else Vector2i(0, c)
				cell += (matter.get_size() - Vector2i.ONE) * side.maxi(0)
				open += int(_open(matter.get_pixelv(cell), r[6], r[7]))
			ok = _expect(open >= r[4] - r[3] - SLACK, true, "%s: %d cells open in %s" % [r, open, r[i]]) and ok
	return ok


## Wherever a room's edge is open, the doc has an opening there and the room behind it is open too, but for the
## plug the doc names.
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
			var behind: Array[Color] = []  # the other room's cells beside this run
			var length := size.x if along.x else size.y
			for i in length + 1:
				var cell := first + along * i
				if i < length and levels.image.get_pixelv(cell).a == 0.0:
					if from < 0:
						from = i
						behind = []
					if other != "":
						behind.append(levels.image.get_pixelv(cell + side))
				elif from >= 0:
					var axis := "x" if along.x else "y"
					var pair := [at[place], other]
					pair.sort()
					var listed := false
					var plug := ""
					var water := false
					for r: Array in rows:
						var named := [r[0], r[1]]
						named.sort()
						if named == pair and r[2] == axis and from >= r[3] - SLACK and i <= r[4] + SLACK:
							listed = true
							plug = r[6]
							water = r[7]
					var what := "%s %s=%d..%d to '%s'" % [at[place], axis, from, i, other]
					ok = _expect(listed, true, what + " is in the doc") and ok
					var open := behind.filter(_open.bind(plug, water)).size()
					ok = _expect(open >= i - from - SLACK, true, what + " is open behind") and ok
					from = -1
	return ok
