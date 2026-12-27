extends RefCounted
# Doors and lifts: blocks of cells that ObjectSystem slides, eased, along their axis.

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/world_fixture.gd")

const W := 320
const H := 256
const FLOOR_Y := 232

var tree: SceneTree
var world: PixelWorld
var objects: ObjectSystem
var words: WordSystem
var player: Player


## W x H arena with a rock floor from FLOOR_Y down; `paint` draws more. Sets `world`, `words` and
## `objects`, and `player` (centred at `player_at`) when `player_at` isn't zero.
func _setup(paint: Callable = Callable(), player_at := Vector2.ZERO) -> void:
	var img := Fixture.image(W, H)
	img.fill_rect(Rect2i(0, FLOOR_Y, W, H - FLOOR_Y), Fixture.ROCK)
	if paint.is_valid():
		paint.call(img)
	player = Fixture.player() if player_at != Vector2.ZERO else null
	var follow: Node2D = player if player else Node2D.new()
	follow.position = player_at if player else Vector2(W / 2.0, H / 2.0)
	world = Fixture.make(tree, img, follow)
	words = WordSystem.new()
	words.world = world
	tree.root.add_child(words)
	objects = ObjectSystem.new()
	objects.world = world
	objects.words = words
	objects.player = player
	tree.root.add_child(objects)


## The rules plus GRAVITY IS DOWN (none means zero G: water and sand would hang still).
func _rules(lines: Array[String]) -> void:
	var all := lines.duplicate()
	all.append("GRAVITY IS DOWN")
	var t := Fixture.table(all)
	world.set_matter_rules(MatterRules.build(t).materials.merged(ObjectRules.build(t).cell_rules()))
	objects.apply(t)
	if player:
		player.rules = t


func _lift(pos: Vector2i, track := Vector2i(-120, 0), bolted := false, room := &"A") -> ObjectSlider:
	return Objects.add_slider(objects, &"LIFT", Rect2i(pos, Vector2i(32, 8)), RoomObject.Axis.V, bolted, track, room)


func _count(rect: Rect2i, mat: StringName) -> int:
	var n := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if world.get_material_at(Vector2i(x, y)) == mat:
				n += 1
	return n


func _expect(actual: Variant, expected: Variant, what: String) -> bool:
	if actual == expected:
		return true
	printerr("%s: expected %s, got %s" % [what, expected, actual])
	return false


func test_ease_profile() -> bool:
	var s := 0.0
	var rising := true
	for i in 60:
		var next := ObjectSlider.next_speed(s, 1000.0, 1.0 / 60.0)
		rising = rising and next >= s
		s = next
	return (rising and is_equal_approx(s, 135.0)
		and ObjectSlider.next_speed(135.0, 4.0, 1.0 / 60.0) <= sqrt(2160.0) + 0.01
		and ObjectSlider.next_speed(135.0, 0.0, 1.0 / 60.0) == 0.0)


func test_add_slider_fills_rect() -> bool:
	_setup()
	var lift := _lift(Vector2i(100, 200))
	return (_expect(_count(Rect2i(100, 200, 32, 8), &"lift"), 256, "lift cells")
		and _expect(objects.sliders(), [lift] as Array[ObjectSlider], "sliders")
		and _expect(lift.material, &"lift", "material") and _expect(lift.home, Vector2i(100, 200), "home"))


func test_lift_moves_to_track_end() -> bool:
	_setup()
	var lift := _lift(Vector2i(100, 200))
	_rules(["LIFT IS UP"])
	var max_step := 0
	var last := 0
	for i in 180:
		await tree.physics_frame
		max_step = maxi(max_step, absi(lift.offset() - last))
		last = lift.offset()
	return (_expect(lift.offset(), -120, "offset") and _expect(lift.speed, 0.0, "speed")
		and _expect(lift.rect, Rect2i(100, 80, 32, 8), "rect")
		and _expect(_count(Rect2i(100, 80, 32, 8), &"lift"), 256, "lift cells at the end")
		and _expect(_count(Rect2i(100, 88, 32, 120), &"lift"), 0, "no lift cells left behind")
		and _expect(max_step <= 3, true, "cells per tick %d" % max_step))


func test_lift_ignores_other_axis() -> bool:
	_setup()
	var lift := _lift(Vector2i(100, 200))
	_rules(["LIFT IS LEFT"])
	await Fixture.frames(tree, 60)
	return _expect(lift.offset(), 0, "offset") and _expect(lift.rect, Rect2i(100, 200, 32, 8), "rect")


func test_net_zero_stays() -> bool:
	_setup()
	var lift := _lift(Vector2i(100, 200))
	_rules(["LIFT IS UP"])
	await Fixture.frames(tree, 40)
	_rules(["LIFT IS UP", "LIFT IS DOWN"])
	var mid := lift.offset()
	await Fixture.frames(tree, 30)
	return (_expect(mid < 0 and mid > -120, true, "mid-way %d" % mid)
		and _expect(lift.offset(), mid, "offset") and _expect(lift.speed, 0.0, "speed"))


func test_bolted_never_moves() -> bool:
	_setup()
	var lift := _lift(Vector2i(100, 200), Vector2i(-120, 0), true)
	_rules(["LIFT IS UP"])
	await Fixture.frames(tree, 60)
	return _expect(lift.offset(), 0, "offset") and _expect(_count(lift.rect, &"lift"), 256, "cells")


func test_trackless_door_slides_until_blocked() -> bool:
	_setup(func(img: Image) -> void:
		img.fill_rect(Rect2i(140, FLOOR_Y - 64, 20, 64), Fixture.ROCK))  # wall, right face at x 160
	var door := Objects.add_slider(objects, &"DOOR", Rect2i(200, FLOOR_Y - 32, 8, 32), RoomObject.Axis.H, false, Vector2i.ZERO, &"A")
	_rules(["DOOR IS LEFT"])
	await Fixture.frames(tree, 120)
	return (_expect(door.offset(), -40, "offset") and _expect(door.rect.position.x, 160, "x")
		and _expect(_count(Rect2i(160, FLOOR_Y - 32, 8, 32), &"door"), 256, "door cells flush with the wall")
		and _expect(world.get_material_at(Vector2i(159, FLOOR_Y - 16)), &"rock", "wall intact"))


func test_wide_door_scans_its_whole_width() -> bool:
	# 100 wide: the scan runs in 64-wide pieces; the blocker is over the second piece only
	_setup(func(img: Image) -> void:
		img.fill_rect(Rect2i(140, 150, 10, 10), Fixture.ROCK))
	var door := Objects.add_slider(objects, &"DOOR", Rect2i(50, 200, 100, 8), RoomObject.Axis.V, false, Vector2i.ZERO, &"A")
	_rules(["DOOR IS UP"])
	await Fixture.frames(tree, 2)
	var planned := door.target  # move_cells would stop it at the rock anyway, but not eased
	await Fixture.frames(tree, 120)
	return _expect(planned, -40, "target") and _expect(door.offset(), -40, "offset")


func test_door_holds_water() -> bool:
	_setup(func(img: Image) -> void:
		img.fill_rect(Rect2i(32, FLOOR_Y - 80, 8, 80), Fixture.ROCK)  # left wall
		img.fill_rect(Rect2i(40, FLOOR_Y - 50, 60, 50), Fixture.WATER))
	var door := Objects.add_slider(objects, &"DOOR", Rect2i(100, FLOOR_Y - 64, 8, 64), RoomObject.Axis.V, false, Vector2i(-64, 0), &"A")
	var outside := Rect2i(108, 0, W - 108, FLOOR_Y)
	await Fixture.frames(tree, 120)
	var held := _count(outside, &"water")
	_rules(["DOOR IS UP"])
	await Fixture.frames(tree, 120)
	return (_expect(held, 0, "water outside while closed") and _expect(door.offset(), -64, "offset")
		and _expect(_count(outside, &"water") > 200, true, "water flowed out"))


func test_door_pushes_sand() -> bool:
	_setup(func(img: Image) -> void:
		img.fill_rect(Rect2i(160, FLOOR_Y - 10, 20, 10), Fixture.SAND))
	var door := Objects.add_slider(objects, &"DOOR", Rect2i(200, FLOOR_Y - 32, 8, 32), RoomObject.Axis.H, false, Vector2i(-60, 0), &"A")
	var all := Rect2i(0, 0, W, H)
	var sand := _count(all, &"sand")
	_rules(["DOOR IS LEFT"])
	await Fixture.frames(tree, 240)
	return (_expect(door.offset(), -60, "offset") and _expect(sand, 200, "sand before")
		and _expect(_count(all, &"sand"), sand, "sand after"))


func test_room_paused_slider_waits() -> bool:
	_setup()
	var lift := _lift(Vector2i(100, 200))
	objects.current_room = &"B"
	_rules(["LIFT IS UP"])
	await Fixture.frames(tree, 30)
	var paused := lift.offset()
	objects.current_room = &"A"
	await Fixture.frames(tree, 30)
	return _expect(paused, 0, "offset while paused") and _expect(lift.offset() < 0, true, "moves in its room")


func test_door_is_water_goes() -> bool:
	_setup()
	var door := Objects.add_slider(objects, &"DOOR", Rect2i(200, FLOOR_Y - 32, 8, 32), RoomObject.Axis.H, false, Vector2i.ZERO, &"A")
	_rules(["DOOR IS WATER", "DOOR IS LEFT"])
	await Fixture.frames(tree, 120)
	return (_expect(_count(Rect2i(0, 0, W, H), &"door"), 0, "door cells")
		and _expect(_count(Rect2i(0, 0, W, H), &"water") > 0, true, "water")
		and _expect(door.gone, true, "gone"))


func test_lift_without_track_stays() -> bool:
	_setup()
	var lift := _lift(Vector2i(100, 200), Vector2i.ZERO)
	_rules(["LIFT IS UP"])
	await Fixture.frames(tree, 60)
	return _expect(lift.offset(), 0, "offset")


func test_lift_carries_player() -> bool:
	_setup(Callable(), Vector2(116, 192))  # standing on the lift's top, row 200
	var lift := _lift(Vector2i(100, 200))
	_rules([])
	await Fixture.frames(tree, 10)
	_rules(["LIFT IS UP"])
	await Fixture.frames(tree, 180)
	return (_expect(lift.offset(), -120, "lift offset")
		and _expect(absf(player.position.y - 72.0) <= 0.5, true, "player y %.2f" % player.position.y)
		and _expect(absf(player.position.x - 116.0) <= 1.0, true, "player x %.2f" % player.position.x)
		and _expect(player.is_on_floor(), true, "on the lift"))


func test_lift_carries_word_sideways() -> bool:
	_setup()
	var lift := Objects.add_slider(objects, &"LIFT", Rect2i(150, 200, 32, 8), RoomObject.Axis.H, false, Vector2i(-60, 0), &"A")
	var word := Objects.add_word(words, &"ROCK", Vector2(158, 184), &"A")  # centre (166, 192), on the lift
	_rules([])
	await Fixture.frames(tree, 20)
	var x0 := word.global_position.x
	_rules(["LIFT IS LEFT"])
	await Fixture.frames(tree, 180)
	return (_expect(lift.offset(), -60, "lift offset")
		and _expect(absf(word.global_position.x - (x0 - 60.0)) <= 1.0, true, "word x %.2f from %.2f" % [word.global_position.x, x0])
		and _expect(absf(word.global_position.y - 192.0) <= 1.0, true, "word y %.2f" % word.global_position.y))


func test_door_pushes_word() -> bool:
	_setup()
	var door := Objects.add_slider(objects, &"DOOR", Rect2i(200, FLOOR_Y - 32, 8, 32), RoomObject.Axis.H, false, Vector2i(-60, 0), &"A")
	var word := Objects.add_word(words, &"ROCK", Vector2(176, FLOOR_Y - 16), &"A")  # box x 176..192, 8 short of the door
	_rules(["DOOR IS LEFT"])
	await Fixture.frames(tree, 240)
	# the door ends at x 140; the word flush against it
	return (_expect(door.offset(), -60, "door offset")
		and _expect(absf(word.global_position.x - 132.0) <= 1.0, true, "word x %.2f" % word.global_position.x))


func test_pinned_word_stops_door() -> bool:
	_setup(func(img: Image) -> void:
		img.fill_rect(Rect2i(140, FLOOR_Y - 64, 20, 64), Fixture.ROCK))  # wall, right face at x 160
	var door := Objects.add_slider(objects, &"DOOR", Rect2i(200, FLOOR_Y - 32, 8, 32), RoomObject.Axis.H, false, Vector2i.ZERO, &"A")
	var word := Objects.add_word(words, &"ROCK", Vector2(160, FLOOR_Y - 16), &"A")  # box x 160..176, against the wall
	_rules(["DOOR IS LEFT"])
	var deepest := INF
	for i in 180:
		await tree.physics_frame
		deepest = minf(deepest, word.global_position.x - 8.0)
	return (_expect(deepest > 159.9, true, "word left edge %.2f (rock at < 160)" % deepest)
		and _expect(door.rect.position.x >= 176 and door.rect.position.x <= 178, true, "door x %d" % door.rect.position.x))


func test_door_crushes_player() -> bool:
	_setup(func(img: Image) -> void:
		img.fill_rect(Rect2i(140, FLOOR_Y - 64, 20, 64), Fixture.ROCK), Vector2(164, FLOOR_Y - 8))  # against the wall
	Objects.add_slider(objects, &"DOOR", Rect2i(200, FLOOR_Y - 32, 8, 32), RoomObject.Axis.H, false, Vector2i.ZERO, &"A")
	var crushed := [0]
	objects.player_crushed.connect(func() -> void: crushed[0] += 1)
	_rules([])
	await Fixture.frames(tree, 10)
	_rules(["DOOR IS LEFT"])
	await Fixture.frames(tree, 120)
	return _expect(crushed[0], 1, "crushed")


func test_jump_needs_door() -> bool:
	_setup(Callable(), Vector2(250, FLOOR_Y - 8))  # on the rock floor
	Objects.add_slider(objects, &"DOOR", Rect2i(100, 200, 32, 8), RoomObject.Axis.V, false, Vector2i.ZERO, &"A")
	_rules(["JUMP IS 1", "JUMP NEED DOOR"])
	await Fixture.frames(tree, 10)
	var on_rock := player.jump_state.charges
	player.teleport(Vector2(116, 192))  # onto the door
	await Fixture.frames(tree, 10)
	return _expect(on_rock, 0, "charges on rock") and _expect(player.jump_state.charges, 1, "charges on the door")


func test_chain_pinned_words_stop_door() -> bool:
	_setup(func(img: Image) -> void:
		img.fill_rect(Rect2i(140, FLOOR_Y - 64, 20, 64), Fixture.ROCK))  # wall, right face at x 160
	var door := Objects.add_slider(objects, &"DOOR", Rect2i(200, FLOOR_Y - 32, 8, 32), RoomObject.Axis.H, false, Vector2i.ZERO, &"A")
	var b := Objects.add_word(words, &"ROCK", Vector2(160, FLOOR_Y - 16), &"A")  # box x 160..176, against the wall
	var a := Objects.add_word(words, &"SAND", Vector2(180, FLOOR_Y - 16), &"A")  # box x 180..196, 4 short of b
	_rules(["DOOR IS LEFT"])
	var deepest := INF
	var overlap := -INF
	for i in 180:
		await tree.physics_frame
		deepest = minf(deepest, minf(a.global_position.x, b.global_position.x) - 8.0)
		overlap = maxf(overlap, (b.global_position.x + 8.0) - (a.global_position.x - 8.0))
	return (_expect(deepest > 159.9, true, "leftmost word edge %.2f (rock at < 160)" % deepest)
		and _expect(overlap <= 1.0, true, "words overlap %.2f" % overlap)
		and _expect(door.rect.position.x >= 192 and door.rect.position.x <= 194, true, "door x %d" % door.rect.position.x))


func test_chain_pushes_two_words() -> bool:
	_setup()
	var door := Objects.add_slider(objects, &"DOOR", Rect2i(200, FLOOR_Y - 32, 8, 32), RoomObject.Axis.H, false, Vector2i(-60, 0), &"A")
	var b := Objects.add_word(words, &"ROCK", Vector2(140, FLOOR_Y - 16), &"A")  # box x 140..156
	var a := Objects.add_word(words, &"SAND", Vector2(160, FLOOR_Y - 16), &"A")  # box x 160..176
	_rules(["DOOR IS LEFT"])
	await Fixture.frames(tree, 240)
	# the door ends at x 140: a flush against it (centre 132), b flush against a (centre 116)
	return (_expect(door.offset(), -60, "door offset")
		and _expect(absf(a.global_position.x - 132.0) <= 1.0, true, "a x %.2f" % a.global_position.x)
		and _expect(absf(b.global_position.x - 116.0) <= 1.0, true, "b x %.2f" % b.global_position.x))


## A lift rising under a drop grate (passable downward only): the word riding it stops under the grate.
func test_lift_rider_stays_below_drop_grate() -> bool:
	_setup()
	var grate := Rect2i(90, 120, 60, 4)  # rows 120-123, a 60-cell ride over the word
	Objects.add_grate(objects, grate, true, &"A")
	_lift(Vector2i(100, 200))
	var word := Objects.add_word(words, &"ROCK", Vector2(108, 184), &"A")  # on the lift's top, row 200
	_rules([])
	await Fixture.frames(tree, 20)
	_rules(["LIFT IS UP"])
	var highest := INF
	for i in 180:
		await tree.physics_frame
		highest = minf(highest, word.global_position.y - Word.SIZE.y / 2.0)
	var lift: ObjectSlider = objects.sliders()[0]
	return (_expect(highest >= grate.end.y - 0.5, true, "word top reached %.2f (grate ends at %d)" % [highest, grate.end.y])
		and _expect(lift.rect.position.y, grate.end.y + Word.SIZE.y, "lift stops a word's height under the grate")
		and _expect(absf(word.global_position.y - (lift.rect.position.y - Word.SIZE.y / 2.0)) <= 0.5, true, "word y %.2f rides the lift top %d" % [word.global_position.y, lift.rect.position.y]))


## A body resting on a lift rides it UP to the track end, on its top all the way (gravity never sinks it
## into the lift's cells while their collider lags).
func _rides_up(body: PixelRigidBody, half: float) -> bool:
	var lift: ObjectSlider = objects.sliders()[0]
	_rules([])
	await Fixture.frames(tree, 20)
	_rules(["LIFT IS UP"])
	var worst := 0.0
	for i in 180:
		await tree.physics_frame
		var gap := body.global_position.y - (lift.rect.position.y - half)
		if absf(gap) > absf(worst):
			worst = gap
	return (_expect(lift.offset(), -120, "lift offset")
		and _expect(absf(body.global_position.y - (80.0 - half)) <= 0.5, true, "body y %.2f on the lift top 80" % body.global_position.y)
		and _expect(absf(worst) <= 3.0, true, "worst gap to the lift top %.2f" % worst))


func test_word_rides_lift_up() -> bool:
	_setup()
	_lift(Vector2i(100, 200))
	return await _rides_up(Objects.add_word(words, &"ROCK", Vector2(108, 184), &"A"), Word.SIZE.y / 2.0)


func test_crate_rides_lift_up() -> bool:
	_setup()
	_lift(Vector2i(100, 200))
	return await _rides_up(Objects.add_crate(objects, Rect2i(108, 184, 16, 16), &"rock", &"A"), 8.0)


func test_player_rides_lift_up() -> bool:
	_setup(Callable(), Vector2(116, 192))
	_lift(Vector2i(100, 200))
	return await _rides_up(player, player.body_size.y / 2.0)


## Trackless doors stop at a grate: a two-way one from the side, a drop grate when rising into it; falling, a
## door passes a drop grate.
func test_door_stops_at_grate() -> bool:
	_setup()
	Objects.add_grate(objects, Rect2i(150, FLOOR_Y - 64, 10, 64), false, &"A")  # right face at x 160
	Objects.add_grate(objects, Rect2i(20, 150, 60, 4), true, &"A")  # rows 150-153
	var side := Objects.add_slider(objects, &"DOOR", Rect2i(200, FLOOR_Y - 32, 8, 32), RoomObject.Axis.H, false, Vector2i.ZERO, &"A")
	var up := Objects.add_slider(objects, &"DOOR", Rect2i(30, 200, 32, 8), RoomObject.Axis.V, false, Vector2i.ZERO, &"A")
	_rules(["DOOR IS LEFT", "DOOR IS UP"])
	await Fixture.frames(tree, 120)
	var down := Objects.add_slider(objects, &"DOOR", Rect2i(30, 100, 32, 8), RoomObject.Axis.V, false, Vector2i.ZERO, &"A")
	var at_side := side.rect.position.x
	var at_top := up.rect.position.y
	_rules(["DOOR IS DOWN"])
	await Fixture.frames(tree, 120)
	return (_expect(at_side, 160, "side door x")
		and _expect(at_top, 154, "rising door top")
		and _expect(down.rect.position.y > 154, true, "falling door y %d" % down.rect.position.y))


## Two rooms, one above the other, joined by a shaft; the lower one's lift rides 8 cells past the edge
## (y 96 in the world) into the upper one, whose landing is level with its end.
func _two_rooms() -> Node:
	const DIR := "user://lv/lift_rooms"
	preload("res://tests/level_fixture.gd").write_valid(DIR, 3, 96)
	var data := load(DIR + "/world.tres") as WorldData
	data = data.duplicate()
	data.grid_size = Vector2i(3, 3)
	data.start_room = &"Low"
	data.start_entrance = &"in"
	ResourceSaver.save(data, DIR + "/world.tres")
	var session := LevelSession.open(DIR)
	var level: Script = load("res://tools/level.gd")
	for line: String in ["new Up 0 1 2 1", "new Low 0 2 2 1",
			"paint Up air rect 20 40 88 48", "paint Up air rect 40 88 24 8",
			"paint Low air rect 40 0 24 80", "paint Low air rect 4 60 36 20",
			"add Up entrance 100 88 --name in", "add Low entrance 12 80 --name in",
			"add Low lift 40 76 size=Vector2i(24,4) track=Vector2i(-84,0)",
			"add Low word 72 20 text=LIFT anchored=true", "add Low word 88 20 text=IS anchored=true", "add Low word 104 20 text=UP anchored=true",
			"add Low word 72 4 text=GRAVITY anchored=true", "add Low word 88 4 text=IS anchored=true", "add Low word 104 4 text=DOWN anchored=true"]:
		var err: String = level.run_command(session, line.split(" "), PackedStringArray())
		if err != "":
			printerr(line, ": ", err)
	session.commit()
	var main: Node = load("res://game/main.tscn").instantiate()
	main.levels_dir = DIR
	tree.root.add_child(main)
	return main


func test_lift_rides_into_the_next_room() -> bool:
	var main := _two_rooms()
	var lift: ObjectSlider = main.life.objects.sliders()[0]
	main.player.teleport(Vector2(52, 192 + 68))
	await Fixture.frames(tree, 150)
	var ok := (_expect(lift.offset(), -84, "the lift reached the end of its track")
		and _expect(main.tracker.current, &"Up", "the player is in the upper room")
		and _expect(roundi(main.player.position.y), 192 + 76 - 84 - 8, "standing on it"))
	main.life.restart()
	var at := lift.rect
	var lift_cells := 0
	var stray := 0
	for y in range(96, 288):
		for x in range(40, 64):
			if main.world.get_material_at(Vector2i(x, y)) == &"lift":
				lift_cells += int(at.has_point(Vector2i(x, y)))
				stray += int(not at.has_point(Vector2i(x, y)))
	return (ok and _expect(lift.offset() > -84, true, "restart: the lift is back where it was at the crossing")
		and _expect([lift_cells, stray], [96, 0], "with all its cells and no others"))


## The player is in the upper room, so a word on the lift in the lower one is paused; one that still falls comes down on it.
## The lift brings both up.
func test_lift_brings_paused_words_up_from_the_next_room() -> bool:
	var main := _two_rooms()
	main.player.teleport(Vector2(100, 96 + 80))
	var words_: WordSystem = main.tracker.words
	var low := Objects.add_word(words_, &"SAND", Vector2(44, 192 + 60), &"Low")
	var high := Objects.add_word(words_, &"ICE", Vector2(44, 192 + 30), &"Low")
	main.matter.apply(words_.rules)
	words_.start_flight(high)
	await Fixture.frames(tree, 150)
	var lift: ObjectSlider = main.life.objects.sliders()[0]
	return (_expect(lift.offset(), -84, "the lift reached the end of its track")
		and _expect(absf(low.global_position.y - 176.0) < 1.0, true, "on it: %s" % low.global_position)
		and _expect(absf(high.global_position.y - 160.0) < 1.0, true, "on that: %s" % high.global_position))


func test_lift_without_track_into_the_room_stays_frozen() -> bool:
	_setup()
	var lift := _lift(Vector2i(100, 200), Vector2i(-40, 0))
	objects.enter_room(&"B", Rect2i(0, 0, W, 120))
	_rules(["LIFT IS UP"])
	await Fixture.frames(tree, 30)
	return _expect(lift.offset(), 0, "offset")


## Riding up into the rim of a shaft with a few cells over the lift's edge: nudged onto the lift. Under a
## flat ceiling there is nowhere to go: crushed.
func test_rider_over_the_edge_is_nudged_into_the_shaft() -> bool:
	var ok := true
	for at: Array in [[113, 0], [148, 0], [118, 1]]:
		_setup(func(img: Image) -> void:
			img.fill_rect(Rect2i(60, 100, 54, 40), Fixture.ROCK)
			img.fill_rect(Rect2i(146 if at[1] == 0 else 60, 100, 120, 40), Fixture.ROCK), Vector2(at[0], 192))
		_lift(Vector2i(114, 200))
		var crushed := [0]
		objects.player_crushed.connect(func() -> void: crushed[0] += 1)
		_rules([])
		await Fixture.frames(tree, 10)
		_rules(["LIFT IS UP"])
		await Fixture.frames(tree, 150)
		ok = _expect(mini(crushed[0], 1), at[1], "crushed from x %d" % at[0]) and ok
		if at[1] == 0:
			ok = _expect(player.position.y < 100.0, true, "carried up from x %d to %s" % [at[0], player.position]) and ok
		for node: Node in [objects, words, world, player]:
			node.free()
	return ok


## The player over (or under) a slider at x 114..146 that goes down or up, with `on` cells of the box on a ledge `gap` cells
## beside it, mirrored for `west`. A wall `wall` cells past the box ends the ledge. `flat`: the ledge goes on under the slider.
func _beside(kind: StringName, rules: String, top: int, gap: int, on: float, west: bool, wall := -1,
		flat := false) -> Dictionary:
	var x := 146.0 + gap + on - 4.0
	var at := func(v: float) -> float: return 260.0 - v if west else v
	var rect := func(from: int, y: int, size: Vector2i) -> Rect2i:
		return Rect2i(260 - from - size.x if west else from, y, size.x, size.y)
	_setup(func(img: Image) -> void:
		img.fill_rect(rect.call(146 + gap, 160, Vector2i(80, 72)), Fixture.ROCK)
		if flat:
			img.fill_rect(Rect2i(0, 160, W, 72), Fixture.ROCK)
		if wall >= 0:
			img.fill_rect(rect.call(ceili(x + 4.0) + wall, 60, Vector2i(10, 100)), Fixture.ROCK), Vector2(at.call(x), 152))
	var crushed := [0]
	objects.player_crushed.connect(func() -> void: crushed[0] += 1)
	Objects.add_slider(objects, kind, Rect2i(114, top, 32, 8), RoomObject.Axis.V, false, Vector2i(-60, 100), &"A")
	_rules([])
	await Fixture.frames(tree, 10)
	player.teleport(Vector2(at.call(x), player.position.y))
	_rules([rules])
	var buried := 0
	for i in 120:
		await Fixture.frames(tree, 1)
		buried += int(world.scan_boxes([player.position], [Vector2(player.body_size)]).solid[0] > 0)
	var out := {
		y = player.position.y, crushed = crushed[0] > 0, buried = buried,
		dx = (player.position.x - at.call(x)) * (-1.0 if west else 1.0),
		what = "%s %s gap %d on %.2f%s%s" % [kind, rules.right(4), gap, on, " west" if west else "", " wall" if wall >= 0 else ""],
	}
	for node: Node in [objects, words, world, player]:
		node.free()
	return out


## Standing by any part of a cell on a ledge beside a slider that comes down on them, or that they also stand on: they keep that
## footing while there is room on the ledge.
func test_footing_beside_a_slider_is_kept() -> bool:
	var bad := []
	for kind: StringName in [&"LIFT", &"DOOR"]:
		for west: bool in [false, true]:
			for gap: int in [0, 1, 4, 6, 7]:
				for on: float in [0.1, 0.49]:
					for top: int in [100, 160]:  # over the player, or level with the ledge under them
						var r := await _beside(kind, kind + " IS DOWN", top, gap, on, west)
						if r.crushed or absf(r.y - 152.0) > 0.5 or r.dx < -0.01 or r.dx > 8.0 - gap or r.buried > 0:
							bad.append(r)
	return _expect(bad, [], "beside the slider")


## Half a cell or more on the ledge and a cell or more under the slider: a crush, as on a flat floor.
func test_pressed_onto_a_ledge_is_crushed() -> bool:
	var bad := []
	for kind: StringName in [&"LIFT", &"DOOR"]:
		for west: bool in [false, true]:
			for gap: int in [0, 3, 6]:
				for on: float in [0.51, 0.8]:
					var r := await _beside(kind, kind + " IS DOWN", 100, gap, on, west)
					if not r.crushed:
						bad.append(r)
	return _expect(bad, [], "pressed onto the ledge")


## A slider closing on the floor beside a player under less than a cell of its edge, in the open or with a wall at their other
## side: they stay on their side of it, clear of it, and never come out on the other.
func test_a_gate_never_moves_the_player_through_it() -> bool:
	var bad := []
	for kind: StringName in [&"LIFT", &"DOOR"]:
		for west: bool in [false, true]:
			for wall: int in [-1, 0]:
				for under: float in [0.2, 0.45, 0.55, 0.95]:
					for flat: bool in [false, true]:
						var r := await _beside(kind, kind + " IS DOWN", 100, 0, 8.0 - under, west, wall, flat)
						if r.crushed or absf(r.y - 152.0) > 0.5 or r.dx < -0.01 or r.dx > 1.01 or r.buried > 0:
							bad.append(r)
	return _expect(bad, [], "beside the gate")


## Off whole cells too: the box is never in the rim, not by a fraction of a cell, and gets up only as fast as the lift.
func test_rider_between_cells_is_never_in_the_rim() -> bool:
	var bad := []
	for tenth in range(0, 90, 7):
		for east: bool in [false, true]:
			var x := 146.0 + 4.0 - 7.5 + tenth / 10.0 if east else 114.0 - 4.0 + 7.5 - tenth / 10.0
			_setup(func(img: Image) -> void:
				img.fill_rect(Rect2i(60, 100, 54, 40), Fixture.ROCK)
				img.fill_rect(Rect2i(146, 100, 120, 40), Fixture.ROCK), Vector2(x, 192))
			_lift(Vector2i(114, 200))
			_rules([])
			await Fixture.frames(tree, 10)
			player.teleport(Vector2(x, player.position.y))
			_rules(["LIFT IS UP"])
			var y := player.position.y
			for i in 150:
				await Fixture.frames(tree, 1)
				var solid: int = world.scan_boxes([player.position], [Vector2(player.body_size)]).solid[0]
				if solid > 0 or player.position.y < y - 5.0:
					bad.append("x %.1f tick %d: %d cells of rock in the box, y %.1f -> %.1f" % [x, i, solid, y, player.position.y])
					break
				y = player.position.y
			for node: Node in [objects, words, world, player]:
				node.free()
	return _expect(bad, [], "riders in the rim")


## A crate counts as floor for one tick after the jump: that must not start an air-walk, which would cut
## the jump short.
func test_full_jump_from_a_crate_with_coyote() -> bool:
	_setup(Callable(), Vector2(150, FLOOR_Y - 24))
	Objects.add_crate(objects, Rect2i(138, FLOOR_Y - 16, 24, 16), &"rock", &"A")
	_rules(["JUMP IS 1", "COYOTE IS 1"])
	await Fixture.frames(tree, 30)
	var from := player.position.y
	var top := from
	Input.action_press(&"jump")
	for i in 40:
		await Fixture.frames(tree, 1)
		top = minf(top, player.position.y)
	Input.action_release(&"jump")
	return _expect(from - top > 48.0, true, "rise of %.1f" % (from - top))


## A drop grate is solid from below: a rider isn't nudged up through it.
func test_rider_is_not_nudged_through_a_drop_grate() -> bool:
	_setup(Callable(), Vector2(130, 192))
	Objects.add_grate(objects, Rect2i(60, 120, 180, 4), true, &"A")
	_lift(Vector2i(114, 200))
	var crushed := [0, 0.0]
	objects.player_crushed.connect(func() -> void:
		if crushed[0] == 0:
			crushed[1] = player.position.x
		crushed[0] += 1)
	_rules([])
	await Fixture.frames(tree, 10)
	_rules(["LIFT IS UP"])
	await Fixture.frames(tree, 150)
	return (_expect(crushed[0] > 0, true, "crushed under the grate (player at %s)" % player.position)
		and _expect(absf(crushed[1] - 130.0) < 1.0, true, "not moved sideways: x %.1f" % crushed[1]))
