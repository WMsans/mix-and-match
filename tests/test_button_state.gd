extends RefCounted

const Fixture := preload("res://tests/world_fixture.gd")


func _jump(lines: Array[String]) -> ButtonRules:
	return Fixture.table(lines).button(&"JUMP")


func test_refills_without_needs() -> bool:
	var s := ButtonState.new()
	s.refill(_jump(["JUMP IS 2"]), [])
	return s.charges == 2


func test_needs_not_touched() -> bool:
	var rules := _jump(["JUMP IS 1", "JUMP NEEDS GROUND"])
	var s := ButtonState.new()
	s.refill(rules, [])
	var before := s.charges
	s.refill(rules, [&"GROUND"])
	return before == 0 and s.charges == 1


func test_clamps_when_rule_shrinks() -> bool:
	var s := ButtonState.new()
	s.charges = 3
	s.refill(_jump(["JUMP IS 1", "JUMP NEEDS GROUND"]), [])
	return s.charges == 1


func test_fire() -> bool:
	var s := ButtonState.new()
	s.charges = 1
	return s.fire() and not s.fire() and s.charges == 0
