extends RefCounted

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/world_fixture.gd")

var tree: SceneTree


## 256x128 world, rock floor rows 100-127 (plus an optional rock `ledge`), and a WordSystem on it.
func _ws(ledge := Rect2i()) -> WordSystem:
	var img := Fixture.image(256, 128)
	img.fill_rect(Rect2i(0, 100, 256, 28), Fixture.ROCK)
	img.fill_rect(ledge, Fixture.ROCK)
	var follow := Node2D.new()
	follow.position = Vector2(128, 64)
	var ws := WordSystem.new()
	ws.world = Fixture.make(tree, img, follow)
	tree.root.add_child(ws)
	return ws


func _no_links(w: Node2D) -> bool:
	return w.links == [null, null, null, null]


## Loose words resting on the floor, left to right with 1-cell gaps; they snap into one row.
func _row(ws: WordSystem, texts: Array[StringName]) -> Array[Word]:
	var out: Array[Word] = []
	for i in texts.size():
		out.append(Objects.add_word(ws, texts[i], Vector2(40 + 17 * i, 84), &"r"))
	await Fixture.frames(tree, 30)
	return out


## Throws a fresh word from `centre` with `velocity`, the way the player's throw does.
func _throw(ws: WordSystem, text: StringName, centre: Vector2, velocity: Vector2) -> Word:
	var w := Objects.add_word(ws, text, Vector2.ZERO, &"r")
	var piece := ws.grab(w, false)
	ws.release(piece, centre, velocity)
	return w


func test_grab_one_from_group() -> bool:
	var ws := _ws()
	var row := await _row(ws, [&"JUMP", &"IS", &"2"])
	if ws.rules.describe() != PackedStringArray(["JUMP IS 2"]):
		return false
	var piece := ws.grab(row[2], false)
	return (piece == [row[2]] and not row[2].is_inside_tree() and row[2].carried and _no_links(row[2])
			and row[0].links[Word.RIGHT] == row[1] and row[1].links[Word.RIGHT] == null
			and ws.rules.describe() == PackedStringArray())


func test_grab_whole_group_stays_live() -> bool:
	var ws := _ws()
	var row := await _row(ws, [&"JUMP", &"IS", &"2"])
	var piece := ws.grab(row[1], true)
	return (piece.size() == 3 and piece[0] == row[1] and piece.all(func(w: Word) -> bool: return w.carried and not w.is_inside_tree())
			and ws.rules.describe() == PackedStringArray(["JUMP IS 2"]))


func test_grab_fixed_group_pulls_one() -> bool:
	var ws := _ws()
	Objects.add_fixed(ws, &"JUMP", Vector2(40, 40))
	Objects.add_fixed(ws, &"IS", Vector2(56, 40))
	var slot := Objects.add_slot(ws, Vector2(72, 40))
	var one := Objects.add_word(ws, &"1", Vector2(73, 41), &"r")
	await Fixture.frames(tree, 60)
	if slot.occupant != one:
		return false
	var piece := ws.grab(one, true)
	return piece == [one] and slot.occupant == null and one.slot == null and ws.rules.describe() == PackedStringArray()


func test_release_restores_layout() -> bool:
	var ws := _ws()
	var row := await _row(ws, [&"JUMP", &"IS", &"2"])
	ws.release(ws.grab(row[0], true), Vector2(128, 60), Vector2.ZERO)
	await Fixture.frames(tree, 30)
	var p := row[0].global_position
	return (row[1].global_position.distance_to(p + Vector2(16, 0)) < 0.5
			and row[2].global_position.distance_to(p + Vector2(32, 0)) < 0.5
			and row[0].links[Word.RIGHT] == row[1] and row[1].links[Word.RIGHT] == row[2]
			and ws.rules.describe() == PackedStringArray(["JUMP IS 2"]))


func test_release_into_wall_finds_space() -> bool:
	var ws := _ws()
	var w := Objects.add_word(ws, &"UP", Vector2(40, 84), &"r")
	ws.release(ws.grab(w, false), Vector2(128, 110), Vector2.ZERO)
	await Fixture.frames(tree, 1)
	var blocked := ws.world.probe_boxes(PackedVector2Array([w.global_position]), PackedVector2Array([Vector2(Word.SIZE)]),
			PixelWorld.RAY_SOLID | PixelWorld.RAY_POWDER)
	return w.is_inside_tree() and not w.carried and blocked == PackedByteArray([0])


## 2 -> UP can't neighbour, so the throw can't snap: it knocks 2 loose, and 2 stays loose
## though it still touches IS's free end.
func test_thrown_word_knocks_loose() -> bool:
	var ws := _ws()
	var row := await _row(ws, [&"JUMP", &"IS", &"2"])
	var up := _throw(ws, &"UP", row[2].global_position + Vector2(40, 0), Vector2(-Fixture.THROW_SPEED, 0))
	if not up.thrown:
		return false
	for i in 20:
		await Fixture.frames(tree, 1)
		if _no_links(row[2]):
			await Fixture.frames(tree, 30)
			return _no_links(row[2]) and row[0].links[Word.RIGHT] == row[1]
	return false


## A knocked word snaps again once it has moved more than 4 cells away and come back.
func test_knocked_word_snaps_after_moving_away() -> bool:
	var ws := _ws()
	var row := await _row(ws, [&"JUMP", &"IS", &"2"])
	var home := row[2].global_position
	ws.knock(row[2])
	await Fixture.frames(tree, 10)
	if not _no_links(row[2]):
		return false
	row[2].teleport(home + Vector2(0, -20))
	await Fixture.frames(tree, 2)
	row[2].teleport(home)
	row[2].linear_velocity = Vector2.ZERO
	for i in 10:
		await Fixture.frames(tree, 1)
		if row[1].links[Word.RIGHT] == row[2]:
			return ws.rules.describe() == PackedStringArray(["JUMP IS 2"])
	return false


func test_thrown_word_snaps_at_free_end() -> bool:
	var ws := _ws()
	var row := await _row(ws, [&"JUMP", &"IS"])
	var two := _throw(ws, &"2", row[1].global_position + Vector2(40, 0), Vector2(-600, 0))
	for i in 20:
		await Fixture.frames(tree, 1)
		if row[1].links[Word.RIGHT] == two and row[0].links[Word.RIGHT] == row[1]:
			return true
	return false


## Review Focus 3. JUMP IS 1 rests on a ledge; JUMP NEED GROUND hangs down from JUMP to the floor.
func test_grab_crossing_word() -> bool:
	var ws := _ws(Rect2i(56, 68, 32, 4))
	var jump := Objects.add_word(ws, &"JUMP", Vector2(40, 52), &"r")
	var is_word := Objects.add_word(ws, &"IS", Vector2(56, 52), &"r")
	var one := Objects.add_word(ws, &"1", Vector2(72, 52), &"r")
	var need := Objects.add_word(ws, &"NEED", Vector2(40, 68), &"r")
	var ground := Objects.add_word(ws, &"GROUND", Vector2(40, 84), &"r")
	await Fixture.frames(tree, 30)
	var said := ws.rules.describe()
	if not ("JUMP IS 1" in said and "JUMP NEED GROUND" in said and said.size() == 2):
		return false
	ws.grab(jump, false)
	return (ws.rules.describe() == PackedStringArray() and is_word.links[Word.RIGHT] == one
			and need.links[Word.DOWN] == ground and is_word.links[Word.LEFT] == null and need.links[Word.UP] == null)


func test_nearest_word() -> bool:
	var ws := _ws()
	var far := Objects.add_word(ws, &"IS", Vector2(40, 62), &"r")  # centre (48, 70)
	var near := Objects.add_word(ws, &"UP", Vector2(40, 84), &"r")  # centre (48, 92)
	var carried := Objects.add_word(ws, &"2", Vector2(36, 79), &"r")  # centre (44, 87), would be nearest
	ws.grab(carried, false)
	var pos := Vector2(48, 87)
	return ws.nearest_word(pos, 20.0) == near and ws.nearest_word(pos, 4.0) == null and far != null
