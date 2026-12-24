extends RefCounted

const T := preload("res://tests/world_fixture.gd")


func _m(lines: Array[String]) -> MatterRules:
	return MatterRules.build(T.table(lines))


func test_net_examples() -> bool:
	var g := "GRAVITY IS DOWN"
	return (_m([g, "WATER IS UP"]).direction_of(&"water") == Vector2i.ZERO
		and _m([g, "WATER IS UP", "WATER IS UP"]).direction_of(&"water") == Vector2i(0, -1)
		and _m([g, "SAND IS LEFT"]).direction_of(&"sand") == Vector2i(-1, 1)
		and _m([g, g]).direction_of(&"sand") == Vector2i(0, 1)
		and _m([g, "WATER IS FLOAT"]).direction_of(&"water") == Vector2i.ZERO)


func test_no_gravity_still() -> bool:
	var m := _m([])
	return (m.direction_of(&"sand") == Vector2i.ZERO and m.direction_of(&"water") == Vector2i.ZERO
		and m.direction_of(&"steam") == Vector2i.ZERO and m.gravity == Vector2i.ZERO
		and m.materials[&"sand"].direction == Vector2i.ZERO)


func test_gases_opposite() -> bool:
	var m := _m(["GRAVITY IS LEFT"])
	return (m.direction_of(&"steam") == Vector2i(1, 0) and m.materials[&"fire"].direction == Vector2i(1, 0)
		and m.gravity == Vector2i(-1, 0) and not m.materials[&"smoke"].get("solid", false))


func test_solids_never_move() -> bool:
	var m := _m(["GRAVITY IS DOWN", "ICE IS LEFT"])
	return (m.direction_of(&"ice") == Vector2i.ZERO and not m.materials[&"ice"].has("direction")
		and not m.materials[&"rock"].has("direction") and m.direction_of(&"nothing") == Vector2i.ZERO)


func test_switches() -> bool:
	var m := _m(["SAND IS SOLID", "ROCK IS NOT SOLID", "ROCK IS WEAK"])
	var plain := _m([])
	return (m.materials[&"sand"].solid and not m.materials[&"sand"].not_solid
		and m.materials[&"rock"].not_solid and m.materials[&"rock"].weak
		and not plain.materials[&"rock"].weak and not plain.materials[&"sand"].solid)


func test_hot_cold() -> bool:
	var m := _m(["WOOD IS HOT", "WATER IS COLD"])
	var both := _m(["WATER IS HOT", "WATER IS COLD"])
	return (m.materials[&"wood"].hold_temperature == MatterRules.HOT_TEMP
		and m.materials[&"water"].hold_temperature == MatterRules.COLD_TEMP
		and not both.materials[&"water"].has("hold_temperature")
		and not m.materials[&"sand"].has("hold_temperature"))


func test_not_hot_unfixes_lava() -> bool:
	return (_m(["LAVA IS NOT HOT"]).materials[&"lava"].unfix
		and not _m(["WOOD IS NOT HOT"]).materials[&"wood"].unfix
		and not _m([]).materials[&"lava"].unfix)


func test_transform_and_protection() -> bool:
	var m := _m(["ROCK IS SAND"])
	var protected := _m(["ROCK IS SAND", "ROCK IS ROCK"])
	return (m.materials[&"rock"].into == [&"sand"] and protected.materials[&"rock"].into.is_empty()
		and _m(["ROCK IS ROCK"]).materials[&"rock"].into.is_empty())


func test_has() -> bool:
	var m := _m(["ICE HAS LAVA"])
	return m.materials[&"ice"].leaves == [&"lava"] and m.leaves_of(&"ice") == [&"lava"] and m.leaves_of(&"sand").is_empty()


func test_diggable() -> bool:
	var weak := _m(["ROCK IS WEAK", "SAND IS NOT WEAK"])
	var plain := _m([])
	return (plain.diggable(&"sand", true) and not plain.diggable(&"rock", false) and plain.diggable(&"ice", false)
		and weak.diggable(&"rock", false) and not weak.diggable(&"sand", true))


func test_word_direction() -> bool:
	var g := "GRAVITY IS DOWN"
	return (_m([g, "WORD IS FLOAT"]).word_direction == Vector2i.ZERO
		and _m([g, "WORD IS FLOAT", "WORD IS UP"]).word_direction == Vector2i(0, -1)
		and _m([g]).word_direction == Vector2i(0, 1)
		and _m([g, "WORD IS HOT", "WORD IS NOT SOLID"]).word_hot
		and _m(["WORD IS HOT", "WORD IS NOT SOLID"]).word_not_solid
		and not _m(["WORD IS HOT", "WORD IS COLD"]).word_hot and _m(["WORD IS COLD"]).word_cold)
