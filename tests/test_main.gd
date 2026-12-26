extends RefCounted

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


func _start(dir: String) -> Node:
	var main := MAIN.instantiate()
	main.levels_dir = dir
	tree.root.add_child(main)
	return main


## Fixture rooms carry no sentences, and no gravity sentence means zero G: anchor GRAVITY IS DOWN in room A,
## and pin its loose word, which would otherwise fall into the player's way.
func _with_gravity(dir: String) -> void:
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
			x += 16.0)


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
	Fixture.write_valid("user://lv/main_ok", 3, 48)  # room to walk under the words
	_with_gravity("user://lv/main_ok")
	var main := _start("user://lv/main_ok")
	await _frames(120)
	var player: PixelCharacter = main.player
	var ok := (_expect(player.is_on_floor(), true, "on floor")
		and _expect(absf(player.position.y - (44 - 8)) <= 1.0, true, "y %f" % player.position.y))
	main.free()
	return ok


func test_player_walks_into_next_room() -> bool:
	Fixture.write_valid("user://lv/main_ok", 3, 48)  # room to walk under the words
	_with_gravity("user://lv/main_ok")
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
		if node is RoomWord:
			texts.append(String(node.text))
	texts.sort()
	main.free()
	return _expect(texts, ["JUMP", "UP"] as Array[String], "word texts")


func test_words_spawned() -> bool:
	Fixture.write_valid("user://lv/main_words")
	var main := _start("user://lv/main_words")
	await _frames(2)
	var systems := main.find_children("*", "WordSystem", true, false)
	var texts: Array[String] = []
	if systems.size() == 1:
		for tile: Node2D in (systems[0] as WordSystem).tiles():
			if tile is Word:
				texts.append(String(tile.text))
	texts.sort()
	var room_words := main.find_children("*", "RoomWord", true, false)
	var placed := true
	for node: Node in room_words:
		placed = placed and node.get_node_or_null("Body") in systems[0].tiles()
	var ok := (_expect(systems.size(), 1, "WordSystems")
		and _expect(texts, ["JUMP", "UP"] as Array[String], "word texts")
		and _expect(room_words.size(), 2, "RoomWords")
		and _expect(placed, true, "the placed words are the ones that run"))
	main.free()
	return ok


func test_anchored_word_is_fixed() -> bool:
	var dir := "user://lv/main_anchored"
	Fixture.write_valid(dir)
	Fixture.edit_room(dir, "A", func(room: Room) -> void:
		room.get_node("Word").anchored = true)
	var main := _start(dir)
	await _frames(2)
	var fixed: Array[FixedWord] = []
	for node in main.find_children("*", "FixedWord", true, false):
		fixed.append(node as FixedWord)
	var ok := _expect(fixed.size(), 1, "FixedWords")
	if ok:
		ok = _expect(fixed[0].text, &"JUMP", "fixed word text")
	if ok:
		for y in range(4, 20):
			for x in range(20, 36):
				var material: StringName = main.world.get_material_at(Vector2i(x, y))
				if material != &"bedrock":
					ok = _expect(material, &"bedrock", "bedrock at (%d,%d)" % [x, y])
					break
			if not ok:
				break
	main.free()
	return ok


func test_matter_system_present() -> bool:
	Fixture.write_valid("user://lv/main_matter")
	var main := _start("user://lv/main_matter")
	var systems := main.find_children("*", "MatterSystem", true, false)
	var ok := _expect(systems.size(), 1, "MatterSystems") and _expect(systems[0].world, main.world, "its world")
	main.free()
	return ok


func test_playtest_levels_valid() -> bool:
	var names := CheckLevels.material_names(MATERIAL_SET)
	var result := LevelLoader.load_levels("res://playtest/step2", names)
	return _expect(result.ok(), true, "errors: %s" % ", ".join(result.errors))


func test_step3_playtest_levels_valid() -> bool:
	var result := LevelLoader.load_levels("res://playtest/step3", CheckLevels.material_names(MATERIAL_SET))
	return _expect(result.ok(), true, "errors: %s" % ", ".join(result.errors))


## S3-11 must offer both sentences of pure left or up gravity: GRAVITY IS NOT DOWN beside GRAVITY IS LEFT / UP.
func test_step3_gravity_room_reaches_pure_left_and_up() -> bool:
	var result := LevelLoader.load_levels("res://playtest/step3", CheckLevels.material_names(MATERIAL_SET))
	var texts: Array[String] = []
	for node in result.find_room(&"S3-11").get_children():
		if node is RoomWord:
			texts.append(String(node.text))
	texts.sort()
	var ok := _expect(texts, ["DOWN", "GRAVITY", "GRAVITY", "IS", "IS", "LEFT", "NOT", "UP"] as Array[String], "S3-11 words")
	for pick: Array in [[&"LEFT", Vector2i(-1, 0)], [&"UP", Vector2i(0, -1)]]:
		var parsed: Array[Sentence] = []
		for tail: Array in [[&"DOWN", false], [&"DOWN", true], pick.slice(0, 1) + [false]]:
			var sentence := Sentence.new()
			sentence.subject = &"GRAVITY"
			sentence.op = &"IS"
			sentence.value = tail[0]
			sentence.negated = tail[1]
			sentence.live = true
			parsed.append(sentence)
		ok = ok and _expect(MatterRules.build(RuleTable.build(parsed)).gravity, pick[1], "gravity with NOT DOWN + %s" % pick[0])
	return ok


func test_playtest_words_stay_home() -> bool:
	var main := _start("res://playtest/step2")
	await _frames(2)
	var ok := true
	for node in main.find_children("*", "", true, false):
		if node is Word:
			var w := node as Word
			var home := Vector2(w.home_pos) + Vector2(Word.SIZE) / 2
			if w.global_position.distance_to(home) > 2.0:
				ok = _expect(w.global_position, home, "%s (%s) stayed home" % [w.text, w.home_room])
			if w.slot:
				ok = _expect(w.slot, null, "%s (%s) not in a slot" % [w.text, w.home_room])
	main.free()
	return ok


## Before the first snap pass nothing is linked, so the starting rules are empty: the player starts in
## zero G like the matter, not in its default gravity.
func test_player_starts_with_the_rules() -> bool:
	Fixture.write_valid("user://lv/main_ok")
	var main := _start("user://lv/main_ok")
	var ok := (_expect(main.player.gravity, Vector2i.ZERO, "player gravity at build")
		and _expect(main.find_children("*", "MatterSystem", true, false)[0].matter.gravity, Vector2i.ZERO, "matter gravity at build"))
	main.free()
	return ok


func test_c01_gravity_is_down() -> bool:
	var main := _start("res://levels")
	await _frames(3)
	var ok := _expect(main.player.gravity, Vector2i(0, 1), "player gravity")
	main.free()
	return ok


func test_doors_and_lifts_become_sliders() -> bool:
	var dir := "user://lv/main_sliders"
	Fixture.write_valid(dir)
	Fixture.edit_room(dir, "B", func(room: Room) -> void:
		var door: RoomDoor = Objects.make("door")
		door.name = "Door"
		door.size = Vector2i(4, 8)
		door.position = Vector2(30, 10)
		room.add_child(door))
	var main := _start(dir)
	var systems := main.find_children("*", "ObjectSystem", true, false)
	var sliders: Array[ObjectSlider] = []
	if systems.size() == 1:
		sliders = systems[0].sliders()
	var ok := (_expect(sliders.size(), 1, "sliders")
		and _expect(sliders[0].rect, Rect2i(158, 10, 4, 8), "world rect")
		and _expect([sliders[0].kind, sliders[0].room], [&"DOOR", &"B"], "kind and room")
		and _expect(main.world.get_material_at(Vector2i(158, 10)), &"door", "door cells"))
	main.free()
	return ok


## The whole game boots on the step 4 play-test rooms with every system on.
func test_step4_boots() -> bool:
	var main := _start("res://playtest/step4")
	var label: Label = main.find_children("*", "Label", true, false)[0]
	await _frames(60)
	var ok := (_expect(label.text, "", "errors label")
		and _expect(main.tracker.map.room_at(main.player.global_position), &"S4-01", "player room")
		and _expect(main.find_children("*", "ObjectSystem", true, false).size(), 1, "ObjectSystems"))
	main.free()
	return ok


func _bridge(main: Node) -> ObjectSlider:
	for s: ObjectSlider in main.find_children("*", "ObjectSystem", true, false)[0].sliders():
		if s.room == &"S4-06":
			return s
	return null


## S4-06 pit: with no LIFT IS UP the bridge lift stays down under the crusher. A player carrying UP
## (home: the S4-05 slot) who falls in dies, UP goes home, LIFT IS UP forms, and the bridge rises.
func test_step4_die_holding_up_raises_the_bridge() -> bool:
	var main := _start("res://playtest/step4")
	await _frames(5)
	var words: WordSystem = main.tracker.words
	var up: Word = null
	for t in words.tiles():
		if t is Word and t.text == &"UP" and t.home_room == &"S4-05":
			up = t
	var bridge := _bridge(main)
	main.player.teleport(Vector2(4 * 480 + 101, 204))  # beside the slot (home 93,196)
	Input.action_press("grab")
	await _frames(3)
	Input.action_release("grab")
	await _frames(2)
	var held: bool = main.player.carried == [up] and not words.rules.describe().has("LIFT IS UP")
	main.player.teleport(Vector2(5 * 480 + 60, 232))  # S4-06 floor, west of the pit
	await _frames(60)
	var idle: bool = bridge.rect.position.y == 252
	main.player.teleport(Vector2(5 * 480 + 220, 236))  # into the pit: the crusher kills
	await _frames(90)
	var ok := (_expect(held, true, "UP in hand, rule open")
		and _expect(idle, true, "bridge idle without LIFT IS UP")
		and _expect(main.player.carried.is_empty(), true, "hands empty")
		and _expect(words.rules.describe().has("LIFT IS UP"), true, "LIFT IS UP re-formed")
		and _expect(up.global_position.distance_to(Homing.home_centre(up)) < 3.0, true, "UP at home: %s" % up.global_position)
		and _expect(bridge.rect.position.y, 240, "bridge up")
		and _expect(main.tracker.map.room_at(main.player.global_position), &"S4-06", "respawned in S4-06"))
	main.free()
	return ok


## The slider in isolation (rules built by hand, so S4-05's standing LIFT IS UP* is not in the table):
## LIFT IS DOWN brings a risen lift back. With UP also standing the sum is zero and the lift stays put.
func test_step4_lift_down_in_isolation_and_net_zero() -> bool:
	var main := _start("res://playtest/step4")
	await _frames(5)
	var objects: ObjectSystem = main.find_children("*", "ObjectSystem", true, false)[0]
	var lift: ObjectSlider = null
	for s in objects.sliders():
		if s.room == &"S4-03":
			lift = s
	main.player.teleport(Vector2(2 * 480 + 20, 232))
	var up := Sentence.new()
	up.subject = &"LIFT"
	up.op = &"IS"
	up.value = &"UP"
	up.live = true
	var down := Sentence.new()
	down.subject = &"LIFT"
	down.op = &"IS"
	down.value = &"DOWN"
	down.live = true
	objects.apply(RuleTable.build([up] as Array[Sentence]))
	await _frames(120)
	var risen: bool = lift.rect.position.y == 130
	objects.apply(RuleTable.build([up, down] as Array[Sentence]))
	await _frames(60)
	var stays: bool = lift.rect.position.y == 130
	objects.apply(RuleTable.build([down] as Array[Sentence]))
	await _frames(120)
	var ok := (_expect(risen, true, "lift rose") and _expect(stays, true, "UP and DOWN cancel: the lift stays")
		and _expect(lift.rect.position.y, 240, "DOWN alone brings it back"))
	main.free()
	return ok


## Drives the real player with input from S4-03's west entrance to S4-04: hold right, hop when on the floor
## (the jump is held through the rise). `lift_frozen` clears the object rules so the lift never leaves the
## floor and the stairs alone must do it. Boot state otherwise: S4-05's LIFT IS UP* is formed.
func _drive_s4_03(lift_frozen: bool) -> int:
	var main := _start("res://playtest/step4")
	await _frames(5)
	if lift_frozen:
		main.find_children("*", "ObjectSystem", true, false)[0].apply(RuleTable.build([]))
	main.player.teleport(Vector2(2 * 480 + 20, 232))
	Input.action_press("move_right")
	var reached := -1
	var held := 0
	for i in 900:
		await tree.physics_frame
		if main.player.is_on_floor():
			held += 1
			if held % 12 < 8:
				Input.action_press("jump")
			else:
				Input.action_release("jump")
		else:
			held = 0  # hop on the first tick of every landing
			if main.player.velocity.y > 0:
				Input.action_release("jump")
		if main.tracker.map.room_at(main.player.global_position) == &"S4-04":
			reached = i
			break
	Input.action_release("move_right")
	Input.action_release("jump")
	main.free()
	return reached


func test_step4_stairs_lead_to_the_ledge_and_next_room() -> bool:
	return _expect(await _drive_s4_03(false) >= 0, true, "reached S4-04 from boot state")


func test_step4_stairs_need_no_lift() -> bool:
	return _expect(await _drive_s4_03(true) >= 0, true, "reached S4-04 with the lift down")
