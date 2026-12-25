extends RefCounted
## The real levels: they load, start in the doc's state and hold what their sketches promise. Whether they
## can be played is `tools/level.gd play all`'s job.

const LEVELS := "res://levels"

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
	ok = ok and _expect([live.count("GRAVITY IS DOWN"), live.count("JUMP IS 1"), live.count("JUMP NEEDS GROUND")], [1, 1, 1], "gravity and jump")
	main.free()
	return ok


func test_rooms_match_their_sketches() -> bool:
	var session := LevelSession.open(LEVELS)
	var ok := true
	for id in session.room_ids():
		if FileAccess.file_exists(LEVELS + "/rooms/" + id + ".sketch.png"):
			ok = _expect(session.check(StringName(id)), "", id) and ok
	return _expect(session.issues, PackedStringArray(), "issues") and ok
