extends RefCounted
# Death and respawn: lava, crushers and crushing doors kill; the carried piece goes home; the player comes
# back at the nearest safe entrance and the respawn counts as entering the room.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/level_fixture.gd")
const S := preload("res://tests/test_snapshot.gd")
const T := preload("res://tests/world_fixture.gd")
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


# --- the longer restart ---------------------------------------------------------------------

## Where UP lies as the player enters: on a ledge in A, away from its home after LIFT IS.
const LEDGE := Vector2(110, 36)
const SHORT := 33  # ticks: past restart_hold
const LONG := 95  # ticks: past restart_hold and home_hold
const FADE := 20  # ticks: past the homing fade


## A main with UP's home after the anchored LIFT IS. UP lies on the ledge and the player has just entered A.
func _on_ledge(dir: String, edit_a := Callable()) -> Node:
	var main := _start(dir, func(room: Room) -> void:
		S._add_words(room, [&"LIFT", &"IS"], Vector2(40, 26), true)
		S._add_words(room, [&"UP"], Vector2(72, 26), false)
		if edit_a.is_valid():
			edit_a.call(room))
	await _frames(5)
	main.world.fill_rect(Rect2i(100, 44, 20, 4), &"rock")
	_move(main, _up(main), LEDGE)
	await _enter_again(main)
	return main


func _enter_again(main: Node) -> void:
	await _frames(3)
	main.tracker.current = &""  # the next tick enters the room, and takes its snapshot
	await _frames(2)


func _up(main: Node) -> Word:
	return S._word(main, &"UP", &"A")


func _move(main: Node, w: Word, to: Vector2) -> void:
	RoomSnapshot.put(main.tracker.words, w, to)


## Into the hands from anywhere.
func _take(main: Node, w: Word) -> void:
	main.player.carried = main.tracker.words.grab(w, true)
	main.player.respawn(main.player.position + Vector2(0, 8))  # drawn in hand


func _at(w: Word, p: Vector2) -> bool:
	return w.is_inside_tree() and w.global_position.distance_to(p) < 3.0


func _is_home(w: Word) -> bool:
	return _at(w, Homing.home_centre(w))


func _restarted(main: Node) -> void:
	main.life.restart()
	await _frames(10)


func test_long_hold_sends_loose_words_home() -> bool:
	var main := await _on_ledge("user://lv/life_long")
	var up := _up(main)
	var other := S._word(main, &"UP", &"B")  # loose in the next room, away from its home
	var other_at := Vector2(170, FLOOR - 8)
	_move(main, other, other_at)
	await _hold([&"reload"], SHORT, tree)
	await _frames(FADE)
	var ok := _expect(_at(up, LEDGE), true, "an early release leaves it: %s" % up.global_position)
	Input.action_press("reload")
	await _frames(LONG + FADE)
	ok = _expect(_is_home(up), true, "home: %s" % up.global_position) and _expect(S._has(main, "LIFT IS UP"), true, "its rule") and ok
	_move(main, up, LEDGE)
	await _frames(LONG + FADE)
	Input.action_release("reload")
	ok = _expect(_at(up, LEDGE), true, "once per hold: %s" % up.global_position) and ok
	await _restarted(main)
	ok = _expect(_is_home(up), true, "home after another restart: %s" % up.global_position) and ok
	ok = _expect(_at(other, other_at), true, "the next room's word: %s" % other.global_position) and ok
	main.player.teleport(Vector2(184, FLOOR - 8))
	await _frames(10)
	main.player.teleport(Vector2(100, FLOOR - 8))
	await _frames(10)
	await _restarted(main)
	ok = _expect(_is_home(up), true, "home after leaving and returning: %s" % up.global_position) and ok
	main.free()
	return ok


## In a slot, snapped to an anchored word, or in the hands: these stay.
func test_long_hold_leaves_safe_words() -> bool:
	var main := await _on_ledge("user://lv/life_long_safe", func(room: Room) -> void:
		var slot: RoomSlot = Objects.make("slot")
		slot.name = "Slot"
		slot.position = Vector2(40, 4)
		room.add_child(slot)
		S._add_words(room, [&"ROCK", &"IS"], Vector2(20, FLOOR - 16), false))
	var up := _up(main)
	var rock := S._word(main, &"ROCK", &"A")
	var is_word := S._word(main, &"IS", &"A")
	_move(main, rock, Vector2(48, 12))
	_move(main, is_word, Vector2(88, 28))  # under the anchored GRAVITY
	_take(main, up)
	await _enter_again(main)
	var set_up: bool = rock.slot != null and is_word.links[Word.UP] is FixedWord
	await _hold([&"reload"], LONG, tree)
	await _frames(FADE)
	var ok := (_expect(set_up, true, "one in the slot, one on an anchored word")
		and _expect(main.player.carried, [up] as Array[Word], "in hand")
		and _expect(rock.slot != null, true, "in the slot")
		and _expect(_at(is_word, Vector2(88, 28)), true, "on the anchored word: %s" % is_word.global_position))
	main.free()
	return ok


## The rest of the entry state stays the entry state, whatever happened between the restart and the fade.
func test_long_hold_changes_only_the_words_sent() -> bool:
	var main := await _on_ledge("user://lv/life_long_only", S._add_crate)
	var crate: Crate = main.tracker.objects.crates()[0]
	Input.action_press("reload")
	await _frames(SHORT)
	main.world.fill_rect(Rect2i(30, FLOOR - 8, 8, 8), &"rock")
	crate.teleport(Vector2(90, FLOOR - 8))
	await _frames(LONG - SHORT + FADE)
	Input.action_release("reload")
	await _restarted(main)
	var ok := (_expect(_is_home(_up(main)), true, "UP home")
		and _expect(main.world.get_material_at(Vector2i(34, FLOOR - 4)), &"air", "the later rock is gone")
		and _expect(crate.rect(), S.CRATE, "the crate is back"))
	main.free()
	return ok


## The same after a death: what the player does while it fades is not part of the new entry.
func test_death_fade_is_not_part_of_the_entry() -> bool:
	var main := await _on_ledge("user://lv/life_fade_entry")
	main.life.die()
	await _frames(5)
	main.world.fill_rect(Rect2i(30, FLOOR - 8, 8, 8), &"rock")
	_take(main, _up(main))
	await _frames(30)
	await _restarted(main)
	var ok := (_expect(main.world.get_material_at(Vector2i(34, FLOOR - 4)), &"air", "the later rock is gone")
		and _expect(main.player.carried.is_empty() and _at(_up(main), LEDGE), true, "the word is back where it lay"))
	main.free()
	return ok


func test_word_taken_during_the_fade() -> bool:
	var main := await _on_ledge("user://lv/life_long_taken")
	var up := _up(main)
	await _hold([&"reload"], SHORT, tree)
	main.life.send_words_home()
	await _frames(3)
	_take(main, up)
	await _frames(FADE)
	var ok := _expect(main.player.carried == [up] and up.modulate.a == 1.0, true, "stays in hand")
	await _restarted(main)
	ok = _expect(_is_home(up), true, "home after a restart: %s" % up.global_position) and ok
	main.free()
	return ok


## The player leaves during the fade and is back before it ends, or after.
func test_leaving_during_the_fade() -> bool:
	var ok := true
	for away: int in [3, 30]:
		var main := await _on_ledge("user://lv/life_long_left")
		main.life.send_words_home()
		await _frames(3)
		main.player.teleport(Vector2(170, FLOOR - 8))
		await _frames(away)
		main.player.teleport(Vector2(60, FLOOR - 8))
		await _frames(FADE)
		ok = _expect(_is_home(_up(main)), true, "%d ticks away: home" % away) and ok
		await _restarted(main)
		ok = _expect(_is_home(_up(main)), true, "%d ticks away: home after a restart" % away) and ok
		main.free()
	return ok


## The hold belongs to the room that restarted.
func test_leaving_during_the_hold() -> bool:
	var main := await _on_ledge("user://lv/life_long_out")
	var other := S._word(main, &"UP", &"B")
	var other_at := Vector2(150, FLOOR - 8)
	_move(main, other, other_at)
	Input.action_press("reload")
	await _frames(SHORT)
	main.player.teleport(Vector2(184, FLOOR - 8))
	await _frames(LONG + FADE)
	Input.action_release("reload")
	var ok := (_expect(main.tracker.current, &"B", "in B") and _expect(_at(_up(main), LEDGE), true, "A's word stays")
		and _expect(_at(other, other_at), true, "B's word stays: %s" % other.global_position))
	main.free()
	return ok


## Any key but `reload` after the restart ends the hold, also one held since before it; letting go and holding again works.
func test_moving_ends_the_long_hold() -> bool:
	var main := await _on_ledge("user://lv/life_long_move")
	var up := _up(main)
	var ok := true
	for action: String in ["move_left", "move_right", "move_up", "move_down", "look", "jump", "dash", "grab"]:
		Input.action_press("reload")
		await _frames(SHORT + 10)
		await _hold([action], 2, tree)
		await _frames(LONG + FADE)
		Input.action_release("reload")
		ok = _expect(_at(up, LEDGE), true, "%s later: %s" % [action, up.global_position]) and ok
		await _restarted(main)
	Input.action_press("move_left")  # against the wall
	Input.action_press("reload")
	await _frames(SHORT)
	Input.action_release("move_left")
	await _frames(LONG + FADE)
	Input.action_release("reload")
	ok = _expect(_at(up, LEDGE), true, "a key down since before the restart: %s" % up.global_position) and ok
	await _frames(2)
	Input.action_press("move_left")
	Input.action_press("reload")
	await _frames(20)
	Input.action_release("move_left")  # before the restart: it doesn't count
	await _frames(LONG - 20)
	Input.action_release("reload")
	await _frames(FADE)
	ok = _expect(_is_home(up), true, "held again, standing still: %s" % up.global_position) and ok
	main.free()
	return ok


## A death respawn is a new entry: the restart it interrupts goes back to the moment of death.
func test_death_before_the_restart() -> bool:
	var main := await _on_ledge("user://lv/life_death_hold")
	main.world.fill_rect(Rect2i(30, FLOOR - 8, 8, 8), &"rock")
	Input.action_press("reload")
	await _frames(15)
	main.life.die()
	await _frames(3)
	main.world.fill_rect(Rect2i(50, FLOOR - 8, 8, 8), &"rock")
	await _frames(SHORT - 18)
	Input.action_release("reload")
	var ok := (_expect(main.world.get_material_at(Vector2i(34, FLOOR - 4)), &"rock", "the rock from before the death")
		and _expect(main.world.get_material_at(Vector2i(54, FLOOR - 4)), &"air", "the rock from after it"))
	main.free()
	return ok


func test_death_around_the_long_hold() -> bool:
	var ok := true
	for wait: int in [SHORT, 80, 93]:  # early in the hold, just before the words go, during their fade
		var main := await _on_ledge("user://lv/life_long_death")
		Input.action_press("reload")
		await _frames(wait)
		main.life.die()
		await _frames(LONG - wait + 40)
		Input.action_release("reload")
		ok = _expect(_is_home(_up(main)), true, "death at tick %d: home" % wait) and ok
		await _restarted(main)
		ok = _expect(_is_home(_up(main)), true, "death at tick %d: home after a restart" % wait) and ok
		main.free()
	return ok


## ROCK sits in UP's place and is safe there: UP pushes it aside, and so does every restart and a resume.
## Saved while UP fades and after.
func test_occupied_home_and_saves() -> bool:
	var ok := true
	for wait: int in [3, 30]:
		var main := await _on_ledge("user://lv/life_long_save", func(room: Room) -> void:
			S._add_words(room, [&"ROCK"], Vector2(20, FLOOR - 16), false))
		_move(main, S._word(main, &"ROCK", &"A"), Homing.home_centre(_up(main)))
		await _enter_again(main)
		ok = _expect(S._has(main, "LIFT IS UP") or _is_home(_up(main)), false, "UP is away") and ok
		main.life.send_words_home()
		await _frames(wait)
		var state: Dictionary = bytes_to_var(var_to_bytes(main.life.state()))
		await _frames(FADE)
		ok = _apart(main, "%d ticks: placed" % wait) and ok
		main.life.restart()
		ok = _apart(main, "%d ticks: restarted, at once" % wait) and ok
		await _frames(10)
		ok = _apart(main, "%d ticks: restarted" % wait) and ok
		main.free()
		var loaded := MAIN.instantiate()
		loaded.levels_dir = "user://lv/life_long_save"
		tree.root.add_child(loaded)
		loaded.life.apply_state(state)
		ok = _apart(loaded, "%d ticks: resumed, at once" % wait) and ok
		await _frames(10)
		ok = _apart(loaded, "%d ticks: resumed" % wait) and ok
		await _restarted(loaded)
		ok = _apart(loaded, "%d ticks: resumed and restarted" % wait) and ok
		loaded.free()
	return ok


func _apart(main: Node, what: String) -> bool:
	var up := _up(main)
	var rock := S._word(main, &"ROCK", &"A")
	return (_expect(_is_home(up), true, "%s: UP home, is %s" % [what, up.global_position])
		and _expect(S._has(main, "LIFT IS UP"), true, what + ": its rule")
		and _expect(rock.global_position.distance_to(up.global_position) >= 15.0, true, "%s: ROCK aside, is %s" % [what, rock.global_position]))


## Two loose words snapped together, their homes side by side: each goes to its own.
func test_long_hold_splits_a_piece() -> bool:
	var main := await _on_ledge("user://lv/life_long_piece", func(room: Room) -> void:
		S._add_words(room, [&"ROCK", &"IS"], Vector2(14, FLOOR - 16), false))
	var piece := [S._word(main, &"ROCK", &"A"), S._word(main, &"IS", &"A")]
	_move(main, piece[0], Vector2(74, FLOOR - 8))
	_move(main, piece[1], Vector2(90, FLOOR - 8))
	await _enter_again(main)
	var linked: bool = piece[0].links[Word.RIGHT] == piece[1]
	main.life.send_words_home()
	await _frames(FADE)
	var ok := _expect(linked, true, "ROCK IS snapped") and _expect(piece.all(_is_home), true, "each at home")
	await _restarted(main)
	ok = _expect(piece.all(_is_home), true, "each at home after a restart") and ok
	main.free()
	return ok


## Brought in by hand and set down before the words go: it goes home too, so a restart doesn't hand it back.
func test_carried_in_and_set_down_goes_home() -> bool:
	var main := await _on_ledge("user://lv/life_long_down")
	var up := _up(main)
	_take(main, up)
	await _enter_again(main)
	var piece: Array[Word] = main.player.carried
	main.player.carried = [] as Array[Word]
	main.tracker.words.release(piece, LEDGE, Vector2.ZERO)
	await _frames(3)
	main.life.send_words_home()
	await _frames(FADE)
	await _restarted(main)
	var ok := _expect(main.player.carried.is_empty(), true, "hands empty") and _expect(_is_home(up), true, "home: %s" % up.global_position)
	main.free()
	return ok


## A main where the only gravity sentence is GRAVITY and DOWN in slots at an anchored IS, in A. A's UP is loose, away
## from its home. The player has just entered A and is at rest at its entrance.
func _gravity_heart(dir: String, edit_a := Callable()) -> Node:
	Fixture.write_valid(dir, 3, H)
	Fixture.edit_room(dir, "A", func(room: Room) -> void:
		room.get_node("Word").anchored = true
		S._add_words(room, [&"IS"], Vector2(56, 10), true)
		S._add_words(room, [&"GRAVITY"], Vector2(40, 10), false)
		S._add_words(room, [&"DOWN"], Vector2(72, 10), false)
		S._add_words(room, [&"UP"], Vector2(100, FLOOR - 16), false)
		for x: int in [40, 72]:
			var slot: RoomSlot = Objects.make("slot")
			slot.name = "Slot%d" % x
			slot.position = Vector2(x, 10)
			room.add_child(slot)
		if edit_a.is_valid():
			edit_a.call(room))
	var main := MAIN.instantiate()
	main.levels_dir = dir
	tree.root.add_child(main)
	await _frames(10)
	return main


## The player goes to rest in the air of room A or B and has arrived there.
func _float_in(main: Node, room: StringName) -> void:
	main.player.respawn(Vector2(150 if room == &"B" else 20, 40))
	await _frames(100)


const IN_A := Vector2(110, 40)
const IN_B := Vector2(176, 30)


func _gravity_back(main: Node, what: String) -> bool:
	return (_expect(S._has(main, "GRAVITY IS DOWN"), true, what + ": gravity")
		and _expect(_is_home(S._word(main, &"GRAVITY", &"A")) and _is_home(S._word(main, &"DOWN", &"A")), true, what + ": both home"))


## [words lost, where, the player's room]: one or both, from this room, from the next one, where they are paused.
func test_weightless_long_hold_recalls_gravity_from_any_room() -> bool:
	var ok := true
	for c: Array in [[[&"GRAVITY"], IN_B, &"A"], [[&"GRAVITY"], IN_A, &"B"], [[&"DOWN"], IN_B, &"A"], [[&"DOWN"], IN_A, &"B"],
			[[&"GRAVITY", &"DOWN"], IN_A, &"B"], [[&"GRAVITY", &"DOWN"], IN_B, &"A"], [[&"GRAVITY"], IN_A, &"A"]]:
		var main := await _gravity_heart("user://lv/life_recall")
		var what := "%s at %s, player in %s" % c
		ok = _expect(S._has(main, "GRAVITY IS DOWN"), true, what + ": at the start") and ok
		var up := S._word(main, &"UP", &"A")
		_move(main, up, Vector2(90, 40))
		var lost: Array = c[0].map(func(t: StringName) -> Word: return S._word(main, t, &"A"))
		for i in lost.size():
			_move(main, lost[i], c[1] - Vector2(0, 20 * i))
		await _float_in(main, c[2])
		await _enter_again(main)
		await _frames(100)
		ok = _expect(main.tracker.current, c[2], what + ": room") and ok
		ok = _expect(main.player.gravity, Vector2i.ZERO, what + ": weightless") and ok
		if (c[1] == IN_B) != (c[2] == &"B"):
			ok = _expect(lost.all(func(w: Word) -> bool: return w.paused), true, what + ": paused") and ok
		await _hold([&"reload"], SHORT, tree)
		await _frames(FADE)
		ok = _expect(S._has(main, "GRAVITY IS DOWN"), false, what + ": the short restart leaves them") and ok
		await _hold([&"reload"], LONG, tree)
		await _frames(FADE + 5)
		ok = _gravity_back(main, what) and ok
		if c[2] == &"B":
			ok = _expect(_is_home(up), false, what + ": another room's other word stays") and ok
		await _restarted(main)
		ok = _gravity_back(main, what + ", restarted") and ok
		for room: StringName in [&"B", &"A", &"B"]:
			await _float_in(main, room)
			await _restarted(main)
			ok = _gravity_back(main, what + ", then to %s and restarted" % room) and ok
		main.free()
	return ok


func test_weightless_long_hold_leaves_gravity_in_hand() -> bool:
	var main := await _gravity_heart("user://lv/life_recall_hand")
	var gravity := S._word(main, &"GRAVITY", &"A")
	var down := S._word(main, &"DOWN", &"A")
	_take(main, gravity)
	_move(main, down, IN_A)
	await _float_in(main, &"B")
	await _hold([&"reload"], LONG, tree)
	await _frames(FADE)
	var ok := (_expect(main.player.carried, [gravity] as Array[Word], "in hand")
		and _expect(_is_home(down), true, "the other one is home: %s" % down.global_position))
	main.free()
	return ok


const SLOT_A := Vector2(104, 38)  # the slots' centres in the world, between two anchored words or after them
const SLOT_B := Vector2(168, 18)


## The gravity heart, with `[words] _` or `[LIFT] _ [LIFT]` in room A or B, in reach of nothing else.
func _with_slot(dir: String, room: StringName, before: Array, after: Array) -> Node:
	var centre := SLOT_A if room == &"A" else SLOT_B
	var add := func(r: Room) -> void:
		var at := centre - Vector2(8, 8) - (Vector2(128, 0) if room == &"B" else Vector2.ZERO)
		S._add_words(r, before, at - Vector2(16 * before.size(), 0), true)
		if not after.is_empty():
			S._add_words(r, after, at + Vector2(16, 0), true)
		var slot: RoomSlot = Objects.make("slot")
		slot.name = "Other"
		slot.position = at
		r.add_child(slot)
	return await _gravity_heart(dir, func(r: Room) -> void:
		if room == &"A":
			add.call(r)
		else:
			Fixture.edit_room(dir, "B", add))


func _slot_at(main: Node, at: Vector2) -> WordSlot:
	for s: WordSlot in main.tracker.words.slots():
		if s.global_position.distance_to(at) < 1.0:
			return s
	return null


## GRAVITY or DOWN in a slot that isn't its own, where it makes no live sentence: in the player's room, there from before
## they entered, or in the next one, paused. It goes home, the slot takes words again, a save and restarts keep both.
func test_weightless_long_hold_takes_gravity_out_of_other_slots() -> bool:
	var ok := true
	for c: Array in [[&"GRAVITY", &"A", &"A", false], [&"GRAVITY", &"B", &"A", false], [&"GRAVITY", &"A", &"B", false],
			[&"DOWN", &"B", &"B", false], [&"GRAVITY", &"A", &"B", true], [&"GRAVITY", &"B", &"B", true]]:
		var what := "%s in %s, player in %s, inert %s" % c
		var dir := "user://lv/life_slot"
		var main := await _with_slot(dir, c[1], [&"LIFT", &"IS"] if c[3] else [&"LIFT"], [] if c[3] else [&"LIFT"])
		var at := SLOT_A if c[1] == &"A" else SLOT_B
		var w := S._word(main, c[0], &"A")
		var slot := _slot_at(main, at)
		_move(main, w, at)
		await _float_in(main, c[2])
		await _enter_again(main)
		await _frames(100)
		ok = _expect([w.slot == slot, main.player.gravity, main.tracker.current], [true, Vector2i.ZERO, c[2]], what + ": set up") and ok
		ok = _expect(w.paused, c[1] != c[2], what + ": paused") and ok
		await _hold([&"reload"], SHORT, tree)
		await _frames(FADE)
		ok = _expect(w.slot == slot, true, what + ": the short restart leaves it") and ok
		await _hold([&"reload"], LONG, tree)
		await _frames(FADE + 5)
		ok = _gravity_back(main, what) and _expect(slot.occupant, null, what + ": slot empty") and ok
		await _restarted(main)
		ok = _gravity_back(main, what + ", restarted") and _expect(slot.occupant, null, what + ", restarted: slot empty") and ok
		var state: Dictionary = bytes_to_var(var_to_bytes(main.life.state()))
		await _float_in(main, c[1])
		var up := S._word(main, &"UP", &"A")
		_move(main, up, at)
		await _frames(5)
		ok = _expect(slot.occupant, up, what + ": the slot takes a word again") and ok
		main.free()
		var loaded := MAIN.instantiate()
		loaded.levels_dir = dir
		tree.root.add_child(loaded)
		loaded.life.apply_state(state)
		await _frames(10)
		await _restarted(loaded)
		ok = _gravity_back(loaded, what + ", resumed") and _expect(_slot_at(loaded, at).occupant, null, what + ", resumed: slot empty") and ok
		loaded.free()
	return ok


## DOWN live in LIFT IS _ or DOOR IS _, here or in the next room, GRAVITY lost: both go home, that sentence is open again.
## DOWN in its own slot isn't touched when GRAVITY alone is lost.
func test_weightless_long_hold_takes_gravity_out_of_live_sentences() -> bool:
	var ok := true
	for c: Array in [[&"LIFT", &"A", &"A"], [&"LIFT", &"B", &"A"], [&"DOOR", &"A", &"B"], [&"DOOR", &"B", &"B"]]:
		var what := "%s IS DOWN in %s, player in %s" % c
		var main := await _with_slot("user://lv/life_slot_live", c[1], [c[0], &"IS"], [])
		var down := S._word(main, &"DOWN", &"A")
		var rule := "%s IS DOWN" % c[0]
		_move(main, down, SLOT_A if c[1] == &"A" else SLOT_B)
		_move(main, S._word(main, &"GRAVITY", &"A"), IN_B if c[1] == &"A" else IN_A)
		await _float_in(main, c[2])
		await _enter_again(main)
		await _frames(100)
		await _hold([&"reload"], SHORT, tree)
		await _frames(FADE)
		ok = _expect(S._has(main, rule), true, what + ": stands after the short restart") and ok
		await _hold([&"reload"], LONG, tree)
		await _frames(FADE + 5)
		ok = _gravity_back(main, what) and _expect(S._has(main, rule), false, what + ": open again") and ok
		await _restarted(main)
		ok = _gravity_back(main, what + ", restarted") and _expect(S._has(main, rule), false, what + ", restarted: open") and ok
		main.free()
	var main := await _gravity_heart("user://lv/life_slot_own")
	var down := S._word(main, &"DOWN", &"A")
	_move(main, S._word(main, &"GRAVITY", &"A"), IN_A)
	await _float_in(main, &"B")
	var own := down.slot
	main.life.send_words_home()
	ok = _expect([own != null, down.slot == own, main.life.homing.is_homing(down)], [true, true, false], "DOWN in its own slot") and ok
	main.free()
	return ok


## GRAVITY hanging under the heart's own IS, in no slot.
func test_weightless_long_hold_takes_gravity_off_an_anchored_word() -> bool:
	var ok := true
	for room: StringName in [&"A", &"B"]:
		var main := await _gravity_heart("user://lv/life_hang")
		var gravity := S._word(main, &"GRAVITY", &"A")
		_move(main, gravity, Vector2(64, 34))
		await _float_in(main, room)
		await _enter_again(main)
		await _frames(100)
		var hangs: bool = gravity.slot == null and gravity.links[Word.UP] is FixedWord
		await _hold([&"reload"], LONG, tree)
		await _frames(FADE + 5)
		ok = _expect(hangs, true, "GRAVITY hangs under IS") and _gravity_back(main, "player in %s" % room) and ok
		main.free()
	return ok


## WATER IS GRAVITY across, IS UP under GRAVITY: one loose piece in the next room. GRAVITY goes out of its middle, and the
## two halves stay where they were, each still joined.
func test_weightless_long_hold_takes_gravity_out_of_a_loose_group() -> bool:
	var main := await _gravity_heart("user://lv/life_group_middle", func(room: Room) -> void:
		S._add_words(room, [&"WATER"], Vector2(4, 4), false)
		S._add_words(room, [&"IS"], Vector2(4, 24), false)
		S._add_words(room, [&"IS"], Vector2(100, 4), false))
	var words: WordSystem = main.tracker.words
	var gravity := S._word(main, &"GRAVITY", &"A")
	var loose_is: Array = words.tiles().filter(func(t: Node2D) -> bool: return t is Word and t.text == &"IS")
	var rest: Array = [S._word(main, &"WATER", &"A"), loose_is[0], loose_is[1], S._word(main, &"UP", &"A")]
	await _float_in(main, &"A")
	_move(main, S._word(main, &"UP", &"B"), Vector2(140, 40))  # B's own word hangs, solid, where the piece goes
	var places := [Vector2(136, 14), Vector2(152, 14), Vector2(168, 30), Vector2(184, 30)]
	for i in 4:
		_move(main, rest[i], places[i])
	_move(main, gravity, Vector2(168, 14))
	words.snap_now()
	await _frames(100)
	var joined: int = words.group_of(gravity).size()
	var where := func() -> Array: return rest.map(func(w: Word) -> Vector2: return w.global_position.round())
	var before: Array = where.call()
	await _hold([&"reload"], LONG, tree)
	await _frames(FADE + 5)
	var ok := (_expect(joined, 5, "one piece") and _gravity_back(main, "GRAVITY out of the group")
		and _expect(where.call(), before, "its neighbours stay")
		and _expect([words.group_of(rest[0]).size(), words.group_of(rest[3]).size()], [2, 2], "two halves"))
	main.free()
	return ok


## The two swapped: each in the other's slot.
func test_swapped_gravity_words_go_home() -> bool:
	var main := await _gravity_heart("user://lv/life_slot_swap")
	var gravity := S._word(main, &"GRAVITY", &"A")
	var down := S._word(main, &"DOWN", &"A")
	_move(main, gravity, IN_A)
	_move(main, down, Homing.home_centre(gravity))
	_move(main, gravity, Homing.home_centre(down))
	await _float_in(main, &"B")
	var set_up: bool = gravity.slot != null and down.slot != null and main.player.gravity == Vector2i.ZERO
	await _hold([&"reload"], LONG, tree)
	await _frames(FADE + 5)
	var ok := _expect(set_up, true, "swapped") and _gravity_back(main, "swapped")
	main.free()
	return ok


## With gravity standing by another sentence, GRAVITY stays in a slot where it does nothing.
func test_long_hold_under_gravity_leaves_slots() -> bool:
	var ok := true
	for room: StringName in [&"A", &"B"]:
		var main := await _gravity_heart("user://lv/life_slot_heavy", func(r: Room) -> void:
			S._add_words(r, [&"GRAVITY", &"IS", &"DOWN"], Vector2(40, 30), true)
			S._add_words(r, [&"LIFT"], SLOT_A - Vector2(24, 8), true)
			var slot: RoomSlot = Objects.make("slot")
			slot.name = "Other"
			slot.position = SLOT_A - Vector2(8, 8)
			r.add_child(slot))
		var gravity := S._word(main, &"GRAVITY", &"A")
		_move(main, gravity, SLOT_A)
		await _float_in(main, room)
		await _enter_again(main)
		await _frames(100)
		var set_up: bool = gravity.slot != null and main.player.gravity == Vector2i.DOWN
		await _hold([&"reload"], LONG, tree)
		await _frames(FADE)
		ok = _expect([set_up, gravity.slot != null, _is_home(gravity)], [true, true, false], "player in %s: GRAVITY stays" % room) and ok
		main.free()
	return ok


## With net gravity DOWN the long hold is this room's only, even with the heart's own words lost.
func test_long_hold_under_gravity_stays_in_the_room() -> bool:
	var main := await _gravity_heart("user://lv/life_recall_not", func(room: Room) -> void:
		S._add_words(room, [&"GRAVITY", &"IS", &"DOWN"], Vector2(40, 30), true))
	var gravity := S._word(main, &"GRAVITY", &"A")
	await _float_in(main, &"B")
	_move(main, gravity, Vector2(110, FLOOR - 8))
	await _frames(70)
	await _hold([&"reload"], LONG, tree)
	await _frames(FADE)
	var ok := (_expect(main.tracker.current, &"B", "in B")
		and _expect(_is_home(gravity), false, "GRAVITY IS DOWN stands: GRAVITY stays"))
	main.free()
	return ok


func _let_go(main: Node, at: Vector2) -> void:
	var piece: Array[Word] = main.player.carried
	main.player.carried = [] as Array[Word]
	main.tracker.words.release(piece, at, Vector2.ZERO)


## Any other net gravity recalls as none does. [direction, player's room, where GRAVITY IS <direction> is]: hanging in A's bare slot as
## the room is entered, lying in B, or in hand, where it makes no rule and stays until the player lets go of it.
func test_long_hold_under_any_other_gravity_recalls() -> bool:
	var ok := true
	for dir: StringName in [&"UP", &"LEFT", &"RIGHT"]:
		for c: Array in [[&"A", "slot"], [&"B", "slot"], [&"A", "loose"], [&"B", "loose"], [&"A", "hand"], [&"A", "let go"]]:
			if c[1] in ["slot", "loose"] and c[0] == (&"B" if dir == &"LEFT" else &"A" if dir == &"RIGHT" else &""):
				continue  # they would fall into the other room, which ends the hold
			var what := "GRAVITY IS %s, %s, player in %s" % [dir, c[1], c[0]]
			var main := await _gravity_heart("user://lv/life_recall_any", func(room: Room) -> void:
				for n in room.get_children():
					if n is RoomWord and n.text == &"UP":
						n.free()
				S._add_words(room, [&"IS"], Vector2(4, 4), false)
				S._add_words(room, [dir], Vector2(100, FLOOR - 16), false)
				var slot: RoomSlot = Objects.make("slot")
				slot.name = "Niche"
				slot.position = Vector2(76, 30)
				room.add_child(slot))
			var gravity := S._word(main, &"GRAVITY", &"A")
			var loose_is: Word = main.tracker.words.tiles().filter(func(t: Node2D) -> bool: return t is Word and t.text == &"IS")[0]
			var piece: Array[Word] = [gravity, loose_is, S._word(main, dir, &"A")]
			var at := Vector2(136, 14) if c[1] == "loose" else Vector2(84, 38)
			for i in 3:
				_move(main, piece[i], at + Vector2(16 * i, 0))
			main.tracker.words.snap_now()
			await _frames(5)
			if c[1] in ["hand", "let go"]:
				_take(main, gravity)
			main.player.respawn(Vector2(150 if c[0] == &"B" else 20, 40))
			await _frames(3)
			await _enter_again(main)
			if c[1] == "let go":
				_let_go(main, Vector2(90, 30))
			await _frames(100)
			if c[1] in ["slot", "loose"]:
				ok = _expect(main.player.gravity, Vector2i(RuleTable.DIRS[dir]), what + ": before") and ok
			if c[1] == "slot":
				await _hold([&"reload"], SHORT, tree)
				await _frames(FADE)
				ok = _expect(main.player.gravity, Vector2i(RuleTable.DIRS[dir]), what + ": the short restart leaves it") and ok
			await _hold([&"reload"], LONG, tree)
			await _frames(FADE + 5)
			if c[1] == "hand":
				ok = _expect([gravity.carried, main.player.gravity], [true, Vector2i.ZERO], what + ": stays in hand") and ok
			else:
				ok = _gravity_back(main, what) and _expect(main.player.gravity, Vector2i.DOWN, what + ": after") and ok
				await _restarted(main)
				ok = _gravity_back(main, what + ", restarted") and ok
			main.free()
	return ok


## Two sentences that cancel out are no gravity either.
func test_cancelled_gravity_recalls_too() -> bool:
	var main := await _gravity_heart("user://lv/life_recall_zero", func(room: Room) -> void:
		S._add_words(room, [&"GRAVITY", &"IS", &"UP"], Vector2(40, 30), true)
		S._add_words(room, [&"GRAVITY", &"IS", &"DOWN"], Vector2(40, 46), true))
	var down := S._word(main, &"DOWN", &"A")
	_move(main, down, IN_A)
	await _float_in(main, &"B")
	var zero: bool = main.player.gravity == Vector2i.ZERO
	await _hold([&"reload"], LONG, tree)
	await _frames(FADE)
	var ok := _expect(zero, true, "weightless") and _expect(_is_home(down), true, "home")
	main.free()
	return ok


## Saved in B while the words fade and after; the resumed game has them home, also after a restart.
func test_recalled_gravity_survives_a_save() -> bool:
	var ok := true
	for wait: int in [3, 30]:
		var main := await _gravity_heart("user://lv/life_recall_save")
		_move(main, S._word(main, &"GRAVITY", &"A"), IN_A)
		_move(main, S._word(main, &"DOWN", &"A"), IN_A - Vector2(0, 20))
		await _float_in(main, &"B")
		main.life.send_words_home()
		await _frames(wait)
		var state: Dictionary = bytes_to_var(var_to_bytes(main.life.state()))
		main.free()
		var loaded := MAIN.instantiate()
		loaded.levels_dir = "user://lv/life_recall_save"
		tree.root.add_child(loaded)
		loaded.life.apply_state(state)
		await _frames(10)
		ok = _gravity_back(loaded, "saved after %d ticks" % wait) and ok
		await _restarted(loaded)
		ok = _gravity_back(loaded, "saved after %d ticks, restarted" % wait) and ok
		loaded.free()
	return ok


## Carried into B, thrown there and left behind: B's restart would hand it back, A's long hold gets it home, for good.
func test_gravity_carried_in_and_left_behind() -> bool:
	var main := await _gravity_heart("user://lv/life_recall_left")
	var gravity := S._word(main, &"GRAVITY", &"A")
	_take(main, gravity)
	await _float_in(main, &"B")
	main.player.carried = [] as Array[Word]
	main.tracker.words.release([gravity] as Array[Word], IN_B, Vector2.ZERO)
	await _float_in(main, &"A")
	await _hold([&"reload"], LONG, tree)
	await _frames(FADE)
	var ok := _gravity_back(main, "from A")
	await _float_in(main, &"B")
	await _restarted(main)
	ok = _gravity_back(main, "back in B, restarted") and _expect(main.player.carried.is_empty(), true, "hands empty") and ok
	main.free()
	return ok


## Carried into B and let go there: the restart hands GRAVITY back, but it was loose as the hold began, so it goes home.
## The word it came in with stays in hand, and a later restart doesn't give GRAVITY back.
func test_gravity_let_go_in_the_room_it_was_carried_into() -> bool:
	var ok := true
	for with_is: bool in [false, true]:
		var main := await _gravity_heart("user://lv/life_recall_thrown", func(room: Room) -> void:
			S._add_words(room, [&"IS"], Vector2(20, FLOOR - 16), false))
		var what := "with IS" if with_is else "alone"
		var gravity := S._word(main, &"GRAVITY", &"A")
		var is_word := S._word(main, &"IS", &"A")
		if with_is:
			_move(main, gravity, IN_A)
			_move(main, is_word, IN_A + Vector2(16, 0))
			await _frames(3)
		_take(main, gravity)
		var piece: Array[Word] = main.player.carried.duplicate()
		ok = _expect(piece.size(), 2 if with_is else 1, what + ": piece") and ok
		await _float_in(main, &"B")
		main.player.carried = [] as Array[Word]
		main.tracker.words.release(piece, IN_B, Vector2.ZERO)
		await _frames(3)
		await _hold([&"reload"], SHORT, tree)
		await _frames(3)
		ok = _expect(gravity.carried, true, what + ": the short restart hands it back") and ok
		main.player.carried = [] as Array[Word]
		main.tracker.words.release(piece, IN_B, Vector2.ZERO)
		await _frames(3)
		await _hold([&"reload"], LONG, tree)
		await _frames(FADE)
		ok = _gravity_back(main, what) and ok
		ok = _expect(main.player.carried, ([is_word] if with_is else []) as Array[Word], what + ": in hand") and ok
		await _restarted(main)
		ok = _gravity_back(main, what + ", restarted") and ok
		ok = _expect(main.player.carried, ([is_word] if with_is else []) as Array[Word], what + ", restarted: in hand") and ok
		main.free()
	return ok


# --- no jump ------------------------------------------------------------------------------------

const ONE_HOME := Vector2(76, 34)  # centres: 1's slot after A's JUMP IS, and the slot after B's COYOTE IS
const COYOTE_SLOT := Vector2(176, 28)


## A main where JUMP's only number is the loose 1 in its slot after JUMP IS, in A. B has COYOTE IS _. Gravity is anchored.
func _jump_heart(dir: String, edit_a := Callable()) -> Node:
	Fixture.write_valid(dir, 3, H)
	var slot_at := func(room: Room, at: Vector2) -> void:
		var slot: RoomSlot = Objects.make("slot")
		slot.name = "Slot%d" % at.x
		slot.position = at
		room.add_child(slot)
	Fixture.edit_room(dir, "A", func(room: Room) -> void:
		room.get_node("Word").anchored = true
		S._add_words(room, [&"GRAVITY", &"IS", &"DOWN"], Vector2(80, 4), true)
		S._add_words(room, [&"JUMP", &"IS"], Vector2(36, 26), true)
		S._add_words(room, [&"1"], Vector2(68, 26), false)
		S._add_words(room, [&"UP"], Vector2(100, FLOOR - 16), false)
		slot_at.call(room, Vector2(68, 26))
		if edit_a.is_valid():
			edit_a.call(room))
	Fixture.edit_room(dir, "B", func(room: Room) -> void:
		room.get_node("Word").free()
		S._add_words(room, [&"COYOTE", &"IS"], Vector2(8, 20), true)
		slot_at.call(room, Vector2(40, 20)))
	var main := MAIN.instantiate()
	main.levels_dir = dir
	tree.root.add_child(main)
	await _frames(10)
	return main


func _stand_in(main: Node, room: StringName) -> void:
	main.player.respawn(Vector2(184 if room == &"B" else 8, FLOOR))
	await _frames(80)


func _one(main: Node) -> Word:
	return S._word(main, &"1", &"A")


func _charges(main: Node) -> int:
	return main.player.rules.button(&"JUMP").charges


## [where 1 is, the player's room]: in the other room's COYOTE sentence, or loose, from this room and the next.
func test_jumpless_long_hold_recalls_the_number_from_any_room() -> bool:
	var ok := true
	for c: Array in [[COYOTE_SLOT, &"A"], [COYOTE_SLOT, &"B"], [Vector2(150, FLOOR - 8), &"A"], [Vector2(60, FLOOR - 8), &"B"]]:
		var what := "1 at %s, player in %s" % c
		var main := await _jump_heart("user://lv/life_jump")
		var one := _one(main)
		ok = _expect(_charges(main), 1, what + ": at the start") and ok
		var up := S._word(main, &"UP", &"A")
		_move(main, up, Vector2(50, FLOOR - 8))
		_move(main, one, c[0])
		await _stand_in(main, c[1])
		await _enter_again(main)
		ok = _expect([_charges(main), main.tracker.current], [0, c[1]], what + ": no jump, room") and ok
		ok = _expect(S._has(main, "COYOTE IS 1"), c[0] == COYOTE_SLOT, what + ": COYOTE") and ok
		await _hold([&"reload"], SHORT, tree)
		await _frames(FADE)
		ok = _expect(_charges(main), 0, what + ": the short restart leaves it") and ok
		await _hold([&"reload"], LONG, tree)
		await _frames(FADE + 5)
		ok = _expect([_is_home(one), _charges(main), S._has(main, "COYOTE IS 1")], [true, 1, false], what + ": home, jump, COYOTE") and ok
		if c[1] == &"B":
			ok = _expect(_is_home(up), false, what + ": another room's other word stays") and ok
		var state: Dictionary = bytes_to_var(var_to_bytes(main.life.state()))
		for room: StringName in [c[1], &"B", &"A"]:
			await _stand_in(main, room)
			await _restarted(main)
			ok = _expect([_is_home(one), _charges(main)], [true, 1], what + ", restarted in %s" % room) and ok
		main.free()
		var loaded := MAIN.instantiate()
		loaded.levels_dir = "user://lv/life_jump"
		tree.root.add_child(loaded)
		loaded.life.apply_state(state)
		await _frames(10)
		await _restarted(loaded)
		ok = _expect([_is_home(_one(loaded)), _charges(loaded)], [true, 1], what + ", resumed") and ok
		loaded.free()
	return ok


## In hand as the hold begins it stays; let go before, it goes, though the restart hands it back.
func test_jumpless_long_hold_and_the_number_in_hand() -> bool:
	var ok := true
	for let_go: bool in [false, true]:
		var main := await _jump_heart("user://lv/life_jump_hand")
		var one := _one(main)
		_take(main, one)
		await _stand_in(main, &"B")
		if let_go:
			main.player.carried = [] as Array[Word]
			main.tracker.words.release([one] as Array[Word], Vector2(150, FLOOR - 8), Vector2.ZERO)
			await _frames(20)
		await _hold([&"reload"], LONG, tree)
		await _frames(FADE + 5)
		ok = _expect([one.carried, _charges(main)], [not let_go, 1 if let_go else 0], "let go %s: in hand, jump" % let_go) and ok
		main.free()
	return ok


## JUMP has another number: 1 stays in COYOTE, from both rooms. Also when a DOWN takes the height away, for 1 wouldn't give it back.
func test_long_hold_with_a_jump_leaves_the_number() -> bool:
	var ok := true
	for down: bool in [false, true]:
		for room: StringName in [&"A", &"B"]:
			var main := await _jump_heart("user://lv/life_jump_has", func(r: Room) -> void:
				S._add_words(r, [&"2"], Vector2(20, FLOOR - 16), false)
				if down:
					S._add_words(r, [&"JUMP", &"IS", &"DOWN"], Vector2(80, 26), true))
			_move(main, _one(main), COYOTE_SLOT)
			await _frames(5)
			var two := S._word(main, &"2", &"A")
			_move(main, two, ONE_HOME)
			await _stand_in(main, room)
			await _enter_again(main)
			await _hold([&"reload"], LONG, tree)
			await _frames(FADE + 5)
			var what := "DOWN %s, player in %s: " % [down, room]
			ok = _expect([_charges(main), S._has(main, "JUMP IS DOWN")], [2, down], what + "JUMP") and ok
			ok = _expect([S._has(main, "COYOTE IS 1"), two.slot != null], [true, true], what + "1 and 2 stay") and ok
			main.free()
	return ok


## DOWN live and no number: 1 comes home, the jump goes down as before it was taken. At home already, nothing moves.
func test_jumpless_long_hold_with_down_live() -> bool:
	var ok := true
	for away: bool in [true, false]:
		var main := await _jump_heart("user://lv/life_jump_down", func(r: Room) -> void:
			S._add_words(r, [&"JUMP", &"IS", &"DOWN"], Vector2(80, 26), true))
		var one := _one(main)
		if away:
			_move(main, one, COYOTE_SLOT)
		await _stand_in(main, &"B")
		await _hold([&"reload"], LONG - 1, tree)
		var fading: bool = main.life.homing.is_homing(one)
		await _frames(FADE + 5)
		ok = _expect([fading, _is_home(one), _charges(main), main.player.rules.button(&"JUMP").direction], [away, true, 1, Vector2.DOWN], "away %s" % away) and ok
		main.free()
	return ok


## Another word in 1's slot is pushed out beside it, and can be taken from the floor.
func test_jumpless_long_hold_with_the_slot_taken() -> bool:
	var main := await _jump_heart("user://lv/life_jump_taken")
	var up := S._word(main, &"UP", &"A")
	_move(main, _one(main), COYOTE_SLOT)
	await _frames(5)
	_move(main, up, ONE_HOME)
	await _stand_in(main, &"B")
	var ok := _expect([up.slot != null, _charges(main)], [true, 0], "UP in the slot, no jump")
	await _hold([&"reload"], LONG, tree)
	await _frames(FADE + 5)
	ok = _expect([_is_home(_one(main)), _charges(main), up.slot], [true, 1, null], "1 has its slot back") and ok
	await _stand_in(main, &"A")
	ok = _expect(up.global_position.y > FLOOR - 12, true, "UP fell to the floor: %s" % up.global_position) and ok
	main.free()
	return ok


## Weightless and without a jump: both sentences get their words back at once.
func test_weightless_and_jumpless_long_hold() -> bool:
	var ok := true
	for room: StringName in [&"A", &"B"]:
		var main := await _gravity_heart("user://lv/life_jump_float", func(r: Room) -> void:
			S._add_words(r, [&"JUMP", &"IS"], Vector2(36, 34), true)
			S._add_words(r, [&"1"], Vector2(68, 34), false)
			var slot: RoomSlot = Objects.make("slot")
			slot.name = "One"
			slot.position = Vector2(68, 34)
			r.add_child(slot))
		var had := _charges(main)
		_move(main, S._word(main, &"GRAVITY", &"A"), IN_A)
		_move(main, _one(main), IN_B)
		await _float_in(main, room)
		await _enter_again(main)
		await _frames(100)
		ok = _expect([had, _charges(main), main.player.gravity], [1, 0, Vector2i.ZERO], "%s: both lost" % room) and ok
		await _hold([&"reload"], LONG, tree)
		await _frames(FADE + 5)
		ok = _gravity_back(main, String(room)) and _expect(_charges(main), 1, "%s: jump" % room) and ok
		main.free()
	return ok


const DOOR_SLOT := Vector2(168, 12)  # centres of B's two slots, after its DOOR IS and LIFT IS
const LIFT_SLOT := Vector2(184, 44)


## A main where LIFT is 0: a loose UP in its slot after LIFT IS and an anchored LIFT IS DOWN, in A. B has DOOR IS _ and LIFT IS _, or two of `b`.
func _lift_heart(dir: String, edit_a := Callable(), b: Array = [&"DOOR", &"LIFT"]) -> Node:
	Fixture.write_valid(dir, 3, H)
	var slot_at := func(room: Room, at: Vector2) -> void:
		var slot: RoomSlot = Objects.make("slot")
		slot.name = "Slot%d" % at.x
		slot.position = at
		room.add_child(slot)
	Fixture.edit_room(dir, "A", func(room: Room) -> void:
		room.get_node("Word").anchored = true
		room.get_node("Word").position = Vector2(4, 24)
		S._add_words(room, [&"GRAVITY", &"IS", &"DOWN"], Vector2(76, 4), true)
		S._add_words(room, [&"LIFT", &"IS", &"DOWN"], Vector2(4, 4), true)
		S._add_words(room, [&"LIFT", &"IS"], Vector2(76, 26), true)
		S._add_words(room, [&"UP"], Vector2(108, 26), false)
		S._add_words(room, [&"DOWN"], Vector2(100, FLOOR - 16), false)
		slot_at.call(room, Vector2(108, 26))
		if edit_a.is_valid():
			edit_a.call(room))
	Fixture.edit_room(dir, "B", func(room: Room) -> void:
		room.get_node("Word").free()
		S._add_words(room, [b[0], &"IS"], Vector2(0, 4), true)
		S._add_words(room, [b[1], &"IS"], Vector2(16, 36), true)
		slot_at.call(room, Vector2(16 * 2, 4))
		slot_at.call(room, Vector2(48, 36)))
	var main := MAIN.instantiate()
	main.levels_dir = dir
	tree.root.add_child(main)
	await _frames(10)
	return main


func _lift_sum(main: Node) -> int:
	return -ObjectRules.build(main.tracker.words.rules).lift_dir.y


## [UP is at, DOWN is at, the player's room]. LIFT is negative or 0 in all: what goes home raises it.
func test_long_hold_raises_a_low_lift() -> bool:
	var ok := true
	var floor_b := Vector2(150, FLOOR - 8)
	for c: Array in [[DOOR_SLOT, null, &"A"], [DOOR_SLOT, null, &"B"], [floor_b, null, &"A"], [LIFT_SLOT, null, &"A"], [LIFT_SLOT, null, &"B"],
			[null, LIFT_SLOT, &"A"], [null, LIFT_SLOT, &"B"], [floor_b, LIFT_SLOT, &"B"], [DOOR_SLOT, LIFT_SLOT, &"A"]]:
		var what := "UP at %s, DOWN at %s, player in %s" % c
		var main := await _lift_heart("user://lv/life_lift")
		var up := S._word(main, &"UP", &"A")
		var down := S._word(main, &"DOWN", &"A")
		if c[0] != null:
			_move(main, up, c[0])
		if c[1] != null:
			_move(main, down, c[1])
		await _stand_in(main, c[2])
		await _enter_again(main)
		ok = _expect([_lift_sum(main) <= 0, main.tracker.current], [true, c[2]], what + ": LIFT low, room") and ok
		ok = _expect(_is_home(up) and _is_home(down), false, what + ": away") and ok
		await _hold([&"reload"], SHORT, tree)
		await _frames(FADE)
		ok = _expect(_is_home(up) and _is_home(down), false, what + ": the short restart leaves them") and ok
		await _hold([&"reload"], LONG, tree)
		await _frames(FADE + 5)
		var home := func() -> Array: return [_is_home(up), _is_home(down), _lift_sum(main)]
		ok = _expect(home.call(), [true, true, 0], what + ": home") and ok
		await _restarted(main)
		ok = _expect(home.call(), [true, true, 0], what + ", restarted") and ok
		main.free()
	return ok


## What doesn't hold LIFT down stays in the other room: a LIFT's own DOWN and any other, loose or in a DOOR slot. In another LIFT slot
## LIFT's own DOWN goes home too, though it weighs as much there.
## With LIFT above 0 everything there stays.
func test_long_hold_takes_only_what_holds_the_lift_down() -> bool:
	var ok := true
	for c: Array in [[LIFT_SLOT, true, false], [Vector2(150, FLOOR - 8), true, false], [DOOR_SLOT, true, false], [DOOR_SLOT, false, false],
			[LIFT_SLOT, false, true], [DOOR_SLOT, false, true]]:
		var what := "DOWN at %s, its home a LIFT slot %s, LIFT high %s" % c
		var main := await _lift_heart("user://lv/life_lift_not", func(r: Room) -> void:
			if c[1]:
				for n in r.get_children():
					if n is RoomWord and n.text == &"DOWN" and not n.anchored:
						n.position = Vector2(36, 42)
				S._add_words(r, [&"LIFT", &"IS"], Vector2(4, 42), true)
				var slot: RoomSlot = Objects.make("slot")
				slot.name = "Down"
				slot.position = Vector2(36, 42)
				r.add_child(slot)
			if c[2]:
				S._add_words(r, [&"LIFT", &"IS", &"UP", &"LIFT", &"IS", &"UP"], Vector2(4, 42), true))
		var down: Word
		for t in main.tracker.words.tiles():
			if t is Word and t.text == &"DOWN":
				down = t
		_move(main, down, c[0])
		await _stand_in(main, &"A")
		await _enter_again(main)
		ok = _expect(_lift_sum(main) > 0, c[2], what + ": LIFT") and ok
		await _hold([&"reload"], LONG, tree)
		await _frames(FADE + 5)
		ok = _expect(_is_home(down), c[0] == LIFT_SLOT and not c[2], what + ": home") and ok
		main.free()
	return ok


## Two UPs, each in the other's LIFT slot: one hold sends both home, a second changes nothing.
func test_swapped_lift_ups_go_home() -> bool:
	var ok := true
	for room: StringName in [&"A", &"B"]:
		var main := await _lift_heart("user://lv/life_lift_swap", func(r: Room) -> void:
			S._add_words(r, [&"LIFT", &"IS", &"DOWN", &"LIFT", &"IS", &"DOWN"], Vector2(4, 42), true)
			Fixture.edit_room("user://lv/life_lift_swap", "B", func(b: Room) -> void: S._add_words(b, [&"UP"], Vector2(48, 36), false)))
		var ups: Array = main.tracker.words.tiles().filter(func(t: Node2D) -> bool: return t is Word and t.text == &"UP")
		var homes: Array = ups.map(func(w: Word) -> Vector2: return Homing.home_centre(w))
		_move(main, ups[0], Vector2(150, 20))
		_move(main, ups[1], homes[0])
		_move(main, ups[0], homes[1])
		await _stand_in(main, room)
		await _enter_again(main)
		var set_up: bool = ups.all(func(w: Word) -> bool: return w.slot != null and not _is_home(w))
		ok = _expect([set_up, _lift_sum(main)], [true, -1], "player in %s: swapped" % room) and ok
		for i in 2:
			await _hold([&"reload"], LONG, tree)
			await _frames(FADE + 5)
			ok = _expect([ups.map(_is_home), _lift_sum(main)], [[true, true], -1], "player in %s, hold %d" % [room, i + 1]) and ok
		main.free()
	return ok


## Saved in B while the words fade and after: UP out of a JUMP sentence, the DOWN it takes along, and the 1 that JUMP misses.
func test_recalled_lift_and_jump_words_survive_a_save() -> bool:
	var ok := true
	for wait: int in [3, 30]:
		var dir := "user://lv/life_lift_save"
		var main := await _lift_heart(dir, func(r: Room) -> void:
			S._add_words(r, [&"JUMP", &"IS"], Vector2(24, 42), true)
			S._add_words(r, [&"1"], Vector2(56, 42), false)
			var slot: RoomSlot = Objects.make("slot")
			slot.name = "Jump"
			slot.position = Vector2(56, 42)
			r.add_child(slot), [&"JUMP", &"JUMP"])
		var lost: Array[Word] = [S._word(main, &"UP", &"A"), S._word(main, &"DOWN", &"A"), S._word(main, &"1", &"A")]
		_move(main, lost[0], DOOR_SLOT)
		_move(main, lost[1], LIFT_SLOT)
		_move(main, lost[2], Vector2(88, FLOOR - 8))
		await _stand_in(main, &"B")
		await _enter_again(main)
		ok = _expect([_charges(main), _lift_sum(main), lost.any(_is_home)], [0, -1, false], "lost") and ok
		main.life.send_words_home()
		await _frames(wait)
		var state: Dictionary = bytes_to_var(var_to_bytes(main.life.state()))
		main.free()
		var loaded := MAIN.instantiate()
		loaded.levels_dir = dir
		tree.root.add_child(loaded)
		loaded.life.apply_state(state)
		await _frames(10)
		for what: String in ["loaded", "restarted"]:
			var home: Array = [&"UP", &"DOWN", &"1"].map(func(t: StringName) -> bool: return _is_home(S._word(loaded, t, &"A")))
			ok = _expect([home, _charges(loaded), _lift_sum(loaded)], [[true, true, true], 1, 0], "saved after %d ticks, %s" % [wait, what]) and ok
			await _restarted(loaded)
		loaded.free()
	return ok


## With two DOWNs to choose from, the one goes along whose home is no slot, so no other sentence changes.
func test_the_down_that_leaves_jump_is_one_no_slot_waits_for() -> bool:
	var ok := true
	for slotted_first: bool in [false, true]:
		var main := await _lift_heart("user://lv/life_jump_choice", func(r: Room) -> void:
			S._add_words(r, [&"JUMP", &"IS"], Vector2(24, 42), true)
			var extra: RoomWord = Objects.make("word")
			extra.name = "Extra"
			extra.text = &"DOWN"
			extra.position = Vector2(56, 22)
			r.add_child(extra)
			if slotted_first:
				r.move_child(extra, 0)
			for y: int in [22, 42]:
				var slot: RoomSlot = Objects.make("slot")
				slot.name = "Slot%d" % y
				slot.position = Vector2(56, y)
				r.add_child(slot), [&"JUMP", &"JUMP"])
		var downs: Array = main.tracker.words.tiles().filter(func(t: Node2D) -> bool: return t is Word and t.text == &"DOWN")
		var up := S._word(main, &"UP", &"A")
		_move(main, downs[0], DOOR_SLOT)
		_move(main, downs[1], LIFT_SLOT)
		_move(main, up, Vector2(64, 50))
		await _stand_in(main, &"A")
		await _enter_again(main)
		var slotted: Word = downs.filter(func(w: Word) -> bool: return w.home_pos == Vector2i(56, 22))[0]
		ok = _expect(main.player.rules.button(&"JUMP").direction, Vector2.DOWN, "slotted first %s: UP and two DOWNs" % slotted_first) and ok
		await _hold([&"reload"], LONG, tree)
		await _frames(FADE + 5)
		ok = _expect([_is_home(up), downs.map(_is_home)], [true, downs.map(func(w: Word) -> bool: return w != slotted)], "slotted first %s: home" % slotted_first) and ok
		main.free()
	return ok


func test_low_lift_and_the_up_in_hand() -> bool:
	var ok := true
	for let_go: bool in [false, true]:
		var main := await _lift_heart("user://lv/life_lift_hand")
		var up := S._word(main, &"UP", &"A")
		_take(main, up)
		await _stand_in(main, &"B")
		if let_go:
			main.player.carried = [] as Array[Word]
			main.tracker.words.release([up] as Array[Word], Vector2(150, FLOOR - 8), Vector2.ZERO)
			await _frames(20)
		await _hold([&"reload"], LONG, tree)
		await _frames(FADE + 5)
		ok = _expect([up.carried, _is_home(up)], [not let_go, let_go], "let go %s: in hand, home" % let_go) and ok
		main.free()
	return ok


## [UPs, DOWNs in JUMP slots, JUMP's direction before and after]. The first UP's home is a LIFT slot and LIFT is low: it goes home and
## takes one DOWN along, so the jump goes no lower than before. Without a DOWN it goes alone.
func test_an_up_out_of_jump_takes_a_down_along() -> bool:
	var ok := true
	var none := Vector2.ZERO
	for c: Array in [[1, 1, none, none], [1, 0, Vector2.UP, none], [2, 1, Vector2.UP, Vector2.UP], [1, 2, Vector2.DOWN, Vector2.DOWN]]:
		for room: StringName in [&"A", &"B"]:
			var what := "%d UP, %d DOWN, player in %s" % [c[0], c[1], room]
			var main := await _lift_heart("user://lv/life_jump_pair", func(r: Room) -> void:
				S._add_words(r, [&"UP" if c[0] == 2 else &"DOWN"], Vector2(80, FLOOR - 16), false)
				S._add_words(r, [&"JUMP", &"IS"], Vector2(24, 42), true)
				var slot: RoomSlot = Objects.make("slot")
				slot.name = "Jump"
				slot.position = Vector2(56, 42)
				r.add_child(slot), [&"JUMP", &"JUMP"])
			var stand: Array[Word] = []
			for text: StringName in [&"UP", &"DOWN"]:
				var those: Array = main.tracker.words.tiles().filter(func(t: Node2D) -> bool: return t is Word and t.text == text)
				those.sort_custom(func(a: Word, b: Word) -> bool: return a.home_pos.y < b.home_pos.y)  # the LIFT slot's UP first
				stand.append_array(those.slice(0, c[0] if text == &"UP" else c[1]))
			var free: Array = main.tracker.words.slots().filter(func(s: WordSlot) -> bool: return s.global_position != Vector2(116, 34))  # all but UP's home
			ok = _expect(stand[0].home_pos.y < FLOOR - 16, true, what + ": the LIFT's UP is among them") and ok
			var up := stand[0]
			for i in stand.size():
				_move(main, stand[i], free[i].global_position)
			await _stand_in(main, room)
			await _enter_again(main)
			var dir := func() -> Vector2: return main.player.rules.button(&"JUMP").direction
			ok = _expect([dir.call(), _lift_sum(main)], [c[2], -1], what + ": before") and ok
			await _hold([&"reload"], LONG, tree)
			await _frames(FADE + 5)
			ok = _expect([dir.call(), _is_home(up)], [c[3], true], what + ": after") and ok
			var left := stand.filter(func(w: Word) -> bool: return w.slot in free).size()
			ok = _expect(left, stand.size() - 1 - mini(c[1], 1), what + ": the others stay") and ok
			await _restarted(main)
			ok = _expect(dir.call(), c[3], what + ", restarted") and ok
			main.free()
	return ok


## Weightless, without a jump and LIFT low at once, gravity's own DOWN standing in the LIFT slot that is UP's home: everything goes home in one hold.
func test_all_recalls_at_once() -> bool:
	var ok := true
	for room: StringName in [&"A", &"B"]:
		var main := await _gravity_heart("user://lv/life_all", func(r: Room) -> void:
			S._add_words(r, [&"JUMP", &"IS"], Vector2(36, 34), true)
			S._add_words(r, [&"1"], Vector2(68, 34), false)
			S._add_words(r, [&"LIFT", &"IS"], SLOT_A - Vector2(40, 8) + Vector2(0, 12), true)
			for n in r.get_children():
				if n is RoomWord and n.text == &"UP":
					n.position = SLOT_A - Vector2(8, 8) + Vector2(0, 12)
			for at: Vector2 in [Vector2(68, 34), SLOT_A - Vector2(8, 8) + Vector2(0, 12)]:
				var slot: RoomSlot = Objects.make("slot")
				slot.name = "More%d" % at.x
				slot.position = at
				r.add_child(slot))
		var down := S._word(main, &"DOWN", &"A")
		_move(main, S._word(main, &"UP", &"A"), IN_B + Vector2(-20, 20))
		_move(main, down, SLOT_A + Vector2(0, 12))
		_move(main, _one(main), IN_B)
		await _float_in(main, room)
		await _enter_again(main)
		await _frames(100)
		ok = _expect([S._has(main, "LIFT IS DOWN"), _charges(main), main.player.gravity], [true, 0, Vector2i.ZERO], "%s: all lost" % room) and ok
		await _hold([&"reload"], LONG, tree)
		await _frames(FADE + 5)
		ok = _gravity_back(main, String(room)) and _expect([_charges(main), S._has(main, "LIFT IS DOWN"), S._has(main, "LIFT IS UP")], [1, false, true], "%s: jump, LIFT" % room) and ok
		main.free()
	return ok


## As in zero G: a death in the hold doesn't stop it, moving over an edge does.
func test_death_or_leaving_in_a_jumpless_hold() -> bool:
	var ok := true
	for leave: bool in [false, true]:
		var main := await _jump_heart("user://lv/life_jump_death")
		var one := _one(main)
		_move(main, one, COYOTE_SLOT)
		await _stand_in(main, &"A")
		Input.action_press("reload")
		await _frames(60)
		if leave:
			main.player.teleport(Vector2(184, FLOOR - 8))
		else:
			main.life.die()
		await _frames(LONG - 60 + 2 * FADE)
		Input.action_release("reload")
		ok = _expect([_is_home(one), main.tracker.current], [not leave, &"B" if leave else &"A"], "leave %s: 1 home, room" % leave) and ok
		main.free()
	return ok


# --- arriving in a room ---------------------------------------------------------------------

const UPPER := Vector2(56, FLOOR - 8)  # the player's centre at the upper room's entrance


## B lies over A's left half, with a hole x 20..43 between them and its entrance on the floor beside it.
## Returns the main and the centres at which `reload` restarted the player.
func _stacked(dir: String) -> Array:
	Fixture.write_valid(dir, 3, H)
	var data: WorldData = load(dir + "/world.tres")
	data.grid_size = Vector2i(2, 2)
	ResourceSaver.save(data, dir + "/world.tres")
	Fixture.edit_room(dir, "A", func(room: Room) -> void:
		room.screens = Rect2i(0, 1, 2, 1)
		room.get_node("Word").anchored = true
		room.get_node("Word").position = Vector2(100, 30)  # not under the hole
		S._add_words(room, [&"GRAVITY", &"IS", &"DOWN"], Vector2(80, 4), true))
	Fixture.edit_room(dir, "B", func(room: Room) -> void:
		room.screens = Rect2i(0, 0, 1, 1)
		room.get_node("Word").anchored = true)
	var png := Fixture.room_png(dir, "B")
	var img := Image.load_from_file(png)
	img.fill_rect(Rect2i(20, FLOOR, 24, 4), Color(0, 0, 0, 0))
	img.save_png(png)
	var main := MAIN.instantiate()
	main.levels_dir = dir
	tree.root.add_child(main)
	await _frames(10)
	var at := []
	main.player.respawned.connect(func() -> void: at.append(main.player.position))
	return [main, at]


## A jump out of A shows the player to B for a moment. Wherever the hold ends in it, the restart is A's.
func test_peeking_over_an_edge_is_not_arriving() -> bool:
	var ok := true
	var peeks := 0
	for before: int in range(8, 32, 2):  # ticks `reload` is held before the jump
		var s := await _stacked("user://lv/life_peek")
		var main: Node = s[0]
		var seen := {}
		main.player.teleport(Vector2(32, H + FLOOR - 8))
		await _frames(5)
		Input.action_press("reload")
		await _frames(before)
		main.player.velocity = Vector2(0, -520)
		for i in 60:
			await tree.physics_frame
			seen[main.tracker.current] = true
			peeks += 1 if i + before in [30, 31] and main.tracker.current == &"B" else 0
		Input.action_release("reload")
		var at: Array = s[1]
		ok = _expect([at.size(), main.tracker.current], [1, &"A"], "held %d ticks before: restarts, room" % before) and ok
		ok = _expect(at.all(func(p: Vector2) -> bool: return p.y > H), true, "held %d ticks before: restarted at %s" % [before, at]) and ok
		main.free()
	return _expect(peeks > 0, true, "some holds end in B") and ok


## Falling in, the hold waits for the ground and goes on without a new press.
func test_hold_waits_for_the_ground() -> bool:
	var s := await _stacked("user://lv/life_ground")
	var main: Node = s[0]
	Input.action_press("reload")
	await _frames(20)
	for i in 30:
		main.player.teleport(Vector2(46, 40))  # in the air
		main.player.velocity = Vector2.ZERO
		await tree.physics_frame
	var early: Array = s[1].duplicate()
	main.player.teleport(Vector2(56, FLOOR - 12))
	await _frames(20)
	Input.action_release("reload")
	var ok := (_expect(early, [], "nothing in the air") and _expect(s[1].size(), 1, "one restart after landing")
		and _expect(main.player.position.distance_to(UPPER) < 2.0, true, "in B: %s" % main.player.position))
	main.free()
	return ok


## With nothing to stand on, being there for `arrive_time` is arriving: weightless, or falling without end.
func test_floating_arrives_after_a_while() -> bool:
	var s := await _stacked("user://lv/life_float")
	var main: Node = s[0]
	Input.action_press("reload")
	var ticks := 0
	while s[1].is_empty() and ticks < 200:
		main.player.teleport(Vector2(46, 40))
		main.player.velocity = Vector2.ZERO
		await tree.physics_frame
		ticks += 1
	Input.action_release("reload")
	var ok := _expect(ticks > 90 and ticks <= 125, true, "1.5 s and the hold: %d ticks" % ticks)
	main.free()
	return ok


func test_swimming_is_arriving() -> bool:
	var s := await _stacked("user://lv/life_swim")
	var main: Node = s[0]
	main.world.fill_rect(Rect2i(1, 10, 62, 50), &"water")
	main.world.fill_rect(Rect2i(20, 60, 24, 4), &"rock")
	main.player.teleport(Vector2(32, 35))
	Input.action_press("reload")
	await _frames(36)
	Input.action_release("reload")
	var ok := _expect(s[1].size(), 1, "restarted")
	main.free()
	return ok


## A blink takes the player off the ground of one room into the air of the next.
func test_the_last_rooms_ground_does_not_count() -> bool:
	var s := await _stacked("user://lv/life_blink")
	var main: Node = s[0]
	main.player.teleport(Vector2(32, H + FLOOR - 8))
	await _frames(5)
	Input.action_press("reload")
	await _frames(29)
	main.player.teleport(Vector2(32, 30))
	await _frames(6)
	Input.action_release("reload")
	var ok := _expect(main.tracker.current, &"B", "in B's air") and _expect(s[1], [], "no restart")
	main.free()
	return ok


## Carried up through the hole on a lift: the hold goes on over the edge as if there were none.
func test_a_lift_over_the_edge_counts_at_once() -> bool:
	var s := await _stacked("user://lv/life_ride")
	var main: Node = s[0]
	var lift := Objects.add_slider(main.tracker.objects, &"LIFT", Rect2i(22, 110, 20, 4), RoomObject.Axis.V, false, Vector2i(-76, 0), &"A")
	main.player.teleport(Vector2(32, 102))
	await _frames(10)
	main.tracker.objects.apply(T.table(["GRAVITY IS DOWN", "LIFT IS UP"]))
	var ticks := 0
	while main.player.position.y > 92.0 and ticks < 200:
		await tree.physics_frame
		ticks += 1
	Input.action_press("reload")
	var before := main.tracker.current as StringName
	await _frames(33)
	Input.action_release("reload")
	var ok := (_expect(before, &"A", "pressed in A, the lift at %s" % lift.rect) and _expect(s[1].size(), 1, "restarted in the usual time")
		and _expect(s[1].size() == 1 and s[1][0].y < H, true, "in B: %s" % [s[1]]))
	main.free()
	return ok


func test_walking_over_an_edge_does_not_delay_the_restart() -> bool:
	var main := _start("user://lv/life_walk")
	await _frames(5)
	main.player.teleport(Vector2(110, FLOOR - 8))
	await _frames(5)
	var at := []
	main.player.respawned.connect(func() -> void: at.append(main.player.position))
	Input.action_press("move_right")
	await _hold([&"reload"], 32, tree)
	Input.action_release("move_right")
	var ok := _expect(at.size() == 1 and at[0].x > A.end.x, true, "restarted in B after 0.5 s: %s" % [at])
	main.free()
	return ok


## The first room, and the one a save resumes in, count at once, also in the air.
func test_starting_in_a_room_is_arriving() -> bool:
	var ok := true
	for resume: bool in [false, true]:
		var main := _start("user://lv/life_start")
		var at := []
		if resume:
			await _frames(5)
			main.player.teleport(Vector2(184, FLOOR - 8))
			await _frames(5)
			var state: Dictionary = main.life.state()
			main.free()
			main = MAIN.instantiate()
			main.levels_dir = "user://lv/life_start"
			tree.root.add_child(main)
			main.life.apply_state(state)
		main.player.respawned.connect(func() -> void: at.append(main.player.position))
		Input.action_press("reload")
		for i in 33:
			main.player.teleport(Vector2(170 if resume else 60, 30))
			await tree.physics_frame
		Input.action_release("reload")
		ok = _expect(at.size(), 1, "resumed" if resume else "started") and ok
		main.free()
	return ok


## A word thrown straight down under the feet is a floor for a moment, in the air of the upper room.
func test_a_word_thrown_down_in_a_peek_is_not_arriving() -> bool:
	var ok := true
	var met := 0
	for before: int in [10, 14, 18]:  # ticks `reload` is held before the jump
		for throw_at: int in range(2, 20, 3):  # ticks into B
			var s := await _stacked("user://lv/life_throw")
			var main: Node = s[0]
			var w := Objects.add_word(main.tracker.words, &"UP", Vector2(90, H + 40), &"A")
			main.player.teleport(Vector2(32, H + FLOOR - 8))
			_take(main, w)
			s[1].clear()
			await _frames(5)
			Input.action_press("reload")
			await _frames(before)
			main.player.velocity = Vector2(0, -540)
			var in_b := 0
			for i in 60:
				await tree.physics_frame
				if main.tracker.current == &"B":
					in_b += 1
					met += int(s[1].is_empty() and w.is_inside_tree() and main.player.position.distance_to(w.global_position) < 16.0)
					if in_b == throw_at:
						Input.action_press("move_down")
						Input.action_press("grab")
			for a: String in ["reload", "move_down", "grab"]:
				Input.action_release(a)
			ok = _expect(s[1].all(func(p: Vector2) -> bool: return p.y > H), true, "held %d before, thrown at %d: %s" % [before, throw_at, s[1]]) and ok
			main.free()
	return _expect(met > 0, true, "the player met the word in B") and ok


## Thrown down, a word can bounce back and rise under the player for a quarter of a second, over the edge as well.
func test_riding_a_flying_word_is_not_arriving() -> bool:
	var ok := true
	var ridden := 0
	for before: int in range(8, 26, 3):
		var s := await _stacked("user://lv/life_word_ride")
		var main: Node = s[0]
		var w := Objects.add_word(main.tracker.words, &"UP", Vector2(24, H + FLOOR - 16), &"A")
		main.player.teleport(Vector2(32, H + FLOOR - 24))
		await _frames(10)
		Input.action_press("reload")
		await _frames(before)
		w.linear_velocity = Vector2(0, -540)
		main.player.velocity = Vector2(0, -540)
		for i in 60:
			await tree.physics_frame
			ridden += 1 if main.tracker.current == &"B" and main.player.is_on_floor() and s[1].is_empty() else 0
		Input.action_release("reload")
		ok = _expect(s[1].all(func(p: Vector2) -> bool: return p.y > H), true, "held %d before: %s" % [before, s[1]]) and ok
		main.free()
	return _expect(ridden > 10, true, "on the word in B for %d ticks" % ridden) and ok


## Neither a wall brushed nor a ceiling bumped in the upper room is a place to stay.
func test_brushing_a_wall_or_ceiling_is_not_arriving() -> bool:
	var ok := true
	for what: String in ["wall", "ceiling"]:
		var s := await _stacked("user://lv/life_brush")
		var main: Node = s[0]
		main.world.fill_rect(Rect2i(36, 20, 4, 40) if what == "wall" else Rect2i(20, 36, 24, 4), &"rock")
		main.player.teleport(Vector2(32, H + FLOOR - 8))
		await _frames(5)
		Input.action_press("reload")
		await _frames(12)
		main.player.velocity = Vector2(0, -540)
		var brushed := 0
		for i in 60:
			if i == 8 and what == "wall":
				Input.action_press("move_right")
			elif i in range(10, 22) and what == "ceiling":
				main.player.velocity = Vector2(0, -100)  # pressed against it
			await tree.physics_frame
			if main.tracker.current == &"B":
				brushed += 1 if ((&"WALL" in main.player.touching()) if what == "wall" else main.player.is_on_ceiling()) else 0
		Input.action_release("reload")
		Input.action_release("move_right")
		ok = _expect(brushed > 0, true, what + " touched in B") and ok
		ok = _expect(s[1].size() == 1 and s[1][0].y > H, true, "%s: restarted at %s" % [what, s[1]]) and ok
		main.free()
	return ok


func test_climbing_over_an_edge_does_not_delay_the_restart() -> bool:
	var s := await _stacked("user://lv/life_climb")
	var main: Node = s[0]
	main.world.fill_rect(Rect2i(36, 20, 4, H + 20), &"rock")  # a wall through the hole
	main.player.set_rules(T.table(["GRAVITY IS DOWN", "DASH IS 1", "DASH IS CLIMB"]))
	main.player.teleport(Vector2(32, H + 30))
	await tree.physics_frame
	Input.action_press("dash")
	Input.action_press("move_up")
	for i in 60:
		if main.player.position.y > H + 12:
			await tree.physics_frame
	var from: StringName = main.tracker.current
	await _hold([&"reload"], 32, tree)
	Input.action_release("dash")
	Input.action_release("move_up")
	var ok := _expect(from, &"A", "pressed in A") and _expect(s[1].size() == 1 and s[1][0].y < H, true, "restarted in B after 0.5 s: %s" % [s[1]])
	main.free()
	return ok


## Never touching anything, back and forth between the rooms: the time in the air adds up.
func test_the_air_of_several_rooms_adds_up() -> bool:
	var s := await _stacked("user://lv/life_juggle")
	var main: Node = s[0]
	var ticks := 0
	while s[1].is_empty() and ticks < 600:
		if ticks == 45:  # in B
			Input.action_press("reload")
		main.player.teleport(Vector2(46, 40 if ticks / 40 % 2 else H + 30))
		main.player.velocity = Vector2.ZERO
		await tree.physics_frame
		ticks += 1
	Input.action_release("reload")
	var ok := _expect(s[1].size(), 1, "restarted")
	main.free()
	return ok


## Peeks from the ground don't add up, not even when the player is off it again at once.
func test_peeks_do_not_add_up() -> bool:
	var s := await _stacked("user://lv/life_peeks")
	var main: Node = s[0]
	main.player.teleport(Vector2(32, H + FLOOR - 8))
	await _frames(5)
	Input.action_press("reload")
	await _frames(16)  # and some 8 more before the first crossing
	var peeks := 0
	var was := &"A"
	for i in 400:
		if main.player.is_on_floor() and main.player.velocity.y >= 0.0:
			main.player.velocity = Vector2(0, -540)
		await tree.physics_frame
		peeks += 1 if main.tracker.current == &"B" and was == &"A" else 0
		was = main.tracker.current
	Input.action_release("reload")
	var ok := _expect(peeks > 7, true, "%d peeks" % peeks) and _expect(s[1], [], "no restart")
	main.free()
	return ok


## Resting on a word or a crate that lies in the upper room is arriving, as on its floor.
func test_landing_on_a_word_or_crate_is_arriving() -> bool:
	var ok := true
	for what: String in ["word", "crate"]:
		var s := await _stacked("user://lv/life_onto")
		var main: Node = s[0]
		if what == "word":
			Objects.add_word(main.tracker.words, &"UP", Vector2(46, FLOOR - 16), &"B")
		else:
			Objects.add_crate(main.tracker.objects, Rect2i(46, FLOOR - 16, 16, 16), &"wood", &"B")
		main.player.teleport(Vector2(54, FLOOR - 30))
		await _hold([&"reload"], 50, tree)
		ok = _expect(s[1].size() == 1 and s[1][0].y < H, true, "%s: %s" % [what, s[1]]) and ok
		main.free()
	return ok
