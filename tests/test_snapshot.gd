extends RefCounted
# Entry snapshots and restart: the room the player is in returns to its state at entry.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/level_fixture.gd")
const T := preload("res://tests/world_fixture.gd")
const MAIN := preload("res://game/main.tscn")

## Fixture screens are 64 x H: A is x 0..127, B is x 128..191; the floor is rows H-4.. and A's entrance
## is at feet (8, H-4), B's at (184, H-4).
const H := 64
const FLOOR := H - 4
const A := Rect2i(0, 0, 128, H)
const CRATE := Rect2i(60, FLOOR - 16, 16, 16)

var tree: SceneTree


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func _frames(n: int) -> void:
	for i in n:
		await tree.physics_frame


## Fixture world with GRAVITY IS DOWN anchored in A and A's loose word pinned; `edit_a` / `edit_b` add
## more to rooms A and B.
func _start(dir: String, edit_a := Callable(), edit_b := Callable()) -> Node:
	return _start_in(tree, dir, edit_a, edit_b)


static func _start_in(in_tree: SceneTree, dir: String, edit_a := Callable(), edit_b := Callable()) -> Node:
	Fixture.write_valid(dir, 3, H)
	Fixture.edit_room(dir, "A", func(room: Room) -> void:
		room.get_node("Word").anchored = true
		_add_words(room, [&"GRAVITY", &"IS", &"DOWN"], Vector2(80, 4), true)
		if edit_a.is_valid():
			edit_a.call(room))
	if edit_b.is_valid():
		Fixture.edit_room(dir, "B", edit_b)
	var main := MAIN.instantiate()
	main.levels_dir = dir
	in_tree.root.add_child(main)
	return main


## Words left to right from `at` (room-local top-left), anchored or loose.
static func _add_words(room: Room, texts: Array, at: Vector2, anchored: bool) -> void:
	for text: StringName in texts:
		var word: RoomWord = Objects.make("word")
		word.name = "%s_%d_%d" % [text, at.x, at.y]
		word.text = text
		word.anchored = anchored
		word.position = at
		room.add_child(word)
		at.x += 16.0


static func _add_crate(room: Room) -> void:
	var crate: RoomCrate = Objects.make("crate")
	crate.name = "Crate"
	crate.size = CRATE.size
	crate.position = Vector2(CRATE.position)
	room.add_child(crate)


static func _word(main: Node, text: StringName, room: StringName) -> Word:
	for t in main.tracker.words.tiles():
		if t is Word and t.text == text and t.home_room == room:
			return t
	return null


static func _has(main: Node, rule: String) -> bool:
	return main.tracker.words.rules.describe().has(rule)


## Presses `actions` for `n` physics frames.
func _hold(actions: Array, n: int) -> void:
	for a in actions:
		Input.action_press(a)
	await _frames(n)
	for a in actions:
		Input.action_release(a)


func test_round_trip_room_identical() -> bool:
	var main := _start("user://lv/snap_round")
	var at_entry := []  # a lambda captures locals by value
	main.tracker.room_entered.connect(func(_id: StringName, _at: Vector2) -> void: at_entry.append(main.world.get_cells(A)))
	await _frames(2)
	main.world.fill_rect(Rect2i(20, 20, 60, 30), &"water")
	await _frames(30)
	var flooded: PackedByteArray = main.world.get_cells(A)
	main.life.restart()
	var entry: PackedByteArray = at_entry[0] if at_entry.size() == 1 else PackedByteArray()
	var ok := (_expect(entry.size(), A.get_area() * 8, "entry captured")
		and _expect(flooded != entry, true, "flooded differs")
		and _expect(main.world.get_cells(A) == entry, true, "cells identical to entry")
		and _expect(main.player.position, Vector2(8, FLOOR - 8), "player at the entrance"))
	main.free()
	return ok


func test_restart_returns_words() -> bool:
	var main := _start("user://lv/snap_words", func(room: Room) -> void:
		_add_words(room, [&"LIFT", &"IS"], Vector2(40, 20), true)
		_add_words(room, [&"UP"], Vector2(72, 20), false)
		_add_words(room, [&"DOOR", &"IS"], Vector2(40, 40), true)
		var slot: RoomSlot = Objects.make("slot")
		slot.name = "Slot"
		slot.position = Vector2(72, 40)
		room.add_child(slot))
	await _frames(5)
	var up := _word(main, &"UP", &"A")
	var centre := up.global_position
	var before := _has(main, "LIFT IS UP")
	main.tracker.words.unlink_all(up)
	up.teleport(Vector2(80, 44))  # into the slot after DOOR IS
	await _frames(10)
	var moved := _has(main, "DOOR IS UP") and not _has(main, "LIFT IS UP") and up.slot != null
	main.life.restart()
	var at_once := _has(main, "LIFT IS UP") and not _has(main, "DOOR IS UP")
	await _frames(10)
	var ok := (_expect(before, true, "LIFT IS UP at entry") and _expect(moved, true, "moved to DOOR IS UP")
		and _expect(at_once, true, "the room's rules right after the restart, before a tick")
		and _expect(up.global_position.distance_to(centre) < 1.5, true, "back at %s, is %s" % [centre, up.global_position])
		and _expect(_has(main, "LIFT IS UP"), true, "LIFT IS UP re-formed")
		and _expect(_has(main, "DOOR IS UP"), false, "DOOR IS UP gone")
		and _expect(up.slot, null, "out of the slot"))
	main.free()
	return ok


## Picks up loose LIFT IS UP in A, walks into B with it and sets it down; returns [main, piece] or [] when
## a step failed.
func _carry_into_b(dir: String) -> Array:
	var main := _start(dir, func(room: Room) -> void:
		_add_words(room, [&"LIFT", &"IS", &"UP"], Vector2(30, FLOOR - 16), false))
	await _frames(5)
	var player: Player = main.player
	var piece := [_word(main, &"LIFT", &"A"), _word(main, &"IS", &"A"), _word(main, &"UP", &"A")]
	player.teleport(Vector2(50, FLOOR - 20))  # onto the words
	await _frames(15)
	await _hold([&"grab"], 2)
	await _frames(2)
	var held := player.carried.size()
	player.teleport(Vector2(170, FLOOR - 8))  # into B, carrying
	await _frames(15)
	var entered: StringName = main.tracker.current
	await _hold([&"move_down", &"grab"], 2)  # set it down
	await _frames(20)
	var dropped: bool = player.carried.is_empty() and piece[0].is_inside_tree()
	if _expect(held, 3, "picked up the piece") and _expect(entered, &"B", "entered B") and _expect(dropped, true, "dropped"):
		return [main, piece]
	main.free()
	return []


func test_restart_returns_carried_piece() -> bool:
	var s := await _carry_into_b("user://lv/snap_carried")
	if s.is_empty():
		return false
	var main: Node = s[0]
	var piece: Array = s[1]
	var player: Player = main.player
	main.life.restart()
	var ok := (_expect(player.carried.size(), 3, "carried again")
		and _expect(piece.all(func(w: Word) -> bool: return w in player.carried and w.carried and not w.is_inside_tree()), true, "the same words in hand")
		and _expect(piece[0].links[Word.RIGHT], piece[1], "LIFT -> IS")
		and _expect(piece[1].links[Word.RIGHT], piece[2], "IS -> UP"))
	await _frames(5)  # draws and ticks with the piece in hand
	main.free()
	return ok


## IS is mid-homing since: LIFT and UP no longer touch, so the hands take the first of them in the
## piece (the one grabbed) and the other is set down by the respawn point.
func test_restart_carried_piece_missing_middle() -> bool:
	var s := await _carry_into_b("user://lv/snap_carried_gap")
	if s.is_empty():
		return false
	var main: Node = s[0]
	var piece: Array = s[1]
	var player: Player = main.player
	main.tracker.words.unlink_all(piece[1])
	piece[1].teleport(Vector2(60, 20))  # thrown back into A
	main.life.homing.send_home(piece[1])
	main.life.restart()
	var in_hand: bool = player.carried.size() == 1 and (player.carried[0] == piece[0] or player.carried[0] == piece[2])
	var other: Word = piece[2] if in_hand and player.carried[0] == piece[0] else piece[0]
	var ok := (_expect(in_hand, true, "one of LIFT and UP in hand: %s" % [player.carried])
		and _expect(other.is_inside_tree() and not other.carried, true, "the other set down")
		and _expect(other.flight > 0.0, true, "no ground while it falls")
		and _expect(other.global_position.distance_to(Vector2(184, FLOOR - 24)) < 34.0, true, "by the respawn point: %s" % other.global_position)
		and _expect(piece[1].global_position, Vector2(60, 20), "IS left where it is"))
	await _frames(5)
	main.free()
	return ok


## Restart at once after stepping into B still holding the piece, grabbed by its last word, just inside
## B's left edge: setting it down there would put LIFT and IS in A, but held words count as in the room.
func test_restart_while_holding_at_edge() -> bool:
	var main := _start("user://lv/snap_edge", func(room: Room) -> void:
		_add_words(room, [&"LIFT", &"IS", &"UP"], Vector2(30, FLOOR - 16), false))
	await _frames(5)
	var player: Player = main.player
	var piece := [_word(main, &"LIFT", &"A"), _word(main, &"IS", &"A"), _word(main, &"UP", &"A")]
	player.teleport(Vector2(74, FLOOR - 20))  # onto UP
	await _frames(15)
	await _hold([&"grab"], 2)
	await _frames(2)
	var first: Word = player.carried[0] if not player.carried.is_empty() else null
	player.teleport(Vector2(132, FLOOR - 8))  # just inside B
	await _frames(3)
	var entered: StringName = main.tracker.current
	main.life.restart()
	var ok := (_expect(first, piece[2], "grabbed by UP") and _expect(entered, &"B", "entered B")
		and _expect(player.carried.size(), 3, "all three in hand")
		and _expect(piece.all(func(w: Word) -> bool: return w in player.carried and not w.is_inside_tree()), true, "the piece in hand")
		and _expect(piece[0].links[Word.RIGHT], piece[1], "LIFT -> IS")
		and _expect(piece[1].links[Word.RIGHT], piece[2], "IS -> UP"))
	await _frames(5)
	main.free()
	return ok


func test_restart_keeps_remote_switch() -> bool:
	var main := _start("user://lv/snap_remote", func(room: Room) -> void:
		_add_words(room, [&"LIFT", &"IS"], Vector2(40, 26), true)
		_add_words(room, [&"UP"], Vector2(72, 26), false))
	await _frames(5)
	var player: Player = main.player
	var up := _word(main, &"UP", &"A")
	var home := Homing.home_centre(up)
	var at_start := _has(main, "LIFT IS UP")
	player.teleport(Vector2(80, FLOOR - 8))  # under UP
	await _frames(3)
	await _hold([&"grab"], 2)
	await _frames(2)
	var took := player.carried == [up] and not _has(main, "LIFT IS UP")
	player.teleport(Vector2(184, FLOOR - 8))  # into B, carrying UP
	await _frames(10)
	main.world.fill_rect(Rect2i(132, FLOOR - 6, 30, 6), &"lava")
	var piece := player.carried
	player.carried = []
	main.tracker.words.release(piece, Vector2(146, FLOOR - 10), Vector2.ZERO)
	await _frames(60)
	var homed := up.global_position.distance_to(home) < 3.0 and _has(main, "LIFT IS UP")
	main.life.restart()
	await _frames(10)
	var ok := (_expect(at_start, true, "LIFT IS UP at start") and _expect(took, true, "UP taken")
		and _expect(homed, true, "UP homed to A") and _expect(main.tracker.current, &"B", "in B")
		and _expect(up.global_position.distance_to(home) < 3.0, true, "UP still home: %s" % up.global_position)
		and _expect(_has(main, "LIFT IS UP"), true, "rule stays")
		and _expect(player.carried.is_empty(), true, "hands empty"))
	main.free()
	return ok


func test_restart_fetches_crate_from_neighbour() -> bool:
	var main := _start("user://lv/snap_crate_far", _add_crate)
	await _frames(5)
	var crate: Crate = main.tracker.objects.crates()[0]
	crate.teleport(Vector2(160, FLOOR - 8))  # shoved into B
	await _frames(80)  # past the grace: frozen there
	var frozen := crate.paused
	main.life.restart()
	var back := crate.rect()
	await _frames(5)
	var ok := (_expect(frozen, true, "frozen in B") and _expect(back, CRATE, "back at its entry rect")
		and _expect(main.tracker.objects.crates(), [crate] as Array[Crate], "same crate")
		and _expect(crate.paused, false, "running again") and _expect(crate.rect(), CRATE, "resting"))
	main.free()
	return ok


func test_restart_recreates_dissolved_crate() -> bool:
	var main := _start("user://lv/snap_crate_gone", _add_crate)
	await _frames(5)
	var objects: ObjectSystem = main.tracker.objects
	objects.apply(T.table(["GRAVITY IS DOWN", "CRATE IS WATER"]))
	await _frames(2)
	var gone := objects.crates().is_empty()
	objects.apply(main.tracker.words.rules)
	main.life.restart()
	var ok := _expect(gone, true, "dissolved") and _expect(objects.crates().size(), 1, "re-created")
	if ok:
		var crate: Crate = objects.crates()[0]
		ok = _expect(crate.rect(), CRATE, "at its entry rect") and _expect(crate.matter, &"wood", "matter")
	main.life.restart()  # the snapshot holds the new crate now: no second copy
	ok = ok and _expect(objects.crates().size(), 1, "one crate after a second restart")
	main.free()
	return ok


func test_restart_keeps_rules_from_other_rooms() -> bool:
	var main := _start("user://lv/snap_other_rules", func(room: Room) -> void:
		_add_words(room, [&"LIFT", &"IS"], Vector2(40, 20), true)
		_add_words(room, [&"UP"], Vector2(72, 20), false),
		func(room: Room) -> void:
			room.get_node("Word").anchored = true  # B's own UP stays put
			_add_words(room, [&"DOOR", &"IS"], Vector2(4, 30), true)
			_add_words(room, [&"DOWN"], Vector2(4, 48), false))
	await _frames(5)
	var words: WordSystem = main.tracker.words
	var down := _word(main, &"DOWN", &"B")
	var up := _word(main, &"UP", &"A")
	words.unlink_all(down)
	down.teleport(Vector2(128 + 36 + 8, 38))  # after B's DOOR IS: a change in another room
	words.unlink_all(up)
	up.teleport(Vector2(100, FLOOR - 8))  # and A's sentence broken
	await _frames(10)
	var changed := _has(main, "DOOR IS DOWN") and not _has(main, "LIFT IS UP")
	main.life.restart()
	await _frames(10)
	var ok := (_expect(changed, true, "both changed") and _expect(_has(main, "LIFT IS UP"), true, "A's rule back")
		and _expect(_has(main, "DOOR IS DOWN"), true, "B's rule kept"))
	main.free()
	return ok


func test_hold_restart() -> bool:
	var main := _start("user://lv/snap_hold")
	await _frames(2)
	var cell := Vector2i(34, 24)
	main.world.fill_rect(Rect2i(30, 20, 8, 8), &"rock")
	await _hold([&"reload"], 6)  # a tap
	await _frames(5)
	var tapped: StringName = main.world.get_material_at(cell)
	await _hold([&"reload"], 33)  # 0.55 s
	var held: StringName = main.world.get_material_at(cell)
	var ok := _expect(tapped, &"rock", "a tap doesn't restart") and _expect(held, &"air", "a hold restarts")
	main.free()
	return ok


## A word recorded in the entry room comes back even if it crossed the border during the visit.
func test_restore_recalls_entry_word_crossed_border() -> bool:
	var main := _start("user://lv/snap_border", func(room: Room) -> void:
		_add_words(room, [&"UP"], Vector2(60, FLOOR - 16), false))
	await _frames(5)
	var up := _word(main, &"UP", &"A")
	var centre := up.global_position
	var snap: RoomSnapshot = main.life.snapshot
	RoomSnapshot.put(main.tracker.words, up, Vector2(170, 30))  # into room B
	var crossed: bool = not snap.rect.has_point(Vector2i(up.global_position.floor()))
	snap.restore(main.world, main.tracker.words, main.tracker.objects, main.player, main.life.homing)
	var ok := (_expect(crossed, true, "moved into B")
		and _expect(up.is_inside_tree(), true, "word in the tree")
		and _expect(up.global_position.distance_to(centre) < 3.0, true, "back at %s, is %s" % [centre, up.global_position])
		and _expect(snap.rect.has_point(Vector2i(up.global_position.floor())), true, "back in A"))
	main.free()
	return ok


## A homing word from another room is not recorded in this room's snapshot, so restore leaves it alone.
func test_restore_leaves_homing_word_from_other_room_alone() -> bool:
	var main := _start("user://lv/snap_other_homing")
	await _frames(5)
	var bword := _word(main, &"UP", &"B")
	var home := Homing.home_centre(bword)
	main.life.homing.send_home(bword)
	var homing_now: bool = main.life.homing.is_homing(bword)
	var snap := RoomSnapshot.capture(main.world, main.life.map, &"A", main.tracker.words, main.tracker.objects,
		main.player.carried, Vector2(8, FLOOR - 8), main.life.homing)
	var recorded := snap.words.has(bword)
	await _frames(20)  # the fade finishes and B's word is placed at its home
	RoomSnapshot.put(main.tracker.words, bword, Vector2(160, FLOOR - 24))  # moved away in B
	var moved := bword.global_position
	snap.restore(main.world, main.tracker.words, main.tracker.objects, main.player, main.life.homing)
	var ok := (_expect(homing_now, true, "B's word is homing at capture")
		and _expect(recorded, false, "B's homing word not recorded in A")
		and _expect(bword.global_position.distance_to(moved) < 0.5, true,
			"B's word untouched at %s, is %s" % [moved, bword.global_position])
		and _expect(bword.global_position.distance_to(home) > 8.0, true, "not sent home"))
	main.free()
	return ok
