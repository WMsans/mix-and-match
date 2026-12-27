extends RefCounted
# The Apex's beacon: it lights once enough of the wordless fluid has rested in one of its bowls and never goes out again,
# whatever restarts, dies, leaves or is loaded.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/level_fixture.gd")
const S := preload("res://tests/test_snapshot.gd")
const MAIN := preload("res://game/main.tscn")

const FLOOR := S.FLOOR
## Two pits in the air of room A, walled by the test.
const BOWL_1 := Rect2i(24, FLOOR - 12, 20, 12)
const BOWL_2 := Rect2i(90, FLOOR - 12, 20, 12)
const ENOUGH := 100

var tree: SceneTree


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func _frames(n: int) -> void:
	for i in n:
		await tree.physics_frame


func _start(dir: String, again := false) -> Node:
	var main: Node
	if again:
		main = MAIN.instantiate()
		main.levels_dir = dir
		tree.root.add_child(main)
	else:
		main = S._start_in(tree, dir, func(room: Room) -> void:
			var b: RoomBeacon = Objects.make("beacon")
			b.name = "Beacon"
			b.position = Vector2(64, 20)
			b.bowls = [BOWL_1, BOWL_2]
			b.enough = ENOUGH
			room.add_child(b))
	for bowl: Rect2i in [BOWL_1, BOWL_2]:
		main.world.fill_rect(Rect2i(bowl.position - Vector2i(2, 0), Vector2i(2, 12)), &"bedrock")
		main.world.fill_rect(Rect2i(bowl.end.x, bowl.position.y, 2, 12), &"bedrock")
	return main


func _beacon(main: Node) -> RoomBeacon:
	return main.get_node("Rooms/A/Beacon")


func test_lights_from_either_bowl() -> bool:
	var ok := true
	for bowl: Rect2i in [BOWL_1, BOWL_2]:
		var main := _start("user://lv/beacon_%d" % bowl.position.x)
		await _frames(10)
		var b := _beacon(main)
		var dim := b.light.radius
		ok = _expect([b.lit, b.light.color], [false, b.color], "at the start") and ok
		main.world.fill_rect(Rect2i(bowl.position, Vector2i(20, 6)), &"radiant")
		await _frames(int(b.rest_time * 60) + 40)
		ok = _expect([b.lit, b.light.color, b.light.radius], [true, b.lit_color, b.lit_radius], "with fluid in %s" % bowl) and ok
		ok = _expect(b.light.radius > dim, true, "lights farther") and ok
		main.world.fill_rect(bowl, &"air")
		await _frames(120)
		ok = _expect(b.lit, true, "emptied") and ok
		main.free()
	return ok


func test_what_does_not_light_it() -> bool:
	var ok := true
	var main := _start("user://lv/beacon_not")
	await _frames(10)
	var b := _beacon(main)
	var wait := int(b.rest_time * 60) + 40
	main.world.fill_rect(Rect2i(BOWL_1.position, Vector2i(20, 4)), &"radiant")  # 80 in each: enough only together
	main.world.fill_rect(Rect2i(BOWL_2.position, Vector2i(20, 4)), &"radiant")
	await _frames(wait)
	ok = _expect(b.lit, false, "too little in each") and ok
	for bowl: Rect2i in [BOWL_1, BOWL_2]:
		main.world.fill_rect(bowl, &"air")
	for matter: StringName in [&"water", &"sand", &"ice"]:
		main.world.fill_rect(BOWL_1, matter)
		await _frames(wait)
		ok = _expect(b.lit, false, "%s" % matter) and ok
	main.world.fill_rect(BOWL_1, &"air")
	for i in 6:  # passing through, never at rest there
		main.world.fill_rect(BOWL_1, &"radiant")
		await _frames(int(b.rest_time * 30))
		main.world.fill_rect(BOWL_1, &"air")
		await _frames(12)
	ok = _expect(b.lit, false, "in passing") and ok
	# another room: this one is paused
	main.player.teleport(Vector2(180, FLOOR - 8))
	await _frames(10)
	main.world.fill_rect(BOWL_1, &"radiant")
	await _frames(wait)
	ok = _expect(b.lit, false, "while the player is away") and ok
	main.player.teleport(Vector2(8, FLOOR - 8))
	await _frames(wait + 10)
	return _expect(b.lit, true, "as they are back") and ok


## Restart puts the fluid back as it was at entry; the beacon stays lit. So do death, leaving and coming back.
func test_stays_lit() -> bool:
	var main := _start("user://lv/beacon_stays")
	await _frames(10)
	var b := _beacon(main)
	main.world.fill_rect(BOWL_1, &"radiant")
	await _frames(int(b.rest_time * 60) + 40)
	var ok := _expect(b.lit, true, "lit")
	main.life.restart()
	await _frames(30)
	ok = (_expect(main.world.get_material_at(BOWL_1.get_center()), &"air", "the bowl after a restart")
		and _expect(b.lit, true, "after a restart")) and ok
	main.life.die()
	await _frames(30)
	ok = _expect(b.lit, true, "after a death") and ok
	main.player.teleport(Vector2(180, FLOOR - 8))
	await _frames(30)
	ok = _expect([main.tracker.current, b.lit], [&"B", true], "in the next room") and ok
	main.player.teleport(Vector2(8, FLOOR - 8))
	await _frames(30)
	return _expect([main.tracker.current, b.lit, b.light.color], [&"A", true, b.lit_color], "back") and ok


func test_lit_is_saved() -> bool:
	var ok := true
	for lit: bool in [true, false]:
		var dir := "user://lv/beacon_save_%s" % lit
		var main := _start(dir)
		await _frames(10)
		if lit:
			main.world.fill_rect(BOWL_2, &"radiant")
			await _frames(int(_beacon(main).rest_time * 60) + 40)
		var state: Dictionary = bytes_to_var(var_to_bytes(main.life.state()))
		main.free()
		var loaded := _start(dir, true)
		loaded.life.apply_state(state)
		await _frames(20)
		var b := _beacon(loaded)
		ok = _expect([b.lit, b.light.color], [lit, b.lit_color if lit else b.color], "loaded") and ok
		state.erase("beacons")  # a save from before there was one
		loaded.life.apply_state(state)
		ok = _expect(b.lit, false, "a state without beacons") and ok
		loaded.free()
	return ok
