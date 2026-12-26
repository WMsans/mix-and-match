extends RefCounted
# Saves: the rooms and the state are written on entering a room and on quit, and a fresh main of the same
# levels resumes at the room's entrance. Every test saves into its own folder under user://test_save.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/level_fixture.gd")
const S := preload("res://tests/test_snapshot.gd")
const MAIN := preload("res://game/main.tscn")

const H := S.H
const FLOOR := S.FLOOR
const A := S.A
const B := Rect2i(128, 0, 64, H)
## A's entrance `w` is at feet (8, FLOOR), B's `e` at (184, FLOOR); the player's centre is 8 above.
const ENTRANCE_A := Vector2(8, FLOOR - 8)
const ENTRANCE_B := Vector2(184, FLOOR - 8)
const ROOT := "user://test_save"

var tree: SceneTree
var _written := {}  # levels dir -> true once this run has written it


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func _frames(n: int) -> void:
	for i in n:
		await tree.physics_frame


## A main on the fixture levels in `dir`, saving to ROOT/`name`; `edit_a` adds more to room A. The
## fixture is written once per levels folder in a run: a second main of the same name resumes the first.
func _main(name: String, edit_a := Callable(), new_game := false, levels := "") -> Node:
	var dir := levels if levels != "" else "user://lv/save_" + name
	if not _written.has(dir) or edit_a.is_valid():
		if not _written.has(dir) and levels == "":
			_clean(name)  # a save left by an earlier run that failed half way
		_written[dir] = true
		Fixture.write_valid(dir, 3, H)
		Fixture.edit_room(dir, "A", func(room: Room) -> void:
			room.get_node("Word").anchored = true
			S._add_words(room, [&"GRAVITY", &"IS", &"DOWN"], Vector2(80, 4), true)
			if edit_a.is_valid():
				edit_a.call(room))
	var main := MAIN.instantiate()
	main.levels_dir = dir
	main.save_dir = "%s/%s" % [ROOT, name]
	main.new_game = new_game
	tree.root.add_child(main)
	return main


## Cell coordinates where the two rooms' materials (each cell's first byte; the rest is simulation
## bookkeeping the first step rewrites) differ left of column `max_x`, first few. A neighbour's active
## water flows across the border, so a frozen room's edge can change.
static func _diff(a: PackedByteArray, b: PackedByteArray, width := 128, max_x := 1 << 20) -> Array:
	var out := []
	for i in mini(a.size(), b.size()):
		if i % 8 == 0 and a[i] != b[i] and (i / 8) % width < max_x and out.size() < 6:
			out.append([(i / 8) % width, (i / 8) / width, a[i], b[i]])
	return out


func _quit(main: Node) -> void:
	main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)


static func _clean(name: String) -> void:
	var save := SaveGame.new()
	save.dir = "%s/%s" % [ROOT, name]
	save.clear()
	DirAccess.remove_absolute(ROOT)


## Crosses into B (A is saved as it is then) and settles.
func _into_b(main: Node) -> void:
	main.player.teleport(Vector2(170, FLOOR - 8))
	await _frames(10)


func test_save_load_round_trip() -> bool:
	var main := _main("round", func(room: Room) -> void:
		S._add_words(room, [&"LIFT", &"IS"], Vector2(40, 20), true)
		var slot: RoomSlot = Objects.make("slot")
		slot.name = "Slot"
		slot.position = Vector2(72, 20)
		room.add_child(slot)
		S._add_words(room, [&"UP"], Vector2(30, FLOOR - 16), false)
		S._add_crate(room))
	var left_a := []  # A's cells as the room is left and B's as it is entered, as the save has them
	var entered_b := []
	main.tracker.room_entered.connect(func(id: StringName, _at: Vector2) -> void:
		if id == &"B":
			left_a.append(main.world.get_cells(A))
			entered_b.append(main.world.get_cells(B)))
	await _frames(5)
	var up := S._word(main, &"UP", &"A")
	main.tracker.words.unlink_all(up)
	up.teleport(Vector2(80, 24))  # into the slot after LIFT IS
	main.life.objects.crates()[0].teleport(Vector2(30, FLOOR - 8))
	main.world.fill_rect(Rect2i(60, 40, 10, 6), &"water")
	await _frames(30)
	await _into_b(main)
	await _frames(80)  # the crate and UP are frozen once a second has passed
	var crate := main.life.objects.crates()[0].rect() as Rect2i
	var up_at := up.global_position
	var rules: PackedStringArray = main.tracker.words.rules.describe()
	var cells_a: PackedByteArray = left_a[0] if left_a.size() == 1 else PackedByteArray()
	var cells_b: PackedByteArray = entered_b[0] if entered_b.size() == 1 else PackedByteArray()
	var had_rule: bool = rules.has("LIFT IS UP")
	_quit(main)
	main.free()
	var loaded := _main("round")
	var diff_b := _diff(loaded.world.get_cells(B), cells_b, 64)  # B simulates from here on
	await _frames(10)
	var up2 := S._word(loaded, &"UP", &"A")
	var ok := (_expect(had_rule, true, "LIFT IS UP before")
		and _expect(up2.global_position.distance_to(up_at) < 1.5, true, "UP at %s, is %s" % [up_at, up2.global_position])
		and _expect(up2.slot != null, true, "UP in the slot")
		and _expect(loaded.life.objects.crates().size(), 1, "one crate")
		and _expect(absf(loaded.life.objects.crates()[0].rect().position.x - crate.position.x) <= 1, true, "crate at %s, is %s" % [crate, loaded.life.objects.crates()[0].rect()])
		and _expect(loaded.tracker.words.rules.describe(), rules, "rules")
		and _expect(_diff(loaded.world.get_cells(A), cells_a, 128, 100), [], "room A cells differ at")
		and _expect(diff_b, [], "room B cells differ at")
		and _expect(loaded.tracker.current, &"B", "player's room")
		and _expect(loaded.player.position.distance_to(ENTRANCE_B) < 1.5, true, "player at %s" % loaded.player.position))
	_clean("round")
	return ok


func test_resume_at_entry_state() -> bool:
	var main := _main("entry")
	var at_entry := []
	main.tracker.room_entered.connect(func(_id: StringName, _at: Vector2) -> void: at_entry.append(main.world.get_cells(A)))
	await _frames(2)
	main.world.fill_rect(Rect2i(20, 20, 60, 30), &"water")
	main.player.teleport(Vector2(60, 20))
	await _frames(30)
	var flooded: PackedByteArray = main.world.get_cells(A)
	_quit(main)
	main.free()
	var loaded := _main("entry")
	await _frames(3)
	var entry: PackedByteArray = at_entry[0] if at_entry.size() == 1 else PackedByteArray()
	var ok := (_expect(entry.size(), A.get_area() * 8, "entry captured")
		and _expect(flooded != entry, true, "flooded differs")
		and _expect(_diff(loaded.world.get_cells(A), entry, 128, 100), [], "room as at entry, differs at")
		and _expect(loaded.player.position.distance_to(ENTRANCE_A) < 1.5, true, "player at %s" % loaded.player.position))
	_clean("entry")
	return ok


## B's water flows after the player enters; back in A, B stays as it was left.
func test_neighbour_spill_kept() -> bool:
	var main := _main("spill")
	var left_b := []
	main.tracker.room_entered.connect(func(id: StringName, _at: Vector2) -> void:
		if id == &"A":
			left_b.append(main.world.get_cells(B)))
	await _frames(2)
	main.world.fill_rect(Rect2i(129, 30, 4, 20), &"water")
	await _into_b(main)
	await _frames(40)
	main.player.teleport(Vector2(100, FLOOR - 8))
	await _frames(10)
	var cells_b: PackedByteArray = left_b[0] if left_b.size() == 1 else PackedByteArray()
	var back_in: StringName = main.tracker.current
	_quit(main)
	main.free()
	var loaded := _main("spill")
	await _frames(3)
	var ok := (_expect(back_in, &"A", "back in A")
		and _expect(_diff(loaded.world.get_cells(B), cells_b, 64), [], "B as it was left, differs at")
		and _expect(loaded.world.get_material_at(Vector2i(130, FLOOR - 1)), &"water", "the water that flowed down in B"))
	_clean("spill")
	return ok


func test_unvisited_room_from_png() -> bool:
	var main := _main("png")
	await _frames(5)
	var cells_b: PackedByteArray = main.world.get_cells(B)
	_quit(main)
	main.free()
	var loaded := _main("png")
	await _frames(3)
	var ok := (_expect(FileAccess.file_exists("%s/png/rooms/B.cells" % ROOT), false, "B never saved")
		and _expect(FileAccess.file_exists("%s/png/rooms/A.cells" % ROOT), true, "A saved")
		and _expect(_diff(loaded.world.get_cells(B), cells_b, 64), [], "B from the png, differs at"))
	_clean("png")
	return ok


func test_other_levels_dir_ignored() -> bool:
	var main := _main("other")
	await _into_b(main)
	_quit(main)
	main.free()
	var elsewhere := _main("other", Callable(), false, "user://lv/save_other_elsewhere")
	await _frames(3)
	var save := SaveGame.new()
	save.dir = "%s/other" % ROOT
	var ok := (_expect(save.load_into(elsewhere.world, elsewhere.tracker.map, "user://lv/save_other_nowhere"), {}, "another levels folder")
		and _expect(elsewhere.tracker.current, &"A", "started at the start room")
		and _expect(elsewhere.player.position.distance_to(ENTRANCE_A) < 1.5, true, "player at %s" % elsewhere.player.position))
	_clean("other")
	return ok


func test_new_game_flag_clears() -> bool:
	var main := _main("new")
	await _into_b(main)
	_quit(main)
	main.free()
	var started := FileAccess.file_exists("%s/new/state.bin" % ROOT)
	var fresh := _main("new", Callable(), true)
	var cleared := not FileAccess.file_exists("%s/new/state.bin" % ROOT)
	await _frames(3)
	var ok := (_expect(started, true, "saved before")
		and _expect(cleared, true, "cleared on start")
		and _expect(fresh.tracker.current, &"A", "started over")
		and _expect(fresh.player.position.distance_to(ENTRANCE_A) < 1.5, true, "player at %s" % fresh.player.position))
	_clean("new")
	return ok


## The levels changed since the save (a word was added): it is not loaded, rooms included.
func test_stale_save_ignored() -> bool:
	var main := _main("stale")
	await _frames(2)
	main.world.fill_rect(Rect2i(129, 50, 2, 2), &"water")
	await _into_b(main)
	_quit(main)
	main.free()
	var water := Vector2i(129, 50)
	var edited := _main("stale", func(room: Room) -> void: S._add_words(room, [&"UP"], Vector2(30, FLOOR - 16), false))
	var wet: StringName = edited.world.get_material_at(water)
	await _frames(3)
	var started: StringName = edited.tracker.current
	var at: Vector2 = edited.player.position
	_quit(edited)
	edited.free()
	var third := _main("stale")  # the ignored save's room files must not have outlived it
	var wet_again: StringName = third.world.get_material_at(water)
	await _frames(3)
	var ok := (_expect(wet != &"water", true, "B's water not loaded")
		and _expect(wet_again != &"water", true, "B's water not loaded on the third launch")
		and _expect(started, &"A", "started over")
		and _expect(at.distance_to(ENTRANCE_A) < 1.5, true, "player at %s" % at))
	_clean("stale")
	return ok


## A room's PNG repainted since the save, every count the same: the save is ignored and cleared.
func test_repainted_png_ignores_save() -> bool:
	var main := _main("repaint")
	await _frames(2)
	main.world.fill_rect(Rect2i(129, 50, 2, 2), &"water")
	await _into_b(main)
	_quit(main)
	main.free()
	var png := Fixture.room_png("user://lv/save_repaint", "B")
	var img := Image.load_from_file(png)
	img.fill_rect(Rect2i(20, 10, 4, 4), Fixture.ROCK)
	img.save_png(png)
	var edited := _main("repaint")
	var wet: StringName = edited.world.get_material_at(Vector2i(129, 50))
	var painted: StringName = edited.world.get_material_at(Vector2i(150, 12))
	await _frames(3)
	var ok := (_expect(wet != &"water", true, "B's saved water not loaded")
		and _expect(painted, &"rock", "the repainted rock")
		and _expect(edited.tracker.current, &"A", "started over")
		and _expect(edited.player.position.distance_to(ENTRANCE_A) < 1.5, true, "player at %s" % edited.player.position)
		and _expect(FileAccess.file_exists("%s/repaint/rooms/B.cells" % ROOT), false, "the ignored save's B file cleared"))
	edited.free()
	_clean("repaint")
	return ok


## A corrupt state or room file is no save: the game starts fresh, and saves again on the next room entry.
func test_corrupt_save_starts_fresh() -> bool:
	var ok := true
	for bad: String in ["state.bin", "rooms/B.cells"]:
		var name := "corrupt_" + bad.get_file().get_basename()
		var main := _main(name)
		await _frames(2)
		main.world.fill_rect(Rect2i(60, 40, 10, 6), &"water")  # saved in A's file as A is left
		await _into_b(main)
		_quit(main)
		main.free()
		var f := FileAccess.open("%s/%s/%s" % [ROOT, name, bad], FileAccess.WRITE)
		f.store_buffer("not a save".to_utf8_buffer())
		f.close()
		var fresh := _main(name)
		await _frames(3)
		var started: StringName = fresh.tracker.current
		var at: Vector2 = fresh.player.position
		var water := 0
		for y in range(A.position.y, A.end.y):
			for x in range(A.position.x, A.end.x):
				water += 1 if fresh.world.get_material_at(Vector2i(x, y)) == &"water" else 0
		await _into_b(fresh)
		fresh.free()  # no quit: the save made on entering B alone must resume there
		var again := _main(name)
		await _frames(3)
		ok = (ok and _expect(started, &"A", bad + ": started over")
			and _expect(water, 0, bad + ": water cells from the save's A")
			and _expect(at.distance_to(ENTRANCE_A) < 1.5, true, bad + ": player at %s" % at)
			and _expect(again.tracker.current, &"B", bad + ": resumed in B, saved after the corrupt file")
			and _expect(DirAccess.get_files_at("%s/%s/rooms" % [ROOT, name]).has("B.cells.tmp"), false, bad + ": no temp file left"))
		again.free()
		_clean(name)
	return ok


## Presses `actions` for `n` physics frames.
func _hold(actions: Array, n: int) -> void:
	for a in actions:
		Input.action_press(a)
	await _frames(n)
	for a in actions:
		Input.action_release(a)


const PIECE := [&"LIFT", &"IS", &"UP"]


## A main with loose LIFT IS UP in A (and a crate), the player carrying the piece into B; returns [main, piece].
func _carry_into_b(name: String) -> Array:
	var main := _main(name, func(room: Room) -> void:
		S._add_words(room, PIECE, Vector2(30, FLOOR - 16), false)
		S._add_crate(room))
	await _frames(5)
	var piece := []
	for text: StringName in PIECE:
		piece.append(S._word(main, text, &"A"))
	main.player.teleport(Vector2(50, FLOOR - 20))  # onto the words
	await _frames(15)
	await _hold([&"grab"], 2)
	await _frames(2)
	main.player.teleport(Vector2(170, FLOOR - 8))  # into B, carrying
	await _frames(15)
	return [main, piece]


func test_carried_piece_resumes_in_hand() -> bool:
	var c := await _carry_into_b("hand")
	var main: Node = c[0]
	var held: int = main.player.carried.size()
	var entered: StringName = main.tracker.current
	var count: int = main.tracker.words.tiles().size()
	_quit(main)
	main.free()
	var loaded := _main("hand")
	await _frames(5)
	var hand: Array = loaded.player.carried
	var ok := (_expect(held, 3, "carried into B")
		and _expect(entered, &"B", "entered B")
		and _expect(loaded.tracker.current, &"B", "resumed in B")
		and _expect(hand.size(), 3, "piece in hand")
		and _expect(hand.map(func(w: Word) -> StringName: return w.text), PIECE, "the whole piece, in order")
		and _expect(hand.all(func(w: Word) -> bool: return w.carried and not w.is_inside_tree()), true, "held, out of the world")
		and _expect(hand[0].links[Word.RIGHT], hand[1], "LIFT -> IS")
		and _expect(hand[1].links[Word.RIGHT], hand[2], "IS -> UP")
		and _expect(loaded.tracker.words.tiles().size(), count, "no duplicated words")
		and _expect(loaded.tracker.words.tiles().filter(func(t: Node2D) -> bool: return t is Word and t.text == &"LIFT").size(), 1, "one LIFT"))
	_clean("hand")
	return ok


## The carried-in piece was set down and one word has since left B for A: load, like restart, takes the rest
## back into the hands and leaves that word where it is.
func test_carried_word_left_the_room_stays_out() -> bool:
	var c := await _carry_into_b("left")
	var main: Node = c[0]
	var piece: Array = c[1]
	var carried: Array[Word] = []
	carried.assign(main.player.carried)
	var none: Array[Word] = []
	main.player.carried = none
	main.tracker.words.release(carried, main.player.position, Vector2.ZERO)
	await _frames(5)
	main.tracker.words.unlink_all(piece[2])
	piece[2].teleport(Vector2(60, 20))  # UP goes back to A
	await _frames(80)
	var up_at: Vector2 = piece[2].global_position
	_quit(main)
	main.free()
	var loaded := _main("left")
	await _frames(5)
	var up := S._word(loaded, &"UP", &"A")
	var hand: Array = loaded.player.carried
	var ok := (_expect(up_at.x < 128.0, true, "UP is in A: %s" % up_at)
		and _expect(up.global_position.distance_to(up_at) < 2.0, true, "UP stays at %s, is %s" % [up_at, up.global_position])
		and _expect(up.carried, false, "UP not in hand")
		and _expect(hand.map(func(w: Word) -> StringName: return w.text), [&"LIFT", &"IS"], "LIFT IS back in hand"))
	_clean("left")
	return ok


## A word of this room's entry thrown into the neighbour is not pulled back by load (restart leaves it too).
func test_word_in_neighbour_stays() -> bool:
	var main := _main("thrown", func(room: Room) -> void: S._add_words(room, [&"UP"], Vector2(30, FLOOR - 16), false))
	await _frames(5)
	var up := S._word(main, &"UP", &"A")
	main.tracker.words.unlink_all(up)
	up.teleport(Vector2(150, 30))
	await _frames(80)
	var up_at := up.global_position
	_quit(main)
	main.free()
	var loaded := _main("thrown")
	await _frames(3)
	var up2 := S._word(loaded, &"UP", &"A")
	var ok := (_expect(up_at.x >= 128.0, true, "UP is in B: %s" % up_at)
		and _expect(up2.global_position.distance_to(up_at) < 2.0, true, "UP stays at %s, is %s" % [up_at, up2.global_position]))
	_clean("thrown")
	return ok


## Quitting while a word is on its way home saves it at home.
func test_quit_mid_homing_saves_word_home() -> bool:
	var main := _main("homing", func(room: Room) -> void: S._add_words(room, [&"UP"], Vector2(30, FLOOR - 16), false))
	await _frames(5)
	await _into_b(main)
	var up := S._word(main, &"UP", &"A")
	main.tracker.words.unlink_all(up)
	up.teleport(Vector2(100, 20))
	main.life.homing.send_home(up)
	await _frames(2)
	var fading: bool = main.life.homing.is_homing(up)
	_quit(main)
	main.free()
	var loaded := _main("homing")
	await _frames(3)
	var up2 := S._word(loaded, &"UP", &"A")
	var home := Homing.home_centre(up2)
	var ok := (_expect(fading, true, "still homing at the quit")
		and _expect(up2.global_position.distance_to(home) < 2.0, true, "UP at home %s, is %s" % [home, up2.global_position]))
	_clean("homing")
	return ok


## A crate that dissolved away from the room is still gone after a load; one that dissolved in the player's
## room is back, as a restart brings it back.
func test_dissolved_crates() -> bool:
	var away := _main("gone", func(room: Room) -> void: S._add_crate(room))
	await _frames(5)
	await _into_b(away)
	away.life.objects.remove_crate(away.life.objects.crates()[0])
	_quit(away)
	away.free()
	var loaded := _main("gone")
	await _frames(3)
	var gone: int = loaded.life.objects.crates().size()
	var here := _main("back", func(room: Room) -> void: S._add_crate(room))
	await _frames(5)
	var entry: Rect2i = here.life.snapshot.crates[0][1]
	here.life.objects.remove_crate(here.life.objects.crates()[0])
	_quit(here)
	here.free()
	var again := _main("back")
	await _frames(3)
	var crates: Array = again.life.objects.crates()
	var ok := (_expect(gone, 0, "the crate dissolved in B's absence stays gone")
		and _expect(crates.size(), 1, "the crate dissolved in the room is back")
		and _expect(crates.size() == 1 and absf(crates[0].rect().position.x - entry.position.x) <= 1, true, "at its entry place"))
	_clean("gone")
	_clean("back")
	return ok
