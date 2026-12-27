extends RefCounted
# Room map and the room pause: only the room the player is in simulates.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/level_fixture.gd")
const MAIN := preload("res://game/main.tscn")
const CheckLevels := preload("res://tools/check_levels.gd")
const MATERIAL_SET := preload("res://game/materials/material_set.tres")

var tree: SceneTree


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func _frames(n: int) -> void:
	for i in n:
		await tree.physics_frame


## Fixture world (A: screens x 0..1, B: x 2) with `screen_h` tall screens; A's loose word is pinned
## and GRAVITY IS DOWN is anchored in A. `edit` may change room A further.
func _start(dir: String, screen_h := 32, edit := Callable()) -> Node:
	Fixture.write_valid(dir, 3, screen_h)
	Fixture.edit_room(dir, "A", func(room: Room) -> void:
		room.get_node("Word").anchored = true
		var x := 80.0
		for text: StringName in [&"GRAVITY", &"IS", &"DOWN"]:
			var word: RoomWord = Objects.make("word")
			word.name = String(text)
			word.text = text
			word.anchored = true
			word.position = Vector2(x, 4)
			room.add_child(word)
			x += 16.0
		if edit.is_valid():
			edit.call(room))
	var main := MAIN.instantiate()
	main.levels_dir = dir
	tree.root.add_child(main)
	return main


func _map(dir: String) -> RoomMap:
	Fixture.write_valid(dir)
	var result := LevelLoader.load_levels(dir, CheckLevels.material_names(MATERIAL_SET))
	return RoomMap.build(result.world, result.rooms)


func test_room_map() -> bool:
	var map := _map("user://lv/tracker_map")
	return (_expect(map.ids(), [&"A", &"B"] as Array[StringName], "ids")
		and _expect(map.rect(&"A"), Rect2i(0, 0, 128, 32), "rect A")
		and _expect(map.rect(&"B"), Rect2i(128, 0, 64, 32), "rect B")
		and _expect(map.world_rect(), Rect2i(0, 0, 192, 32), "world rect")
		and _expect(map.room_at(Vector2(10, 10)), &"A", "in A")
		and _expect(map.room_at(Vector2(127.5, 10)), &"A", "A's last column")
		and _expect(map.room_at(Vector2(128, 10)), &"B", "in B")
		and _expect(map.room_at(Vector2(192, 10)), &"", "right of B")
		and _expect(map.room_at(Vector2(10, -1)), &"", "above A")
		and _expect(map.neighbours(&"A"), [&"B"] as Array[StringName], "neighbours A")
		and _expect(map.neighbours(&"B"), [&"A"] as Array[StringName], "neighbours B")
		and _expect(map.entrances(&"A"), [Vector2(8, 28)] as Array[Vector2], "entrances A")
		and _expect(map.entrances(&"B"), [Vector2(128 + 56, 28)] as Array[Vector2], "entrances B"))


func test_enter_sets_active_cells() -> bool:
	var main := _start("user://lv/tracker_enter", 48)  # room to walk under the words
	var entered: Array[StringName] = []
	main.tracker.room_entered.connect(func(id: StringName, _at: Vector2) -> void: entered.append(id))
	await _frames(2)
	var ok := _expect(main.world.active_cells, Rect2i(0, 0, 128, 48), "active cells in A")
	Input.action_press("move_right")
	await _frames(70)
	Input.action_release("move_right")
	ok = (ok and _expect(entered, [&"A", &"B"] as Array[StringName], "entered")
		and _expect(main.tracker.current, &"B", "current")
		and _expect(main.world.active_cells, Rect2i(128, 0, 64, 48), "active cells in B")
		and _expect(main.tracker.objects.current_room, &"B", "objects room")
		and _expect(main.tracker.objects.room_rect, Rect2i(128, 0, 64, 48), "objects room rect")
		and _expect(main.tracker.homing.room_rect, Rect2i(128, 0, 64, 48), "homing room"))
	main.free()
	return ok


func test_other_room_paused() -> bool:
	var main := _start("user://lv/tracker_pause")
	var sand := Rect2i(150, 4, 6, 6)
	await _frames(2)  # the tracker has set the active rect
	main.world.fill_rect(sand, &"sand")
	await _frames(40)
	var in_a := _count(main.world, sand)
	main.player.teleport(Vector2(175, 20))  # beside the sand
	await _frames(40)
	var in_b := _count(main.world, sand)
	main.free()
	return _expect(in_a, 36, "sand still in B while the player is in A") and _expect(in_b < 36, true, "sand moved in B: %d" % in_b)


func _count(world: PixelWorld, rect: Rect2i) -> int:
	var n := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if world.get_material_at(Vector2i(x, y)) == &"sand":
				n += 1
	return n


## A crate in A high above a tall floor, shoved right so it crosses into B.
func _crate_shot(room: Room) -> void:
	var crate: RoomCrate = Objects.make("crate")
	crate.name = "Crate"
	crate.size = Vector2i(16, 16)
	crate.position = Vector2(100, 20)
	room.add_child(crate)


## Runs until the crate's centre passes x 128 (cells); returns the crate.
func _until_crossed(main: Node) -> Crate:
	var crate: Crate = main.tracker.objects.crates()[0]
	crate.linear_velocity = Vector2(60, 0)
	for i in 120:
		await tree.physics_frame
		if crate.global_position.x >= 128.0:
			break
	return crate


func test_body_grace_then_freeze() -> bool:
	var main := _start("user://lv/tracker_grace", 3000, _crate_shot)
	await _frames(2)
	var crate: Crate = await _until_crossed(main)
	var ok := _expect(crate.global_position.x >= 128.0, true, "crate crossed")
	var y := crate.global_position.y
	var moved := 0
	for i in 54:  # 0.9 s
		await tree.physics_frame
		if crate.global_position.y > y:
			moved += 1
		y = crate.global_position.y
	ok = ok and _expect(moved, 54, "frames the crate kept falling in grace")
	await _frames(20)  # grace over
	y = crate.global_position.y
	await _frames(60)
	ok = ok and _expect(crate.global_position.y, y, "frozen y") and _expect(crate.paused, true, "paused")
	main.free()
	return ok


func test_body_crossing_back_keeps_going() -> bool:
	var main := _start("user://lv/tracker_back", 3000, _crate_shot)
	await _frames(2)
	var crate: Crate = await _until_crossed(main)
	await _frames(12)
	crate.linear_velocity.x = -300.0  # back into A
	await _frames(40)
	var ok := _expect(crate.global_position.x < 128.0, true, "crate back in A")
	var y := crate.global_position.y
	await _frames(60)  # well past a second since it first left
	ok = ok and _expect(crate.global_position.y > y, true, "still falling") and _expect(crate.paused, false, "not paused")
	main.free()
	return ok


func _loose_word(main: Node) -> Word:
	for tile in main.tracker.words.tiles():
		if tile is Word and tile.text == &"UP":
			return tile
	return null


## The player in B lets go of a word over A's floor: it falls to it, no footing on the way, and only pauses there. The same
## for one that a save has in flight there.
func test_a_word_let_go_outside_the_room_lands_first() -> bool:
	var ok := true
	for how: String in ["released", "saved"]:
		var main := _start("user://lv/tracker_let_go", 200)
		await _frames(2)
		main.player.teleport(Vector2(170, 180))
		await _frames(70)  # everything in A is long paused
		var words: WordSystem = main.tracker.words
		var word := _loose_word(main)
		var at := Vector2(100, 60)
		var piece := words.grab(word, false)
		await _frames(3)
		words.release(piece, at, Vector2.ZERO)
		if how == "saved":
			await _frames(3)
			main.life.apply_state(bytes_to_var(var_to_bytes(main.life.state())))
		var hung := 0
		var early := 0
		for i in 60:
			await tree.physics_frame
			var falling := word.global_position.y < 180.0
			hung += int(falling and i > 3 and word.paused)
			early += int(falling and word.flight == 0.0)
		ok = (_expect([hung, early], [0, 0], how + ": ticks it hung in the air, counted as at rest there") and ok)
		ok = _expect(absf(word.global_position.y - 188.0) < 1.0, true, "%s: on A's floor, %s" % [how, word.global_position]) and ok
		ok = _expect([word.paused, word.flight], [true, 0.0], how + ": then paused, as ground") and ok
		main.free()
	return ok


## Entering a room with a word of theirs still in the air: after a restart it is in the air again, and no ground there.
func test_a_restart_puts_a_flying_word_back_in_flight() -> bool:
	var main := _start("user://lv/tracker_flying", 200)
	await _frames(2)
	main.player.teleport(Vector2(170, 180))
	await _frames(70)
	var words: WordSystem = main.tracker.words
	var word := _loose_word(main)
	var piece := words.grab(word, false)
	await _frames(3)
	words.release(piece, Vector2(100, 40), Vector2.ZERO)
	await _frames(6)
	main.player.teleport(Vector2(40, 180))
	await _frames(60)
	var landed := word.flight == 0.0 and word.global_position.y > 186.0
	main.life.restart()
	var early := 0
	var from := word.global_position.y
	for i in 40:
		await tree.physics_frame
		early += int(word.global_position.y < 180.0 and word.flight == 0.0)
	var ok := (_expect(landed, true, "landed first") and _expect(from < 100.0, true, "back in the air: y %.1f" % from)
		and _expect(early, 0, "ticks in the air as ground") and _expect(word.flight, 0.0, "ground once it lies"))
	main.free()
	return ok


func _word_at(main: Node, text: StringName, at: Vector2) -> Word:
	var w := Objects.add_word(main.tracker.words, text, at, &"A")
	main.matter.apply(main.tracker.words.rules)
	return w


## The player in B lets a word go over what lies in A, in the open or in a pit a cell wider than a word: it comes to rest on
## the pile, which doesn't move, and nothing moves when they enter A.
func test_a_word_lands_on_what_lies_in_a_paused_room() -> bool:
	var ok := true
	for how: String in ["words", "words in a pit", "words between cells", "crate"]:
		var main := _start("user://lv/tracker_pile", 200)
		await _frames(2)
		main.player.teleport(Vector2(30, 180))
		if how == "words in a pit":
			main.world.fill_rect(Rect2i(86, 130, 4, 66), &"rock")
			main.world.fill_rect(Rect2i(107, 130, 4, 66), &"rock")
		var pile: Array[PixelRigidBody] = []
		if how == "crate":
			pile.append(Objects.add_crate(main.tracker.objects, Rect2i(90, 180, 16, 16), &"rock", &"A"))
		else:
			var x := 90.4 if how == "words between cells" else 90.0
			pile.append(_word_at(main, &"SAND", Vector2(x, 180)))
			pile.append(_word_at(main, &"ICE", Vector2(x, 163)))
		await _frames(60)
		main.player.teleport(Vector2(170, 180))
		await _frames(80)
		var lay := pile.map(func(b: PixelRigidBody) -> Vector2: return b.global_position)
		var word := _loose_word(main)
		var piece: Array[Word] = main.tracker.words.grab(word, false)
		await _frames(3)
		main.tracker.words.release(piece, Vector2(98.5, 60), Vector2.ZERO)
		await _frames(140)
		var top: float = lay[-1].y - 16.0
		ok = _expect(absf(word.global_position.y - top) < 1.0, true, "%s: on top (y %.1f), at %s" % [how, top, word.global_position]) and ok
		ok = _expect([word.paused, word.flight], [true, 0.0], how + ": then paused, as ground") and ok
		pile.append(word)
		lay.append(word.global_position)
		main.player.teleport(Vector2(30, 180))
		var moved := 0.0
		for i in 60:
			await _frames(1)
			for b in pile.size():
				moved = maxf(moved, pile[b].global_position.distance_to(lay[b]))
		ok = _expect(moved < 1.0, true, "%s: moved by %.2f as the room woke" % [how, moved]) and ok
		main.free()
	return ok


## A crate a few cells inside A's edge, as a stopper is: a word thrown at it from B bounces off it and doesn't move it, also
## just after the player stood against it. From inside A it is pushed as ever.
func test_a_thrown_word_does_not_move_a_paused_crate() -> bool:
	var ok := true
	for touch: bool in [false, true]:
		var main := _start("user://lv/tracker_stopper", 200)
		await _frames(2)
		main.player.teleport(Vector2(30, 180))
		var crate := Objects.add_crate(main.tracker.objects, Rect2i(104, 176, 20, 20), &"rock", &"A")
		await _frames(30)
		main.player.teleport(Vector2(170, 188))
		await _frames(80)
		var at := crate.global_position
		var word := _loose_word(main)
		if touch:
			main.player.teleport(Vector2(128.2, 188))
			await _frames(10)
			main.player.teleport(Vector2(170, 188))
			await _frames(2)
		for i in 3:
			var piece: Array[Word] = main.tracker.words.grab(word, false)
			await _frames(3)
			main.tracker.words.release(piece, Vector2(148, 186), Vector2(-460, 0))
			await _frames(60)
		ok = _expect(crate.global_position.distance_to(at) < 0.1, true, "the crate, touched first: %s, %s -> %s" % [touch, at, crate.global_position]) and ok
		ok = _expect(word.global_position.x > 131.0, true, "the word stays off it: %s" % word.global_position) and ok
		main.free()
	return ok


## A crate left standing across the edge is pushed on from the room it was pushed out of.
func test_a_crate_across_the_edge_can_still_be_pushed() -> bool:
	var main := _start("user://lv/tracker_across", 200)
	await _frames(2)
	main.player.teleport(Vector2(90, 188))
	var crate := Objects.add_crate(main.tracker.objects, Rect2i(120, 180, 20, 16), &"rock", &"A")
	await _frames(120)
	var word := _word_at(main, &"SAND", Vector2(100, 130))  # something else moves near it
	await _frames(3)
	var from := crate.global_position.x
	Input.action_press(&"move_right")
	await _frames(60)
	Input.action_release(&"move_right")
	var ok := _expect(crate.global_position.x > from + 8.0, true, "pushed on from %.1f, at %.1f (player %s)" % [from, crate.global_position.x, main.player.position])
	ok = _expect(is_instance_valid(word), true, "the word") and ok
	main.free()
	return ok


## A word knocked off its place falls out of the player's room: it goes on to the ground, and is none before.
func test_a_word_falling_out_of_the_room_lands_first() -> bool:
	var main := _start("user://lv/tracker_fall", 1500)
	await _frames(2)
	main.player.teleport(Vector2(170, 1488))
	await _frames(70)
	var word := _word_at(main, &"SAND", Vector2(130, 20))
	await _frames(2)
	word.linear_velocity = Vector2(-60, 0)  # not thrown, not let go of
	var hung := 0
	var early := 0
	var crossed := false
	for i in 200:
		await _frames(1)
		crossed = crossed or word.global_position.x < 128.0
		var falling := crossed and word.global_position.y < 1480.0
		hung += int(falling and word.paused)
		early += int(falling and word.flight == 0.0 and word.linear_velocity.length() > 60.0 and i > 60)
	var ok := _expect(crossed, true, "crossed into A") and _expect([hung, early], [0, 0], "ticks it hung in the air, counted as at rest there")
	ok = _expect(absf(word.global_position.y - 1488.0) < 1.0 and word.paused, true, "on A's floor, paused: %s" % word.global_position) and ok
	main.free()
	return ok


func test_homing_word_not_touched() -> bool:
	var main := _start("user://lv/tracker_homing")
	await _frames(2)
	var word: Word = null
	for tile in main.tracker.words.tiles():
		if tile is Word and tile.text == &"UP":
			word = tile
	var homing: Homing = main.tracker.homing
	homing.send_home(word)  # B's word, paused as an off-room body
	main.player.teleport(Vector2(150, 20))
	await _frames(6)
	var ok := _expect(main.tracker.current, &"B", "player in B") and _expect(homing.is_homing(word), true, "fading") and _expect(word.paused, true, "paused by homing")
	await _frames(40)  # fade done: homing unpaused it, the tracker now owns it
	ok = ok and _expect(homing.is_homing(word), false, "done") and _expect(word.paused, false, "released")
	main.free()
	return ok
