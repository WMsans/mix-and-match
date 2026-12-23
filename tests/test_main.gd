extends RefCounted

const Fixture := preload("res://tests/level_fixture.gd")
const MAIN := preload("res://game/main.tscn")

var tree: SceneTree


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func _start(dir: String) -> Node:
	var main := MAIN.instantiate()
	main.levels_dir = dir
	tree.root.add_child(main)
	return main


func _frames(n: int) -> void:
	for i in n:
		await tree.physics_frame


func test_bad_levels_show_errors() -> bool:
	Fixture.write_valid("user://lv/main_bad")
	DirAccess.remove_absolute(Fixture.room_png("user://lv/main_bad", "B"))
	var main := _start("user://lv/main_bad")
	var label: Label = main.find_children("*", "Label", true, false)[0]
	var ok := (_expect(main.world, null, "world")
		and _expect("B: matter PNG missing or unreadable" in label.text, true, "label: " + label.text)
		and _expect(main.build(main.levels_dir), false, "build"))
	main.free()
	return ok


func test_player_lands_on_floor() -> bool:
	Fixture.write_valid("user://lv/main_ok")
	var main := _start("user://lv/main_ok")
	await _frames(120)
	var player: PixelCharacter = main.player
	var ok := (_expect(player.is_on_floor(), true, "on floor")
		and _expect(absf(player.position.y - (28 - 8)) <= 1.0, true, "y %f" % player.position.y))
	main.free()
	return ok


func test_player_walks_into_next_room() -> bool:
	Fixture.write_valid("user://lv/main_ok")
	var main := _start("user://lv/main_ok")
	Input.action_press("move_right")
	await _frames(60)
	Input.action_release("move_right")
	var x: float = main.player.position.x
	main.free()
	return _expect(x > 128, true, "x %f" % x)


func test_placeholders_spawned() -> bool:
	Fixture.write_valid("user://lv/main_ok")
	var main := _start("user://lv/main_ok")
	var texts: Array[String] = []
	for node in main.find_children("*", "", true, false):
		if node is Placeholder:
			texts.append(node.text)
	texts.sort()
	main.free()
	return _expect(texts, ["JUMP", "UP"] as Array[String], "placeholder texts")
