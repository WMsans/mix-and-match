extends RefCounted
# The map's sentence box: live sentences glow, inert and cancelled ones are grey, and anchored sentences
# with an empty slot show with _ in each gap.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/level_fixture.gd")
const S := preload("res://tests/test_snapshot.gd")
const MAIN := preload("res://game/main.tscn")
const SCREEN := Vector2i(64, 64)

var tree: SceneTree


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func _frames(n: int) -> void:
	for i in n:
		await tree.physics_frame


## Fixture world with GRAVITY IS DOWN anchored at (80, 4) in A; `edit` adds more to A.
func _start(dir: String, edit: Callable) -> Node:
	Fixture.write_valid(dir, 3, SCREEN.y)
	Fixture.edit_room(dir, "A", func(room: Room) -> void:
		S._add_words(room, [&"GRAVITY", &"IS", &"DOWN"], Vector2(80, 4), true)
		edit.call(room))
	var main := MAIN.instantiate()
	main.levels_dir = dir
	tree.root.add_child(main)
	await _frames(10)
	return main


static func _slot(room: Room, at: Vector2) -> void:
	var slot: RoomSlot = Objects.make("slot")
	slot.name = "Slot_%d_%d" % [at.x, at.y]
	slot.position = at
	room.add_child(slot)


func _list(main: Node, seen := {}) -> Array:
	if seen.is_empty():
		seen = {Vector2i(0, 0): true, Vector2i(1, 0): true}
	return MapSentences.list(main.tracker.words, main.tracker.map.rect(&"A"), seen, SCREEN)


func test_lists_live_glowing() -> bool:
	var main: Node = await _start("user://lv/sentences_live", func(_room: Room) -> void: pass)
	var ok := _expect(_list(main).has({text = "GRAVITY IS DOWN", glow = true}), true, "list %s" % [_list(main)])
	main.free()
	return ok


func test_cancelled_is_grey() -> bool:
	var main: Node = await _start("user://lv/sentences_not", func(room: Room) -> void:
		S._add_words(room, [&"CRATE", &"IS", &"HOT"], Vector2(0, 12), true)
		S._add_words(room, [&"CRATE", &"IS", &"NOT", &"HOT"], Vector2(0, 28), true))
	var list := _list(main)
	var ok := (_expect(list.has({text = "CRATE IS HOT", glow = false}), true, "cancelled grey in %s" % [list])
		and _expect(list.has({text = "CRATE IS NOT HOT", glow = true}), true, "NOT glows in %s" % [list]))
	main.free()
	return ok


func test_inert_is_grey() -> bool:
	var main: Node = await _start("user://lv/sentences_inert", func(room: Room) -> void:
		S._add_words(room, [&"LIFT", &"IS", &"2"], Vector2(0, 12), true))
	var list := _list(main)
	var ok := _expect(list.has({text = "LIFT IS 2", glow = false}), true, "inert grey in %s" % [list])
	main.free()
	return ok


func test_gap_in_middle() -> bool:
	var main: Node = await _start("user://lv/sentences_gap", func(room: Room) -> void:
		S._add_words(room, [&"JUMP", &"NEED"], Vector2(0, 12), true)
		_slot(room, Vector2(32, 12))
		S._add_words(room, [&"GROUND"], Vector2(48, 12), true))
	var list := _list(main)
	var ok := _expect(list.has({text = "JUMP NEED _ GROUND", glow = false}), true, "gap in %s" % [list])
	main.free()
	return ok


func test_gap_subject() -> bool:
	var main: Node = await _start("user://lv/sentences_subject", func(room: Room) -> void:
		_slot(room, Vector2(0, 12))
		S._add_words(room, [&"IS", &"HOT"], Vector2(16, 12), true))
	var list := _list(main)
	var ok := _expect(list.has({text = "_ IS HOT", glow = false}), true, "subject gap in %s" % [list])
	main.free()
	return ok


func test_loose_debris_ignored() -> bool:
	var main: Node = await _start("user://lv/sentences_debris", func(room: Room) -> void:
		S._add_words(room, [&"WATER", &"IS"], Vector2(0, 20), false))
	var gaps := _list(main).filter(func(e: Dictionary) -> bool: return "_" in e.text)
	var ok := _expect(gaps, [], "incomplete entries")
	main.free()
	return ok


func test_unseen_screen_excluded() -> bool:
	var main: Node = await _start("user://lv/sentences_unseen", func(_room: Room) -> void: pass)
	var list := _list(main, {Vector2i(0, 0): true})  # GRAVITY IS DOWN starts in screen (1, 0)
	var ok := _expect(list.filter(func(e: Dictionary) -> bool: return "GRAVITY" in e.text), [], "unseen listed")
	main.free()
	return ok
