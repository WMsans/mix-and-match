extends RefCounted
# The map's memory: seen screens and each room's sentences, recorded while playing and saved with the game.

const SaveT := preload("res://tests/disabled_test_save_game.gd")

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


func test_memory_round_trip() -> bool:
	var m := MapMemory.new()
	m.seen[Vector2i(0, 0)] = true
	m.seen[Vector2i(3, 2)] = true
	m.sentences[&"A"] = [{text = "GRAVITY IS DOWN", glow = true}]
	var back := MapMemory.from_dict(m.to_dict())
	return _expect(back.seen, m.seen, "seen") and _expect(back.sentences, m.sentences, "sentences")


func test_empty_dict() -> bool:
	var m := MapMemory.from_dict({})
	return _expect(m.seen, {}, "seen") and _expect(m.sentences, {}, "sentences")


## The fixture: room A = screens (0,0) and (1,0), room B = (2,0); the view is wider than the world.
func test_records_seen_screens() -> bool:
	var s := _saves()
	var main: Node = s._main("map_seen")
	await _frames(5)
	var seen: Dictionary = main.recorder.memory.seen
	var ok := (_expect(seen.has(Vector2i(0, 0)) and seen.has(Vector2i(1, 0)), true, "A's screens seen: %s" % seen)
		and _expect(seen.has(Vector2i(2, 0)), false, "B's screen unseen")
		and _expect(main.recorder.memory.visited_rooms(main.tracker.map, Vector2i(64, SaveT.H)),
				[&"A"] as Array[StringName], "visited"))
	main.free()
	SaveT._clean("map_seen")
	return ok


func test_dirty_on_leave() -> bool:
	var s := _saves()
	var main: Node = s._main("map_dirty")
	await _frames(5)
	await s._into_b(main)
	var ok := (_expect(main.recorder.dirty.has(&"A"), true, "A dirty")
		and _expect(main.recorder.memory.seen.has(Vector2i(2, 0)), true, "B seen")
		and _expect(main.recorder.memory.sentences.has(&"A"), true, "A's list stored"))
	main.free()
	SaveT._clean("map_dirty")
	return ok


func test_restart_keeps_memory() -> bool:
	var s := _saves()
	var main: Node = s._main("map_restart")
	await _frames(5)
	await s._into_b(main)
	main.life.restart()
	await _frames(3)
	var ok := _expect(main.recorder.memory.seen.has(Vector2i(0, 0)), true, "A still seen")
	main.free()
	SaveT._clean("map_restart")
	return ok


func test_save_round_trip() -> bool:
	var s := _saves()
	var main: Node = s._main("map_round")
	await _frames(5)
	await s._into_b(main)
	var seen: Dictionary = main.recorder.memory.seen.duplicate()
	s._quit(main)
	main.free()
	var loaded: Node = s._main("map_round")
	await _frames(3)
	var ok := (_expect(loaded.tracker.current, &"B", "resumed in B")
		and _expect(loaded.recorder.memory.seen, seen, "seen after loading"))
	loaded.free()
	SaveT._clean("map_round")
	return ok


func test_old_save_loads() -> bool:
	var s := _saves()
	var main: Node = s._main("map_old")
	await _frames(5)
	await s._into_b(main)
	s._quit(main)
	main.free()
	var save := SaveGame.new()
	save.dir = "%s/%s" % [SaveT.ROOT, "map_old"]
	var f := FileAccess.open(save._state_path(), FileAccess.READ)
	var state: Dictionary = f.get_var()
	f.close()
	state.erase("map")  # as a save from before the map
	f = FileAccess.open(save._state_path(), FileAccess.WRITE)
	f.store_var(state)
	f.close()
	var loaded: Node = s._main("map_old")
	await _frames(3)
	var ok := (_expect(loaded.tracker.current, &"B", "the save was used")
		and _expect(loaded.recorder.memory.seen.has(Vector2i(0, 0)), false, "A forgotten"))
	loaded.free()
	SaveT._clean("map_old")
	return ok


func test_seen_bounds() -> bool:
	var s := _saves()
	var main: Node = s._main("map_bounds")
	await _frames(5)
	var m: MapMemory = main.recorder.memory
	var map: RoomMap = main.tracker.map
	var screen := Vector2i(64, SaveT.H)
	m.seen.erase(Vector2i(1, 0))
	var ok := (_expect(m.seen_bounds(map, &"A", screen), Rect2i(Vector2i.ZERO, screen), "A's seen part")
		and _expect(m.seen_bounds(map, &"B", screen), Rect2i(), "B unseen"))
	main.free()
	SaveT._clean("map_bounds")
	return ok
