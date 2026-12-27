extends RefCounted

const T := preload("res://tests/world_fixture.gd")


func _b(lines: Array[String], name: StringName) -> ButtonRules:
	return T.table(lines).button(name)


func test_numbers_add() -> bool:
	return _b(["JUMP IS 1", "JUMP IS 2"], &"JUMP").charges == 3


func test_no_count_zero() -> bool:
	return _b(["DASH NEED GROUND"], &"DASH").charges == 0 and _b([], &"JUMP").charges == 0


func test_needs_alternatives() -> bool:
	var b := _b(["DASH NEED GROUND", "DASH NEED WALL"], &"DASH")
	return b.need == [&"GROUND", &"WALL"] and b.has_need


func test_no_needs() -> bool:
	return not _b(["JUMP IS 1"], &"JUMP").has_need


func test_direction_normalised() -> bool:
	var up := _b(["JUMP IS UP", "JUMP IS UP"], &"JUMP").direction
	var diag := _b(["JUMP IS UP", "JUMP IS LEFT"], &"JUMP").direction
	var none := _b(["JUMP IS UP", "JUMP IS DOWN"], &"JUMP").direction
	return up == Vector2(0, -1) and diag.distance_to(Vector2(-0.7071, -0.7071)) < 0.001 \
		and none == Vector2.ZERO and _b([], &"JUMP").direction == Vector2.ZERO


func test_actions() -> bool:
	return _b([], &"JUMP").actions == [&"JUMP"] and _b([], &"DASH").actions == [&"DASH"] \
		and _b(["JUMP IS DIG"], &"JUMP").actions == [&"DIG"] \
		and _b(["JUMP IS DIG", "JUMP IS JUMP"], &"JUMP").actions == [&"JUMP", &"DIG"]


func test_not_cancels_every_copy() -> bool:
	var t := T.table(["JUMP IS 1", "JUMP IS 1", "JUMP IS NOT 1"])
	# tiles: 0-2, 3-5, 6-9; the NOT sentence owns 6..9
	return t.button(&"JUMP").charges == 0 and t.glowing_tiles() == PackedInt32Array([6, 7, 8, 9])


func test_not_alone_glows() -> bool:
	return T.table(["ROCK IS NOT SOLID"]).describe() == PackedStringArray(["ROCK IS NOT SOLID"])


func test_inert_not_glowing() -> bool:
	var t := T.table(["LIFT IS 2"])
	return t.glowing_tiles().is_empty() and t.describe().is_empty() and t.sentences.size() == 1


func test_coyote_adds() -> bool:
	return T.table(["COYOTE IS 1", "COYOTE IS 2"]).coyote == 3 and RuleTable.build([]).coyote == 0


func test_empty_table() -> bool:
	var t := RuleTable.build([])
	return t.active.is_empty() and t.button(&"DASH").actions == [&"DASH"]


func test_object_alias_glows() -> bool:
	var t := T.table(["DOOR IS LIFT", "LIFT IS DOOR"])
	return t.sentences.all(func(s: Sentence) -> bool: return s.live) \
		and t.active.size() == 2 and t.glowing_tiles().size() == 6
