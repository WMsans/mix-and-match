extends RefCounted
# The pause map: opening pauses everything, the selector moves between visited rooms, the box shows the
# selected room's sentences, and pictures are cached until their room changes.

const SaveT := preload("res://tests/disabled_test_save_game.gd")
const Fixture := preload("res://tests/level_fixture.gd")
const CheckLevels := preload("res://tools/check_levels.gd")
const MATERIAL_SET := preload("res://game/materials/material_set.tres")
const S := preload("res://tests/test_snapshot.gd")

var tree: SceneTree


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func _frames(n: int) -> void:
	for i in n:
		await tree.physics_frame


func _saves() -> RefCounted:
	var s := SaveT.new()
	s.tree = tree
	return s


## A main on the save tests' fixture (GRAVITY IS DOWN anchored in A), saving nowhere that matters.
func _main(name: String) -> Node:
	var main: Node = _saves()._main(name)
	await _frames(5)
	return main


func _done(main: Node, name: String) -> void:
	if main.map_screen.open:
		main.map_screen.toggle()
	main.free()
	SaveT._clean(name)


func test_neighbour_by_direction() -> bool:
	var dir := "user://lv/map_nav"
	Fixture.write_valid(dir)
	var result := LevelLoader.load_levels(dir, CheckLevels.material_names(MATERIAL_SET))
	var map := RoomMap.build(result.world, result.rooms)
	var both := {&"A": map.rect(&"A"), &"B": map.rect(&"B")}
	return (_expect(MapNav.neighbour(both, &"A", Vector2i.RIGHT), &"B", "A right")
		and _expect(MapNav.neighbour(both, &"B", Vector2i.LEFT), &"A", "B left")
		and _expect(MapNav.neighbour(both, &"A", Vector2i.UP), &"A", "nothing above A")
		and _expect(MapNav.neighbour({&"A": map.rect(&"A")}, &"A", Vector2i.RIGHT), &"A", "B unvisited"))


func test_toggle_pauses() -> bool:
	var main: Node = await _main("screen_toggle")
	main.map_screen.toggle()
	var ok := _expect(tree.paused, true, "paused") and _expect(main.map_screen.open, true, "open")
	main.map_screen.toggle()
	ok = ok and _expect(tree.paused, false, "unpaused") and _expect(main.map_screen.open, false, "closed")
	_done(main, "screen_toggle")
	return ok


func test_pause_stops_world() -> bool:
	var main: Node = await _main("screen_stops")
	var sand := Rect2i(40, 10, 6, 6)
	main.world.fill_rect(sand, &"sand")
	var word: Node2D = main.tracker.words.tiles().filter(func(t: Node2D) -> bool: return t is Word)[0]
	word.teleport(Vector2(30, 12))  # in the air: it falls
	main.map_screen.toggle()
	var cells: PackedByteArray = main.world.get_cells(sand)
	var at := word.global_position
	await _frames(30)
	var ok := (_expect(main.world.get_cells(sand) == cells, true, "sand still while paused")
		and _expect(word.global_position, at, "word still while paused"))
	main.map_screen.toggle()
	await _frames(30)
	ok = (ok and _expect(main.world.get_cells(sand) == cells, false, "sand moves after closing")
		and _expect(word.global_position != at, true, "word moves after closing"))
	_done(main, "screen_stops")
	return ok


func test_restart_hold_paused() -> bool:
	var main: Node = await _main("screen_hold")
	var fired := [0]
	main.player.respawned.connect(func() -> void: fired[0] += 1)
	Input.action_press(&"reload")
	await _frames(18)  # 0.3 s of the 0.5 s hold
	main.map_screen.toggle()
	await _frames(60)
	main.map_screen.toggle()
	var ok := _expect(fired[0], 0, "no restart while the map was open")
	await _frames(15)  # 0.55 s held outside the map
	Input.action_release(&"reload")
	ok = ok and _expect(fired[0], 1, "restart once the hold completes")
	_done(main, "screen_hold")
	return ok


func test_opens_on_current_room() -> bool:
	var main: Node = await _main("screen_current")
	main.map_screen.toggle()
	var ok := (_expect(main.map_screen.selected, &"A", "selected")
		and _expect(main.map_screen.box_lines(), main.recorder.current_list(), "box")
		and _expect(main.map_screen.box_lines().has({text = "GRAVITY IS DOWN", glow = true}), true, "GRAVITY listed"))
	_done(main, "screen_current")
	return ok


func test_unvisited_not_selectable() -> bool:
	var main: Node = await _main("screen_unvisited")
	main.map_screen.toggle()
	main.map_screen.select(&"B")
	var ok := _expect(main.map_screen.selected, &"A", "B not selectable before a visit")
	_done(main, "screen_unvisited")
	return ok


func test_box_last_seen() -> bool:
	var s := _saves()
	var main: Node = await _main("screen_last_seen")
	await s._into_b(main)
	main.map_screen.toggle()
	main.map_screen.select(&"A")
	var ok := (_expect(main.map_screen.selected, &"A", "A selected")
		and _expect(main.map_screen.box_lines(), main.recorder.memory.sentences[&"A"], "A's stored list")
		and _expect(main.map_screen.box_lines().has({text = "GRAVITY IS DOWN", glow = true}), true, "GRAVITY listed"))
	_done(main, "screen_last_seen")
	return ok


func test_picture_cached_until_dirty() -> bool:
	var s := _saves()
	var main: Node = await _main("screen_cache")
	await s._into_b(main)
	main.map_screen.toggle()
	var first: Texture2D = main.map_screen.pictures[&"A"]
	main.map_screen.toggle()
	main.map_screen.toggle()
	var ok := _expect(main.map_screen.pictures[&"A"] == first, true, "A cached while unchanged")
	main.map_screen.toggle()
	main.player.teleport(Vector2(60, SaveT.FLOOR - 8))  # back into A, then into B again
	await _frames(10)
	await s._into_b(main)
	main.map_screen.toggle()
	ok = ok and _expect(main.map_screen.pictures[&"A"] == first, false, "A redrawn after a visit")
	_done(main, "screen_cache")
	return ok


## In B with A's right screen forgotten: opens the map in B.
func _partly_seen_a(name: String) -> Node:
	var s := _saves()
	var main: Node = await _main(name)
	await s._into_b(main)
	main.recorder.memory.seen.erase(Vector2i(1, 0))
	main.map_screen.toggle()
	return main


func _hover(main: Node, cell: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = (cell - main.map_screen.pan) / main.map_screen._scale()
	main.map_screen._input(ev)


func test_hover_unseen_screen_ignored() -> bool:
	var main: Node = await _partly_seen_a("screen_hover")
	_hover(main, Vector2(100, 10))  # A's unseen screen (1, 0)
	var ok := _expect(main.map_screen.selected, &"B", "unseen part of A not selectable")
	_hover(main, Vector2(30, 10))  # A's seen screen (0, 0)
	ok = ok and _expect(main.map_screen.selected, &"A", "seen part of A selects it")
	_done(main, "screen_hover")
	return ok


func test_box_beside_seen_part() -> bool:
	var main: Node = await _partly_seen_a("screen_box_seen")
	var screen: MapScreen = main.map_screen
	screen.select(&"A")
	screen._place_box()
	var right_of_seen := (64.0 - screen.pan.x) / screen._scale() + 4.0
	var ok := _expect(is_equal_approx(screen._box.position.x, right_of_seen), true,
			"box at %s, beside the seen part at %s" % [screen._box.position.x, right_of_seen])
	_done(main, "screen_box_seen")
	return ok


func test_box_shrinks() -> bool:
	var s := _saves()
	var main: Node = await _saves()._main("screen_shrink", func(room: Room) -> void:
		S._add_words(room, [&"LIFT", &"IS", &"UP"], Vector2(0, 12), true)
		S._add_words(room, [&"DOOR", &"IS", &"UP"], Vector2(0, 20), true))
	await _frames(5)
	await s._into_b(main)
	main.map_screen.toggle()
	main.map_screen.select(&"A")  # three lines
	for i in 3:
		await tree.process_frame
	var tall: float = main.map_screen._box.size.y
	main.map_screen.selected = &""
	main.map_screen._visited.append(&"B")
	main.recorder.memory.sentences[&"B"] = [{text = "WATER IS SOLID", glow = true}]
	main.map_screen.select(&"B")  # one line
	for i in 3:
		await tree.process_frame
	var ok := _expect(main.map_screen._box.size.y < tall, true, "box %s after %s" % [main.map_screen._box.size.y, tall])
	_done(main, "screen_shrink")
	return ok
