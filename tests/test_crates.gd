extends RefCounted
# Crates: loose bodies the player pushes and the rules steer, heat, break and dissolve.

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


## W x H arena with a rock floor from FLOOR_Y down; `paint` draws more. Sets `world`, `words`, `objects`,
## and `player` (centred at `player_at`) when `player_at` isn't zero.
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
	if player:
		player.objects = objects


func _rules(lines: Array[String]) -> void:
	var all := lines.duplicate()
	all.append("GRAVITY IS DOWN")
	var t := Fixture.table(all)
	world.set_matter_rules(MatterRules.build(t).materials.merged(ObjectRules.build(t).cell_rules()))
	objects.apply(t)
	if player:
		player.rules = t


func _crate(x: int, y: int, size := Vector2i(16, 16), matter := &"wood", room := &"A") -> Crate:
	return Objects.add_crate(objects, Rect2i(x, y, size.x, size.y), matter, room)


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


func test_crate_is_built_like_a_word() -> bool:
	_setup()
	var c := _crate(100, 100, Vector2i(24, 16), &"rock", &"B")
	return (_expect(c.matter, &"rock", "matter") and _expect(c.size, Vector2i(24, 16), "size")
		and _expect(c.room, &"B", "room") and _expect(c.rect(), Rect2i(100, 100, 24, 16), "rect")
		and _expect(c.pixel_material, &"rock", "pixel_material") and _expect(c.lock_rotation, true, "lock_rotation")
		and _expect(c.cell_proxies, true, "cell_proxies") and _expect(objects.crates(), [c] as Array[Crate], "crates"))


func test_player_pushes_crate() -> bool:
	_setup(Callable(), Vector2(100, FLOOR_Y - 8))
	var c := _crate(120, FLOOR_Y - 16)
	_rules([])
	await Fixture.frames(tree, 10)
	var x0 := c.global_position.x
	Input.action_press(&"move_right")
	await Fixture.frames(tree, 60)
	Input.action_release(&"move_right")
	return _expect(c.global_position.x - x0 >= 32.0, true, "crate moved %.1f" % (c.global_position.x - x0))


func test_push_slows_player() -> bool:
	_setup(Callable(), Vector2(100, FLOOR_Y - 8))
	var c := _crate(120, FLOOR_Y - 16)
	_rules([])
	await Fixture.frames(tree, 10)
	Input.action_press(&"move_right")
	var scale := 1.0
	for i in 60:
		await tree.physics_frame
		if c.global_position.x > 135.0:
			scale = player.run_scale
	Input.action_release(&"move_right")
	await Fixture.frames(tree, 40)
	return _expect(scale, 0.65, "run_scale while pushing") and _expect(player.run_scale, 1.0, "run_scale after")


func test_crate_falls_and_steers() -> bool:
	_setup()
	var c := _crate(200, 60)
	_rules(["CRATE IS LEFT"])
	await Fixture.frames(tree, 30)
	var moved := c.global_position
	var f := _crate(100, 60)
	_rules(["CRATE IS FLOAT"])
	var start := f.global_position
	await Fixture.frames(tree, 30)
	return (_expect(moved.x < 207.0, true, "steered left, x %.1f" % moved.x)
		and _expect(moved.y > 70.0, true, "fell, y %.1f" % moved.y)
		and _expect(f.global_position.distance_to(start) < 3.0, true, "float stays, moved %.1f" % f.global_position.distance_to(start)))


func test_crate_hot_heats_neighbour() -> bool:
	_setup()
	var c := _crate(100, FLOOR_Y - 16, Vector2i(16, 16), &"rock")
	world.fill_rect(Rect2i(116, FLOOR_Y - 16, 6, 16), &"wood")
	_rules(["CRATE IS HOT"])
	var lit := false
	for i in 120:
		await tree.physics_frame
		lit = lit or _count(Rect2i(100, FLOOR_Y - 60, 40, 60), &"fire") > 0
	return _expect(lit, true, "wood caught fire") and _expect(c.is_inside_tree(), true, "crate")


## A thrown word hits a crate from the left at the crate's mid-height. The crate hangs (CRATE IS FLOAT) clear
## of the floor, which would slow the word before it arrived.
func _throw_at(c: Crate) -> void:
	var w := Objects.add_word(words, &"ROCK", Vector2(c.rect().position.x - 60, c.rect().position.y), &"A")
	await Fixture.frames(tree, 2)
	words.release(words.grab(w, false), Vector2(c.rect().position.x - 32, c.rect().get_center().y - 2), Vector2(Fixture.THROW_SPEED, 0))


func test_crate_weak_breaks_on_throw() -> bool:
	_setup()
	var c := _crate(200, 150)
	var rect := c.rect()
	_rules(["CRATE IS WEAK", "CRATE IS FLOAT"])
	await Fixture.frames(tree, 5)
	await _throw_at(c)
	await Fixture.frames(tree, 30)
	return (_expect(c.is_inside_tree(), false, "crate still there")
		and _expect(objects.crates().size(), 0, "crates")
		and _expect(_count(rect.grow(4), &"wood"), 0, "cells left"))


func test_crate_not_weak_survives_throw() -> bool:
	_setup()
	var c := _crate(200, 150)
	_rules(["CRATE IS FLOAT"])
	await Fixture.frames(tree, 5)
	await _throw_at(c)
	await Fixture.frames(tree, 30)
	return _expect(c.is_inside_tree(), true, "crate survives")


func test_crate_has_sand() -> bool:
	_setup()
	var c := _crate(200, 150)
	_rules(["CRATE IS WEAK", "CRATE HAS SAND", "CRATE IS FLOAT"])
	await Fixture.frames(tree, 5)
	await _throw_at(c)
	await Fixture.frames(tree, 120)
	var sand := _count(Rect2i(120, FLOOR_Y - 60, 200, 60), &"sand")
	return _expect(c.is_inside_tree(), false, "crate freed") and _expect(absi(sand - 256) <= 26, true, "sand %d of 256" % sand)


func test_player_dash_breaks_crate() -> bool:
	_setup(Callable(), Vector2(150, FLOOR_Y - 8))
	var c := _crate(176, FLOOR_Y - 16)
	_rules(["CRATE IS WEAK", "DASH IS 1"])
	await Fixture.frames(tree, 10)
	Input.action_press(&"dash")
	await Fixture.frames(tree, 2)
	Input.action_release(&"dash")
	await Fixture.frames(tree, 20)
	return _expect(c.is_inside_tree(), false, "crate freed by the dash")


func test_crate_is_water() -> bool:
	_setup()
	var a := _crate(60, FLOOR_Y - 16, Vector2i(16, 16), &"wood", &"A")
	var b := _crate(220, FLOOR_Y - 16, Vector2i(16, 16), &"wood", &"B")
	objects.enter_room(&"A", Rect2i(0, 0, 160, H))
	_rules(["CRATE IS WATER"])
	await Fixture.frames(tree, 5)
	var gone := not a.is_inside_tree()
	var kept := b.is_inside_tree()
	var water := _count(Rect2i(0, FLOOR_Y - 60, 160, 60), &"water")
	objects.enter_room(&"B", Rect2i(160, 0, 160, H))
	return (_expect(gone, true, "A dissolved") and _expect(kept, true, "B waits")
		and _expect(absi(water - 256) <= 26, true, "water %d of 256" % water)
		and _expect(b.is_inside_tree(), false, "B dissolved on entering"))


## A crate obeys the room it is in now, not the room it was built in: shoved from A into B, it waits while
## the player is in A and dissolves when they enter B.
func test_crate_rules_follow_its_room() -> bool:
	_setup()
	var shoved := _crate(60, FLOOR_Y - 16, Vector2i(16, 16), &"wood", &"A")
	shoved.teleport(Vector2(228, FLOOR_Y - 8))  # now in B
	var stays := _crate(80, FLOOR_Y - 16, Vector2i(16, 16), &"wood", &"A")
	objects.enter_room(&"A", Rect2i(0, 0, 160, H))
	_rules(["CRATE IS WATER"])
	await Fixture.frames(tree, 5)
	var waited := shoved.is_inside_tree()
	var dissolved := not stays.is_inside_tree()
	objects.enter_room(&"B", Rect2i(160, 0, 160, H))
	return (_expect(waited, true, "shoved crate waits while the player is in A")
		and _expect(dissolved, true, "A's own crate dissolved")
		and _expect(shoved.is_inside_tree(), false, "shoved crate dissolved on entering B"))


func test_crate_is_crate_protects() -> bool:
	_setup()
	var c := _crate(100, FLOOR_Y - 16)
	_rules(["CRATE IS WATER", "CRATE IS CRATE"])
	await Fixture.frames(tree, 10)
	return _expect(c.is_inside_tree(), true, "crate")


func test_rock_is_sand_leaves_rock_crate() -> bool:
	_setup()
	var c := _crate(100, 100, Vector2i(16, 16), &"rock")
	_rules(["ROCK IS SAND", "CRATE IS FLOAT"])
	await Fixture.frames(tree, 30)
	return (_expect(c.is_inside_tree(), true, "rock crate") and _expect(c.matter, &"rock", "matter")
		and _expect(_count(c.rect().grow(2), &"sand"), 0, "sand around it"))


func test_crate_not_solid() -> bool:
	_setup(Callable(), Vector2(100, FLOOR_Y - 8))
	var c := _crate(120, FLOOR_Y - 16)
	_rules(["CRATE IS NOT SOLID"])
	await Fixture.frames(tree, 10)
	Input.action_press(&"move_right")
	await Fixture.frames(tree, 60)
	Input.action_release(&"move_right")
	return (_expect(player.position.x > c.global_position.x + 12.0, true, "player x %.1f crate x %.1f" % [player.position.x, c.global_position.x])
		and _expect(absf(c.global_position.x - 128.0) < 1.0, true, "crate unmoved"))


func test_jump_needs_crate() -> bool:
	_setup(Callable(), Vector2(250, FLOOR_Y - 8))  # on the rock floor
	_crate(100, 200, Vector2i(32, 16), &"rock")
	_rules(["JUMP IS 1", "JUMP NEED CRATE"])
	await Fixture.frames(tree, 10)
	var on_rock := player.jump_state.charges
	player.teleport(Vector2(116, 200 - 8))  # onto the crate
	await Fixture.frames(tree, 10)
	return _expect(on_rock, 0, "charges on rock") and _expect(player.jump_state.charges, 1, "charges on the crate")


func test_touched_nouns() -> bool:
	_setup()
	_crate(100, 100)
	return (_expect(objects.touched_nouns(Rect2(95, 95, 10, 10)), [&"CRATE"] as Array[StringName], "overlap")
		and _expect(objects.touched_nouns(Rect2(130, 95, 10, 10)), [] as Array[StringName], "apart"))


## A door pushes a crate wider than a query box (64) toward a wall: the crate has no room, so the door stops.
func test_big_crate_pinned_stops_door() -> bool:
	_setup(func(img: Image) -> void:
		img.fill_rect(Rect2i(100, FLOOR_Y - 64, 20, 64), Fixture.ROCK))  # wall, right face at x 120
	var c := _crate(120, FLOOR_Y - 16, Vector2i(80, 16), &"rock")
	var door := Objects.add_slider(objects, &"DOOR", Rect2i(210, FLOOR_Y - 32, 8, 32), RoomObject.Axis.H, false, Vector2i.ZERO, &"A")
	_rules(["DOOR IS LEFT"])
	await Fixture.frames(tree, 120)
	return (_expect(c.global_position.x - 40.0 > 119.9, true, "crate left edge %.2f" % (c.global_position.x - 40.0))
		and _expect(door.rect.position.x >= 198, true, "door x %d" % door.rect.position.x))


## A pushed crate moves a loose word in front of it up into open air, without homing it or leaving it in the way.
func test_pushed_crate_displaces_blocking_word_in_open_air() -> bool:
	_setup(Callable(), Vector2(80, FLOOR_Y - 8))
	var c := _crate(100, FLOOR_Y - 16)
	var w := Objects.add_word(words, &"ROCK", Vector2(120, FLOOR_Y - 16), &"A")
	var homing := Homing.new()
	homing.world = world
	homing.words = words
	tree.root.add_child(homing)
	_rules([])
	await Fixture.frames(tree, 10)
	var x0 := c.global_position.x
	var start := w.global_position
	Input.action_press(&"move_right")
	await Fixture.frames(tree, 120)
	Input.action_release(&"move_right")
	await Fixture.frames(tree, 10)
	var moved := c.global_position.x - x0
	return (_expect(moved >= 24.0, true, "crate advanced %.1f" % moved)
		and _expect(w.is_inside_tree() and not w.carried and w.slot == null and not w.paused, true, "word loose")
		and _expect(homing.is_homing(w), false, "word not homing")
		and _expect(w.global_position.distance_to(start) > 1.0, true, "word displaced")
		and _expect(Rect2(0, 0, W, FLOOR_Y).has_point(w.global_position), true, "word stays in room")
		and _expect(Rect2(c.rect()).intersects(w.rect()), false, "word clear of crate"))


## A pushed crate drops into a recessed bowl containing a loose word, displacing it out and settling in.
func test_pushed_crate_displaces_word_in_tight_bowl() -> bool:
	var bowl := Rect2i(140, FLOOR_Y, 40, 16)
	_setup(func(img: Image) -> void:
		img.fill_rect(bowl, Color(0, 0, 0, 0)), Vector2(80, FLOOR_Y - 8))
	var c := _crate(100, FLOOR_Y - 16)
	var w := Objects.add_word(words, &"ROCK", Vector2(150, FLOOR_Y), &"A")
	_rules([])
	await Fixture.frames(tree, 10)
	var start := w.global_position
	Input.action_press(&"move_right")
	await Fixture.frames(tree, 80)
	Input.action_release(&"move_right")
	await Fixture.frames(tree, 10)
	return (_expect(c.global_position.y > FLOOR_Y, true, "crate settled into bowl at y %.1f" % c.global_position.y)
		and _expect(c.rect().end.y >= bowl.end.y - 1, true, "crate on bowl floor, bottom %d" % c.rect().end.y)
		and _expect(w.is_inside_tree() and not w.carried, true, "word loose")
		and _expect(w.global_position.distance_to(start) > 1.0, true, "word displaced")
		and _expect(Rect2(bowl).intersects(w.rect()), false, "word out of bowl"))


## A pushed crate moves a snapped loose pair intact when there is room above it.
func test_pushed_crate_keeps_loose_group_intact_when_space_fits() -> bool:
	_setup(Callable(), Vector2(80, FLOOR_Y - 8))
	var c := _crate(100, FLOOR_Y - 16)
	var a := Objects.add_word(words, &"JUMP", Vector2(120, FLOOR_Y - 16), &"A")
	var b := Objects.add_word(words, &"IS", Vector2(136, FLOOR_Y - 16), &"A")
	_rules([])
	await Fixture.frames(tree, 20)
	var linked: bool = a.links[Word.RIGHT] == b and b.links[Word.LEFT] == a
	var ay := a.global_position.y
	var by := b.global_position.y
	var dx := b.global_position.x - a.global_position.x
	var rise_a := 0.0
	var rise_b := 0.0
	Input.action_press(&"move_right")
	for i in 60:
		await tree.physics_frame
		rise_a = maxf(rise_a, ay - a.global_position.y)
		rise_b = maxf(rise_b, by - b.global_position.y)
	Input.action_release(&"move_right")
	await Fixture.frames(tree, 10)
	return (_expect(linked, true, "pair snapped before push")
		and _expect(a.links[Word.RIGHT] == b and b.links[Word.LEFT] == a, true, "pair links kept")
		and _expect(a.links[Word.RIGHT] == b and not words.is_fixed_group(words.group_of(a)), true, "loose pair")
		and _expect(minf(rise_a, rise_b) >= 8.0, true, "pair rose together %.1f/%.1f" % [rise_a, rise_b])
		and _expect(absf((b.global_position.x - a.global_position.x) - dx) < 1.0, true, "pair spacing kept"))


## With open air above, a pushed crate displaces a word beside a thin grate, staying crate-side.
func test_crate_displacement_in_open_air_stays_crate_side() -> bool:
	_setup(Callable(), Vector2(100, FLOOR_Y - 8))
	var c := _crate(120, FLOOR_Y - 16)
	var w := Objects.add_word(words, &"ROCK", Vector2(140, FLOOR_Y - 16), &"A")
	var grate := Rect2i(158, 0, 4, FLOOR_Y)
	Objects.add_grate(objects, grate, false, &"A")
	_rules([])
	await Fixture.frames(tree, 10)
	var start := w.global_position
	var crossed := false
	var moved := false
	Input.action_press(&"move_right")
	for i in 60:
		await tree.physics_frame
		crossed = crossed or w.global_position.x >= grate.position.x or w.rect().end.x > grate.position.x + 0.01
		moved = moved or w.global_position.distance_to(start) > 1.0
	Input.action_release(&"move_right")
	await Fixture.frames(tree, 10)
	crossed = crossed or w.global_position.x >= grate.position.x or w.rect().end.x > grate.position.x + 0.01
	return (_expect(crossed, false, "word crossed grate x %.1f (grate at %d)" % [w.global_position.x, grate.position.x])
		and _expect(moved, true, "word displaced")
		and _expect(w.global_position.x < grate.position.x, true, "word stays crate-side x %.1f" % w.global_position.x)
		and _expect(w.is_inside_tree() and not w.carried, true, "word loose"))


## A ceiling blocks upward spots, so a pushed crate can only displace a word to a reachable crate-side spot,
## never across a thin grate (Review Focus #4).
func test_crate_displacement_never_crosses_grate() -> bool:
	_setup(func(img: Image) -> void:
		img.fill_rect(Rect2i(0, 0, W, FLOOR_Y - 32), Fixture.ROCK), Vector2(100, FLOOR_Y - 8))
	var c := _crate(120, FLOOR_Y - 16)
	var w := Objects.add_word(words, &"ROCK", Vector2(140, FLOOR_Y - 16), &"A")
	var grate := Rect2i(158, 0, 4, FLOOR_Y)
	Objects.add_grate(objects, grate, false, &"A")
	_rules([])
	await Fixture.frames(tree, 10)
	var start := w.global_position
	var crossed := false
	var moved := false
	Input.action_press(&"move_right")
	for i in 60:
		await tree.physics_frame
		crossed = crossed or w.global_position.x >= grate.position.x or w.rect().end.x > grate.position.x + 0.01
		moved = moved or w.global_position.distance_to(start) > 1.0
	Input.action_release(&"move_right")
	await Fixture.frames(tree, 10)
	crossed = crossed or w.global_position.x >= grate.position.x or w.rect().end.x > grate.position.x + 0.01
	return (_expect(crossed, false, "word crossed grate x %.1f (grate at %d)" % [w.global_position.x, grate.position.x])
		and _expect(moved, true, "word displaced")
		and _expect(w.global_position.x < grate.position.x, true, "word stays crate-side x %.1f" % w.global_position.x)
		and _expect(w.is_inside_tree() and not w.carried, true, "word loose"))


## A homing word mid-fade is paused, so crate displacement must leave it alone.
func test_crate_displacement_leaves_paused_word_alone() -> bool:
	_setup(Callable(), Vector2(100, FLOOR_Y - 8))
	var c := _crate(120, FLOOR_Y - 16)
	var w := Objects.add_word(words, &"ROCK", Vector2(140, FLOOR_Y - 16), &"A")
	_rules([])
	await Fixture.frames(tree, 10)
	w.paused = true
	var start := w.global_position
	Input.action_press(&"move_right")
	await Fixture.frames(tree, 60)
	Input.action_release(&"move_right")
	await Fixture.frames(tree, 10)
	return _expect(w.global_position.distance_to(start) < 0.5, true, "paused word stayed at %s" % w.global_position)


## A door pushes a crate along, and the crate pushes the word beyond it.
func test_door_pushes_crate_and_word() -> bool:
	_setup()
	var c := _crate(160, FLOOR_Y - 16)
	var w := Objects.add_word(words, &"ROCK", Vector2(130, FLOOR_Y - 16), &"A")
	var door := Objects.add_slider(objects, &"DOOR", Rect2i(200, FLOOR_Y - 32, 8, 32), RoomObject.Axis.H, false, Vector2i(-60, 0), &"A")
	_rules(["DOOR IS LEFT"])
	await Fixture.frames(tree, 240)
	return (_expect(door.offset(), -60, "door offset")
		and _expect(c.rect().end.x <= door.rect.position.x + 1, true, "crate flush against the door")
		and _expect(w.position.x + 8.0 <= c.rect().position.x + 1.0, true, "word ahead of the crate"))
