extends RefCounted
# Death and respawn: lava, crushers and crushing doors kill; the carried piece goes home; the player comes
# back at the nearest safe entrance and the respawn counts as entering the room.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/level_fixture.gd")
const S := preload("res://tests/test_snapshot.gd")
const MAIN := preload("res://game/main.tscn")

const H := S.H
const FLOOR := S.FLOOR
const A := S.A
## A's entrance `w` is at feet (8, FLOOR); the player's centre is 8 above it.
const ENTRANCE := Vector2(8, FLOOR - 8)

var tree: SceneTree


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func _frames(n: int) -> void:
	for i in n:
		await tree.physics_frame


## Fixture world with GRAVITY IS DOWN anchored in A; `edit_a` adds more to room A.
func _start(dir: String, edit_a := Callable()) -> Node:
	Fixture.write_valid(dir, 3, H)
	Fixture.edit_room(dir, "A", func(room: Room) -> void:
		room.get_node("Word").anchored = true
		S._add_words(room, [&"GRAVITY", &"IS", &"DOWN"], Vector2(80, 4), true)
		if edit_a.is_valid():
			edit_a.call(room))
	var main := MAIN.instantiate()
	main.levels_dir = dir
	tree.root.add_child(main)
	return main


## A second entrance in A at feet (100, FLOOR).
static func _second_entrance(room: Room) -> void:
	var e: RoomEntrance = Objects.make("entrance")
	e.name = "e2"
	e.position = Vector2(100, FLOOR)
	room.add_child(e)


static func _hold(actions: Array, n: int, tree: SceneTree) -> void:
	for a in actions:
		Input.action_press(a)
	for i in n:
		await tree.physics_frame
	for a in actions:
		Input.action_release(a)


## Picks `text`'s first word up from under it; the player ends up holding it (and its sentence).
func _grab(main: Node, at: Vector2) -> void:
	main.player.teleport(at)
	await _frames(15)
	await _hold([&"grab"], 2, tree)
	await _frames(2)


func _crush_at(main: Node, p: Vector2) -> void:
	Objects.add_crusher(main.tracker.objects, Rect2i(Vector2i(p) - Vector2i(12, 24), Vector2i(24, 48)), &"A")


func test_lava_kills() -> bool:
	var main := _start("user://lv/life_lava")
	await _frames(5)
	main.world.fill_rect(Rect2i(40, FLOOR - 10, 20, 10), &"lava")
	main.player.teleport(Vector2(50, FLOOR - 8))
	await _frames(40)
	var ok := _expect(main.player.position.distance_to(ENTRANCE) < 2.0, true, "respawned at the entrance: %s" % main.player.position)
	main.free()
	return ok


func test_crusher_kills() -> bool:
	var main := _start("user://lv/life_crusher")
	await _frames(5)
	Objects.add_crusher(main.tracker.objects, Rect2i(60, FLOOR - 24, 20, 24), &"A")
	main.player.teleport(Vector2(70, FLOOR - 8))
	await _frames(10)
	var ok := _expect(main.player.position.distance_to(ENTRANCE) < 2.0, true, "respawned at the entrance: %s" % main.player.position)
	main.free()
	return ok


func test_crushed_by_door_kills() -> bool:
	var main := _start("user://lv/life_door", func(room: Room) -> void:
		S._add_words(room, [&"DOOR", &"IS", &"LEFT"], Vector2(40, 10), true))
	await _frames(5)
	var objects: ObjectSystem = main.tracker.objects
	var deaths := [0]
	objects.player_crushed.connect(func() -> void: deaths[0] += 1)
	Objects.add_slider(objects, &"DOOR", Rect2i(24, FLOOR - 32, 8, 32), RoomObject.Axis.H, false, Vector2i.ZERO, &"A")
	objects.apply(main.tracker.words.rules)
	await _frames(150)
	# the door is back where the entry snapshot did not know it: the restored room has none of it
	var ok := _expect(deaths[0] >= 1, true, "the door crushed the player") \
		and _expect(main.player.position.distance_to(ENTRANCE) < 2.0, true, "respawned: %s" % main.player.position)
	main.free()
	return ok


func test_carried_word_homes_on_death() -> bool:
	var main := _start("user://lv/life_up", func(room: Room) -> void:
		S._add_words(room, [&"LIFT", &"IS"], Vector2(40, 26), true)
		S._add_words(room, [&"UP"], Vector2(72, 26), false))
	await _frames(5)
	var up := S._word(main, &"UP", &"A")
	var home := Homing.home_centre(up)
	await _grab(main, Vector2(80, FLOOR - 8))
	var took: bool = main.player.carried == [up] and not S._has(main, "LIFT IS UP")
	main.player.teleport(Vector2(110, FLOOR - 8))
	_crush_at(main, Vector2(110, FLOOR - 8))
	await _frames(40)
	var ok := (_expect(took, true, "UP in hand, sentence open")
		and _expect(main.player.carried.is_empty(), true, "hands empty")
		and _expect(up.is_inside_tree(), true, "UP in the world")
		and _expect(up.global_position.distance_to(home) < 3.0, true, "UP at home: %s" % up.global_position)
		and _expect(S._has(main, "LIFT IS UP"), true, "sentence back")
		and _expect(main.player.position.distance_to(ENTRANCE) < 2.0, true, "respawned"))
	main.free()
	return ok


func test_carried_group_splits_home() -> bool:
	var main := _start("user://lv/life_group", func(room: Room) -> void:
		S._add_words(room, [&"LIFT", &"IS", &"UP"], Vector2(30, FLOOR - 16), false))
	await _frames(5)
	var piece := [S._word(main, &"LIFT", &"A"), S._word(main, &"IS", &"A"), S._word(main, &"UP", &"A")]
	var homes := piece.map(Homing.home_centre)
	await _grab(main, Vector2(50, FLOOR - 24))
	var held: int = main.player.carried.size()
	main.player.teleport(Vector2(110, FLOOR - 8))
	main.life.die()
	var homing: Homing = main.life.homing
	var sent: bool = piece.all(func(w: Word) -> bool: return w.is_inside_tree() and homing.is_homing(w))
	var apart: bool = piece.all(func(w: Word) -> bool: return w.links.all(func(l: Variant) -> bool: return l == null))
	await _frames(40)
	var ok := _expect(held, 3, "picked up the piece") and _expect(sent, true, "all three sent home") \
		and _expect(apart, true, "split") and _expect(main.player.carried.is_empty(), true, "hands empty")
	for i in 3:
		ok = ok and _expect(piece[i].global_position.distance_to(homes[i]) < 3.0, true, "%s home: %s" % [piece[i].text, piece[i].global_position])
	ok = ok and _expect(S._has(main, "LIFT IS UP"), true, "sentence back")
	main.free()
	return ok


func test_world_unchanged_on_death() -> bool:
	var main := _start("user://lv/life_world")
	await _frames(2)
	main.world.fill_rect(Rect2i(30, 20, 40, 30), &"water")
	await _frames(30)
	var before: PackedByteArray = main.world.get_cells(A)
	main.player.teleport(Vector2(110, FLOOR - 8))
	main.life.die()
	var ok := _expect(main.world.get_cells(A) == before, true, "cells identical") \
		and _expect(main.player.position.distance_to(ENTRANCE) < 2.0, true, "respawned")
	main.free()
	return ok


func test_unsafe_marker_uses_next() -> bool:
	var main := _start("user://lv/life_next", _second_entrance)
	await _frames(5)
	main.world.fill_rect(Rect2i(1, FLOOR - 24, 30, 24), &"lava")  # over the player and the first marker
	await _frames(5)
	var ok := _expect(main.player.position.distance_to(Vector2(100, FLOOR - 8)) < 2.0, true, "at the other marker: %s" % main.player.position)
	main.free()
	return ok


## Lava one cell outside the player's box doesn't touch the box, but `touching()` reads that ring: the
## marker is unsafe, or the player would die again on every tick.
func test_lava_in_ring_uses_next_marker() -> bool:
	var main := _start("user://lv/life_ring", _second_entrance)
	await _frames(5)
	main.world.fill_rect(Rect2i(12, FLOOR - 14, 2, 12), &"lava")  # x 12 is just right of the box (4..11)
	main.life.die()
	var there: bool = main.player.position.distance_to(Vector2(100, FLOOR - 8)) < 2.0
	await _frames(30)
	var ok := _expect(there, true, "at the other marker: %s" % main.player.position) \
		and _expect(main.player.position.distance_to(Vector2(100, FLOOR - 8)) < 2.0, true, "still there: %s" % main.player.position)
	main.free()
	return ok


## The respawn point is lethal (a crusher on it): the fade runs once, not restarting with every tick.
func test_no_double_death_during_fade() -> bool:
	var main := _start("user://lv/life_double")
	await _frames(5)
	Objects.add_crusher(main.tracker.objects, Rect2i(0, FLOOR - 24, 20, 24), &"A")
	await _frames(2)  # died
	main.world.fill_rect(Rect2i(40, FLOOR - 8, 8, 8), &"rock")  # a second restore would take this away
	await _frames(4)
	var a1: float = main.life._fade.modulate.a
	await _frames(6)
	var a2: float = main.life._fade.modulate.a
	var ok := _expect(a1 < 1.0 and a2 < a1, true, "fade runs down: %s then %s" % [a1, a2]) \
		and _expect(main.world.get_material_at(Vector2i(44, FLOOR - 4)), &"rock", "no second restore")
	main.free()
	return ok


func test_crush_flag_cleared() -> bool:
	var main := _start("user://lv/life_flag")
	await _frames(5)
	main.life.die()
	main.player.teleport(Vector2(110, FLOOR - 8))
	main.tracker.objects.player_crushed.emit()  # during the fade
	await _frames(40)
	var ok := _expect(main.player.position.distance_to(Vector2(110, FLOOR - 8)) < 2.0, true, "not killed afterwards: %s" % main.player.position)
	main.free()
	return ok


func test_no_safe_marker_restores() -> bool:
	var main := _start("user://lv/life_none", _second_entrance)
	await _frames(5)
	main.world.fill_rect(Rect2i(1, FLOOR - 24, 127, 24), &"lava")  # both markers and the player
	await _frames(5)
	var ok := _expect(main.world.get_material_at(Vector2i(60, FLOOR - 10)), &"air", "room restored") \
		and _expect(main.player.position.distance_to(ENTRANCE) < 2.0, true, "at the nearest marker: %s" % main.player.position)
	main.free()
	return ok


func test_respawn_is_new_entry() -> bool:
	var main := _start("user://lv/life_entry")
	await _frames(5)
	main.world.fill_rect(Rect2i(40, FLOOR - 8, 8, 8), &"rock")
	main.life.die()
	await _frames(30)  # the fade ends and the new snapshot is taken
	main.world.fill_rect(Rect2i(60, FLOOR - 8, 8, 8), &"water")
	main.player.teleport(Vector2(110, FLOOR - 8))
	main.life.restart()
	var ok := _expect(main.world.get_material_at(Vector2i(44, FLOOR - 4)), &"rock", "post-death rock kept") \
		and _expect(main.world.get_material_at(Vector2i(64, FLOOR - 4)), &"air", "later water gone") \
		and _expect(main.player.position.distance_to(ENTRANCE) < 2.0, true, "at the respawn point")
	main.free()
	return ok
