extends RefCounted

const T := preload("res://tests/world_fixture.gd")

var tree: SceneTree


func _o(lines: Array[String]) -> ObjectRules:
	return ObjectRules.build(T.table(lines))


func test_door_lift_dirs() -> bool:
	var o := _o(["GRAVITY IS DOWN", "DOOR IS UP", "LIFT IS LEFT", "LIFT IS UP"])
	return o.door_dir == Vector2i(0, -1) and o.lift_dir == Vector2i(-1, -1)


func test_opposites_cancel() -> bool:
	return _o(["LIFT IS UP", "LIFT IS DOWN"]).lift_dir == Vector2i.ZERO


func test_crate_direction() -> bool:
	return (_o(["GRAVITY IS DOWN", "CRATE IS LEFT"]).crate_direction == Vector2i(-1, 1)
		and _o(["GRAVITY IS DOWN", "CRATE IS FLOAT"]).crate_direction == Vector2i.ZERO)


func test_crate_props() -> bool:
	var o := _o(["CRATE IS WEAK", "CRATE HAS SAND", "CRATE IS WATER", "CRATE IS HOT", "CRATE IS NOT SOLID"])
	return o.crate_weak and o.crate_leaves == [&"sand"] and o.crate_into == [&"water"] and o.crate_hot and o.crate_not_solid


func test_crate_hot_cold_cancel() -> bool:
	var o := _o(["CRATE IS HOT", "CRATE IS COLD"])
	return not o.crate_hot and not o.crate_cold


func test_crate_is_crate_protects() -> bool:
	return _o(["CRATE IS WATER", "CRATE IS CRATE"]).crate_into.is_empty()


func test_spring_into() -> bool:
	return (_o(["SPRING IS LAVA"]).spring_into == [&"lava"]
		and _o(["SPRING IS LAVA", "SPRING IS SPRING"]).spring_into.is_empty())


func test_cell_rules() -> bool:
	var r := _o(["DOOR IS WEAK", "DOOR HAS SAND", "LIFT IS HOT", "DOOR IS WATER"]).cell_rules()
	return (r[&"door"].weak and r[&"door"].leaves == [&"sand"] and r[&"door"].into == [&"water"]
		and r[&"lift"].hold_temperature == MatterRules.HOT_TEMP and not r[&"lift"].weak
		and not r[&"door"].has("hold_temperature"))


func test_cell_rules_door_is_door_protects() -> bool:
	return _o(["DOOR IS WATER", "DOOR IS DOOR"]).cell_rules()[&"door"].into.is_empty()


func test_rock_is_sand_not_crate() -> bool:
	return _o(["ROCK IS SAND"]).crate_into.is_empty()


func test_door_is_lift_inherits_rules() -> bool:
	var o := _o(["DOOR IS LIFT", "LIFT IS UP", "DOOR IS LEFT", "LIFT IS WEAK", "LIFT HAS SAND",
		"LIFT IS HOT", "LIFT IS WATER"])
	var r := o.cell_rules()
	return (o.door_dir == Vector2i(-1, -1) and o.lift_dir == Vector2i(0, -1)
		and r[&"door"].weak and r[&"door"].leaves == [&"sand"] and r[&"door"].into == [&"water"]
		and r[&"door"].hold_temperature == MatterRules.HOT_TEMP
		and r[&"lift"].into == [&"water"])


func test_lift_is_door_inherits_rules() -> bool:
	var o := _o(["LIFT IS DOOR", "DOOR IS LEFT", "DOOR IS WEAK", "DOOR HAS LAVA",
		"DOOR IS COLD", "DOOR IS ICE"])
	var r := o.cell_rules()
	return (o.lift_dir == Vector2i(-1, 0) and r[&"lift"].weak and r[&"lift"].leaves == [&"lava"]
		and r[&"lift"].into == [&"ice"] and r[&"lift"].hold_temperature == MatterRules.COLD_TEMP)


func test_alias_cycle_shares_rules() -> bool:
	var o := _o(["DOOR IS LIFT", "LIFT IS DOOR", "LIFT IS UP", "LIFT IS WEAK"])
	var r := o.cell_rules()
	return (o.door_dir == Vector2i(0, -1) and o.lift_dir == Vector2i(0, -1)
		and r[&"door"].weak and r[&"lift"].weak)


func test_door_is_lift_keeps_door_protection() -> bool:
	var o := _o(["DOOR IS LIFT", "LIFT IS WATER", "DOOR IS DOOR"])
	return o.cell_rules()[&"door"].into.is_empty()
